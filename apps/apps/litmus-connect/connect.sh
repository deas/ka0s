#!/bin/sh
# Connects this cluster's Chaos Infrastructure and ChaosHub to ChaosCenter
# (ADR 0001). Idempotent: does nothing when both are already in place.
#
# 1. The admin password: generated once into the litmus-admin Secret; the
#    default `litmus` is rotated to it (ChaosCenter refuses every call until
#    then). The rotation creates the admin's default project.
# 2. The Chaos Infrastructure: if none named $INFRA_NAME is active, or the
#    subscriber is missing, stale ones are deleted, a new one registered and
#    its generated subscriber manifest applied.
# 3. The ChaosHub $HUB_NAME: added, or updated to $HUB_URL and $HUB_BRANCH.
set -eu

NS=${NAMESPACE:-litmus}
ENDPOINT=${ENDPOINT:-http://litmus-frontend-service.$NS.svc.cluster.local:9091}
SECRET=litmus-admin
DEFAULT_PASSWORD=litmus

log() { echo "==> $*"; }
die() { echo "ERROR: $*" >&2; exit 1; }

# ChaosCenter's policy: 8-16 characters, a digit, a lower and an upper case
# letter and a special character.
new_password() {
  echo "$(tr -dc 'a-zA-Z0-9' </dev/urandom | head -c 11)Aa1@"
}

ensure_secret() {
  kubectl -n "$NS" get secret "$SECRET" >/dev/null 2>&1 && return
  log "Generating the admin password into Secret $NS/$SECRET"
  kubectl -n "$NS" create secret generic "$SECRET" \
    --from-literal=username=admin --from-literal=password="$(new_password)" >/dev/null
}

secret_value() {
  kubectl -n "$NS" get secret "$SECRET" -o jsonpath="{.data.$1}" | base64 -d
}

login() { # login PASSWORD - prints the login response, fails on bad credentials
  jq -n --arg u admin --arg p "$1" '{username: $u, password: $p}' |
    curl -sf "$ENDPOINT/auth/login" -d @-
}

wait_for_chaoscenter() {
  for _ in $(seq 60); do
    [ "$(curl -s -o /dev/null -w '%{http_code}' "$ENDPOINT/auth/login")" != 000 ] && return
    sleep 5
  done
  die "ChaosCenter at $ENDPOINT did not answer within 5 minutes"
}

authenticate() {
  PASSWORD=$(secret_value password)
  if ! RESPONSE=$(login "$PASSWORD"); then
    RESPONSE=$(login "$DEFAULT_PASSWORD") ||
      die "admin logs in with neither the Secret's password nor the default; ChaosCenter's database holds another one"
    log "Rotating the default admin password"
    TOKEN=$(echo "$RESPONSE" | jq -r .accessToken)
    jq -n --arg old "$DEFAULT_PASSWORD" --arg new "$PASSWORD" \
      '{username: "admin", oldPassword: $old, newPassword: $new}' |
      curl -sf -X POST "$ENDPOINT/auth/update/password" -H "Authorization: Bearer $TOKEN" -d @- >/dev/null
    RESPONSE=$(login "$PASSWORD")
  fi
  TOKEN=$(echo "$RESPONSE" | jq -r .accessToken)
  PROJECT=$(echo "$RESPONSE" | jq -r .projectID)
  [ -n "$PROJECT" ] || die "admin has no project"
}

gql() { # gql QUERY VARIABLES - prints .data, fails on GraphQL errors
  out=$(jq -n --arg q "$1" --argjson v "$2" '{query: $q, variables: $v}' |
    curl -sf "$ENDPOINT/api/query" -H "Authorization: Bearer $TOKEN" \
      -H 'content-type: application/json' -H "Referer: $ENDPOINT/" -d @-)
  if [ "$(echo "$out" | jq '.errors | length')" != 0 ]; then
    die "GraphQL: $(echo "$out" | jq -c .errors)"
  fi
  echo "$out" | jq .data
}

vars() { jq -n --arg p "$PROJECT" "{p: \$p} + ($1)"; }

infras() {
  gql 'query($p: ID!) { listInfras(projectID: $p) { infras { infraID name isActive } } }' "$(vars '{}')" |
    jq -c --arg n "$INFRA_NAME" '[.listInfras.infras[] | select(.name == $n)]'
}

ensure_environment() {
  found=$(gql 'query($p: ID!) { listEnvironments(projectID: $p) { environments { environmentID } } }' "$(vars '{}')" |
    jq --arg e "$ENVIRONMENT" '[.listEnvironments.environments // [] | .[] | select(.environmentID == $e)] | length')
  [ "$found" != 0 ] && return
  log "Creating environment $ENVIRONMENT"
  gql 'mutation($p: ID!, $r: CreateEnvironmentRequest) { createEnvironment(projectID: $p, request: $r) { environmentID } }' \
    "$(vars "{r: {environmentID: \"$ENVIRONMENT\", name: \"$ENVIRONMENT\", type: \"NON_PROD\", description: \"ka0s\"}}")" >/dev/null
}

ensure_infra() {
  if [ "$(infras | jq 'map(select(.isActive)) | length')" != 0 ] &&
    kubectl -n "$NS" get deploy subscriber >/dev/null 2>&1; then
    log "Chaos Infrastructure $INFRA_NAME is connected"
    return
  fi
  for id in $(infras | jq -r '.[].infraID'); do
    log "Deleting stale Chaos Infrastructure $id"
    gql 'mutation($p: ID!, $i: String!) { deleteInfra(projectID: $p, infraID: $i) }' "$(vars "{i: \"$id\"}")" >/dev/null
  done
  log "Registering Chaos Infrastructure $INFRA_NAME"
  gql 'mutation($p: ID!, $r: RegisterInfraRequest!) { registerInfra(projectID: $p, request: $r) { manifest } }' \
    "$(vars "{r: {name: \"$INFRA_NAME\", environmentID: \"$ENVIRONMENT\", infrastructureType: \"Kubernetes\",
      description: \"Connected by Flux (ADR 0001)\", platformName: \"Others\", infraNamespace: \"$NS\",
      serviceAccount: \"litmus\", infraScope: \"cluster\", infraNsExists: true, infraSaExists: false, skipSsl: false}}")" |
    jq -r .registerInfra.manifest | kubectl apply --server-side --force-conflicts -f - >/dev/null
  kubectl -n "$NS" rollout status deploy/subscriber --timeout=300s
  for _ in $(seq 30); do
    [ "$(infras | jq 'map(select(.isActive)) | length')" != 0 ] && log "Chaos Infrastructure $INFRA_NAME is connected" && return
    sleep 5
  done
  die "Chaos Infrastructure $INFRA_NAME did not become active"
}

ensure_hub() {
  hub=$(gql 'query($p: ID!) { listChaosHub(projectID: $p) { id name repoURL repoBranch } }' "$(vars '{}')" |
    jq -c --arg n "$HUB_NAME" '[.listChaosHub[] | select(.name == $n)][0] // empty')
  request="{name: \"$HUB_NAME\", repoURL: \"$HUB_URL\", repoBranch: \"$HUB_BRANCH\", remoteHub: \"\",
    isPrivate: false, authType: \"NONE\", description: \"This repo, from the Git Server\"}"
  if [ -z "$hub" ]; then
    log "Adding ChaosHub $HUB_NAME from $HUB_URL ($HUB_BRANCH)"
    gql 'mutation($p: ID!, $r: CreateChaosHubRequest!) { addChaosHub(projectID: $p, request: $r) { id } }' \
      "$(vars "{r: $request}")" >/dev/null
  elif [ "$(echo "$hub" | jq -r '.repoURL + " " + .repoBranch')" != "$HUB_URL $HUB_BRANCH" ]; then
    log "Pointing ChaosHub $HUB_NAME at $HUB_URL ($HUB_BRANCH)"
    gql 'mutation($p: ID!, $r: UpdateChaosHubRequest!) { updateChaosHub(projectID: $p, request: $r) { id } }' \
      "$(vars "{r: ({id: \"$(echo "$hub" | jq -r .id)\"} + $request)}")" >/dev/null
  else
    log "ChaosHub $HUB_NAME reads $HUB_URL ($HUB_BRANCH)"
  fi
}

ensure_secret
wait_for_chaoscenter
authenticate
ensure_environment
ensure_infra
ensure_hub
log "Done"
