package test

import (
	. "github.com/onsi/ginkgo/v2"
	. "github.com/onsi/gomega"
)

var _ = Describe("Tracked Branch settings", Label("unit"), func() {
	It("name main, on every branch and worktree", func() {
		files, err := trackedBranchFiles("..")
		Expect(err).NotTo(HaveOccurred())

		Expect(filesWithoutPins(files)).To(BeEmpty(),
			"no Tracked Branch setting found in these files: the check no longer reads them")
		Expect(pinsNotNaming(trackedBranch, files)).To(BeEmpty(),
			"these settings name another branch than %s: a cluster tracking %s would switch itself (ADR 0004)",
			trackedBranch, trackedBranch)
	})
})

var _ = Describe("Branch settings in a file", Label("unit"), func() {
	content := "spec:\n" +
		"  sync:\n" +
		"    ref: refs/heads/wip\n" +
		"      - revision: \"main\"\n" +
		"        version: 1.2.3\n" +
		"    ref: refs/heads/feature-x\n" +
		"    tag: v1.0.0\n" +
		"    semver: 9.0.1\n" +
		"  - git:\n" +
		"      branch: wip\n" +
		"    branch: ${branch}\n" +
		"    # branch: wip\n" +
		"  ref:\n" +
		"    - name: HUB_BRANCH\n" +
		"      value: wip\n" +
		"    - name: HUB_NAME\n" +
		"      value: ka0s\n" +
		"      - name: appBranch\n" +
		"        value: \"main\"\n"

	It("are ref, branch and revision lines naming a branch, commented out too", func() {
		Expect(branchPinsIn("f.yaml", content)).To(ContainElements(
			branchPin{file: "f.yaml", line: 3, branch: "wip"},
			branchPin{file: "f.yaml", line: 4, branch: "main"},
			branchPin{file: "f.yaml", line: 6, branch: "feature-x"},
			branchPin{file: "f.yaml", line: 10, branch: "wip"},
			branchPin{file: "f.yaml", line: 12, branch: "wip"},
		))
	})

	It("are the values of the ChaosHub's and the Experiment's branch parameters, and of no other", func() {
		Expect(branchPinsIn("f.yaml", content)).To(HaveLen(7))
		Expect(branchPinsIn("f.yaml", content)).To(ContainElements(
			branchPin{file: "f.yaml", line: 15, branch: "wip"},
			branchPin{file: "f.yaml", line: 19, branch: "main"},
		))
	})

	It("that name another branch are reported with file and line", func() {
		files := map[string]string{"envs/a.yaml": content, "envs/b.yaml": "branch: main\n"}

		Expect(pinsNotNaming("main", files)).To(Equal([]string{
			"envs/a.yaml:10 names wip",
			"envs/a.yaml:12 names wip",
			"envs/a.yaml:15 names wip",
			"envs/a.yaml:3 names wip",
			"envs/a.yaml:6 names feature-x",
		}))
	})

	It("are missed in a file that holds none", func() {
		files := map[string]string{"envs/a.yaml": content, "envs/b.yaml": "    - name: branchOfTheHub\n      value: wip\n"}

		Expect(filesWithoutPins(files)).To(Equal([]string{"envs/b.yaml"}))
	})
})
