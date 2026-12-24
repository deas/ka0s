package test

import (
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strings"
)

// trackedBranch is the only long-lived branch; every branch and worktree
// carries its settings (ADR 0004).
const trackedBranch = "main"

var (
	// A ref, branch or revision line naming a branch, commented out or not.
	// Substituted values (${...}) are not settings.
	branchPinLine = regexp.MustCompile(`^\s*(?:#\s*)?(?:-\s+)?(?:ref|branch|revision):\s*"?(?:refs/heads/)?([\w./-]+)"?\s*$`)
	// A parameter that carries the Tracked Branch: the ChaosHub's branch and
	// the branch an Experiment's target is cloned from. Its value is the next line.
	branchParameterLine = regexp.MustCompile(`^\s*(?:#\s*)?-\s+name:\s*"?(?:HUB_BRANCH|appBranch)"?\s*$`)
	parameterValueLine  = regexp.MustCompile(`^\s*(?:#\s*)?value:\s*"?([\w./-]+)"?\s*$`)
)

// trackedBranchPaths are the files holding Tracked Branch settings. Other
// files may name another branch on purpose (an upstream repo's GitRepository).
var trackedBranchPaths = []string{
	"envs/local/flux-system/flux-instance.yaml",
	"envs/local-proxy/flux-system/flux-instance.yaml",
	"apps/apps/litmus-connect/job.yaml",
	"experiments/sock-shop/experiment.yaml",
}

// branchPin is one setting: where it is and the branch it names.
type branchPin struct {
	file   string
	line   int
	branch string
}

func (p branchPin) String() string {
	return fmt.Sprintf("%s:%d names %s", p.file, p.line, p.branch)
}

// branchNamedOn returns the branch the line at index names, if it is a setting.
func branchNamedOn(lines []string, index int) (string, bool) {
	if match := branchPinLine.FindStringSubmatch(lines[index]); match != nil {
		return match[1], true
	}
	if index == 0 || !branchParameterLine.MatchString(lines[index-1]) {
		return "", false
	}
	if match := parameterValueLine.FindStringSubmatch(lines[index]); match != nil {
		return match[1], true
	}
	return "", false
}

// branchPinsIn returns the Tracked Branch settings in one file's content.
func branchPinsIn(file, content string) []branchPin {
	pins := []branchPin{}
	lines := strings.Split(content, "\n")
	for i := range lines {
		if branch, ok := branchNamedOn(lines, i); ok {
			pins = append(pins, branchPin{file: file, line: i + 1, branch: branch})
		}
	}
	return pins
}

// pinsNotNaming returns the settings, across files, that name another branch than branch.
func pinsNotNaming(branch string, files map[string]string) []string {
	stray := []string{}
	for file, content := range files {
		for _, pin := range branchPinsIn(file, content) {
			if pin.branch != branch {
				stray = append(stray, pin.String())
			}
		}
	}
	sort.Strings(stray)
	return stray
}

// filesWithoutPins returns the files in which no setting was found: a renamed
// parameter would otherwise leave the check with nothing to check.
func filesWithoutPins(files map[string]string) []string {
	empty := []string{}
	for file, content := range files {
		if len(branchPinsIn(file, content)) == 0 {
			empty = append(empty, file)
		}
	}
	sort.Strings(empty)
	return empty
}

// trackedBranchFiles reads trackedBranchPaths under root, keyed by path.
func trackedBranchFiles(root string) (map[string]string, error) {
	files := map[string]string{}
	for _, path := range trackedBranchPaths {
		content, err := os.ReadFile(filepath.Join(root, path))
		if err != nil {
			return nil, err
		}
		files[path] = string(content)
	}
	return files, nil
}
