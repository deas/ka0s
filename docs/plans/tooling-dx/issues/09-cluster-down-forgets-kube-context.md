# `make cluster-down` leaves the kind kube context behind

Status: done
Blocked by: none

`make cluster-down` removes the kind node and the tofu state, but the
`kind-<cluster>` context, cluster and user stay in the kubeconfig. If that
context is current, every plain `kubectl` then waits on "connection refused".
`flux-conductr`'s `cluster-down` drops them with `tools/forget-kube-context`.

From the Backlog (seen while writing `docs/workflow.md`, 2026-12-24).

## Acceptance

- [x] `tools/forget-kube-context`, ported from `flux-conductr`, deletes a
      context and its cluster and user, and unsets the current context if
      it was that one.
- [x] `make cluster-down` calls it with `kind-$(KIND_CLUSTER)`, so
      `ENV=local-proxy` forgets `kind-ka0s-proxy`.
- [x] `docs/workflow.md`'s Tear down says so; the Backlog item goes.
- [x] The Static checks pass.
- [x] The script, run against a copy of a kubeconfig, removes only the named
      context, cluster and user.

## Comments

2026-12-24 — Picked from the Backlog by the human.

2026-12-24 — Built on branch `forget-kube-context`. `tools/forget-kube-context`
is `flux-conductr`'s, unchanged. Against a copy of a kubeconfig with four kind
contexts and `kind-ka0s` current, it removed that context, cluster and user,
left the other three, and unset the current context; a second run exits 0.
`make cluster-down` would forget `kind-ka0s` (`ENV=local`) and
`kind-ka0s-proxy` (`ENV=local-proxy`), checked by printing
`kind-$(KIND_CLUSTER)`. `make fmt`, `make lint`, `make validate` and `make
test-unit` pass. Not run: a real `make cluster-down`, which would take down
the cluster the Main checkout just rebuilt.
