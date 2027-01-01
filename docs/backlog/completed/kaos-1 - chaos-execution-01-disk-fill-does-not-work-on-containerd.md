---
id: KAOS-1
title: 'chaos-execution 01: disk-fill does not work on containerd'
status: done
assignee: []
created_date: '2027-01-01T12:32:15Z'
updated_date: '2027-01-01T12:32:18Z'
field_updated_at:
  content: '2027-01-01T12:32:18.766Z'
labels: []
milestone: m-0
dependencies: []
type: task
ordinal: 1000
workflow_history:
  - at: '2027-01-01T12:32:15Z'
    status: done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Several `litmus-go` experiments assume `/var/run/docker.sock`, which does not
exist in a containerd environment
([upstream troubleshooting](https://docs.litmuschaos.io/docs/troubleshooting)).
`disk-fill` is commented out of the sock-shop workflow for exactly this reason.

Experiments here default to `/var/run/containerd/containerd.sock` via the
`socketPath` workflow parameter, so the fix is per-fault rather than global.
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:18Z

---

2026-12-23 — Done; the premise was 2.x's. litmus-go 3.30.0's disk-fill helper finds
the target's PID through the runtime socket (`CONTAINER_RUNTIME: containerd`,
`SOCKET_PATH` from the Experiment's `socketPath`) and writes into
`/proc/<pid>/root`, sizing the fill from the container's ephemeral-storage limit
(`FILL_PERCENTAGE`) or `EPHEMERAL_STORAGE_MEBIBYTES`. No docker.sock, no
`CONTAINER_PATH`. `catalogue-db` already has a 1Gi limit, so sock-shop needs no
change. The step is back in `experiment.yaml` and in `cleanup-chaos-resources`.

Verified, the Workflow applied by hand as in sibling-alignment 11, once per flavour:
the fill drove `catalogue-db` past 1Gi and kubelet evicted it ("Pod ephemeral local
storage usage exceeds the total limit of containers 1Gi"), then reverted. `weak`
(one replica): disk-fill `Fail`, both probes failed, as weak should; `resilient`
(two): `Pass`, both probes passed. The other four faults passed in both runs.

---
<!-- COMMENTS:END -->
