#!/usr/bin/env bash
# The session `make record-bring-up` records into assets/bring-up.cast: a cold
# cluster bring-up, its Flux objects settling, and the Baseline check.
set -euo pipefail

# shellcheck source=assets/recording-lib.sh
. "$(dirname "$0")/recording-lib.sh"

# It types slowly on purpose: the GIF plays several times faster than real time
key_delay=0.3
settle_timeout=1500

# The full output of `make cluster-up` may name keys and paths on this machine
cluster_up_progress='^(kind_cluster|helm_release|kubectl_manifest)[^ ]*: (Creating\.\.\.|Still creating|Creation complete)'
cluster_up_progress+='|^(Apply complete!|cloud-provider-kind: |==> )'

# One line per Kustomization and HelmRelease: name, Ready
flux_objects() {
  kc get kustomizations,helmreleases -A -o json |
    jq -r '.items[] | [.kind, .metadata.name, ([.status.conditions[]? | select(.type == "Ready") | .status][0] // "Unknown")] | @tsv' | sort
}

ready_count() { grep -c $'\tTrue$' <<<"$1" || true; }

show_objects() { # <objects> - redraw the screen: the clock and count, then two columns
  local green=$'\e[32m' grey=$'\e[33m' reset=$'\e[0m'
  printf '\e[H\e[2J\e[1m%s  %s/%s Kustomizations and HelmReleases Ready\e[0m\n\n' \
    "$(elapsed)" "$(ready_count "$1")" "$(wc -l <<<"$1")"
  awk -F'\t' -v green="$green" -v grey="$grey" -v reset="$reset" '
    { printf "%s%-14s %-32s%s%s", ($3 == "True" ? green : grey), $1, $2, reset, (NR % 2 ? " " : "\n") }
    END { if (NR % 2) print "" }' <<<"$1"
}

watch_objects_settle() {
  local current
  until [ "$SECONDS" -ge "$settle_timeout" ]; do
    current=$(flux_objects)
    show_objects "$current"
    [ "$(ready_count "$current")" -lt "$(wc -l <<<"$current")" ] || return 0
    sleep 2
  done
  echo "Flux's objects did not settle within 25 minutes" >&2
  return 1
}

type_command "make cluster-up"
make cluster-up 2>&1 | only_lines "$cluster_up_progress"
sleep 5
watch_objects_settle
sleep 10
echo
type_command "make test"
make test
printf '\n\e[1;32m%s  the cluster meets its Baseline\e[0m\n' "$(elapsed)"
sleep 5
