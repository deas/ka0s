# Catch up the cron-scheduled sock-shop workflow

Status: wontfix — the cron variant is dropped, 2026-12-23
Blocked by: none

The scheduled variant of the sock-shop scenario has not kept pace with the
interactive one. Overlaps with [[../chaos-hub/03-experiment-cron-drift]] - resolve
that first, this is the "and then actually schedule it" half.

## Comments

2026-12-23 — chaos-hub 03 dropped `experiment_cron.yaml`, so there is nothing to
schedule. Re-derive it from `experiment.yaml` if a schedule is ever wanted.
