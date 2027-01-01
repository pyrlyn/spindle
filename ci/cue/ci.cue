package ci

import (
	"github.com/pyrlyn/ci/pipeline"
	shared "github.com/pyrlyn/ci/steps"
)

_checkout: {uses: shared.#Actions.checkout.ref}
_mise:     "2026.12.15"

_installMise: {uses: shared.#Actions.mise.ref, with: version: _mise}

workflows: ci: {
	// Order: the check of the workflow files, the Linux tests, then macOS and Windows; a failed job cancels the rest.
	// A pull request starts CI once, when it is opened or marked ready for review; drafts and later
	// pushes start nothing. Comment `/ci` or `run ci` on the pull request to run it for the last commit
	// (ci-command.cue); `manual-result` then copies the result to that commit.
	name: "CI"
	on: {
		push: branches:      ["main"]
		pull_request: types: pipeline.#PullRequestTypes
		workflow_dispatch: null
	}

	concurrency: pipeline.#Concurrency
	permissions: contents: "read"
	jobs: {
		generated: pipeline.#Generated
		linux: {
			name:              "test (ubuntu-latest)"
			needs:             ["generated"]
			"runs-on":         "ubuntu-latest"
			"timeout-minutes": 30
			permissions:       pipeline.#StopPermissions
			steps: [_checkout, _installMise, {
				run: "zig version"
			}, {
				run: "zig build test --summary all"
			}, pipeline.#StopRun]
		}
		"evented-linux": {
			name:              "evented (ubuntu-latest)"
			needs:             ["generated"]
			"runs-on":         "ubuntu-latest" // io_uring
			"timeout-minutes": 30
			permissions:       pipeline.#StopPermissions
			steps: [_checkout, {
				uses: pins.miseEvented.ref
				with: version: _mise
			}, {
				run: "zig version"
			}, {
				name:  "Evented runtime tests (Debug)"
				run:   #"zig test src/root.zig --test-filter evented 2>&1 | tee evented.log; test "${PIPESTATUS[0]}" -eq 0"#
				shell: "bash"
			}, {
				name: "Evented runtime tests (optimized)"
				run: """
					zig test -Osafe src/root.zig --test-filter evented
					zig test -Ofast src/root.zig --test-filter evented

					"""
			}, {
				name:  "Fail if the evented tests were all skipped"
				shell: "bash"
				run: """
					if grep -q "evented.test.Runtime: spawn and await...SKIP" evented.log; then
					  echo "evented backend unavailable on this runner"; exit 1
					fi

					"""
			}, pipeline.#StopRun]
		}
		test: {
			name:              "test (${{ matrix.os }})"
			needs:             ["linux", "evented-linux"]
			"runs-on":         "${{ matrix.os }}"
			"timeout-minutes": 30
			permissions:       pipeline.#StopPermissions
			strategy: {
				"fail-fast": true
				matrix: os: ["windows-latest", "macos-latest"]
			}
			steps: [_checkout, _installMise, {
				run: "zig version"
			}, {
				run: "zig build test --summary all"
			}, pipeline.#StopRun]
		}
		"evented-macos": {
			name:              "evented (macos-latest)"
			needs:             ["linux", "evented-linux"]
			"runs-on":         "macos-latest" // libdispatch
			"timeout-minutes": 30
			permissions:       pipeline.#StopPermissions
			steps: [_checkout, _installMise, {
				run: "zig version"
			}, {
				name:  "Evented runtime tests (Debug; optimized builds are not tested on macOS yet)"
				run:   #"zig test src/root.zig --test-filter evented 2>&1 | tee evented.log; test "${PIPESTATUS[0]}" -eq 0"#
				shell: "bash"
			}, {
				name:  "Fail if the evented tests were all skipped"
				shell: "bash"
				run: """
					if grep -q "evented.test.Runtime: spawn and await...SKIP" evented.log; then
					  echo "evented backend unavailable on this runner"; exit 1
					fi

					"""
			}, pipeline.#StopRun]
		}
		"manual-result": pipeline.#ManualResult & {needs: ["generated", "linux", "evented-linux", "test", "evented-macos"]}
	}
}
