package ci

import "github.com/pyrlyn/ci/pipeline"

pipeline.#Project

// Actions that only this repository uses; the common ones are in github.com/pyrlyn/ci/steps.
pins: {
	// The evented Linux job keeps its own mise action on purpose.
	miseEvented: {repo: "jdx/mise-action", sha: "6612f0ef07ed2a736cd1e00a94a065522dd41195", tag: "v5.2.5"}
}
