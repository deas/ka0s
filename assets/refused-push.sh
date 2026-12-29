#!/usr/bin/env bash
# The session `make record-refused-push` records into assets/refused-push.cast:
# a commit kustomize accepts but the API server would not, stopped by the Sync
# Rehearsal before it leaves the checkout. Runs in SESSION_CLONE, a throwaway
# clone (tools/record-from-clone).
set -euo pipefail

# shellcheck source=assets/recording-lib.sh
. "$(dirname "$0")/recording-lib.sh"

push_is_refused() {
  ! make gitea-push 2>&1 | only_lines '^(==> |!!! |  (Kustomization|HelmRelease|Experiment) )'
}

cd "$SESSION_CLONE"
main_before=$(gitea_main)

run "sed -i 's/replicas: 1/replicas: \"2\"/' $locust"
run "kustomize build apps/apps/loadtest > /dev/null && echo 'kustomize: fine'"
run "git commit -qam 'feat(loadtest): 2 replicas'"
type_command "make gitea-push"
push_is_refused || { echo "the push was not refused" >&2; exit 1; }
[ "$(gitea_main)" = "$main_before" ] || { echo "the cluster's Gitea moved" >&2; exit 1; }
printf '\n\e[1;32mThe cluster still reads %s: nothing reached it\e[0m\n' "${main_before:0:7}"
sleep 5
