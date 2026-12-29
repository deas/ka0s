# 05 — `make test` waits until Flux runs the commit the Git Server has

Status: done
Blocked by: none

Run right after `make gitea-push`, `make test` could pass on the old commit:
an object's Ready condition stays True until Flux notices the change.
`flux-conductr` fixed this in `6b8971e`; port it.

## Acceptance

- [x] The Baseline names an object behind its source, a source behind the Git
      Server's branch, and an object whose new spec is not reconciled yet;
      unit tested.
- [x] `tools/gitea git` reaches the in-cluster Gitea for the `ls-remote`.
- [x] `make test` right after a push passes only at the pushed commit.

## Comments

2026-12-29 — Proven: started right after a push that moved Gitea's `main` from
`e160af6` to `211f283`, `make test` waited 234 s and passed with all 14
Kustomizations at `211f283`.
