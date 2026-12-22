# Add this repo as a ChaosHub during setup

Status: done
Blocked by: none

The repo root *is* a ChaosHub (`experiments/` + `faults/`, see
[docs/chaoshub.md](../../../chaoshub.md)) but nothing wires it into ChaosCenter
automatically - you still add the hub by hand in the UI after
`make connect-chaos-infra`.

Worth folding into `tools/connect-chaos-infra.sh`, which already talks to the
ChaosCenter GraphQL API and already holds an auth token at that point.

## Comments

2026-12-22 — done by sibling-alignment 10: the connect Job registers this
repo as the `ka0s` ChaosHub from the Git Server's Tracked Branch, and
`make test` checks that it lists every Experiment.
