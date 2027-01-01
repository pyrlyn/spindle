---
title: Build and test
tags:
  - spindle
  - guide
---

# Build and test

## Toolchain

- Zig 0.17.1, pinned in [`mise.toml`](../mise.toml) (`mise install` provides it; the file
  requires mise 2026.12.15 or newer).
- No other dependencies. [`build.zig.zon`](../build.zig.zon) declares none.

> [!note]
> `build.zig.zon` sets `minimum_zig_version = "0.17.0"`, but the `evented` module selects
> its backend only when the compiler is exactly 0.17.1. On any other version
> `evented.available` is false.

## Build steps

Defined in [`build.zig`](../build.zig):

| Command | What it does |
|---|---|
| `zig build` | builds and installs the `bench` and `bench-rt` binaries into `zig-out/bin/` |
| `zig build test` | runs the unit tests of the `spindle` module |
| `zig build bench` | runs `bench` (ReleaseFast by default) |
| `zig build bench -Dbench-optimize=Debug` | the same with a Debug `bench` binary |
| `zig build bench-rt` | runs `bench-rt` (always ReleaseFast) |

`-Dtarget` and `-Doptimize` are the standard Zig options and apply to the library module
and its tests.

## Tests

Tests live next to the code in `src/*.zig` and in
[`src/rt/tests.zig`](../src/rt/tests.zig). Two of them keep documentation examples
compiling: `README example` in [`src/root.zig`](../src/root.zig) and `docs/rt.md example`
in `src/rt/tests.zig`.

On macOS the `evented` tests need a Debug build, because the runtime is disabled in optimized
builds there. CI runs them on their own, on Linux also in optimized builds:

```sh
zig test src/root.zig --test-filter evented
zig test -Osafe src/root.zig --test-filter evented
zig test -Ofast src/root.zig --test-filter evented
```

Some `evented` tests are skipped on macOS; the
[vendored backends README](../src/vendor/zig-0.17.1/README.md) lists the upstream bugs
behind that.

## Benchmarks

`bench/run.sh [path-to-bench-binary] [label]` builds with `zig build` when it uses the
default binary, then runs each suite and writes `bench/results/<suite>-<label>.md`. The
default suites are `switch spawn procs sweep bytasks`; set `SUITES` to choose others, for
example `SUITES=evented bench/run.sh`. The header of each file takes `MACHINE`,
`ZIG_VERSION` and `BENCH_MODE` from the environment when they are set.

`zig-out/bin/bench [suite]` runs one suite directly, and `zig-out/bin/bench-rt [ct|mt] [workload] [workers] [n]`
runs the `rt` workloads (optional scheduler, size override).

Process-level wall time and peak RSS: [pyrlyn/zbmk](https://github.com/pyrlyn/zbmk) on
`PATH`, then `bench/zbmk/run.sh [label]`. zbmk is not a Zig dependency.

See [[benchmarks]] for the recorded results.

## CI

[`.github/workflows/ci.yml`](../.github/workflows/ci.yml) runs on pushes to `main`, on manual
dispatch, and once per pull request, when it is opened or marked ready for review. Drafts and
later pushes start nothing; comment `/ci` or `run ci` on the pull request to run it for the last
commit. A failed job cancels the rest of the run.

1. `Workflows match their CUE source` compares the workflow files with their CUE source.
2. Linux: `test (ubuntu-latest)` runs `zig build test --summary all`, and
   `evented (ubuntu-latest)` runs the filtered `zig test` command above, followed by a check that
   fails the job if the evented tests were skipped.
3. After both pass: the same as `test (windows-latest)`, `test (macos-latest)` and
   `evented (macos-latest)`.

### Workflow configuration (CUE)

CUE is the source of truth for the workflows. Edit the files under [ci/cue](../ci/cue), not the
generated files in [.github/workflows](../.github/workflows). The rules that every pyrlyn
repository shares (when CI starts, concurrency, the `/ci` command, action pins) come from
[pyrlyn/ci](https://github.com/pyrlyn/ci) at the commit in `ci/cue/revision`. The runtime tests and
SonarCloud run on GitHub-hosted runners.

`gen.sh` needs `cue` or `mise` on PATH:

```sh
bash ci/cue/gen.sh          # write the workflows
bash ci/cue/gen.sh check    # fail when they differ
bash ci/cue/gen.sh update   # take the newest pyrlyn/ci, then write them
```

Commit the CUE changes and generated YAML together. The tests in [.github/ci/tests](../.github/ci/tests)
cover the benchmark scripts; the SonarCloud workflow runs them and collects their coverage.
There is no CUE dependency for building the Zig library.
