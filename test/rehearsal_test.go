package test

import (
	"strings"
	"time"

	. "github.com/onsi/ginkgo/v2"
	. "github.com/onsi/gomega"
	"sigs.k8s.io/controller-runtime/pkg/log"
)

var _ = Describe("Sync Rehearsal", Label("rehearsal"), func() {
	DescribeTable("applies everything an Env's Flux objects and the sock-shop Experiment deploy, the way a sync from scratch would",
		func(ctx SpecContext, env string) {
			log.SetLogger(GinkgoLogr) // envtest logs through it

			runtimeCRDs, err := readRuntimeCRDs()
			Expect(err).NotTo(HaveOccurred(), "reading %s", runtimeCRDsPath)

			result, err := rehearse(ctx, env, GinkgoT().TempDir(), GinkgoWriter)
			Expect(err).NotTo(HaveOccurred())

			verdict := EvaluateRehearsal(result, runtimeCRDs)
			AddReportEntry("not checked", strings.Join(verdict.NotChecked, "\n"), ReportEntryVisibilityAlways)
			Expect(verdict.Failures).To(BeEmpty(), "Sync Rehearsal of %s:\n%s", env, strings.Join(verdict.Failures, "\n"))
		},
		Entry("local", "local", SpecTimeout(15*time.Minute)),
		Entry("local-proxy", "local-proxy", SpecTimeout(15*time.Minute)),
	)
})
