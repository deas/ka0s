---
id: KAOS-10
title: 'ci-testing 05: `make test` waits until Flux runs the commit the Git Server has'
status: done
assignee: []
created_date: '2027-01-01T12:32:15Z'
updated_date: '2027-01-01T12:32:19Z'
field_updated_at:
  content: '2027-01-01T12:32:19.369Z'
labels: []
milestone: m-2
dependencies: []
type: task
ordinal: 10000
workflow_history:
  - at: '2027-01-01T12:32:15Z'
    status: done
  - at: '2027-01-01T12:32:19Z'
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Run right after `make gitea-push`, `make test` could pass on the old commit:
an object's Ready condition stays True until Flux notices the change.
`flux-conductr` fixed this in `6b8971e`; port it.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The Baseline names an object behind its source, a source behind the Git Server's branch, and an object whose new spec is not reconciled yet; unit tested.
- [x] #2 `tools/gitea git` reaches the in-cluster Gitea for the `ls-remote`.
- [x] #3 `make test` right after a push passes only at the pushed commit.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:19Z

---

2026-12-29 — Proven: started right after a push that moved Gitea's `main` from
`e160af6` to `211f283`, `make test` waited 234 s and passed with all 14
Kustomizations at `211f283`.

---
<!-- COMMENTS:END -->
