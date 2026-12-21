# disk-fill does not work on containerd

Status: needs-triage
Blocked by: none

Several `litmus-go` experiments assume `/var/run/docker.sock`, which does not
exist in a containerd environment
([upstream troubleshooting](https://docs.litmuschaos.io/docs/troubleshooting)).
`disk-fill` is commented out of the sock-shop workflow for exactly this reason.

Experiments here default to `/var/run/containerd/containerd.sock` via the
`socketPath` workflow parameter, so the fix is per-fault rather than global.
