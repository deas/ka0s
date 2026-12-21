# Add this repo as a ChaosHub during setup

Status: needs-triage
Blocked by: none

The repo root *is* a ChaosHub (`experiments/` + `faults/`, see
[docs/chaoshub.md](../../../chaoshub.md)) but nothing wires it into ChaosCenter
automatically - you still add the hub by hand in the UI after
`make connect-chaos-infra`.

Worth folding into `tools/connect-chaos-infra.sh`, which already talks to the
ChaosCenter GraphQL API and already holds an auth token at that point.
