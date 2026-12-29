#!/usr/bin/env bash
# The session `make record-experiment` records into assets/experiment.cast: the
# sock-shop Experiment against the weak flavour, under Locust's load. Each
# Fault's probes judge whether the shop held up.
set -euo pipefail

# shellcheck source=assets/recording-lib.sh
. "$(dirname "$0")/recording-lib.sh"

run_timeout=2400
workflow=argowf-chaos-sock-shop-resiliency
faults=(pod-cpu-hog pod-delete pod-network-loss pod-memory-hog disk-fill)
bold=$'\e[1m' green=$'\e[32m' red=$'\e[31m' grey=$'\e[33m' reset=$'\e[0m'
declare -A verdicts=() # kept, since the Experiment cleans up after itself

workflow_json() { kc -n litmus get workflow "$workflow" -o json; }

step_phase() { # <workflow json> <step> - Pending until it starts
  jq -r --arg step "$2" '[.status.nodes[]? | select(.displayName == $step and .type == "Pod") | .phase][0] // "Pending"' <<<"$1"
}

read_verdicts() { # "<fault> <verdict> <probes passed>" of every ChaosResult
  kc -n litmus get chaosresults -o json | jq -r '.items[] |
    "\(.spec.experiment) \(.status.experimentStatus.verdict) \([.status.probeStatuses[]? | select(.status.verdict == "Passed")] | length)/\([.status.probeStatuses[]?] | length)"'
}

remember_verdicts() { # <workflow json> - of the Faults this run is done with; results outlive a run
  local fault verdict
  while read -r fault verdict; do
    case "$(step_phase "$1" "$fault")" in Succeeded | Failed) verdicts[$fault]=$verdict ;; esac
  done <<<"$(read_verdicts 2>/dev/null)"
}

verdict_of() { # <fault> <phase>
  local verdict probes
  read -r verdict probes <<<"${verdicts[$1]:-}" || true
  case "$verdict" in
    Pass) printf '%s%-6s probes passed: %s%s' "$green" "$verdict" "$probes" "$reset" ;;
    "") if [ "$2" = Running ]; then printf 'injecting, probes watching'; else printf '%swaiting%s' "$grey" "$reset"; fi ;;
    *) printf '%s%-6s probes passed: %s%s' "$red" "$verdict" "$probes" "$reset" ;;
  esac
}

load_line() {
  # Its own total_rps is an average since it started
  locust_stats | jq -r '([.stats[]? | select(.name == "Aggregated")][0] // {}) as $now |
    "\(.user_count // 0) users, \($now.current_rps // 0 | round) requests/s, \($now.current_fail_per_sec // 0 | round) failing/s"'
}

show_run() { # <workflow json> - redraw the screen
  local fault
  printf '\e[H\e[2J%s%s  The sock-shop Experiment, weak flavour (one replica each)%s\n\n' "$bold" "$(elapsed)" "$reset"
  printf '  %-28s %s\n' "deploy sock-shop" "$(step_phase "$1" install-application)"
  for fault in "${faults[@]}"; do
    printf '  Fault %-22s %s\n' "$fault" "$(verdict_of "$fault" "$(step_phase "$1" "$fault")")"
  done
  printf '  %-28s %s\n' "remove sock-shop" "$(step_phase "$1" delete-application)"
  printf '\n  Locust: %s\n' "$(load_line)"
}

watch_run() {
  local current
  until [ "$SECONDS" -ge "$run_timeout" ]; do
    # The Faults load the node: one failed read is not a failed run
    current=$(workflow_json 2>/dev/null) || { sleep 3; continue; }
    remember_verdicts "$current"
    show_run "$current"
    case "$(jq -r '.status.phase // ""' <<<"$current")" in
      Succeeded) return 0 ;;
      Failed | Error) echo "the Experiment's run did not finish" >&2; return 1 ;;
    esac
    sleep 3
  done
  echo "the Experiment did not finish within 40 minutes" >&2
  return 1
}

type_command "make run-experiment"
make run-experiment
sleep 3
watch_run
[ "${#verdicts[@]}" -eq "${#faults[@]}" ] || { echo "a Fault has no verdict" >&2; exit 1; }
printf '\n%s%s  every Fault has its verdict%s\n' "$bold" "$(elapsed)" "$reset"
sleep 8
