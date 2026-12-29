#!/usr/bin/env bash
# The session `make record-change-loop` records into assets/change-loop.cast:
# edit, commit, push, the cluster follows, the Baseline still holds. Runs in
# SESSION_CLONE, a throwaway clone (tools/record-from-clone).
set -euo pipefail

# shellcheck source=assets/recording-lib.sh
. "$(dirname "$0")/recording-lib.sh"

loadtest_revision() { # the commit Locust's Kustomization is Ready at, else nothing
  kc -n flux-system get kustomization loadtest -o json |
    jq -r 'select(any(.status.conditions[]; .type == "Ready" and .status == "True")) | .status.lastAppliedRevision | sub(".*sha1:"; "")'
}

wait_for_users() { # <users> <commit> - until Locust runs them, with a clock
  local start=$SECONDS users revision
  until [ $((SECONDS - start)) -ge 240 ]; do
    users=$(locust_stats | jq -r '.user_count // "no"') revision=$(loadtest_revision)
    printf '\r\e[K%ss: Locust runs %s users' "$((SECONDS - start))" "$users"
    if [ "$users" = "$1" ] && [ "$revision" = "$2" ]; then
      echo ", Flux is Ready at ${revision:0:7}"
      return
    fi
    sleep 0.5
  done
  echo
  echo "Locust did not follow within 4 minutes" >&2
  return 1
}

cd "$SESSION_CLONE"

run "sed -i 's/- \"5\"/- \"10\"/' $locust"
run "git --no-pager diff --color -U1"
run "git commit -qam 'feat(loadtest): 10 users'"
type_command "make gitea-push"
make gitea-push 2>&1 | only_lines '^==> '
wait_for_users 10 "$(gitea_main)"
printf '\e[1;32mThe cluster runs the change\e[0m\n\n'
sleep 3
run "make test"
sleep 3
