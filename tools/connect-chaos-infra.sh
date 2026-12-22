#!/usr/bin/env bash
#
# Connect a Chaos Infrastructure (the Litmus 3.x execution plane) to the
# ChaosCenter control plane deployed by Flux.
#
# Why this is a script and not a manifest: 3.x dropped the 2.x self-agent, so
# the ChaosEngine/ChaosExperiment/ChaosResult CRDs, the argo workflow
# controller, chaos-operator, chaos-exporter and the `argo-chaos` /
# `litmus-admin` service accounts no longer ship with the Helm chart. They come
# from a subscriber manifest that ChaosCenter *generates per infrastructure*,
# carrying a server-side infra ID and access key. Those cannot be committed, so
# registration is a one-shot bootstrap step rather than something Flux owns.
#
# Usage:
#   LITMUS_PASSWORD=... ./tools/connect-chaos-infra.sh
#
# Environment:
#   LITMUS_ENDPOINT     ChaosCenter URL. Must be reachable BOTH from this shell
#                       and from inside the cluster - it is baked into the
#                       subscriber Deployment. On the `local` cluster that is
#                       the LoadBalancer IP (see `make open-app`), not
#                       127.0.0.1 and not a port-forward.
#   LITMUS_USERNAME     default: admin
#   LITMUS_PASSWORD     required; no default. ChaosCenter refuses every API call
#                       until the initial `litmus` password has been rotated.
#   LITMUS_PROJECT      default: admin-project (auto-created on first login)
#   LITMUS_ENVIRONMENT  default: ka0s-local
#   LITMUS_INFRA        default: ka0s-local-infra
#   LITMUS_NAMESPACE    default: litmus
#   KUBECONFIG          honoured as usual
#
set -euo pipefail

LITMUS_USERNAME="${LITMUS_USERNAME:-admin}"
LITMUS_PROJECT="${LITMUS_PROJECT:-admin-project}"
LITMUS_ENVIRONMENT="${LITMUS_ENVIRONMENT:-ka0s-local}"
LITMUS_INFRA="${LITMUS_INFRA:-ka0s-local-infra}"
LITMUS_NAMESPACE="${LITMUS_NAMESPACE:-litmus}"
LITMUSCONFIG="${LITMUSCONFIG:-$HOME/.litmusconfig}"

# litmusctl is not in .tool-versions: its releases ship no binaries mise can fetch.
# This script goes when the connect Job lands (docs/plans/sibling-alignment/issues/10).
command -v litmusctl >/dev/null || {
  echo "ERROR: litmusctl not on PATH. Download it from" >&2
  echo "  https://litmusctl-production-bucket.s3.amazonaws.com/litmusctl-<os>-<arch>-<version>.tar.gz" >&2
  exit 1
}

if [ -z "${LITMUS_ENDPOINT:-}" ]; then
  # cloud-provider-kind hands the frontend service an external IP; that is the one address
  # both this shell and the subscriber pod can reach.
  ip=$(kubectl -n "$LITMUS_NAMESPACE" get svc litmus-frontend-service \
        -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || true)
  [ -n "$ip" ] && LITMUS_ENDPOINT="http://${ip}:9091"
fi
[ -n "${LITMUS_ENDPOINT:-}" ] || { echo "ERROR: set LITMUS_ENDPOINT (no LoadBalancer IP found)"; exit 1; }
[ -n "${LITMUS_PASSWORD:-}" ] || { echo "ERROR: set LITMUS_PASSWORD"; exit 1; }

echo "INFO - endpoint    : $LITMUS_ENDPOINT"
echo "INFO - project     : $LITMUS_PROJECT"
echo "INFO - environment : $LITMUS_ENVIRONMENT"
echo "INFO - infra       : $LITMUS_INFRA (namespace $LITMUS_NAMESPACE)"

# litmusctl warns about version compatibility when its own version was not
# stamped in at build time (the nixpkgs build does not stamp it). Harmless.
export CLIVersion="${CLIVersion:-$(litmusctl version 2>/dev/null | head -1 || echo unknown)}"

echo "INFO - Authenticating"
litmusctl --config "$LITMUSCONFIG" config set-account \
  --endpoint "$LITMUS_ENDPOINT" --username "$LITMUS_USERNAME" --password "$LITMUS_PASSWORD" \
  --non-interactive 2>&1 | grep -v "not compatible" || true

# `litmusctl get projects` pages interactively and exits non-zero on EOF, but it
# prints every row before it asks. Take the rows, drop the rest.
echo "INFO - Resolving project id"
PROJECT_ID=$(litmusctl --config "$LITMUSCONFIG" get projects </dev/null 2>/dev/null \
  | awk -v n="$LITMUS_PROJECT" '$2==n {print $1; exit}' || true)
[ -n "$PROJECT_ID" ] || { echo "ERROR: project '$LITMUS_PROJECT' not found"; exit 1; }
echo "INFO - project id  : $PROJECT_ID"

echo "INFO - Creating chaos environment (ignored if it already exists)"
litmusctl --config "$LITMUSCONFIG" create chaos-environment \
  --project-id "$PROJECT_ID" --name "$LITMUS_ENVIRONMENT" \
  --description "ka0s" 2>&1 | tail -3 || true
# litmusctl derives the id from the name; it does not echo it back on conflict.
ENVIRONMENT_ID="${LITMUS_ENVIRONMENT//-/_}"

echo "INFO - Connecting chaos infrastructure (this applies the subscriber manifest)"
# litmusctl does NOT honour $KUBECONFIG - without --kubeconfig it silently uses
# the current context in ~/.kube/config, i.e. it will install the execution
# plane into whatever cluster you last touched. Always pass it explicitly.
litmusctl --config "$LITMUSCONFIG" connect chaos-infra \
  --name "$LITMUS_INFRA" \
  --project-id "$PROJECT_ID" \
  --environment-id "$ENVIRONMENT_ID" \
  --namespace "$LITMUS_NAMESPACE" --ns-exists=true \
  --service-account litmus --sa-exists=false \
  --installation-mode cluster --platform-name Others \
  --kubeconfig "${KUBECONFIG:-$HOME/.kube/config}" \
  --non-interactive=true

echo "INFO - Waiting for the execution plane"
kubectl -n "$LITMUS_NAMESPACE" rollout status deploy/chaos-operator-ce --timeout=300s
kubectl -n "$LITMUS_NAMESPACE" rollout status deploy/workflow-controller --timeout=300s
kubectl -n "$LITMUS_NAMESPACE" rollout status deploy/chaos-exporter --timeout=300s
kubectl -n "$LITMUS_NAMESPACE" rollout status deploy/subscriber --timeout=300s

echo "INFO - Done. The infrastructure should show ACTIVE in ChaosCenter."
