package ci

import shared "github.com/pyrlyn/ci/steps"

workflows: sonarcloud: {
	name: "SonarCloud"
	on: {
		push: branches: ["main"]
		pull_request: {
			branches: ["main"]
			types:    ["opened", "synchronize", "reopened", "ready_for_review"]
		}
		workflow_dispatch: null
	}
	permissions: contents: "read"
	concurrency: {
		group:                "sonar-${{ github.event.pull_request.number || github.ref }}"
		"cancel-in-progress": "${{ github.event_name == 'pull_request' }}"
	}
	jobs: analysis: {
		// Fork and Dependabot PRs do not receive the organization token. Never use pull_request_target.
		if:                "github.actor != 'dependabot[bot]' && (github.event_name != 'pull_request' || (github.event.pull_request.head.repo.full_name == github.repository && github.event.pull_request.user.login != 'dependabot[bot]' && !github.event.pull_request.draft))"
		"runs-on":         "ubuntu-latest"
		"timeout-minutes": 20
		steps: [{
			uses: shared.#Actions.checkout.ref
			with: {
				"fetch-depth":         0
				"persist-credentials": false
			}
		}, {
			name: "Test the benchmark scripts and collect coverage"
			run: """
				python3 -m venv "$RUNNER_TEMP/spindle-coverage"
				"$RUNNER_TEMP/spindle-coverage/bin/python" -m pip install --disable-pip-version-check coverage==7.10.6
				export COVERAGE_FILE="$RUNNER_TEMP/spindle.coverage"
				"$RUNNER_TEMP/spindle-coverage/bin/python" -m coverage run --rcfile=.github/ci/.coveragerc -m unittest discover -s .github/ci/tests
				"$RUNNER_TEMP/spindle-coverage/bin/python" -m coverage report --rcfile=.github/ci/.coveragerc --fail-under=90
				"$RUNNER_TEMP/spindle-coverage/bin/python" -m coverage xml --rcfile=.github/ci/.coveragerc -o .github/ci/coverage.xml
				"""
		}, {
			name: "SonarCloud scan"
			uses: shared.#Actions.sonar.ref
			env: SONAR_TOKEN: "${{ secrets.SONAR_TOKEN }}"
		}]
	}
}
