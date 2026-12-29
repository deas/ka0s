# shellcheck shell=bash
# Shared by the recorded sessions (assets/*.sh); sourced, not run. Ported from
# flux-conductr.

# Called from make, a nested make would print this checkout's path
unset MAKELEVEL MAKEFLAGS MFLAGS

key_delay=0.1
# shellcheck disable=SC2034 # the sessions use it
locust=apps/apps/loadtest/locust.yaml

kc() { kubectl --context "kind-${KIND_CLUSTER:-ka0s}" "$@"; }

type_command() { # <command> [seconds per key] - type it at a prompt
  local i
  printf '\e[1;32m$\e[0m '
  for ((i = 0; i < ${#1}; i++)); do
    printf '%s' "${1:i:1}"
    sleep "${2:-$key_delay}"
  done
  sleep 1
  echo
}

run() { # <command> - type it, then run it
  type_command "$1"
  eval "$1"
  echo
  sleep 2
}

# Record only the lines that match, once each and without color: the full
# output of some targets holds private keys and paths on this machine.
only_lines() { # <extended regex>
  sed -u 's/\x1b\[[0-9;]*m//g' | grep --line-buffered -E "$1" | awk '!seen[$0]++ { print; fflush() }' | fold -s -w 98
}

elapsed() { printf '%02d:%02d' $((SECONDS / 60)) $((SECONDS % 60)); }

# The commit the cluster reads
gitea_main() { tools/gitea git ls-remote "$(tools/gitea url)" refs/heads/main | cut -f1; }

# What the running Locust says about its load, as JSON
locust_stats() {
  kc get --raw /api/v1/namespaces/loadtest/services/locust:8089/proxy/stats/requests 2>/dev/null || echo '{}'
}
