---
title: Remaining work
tags:
  - spindle
  - reference
---

# Remaining work

State as of 2026-12-31. The four modules (`state_machine`, `io`, `evented`, `rt`) are built and
tested on Linux, macOS and Windows, with the limits listed in [[Overview]]. The package version in
the tree is 0.1.0; there is no tagged release yet ([[Status]]). The rename from the former name
`coroutines` is complete in the code, the package name and the docs.

This note lists what is left, by priority: P2 is planned scope, P3 is polish. Nothing here blocks
using the library today, so there is no P1 item. Items marked "Inferred" come from the state of
the repository, not from a written plan.

## P2

- [ ] **Exact cancellation result in `Pool.runRange`.** The call returns `error.Canceled` when the
  cancel flag is set during the last range, although every index ran. Done when the error means
  that at least one range was skipped, a test sets the flag inside the last range, and
  `io.spawnEach` splits its blocks without an overflowing product.
  Source: [[2026-12-27-review-notes|Review notes (Dec 27)]], points 1 and 2.
- [ ] **`evented` in optimized builds.** The fiber runtime is limited to Debug builds, because
  fiber switching in the standard library misbehaves when optimized, and it depends on patched
  copies of two standard library files. Done when the `evented` tests pass in ReleaseSafe and
  ReleaseFast on Linux and macOS and the vendored copies are dropped or updated. Depends on fixes
  in upstream Zig. Source: [[design|Design notes]] and the
  [vendored files README](../src/vendor/zig-0.17.1/README.md).
- [ ] **First tagged release.** Inferred. Users pin a commit today. Done when a version tag exists,
  its changes are described and [[Usage]] shows how to depend on it. Source: [[Status]].

## P3

- [ ] **Socket reactor for `rt` on Windows.** `IoSource.register` returns `error.Unsupported` there,
  because the reactor covers `kqueue` and `epoll` only. Done when sockets work on Windows with the
  same tests, or the limit is recorded as permanent. Source: [[rt|rt runtime]].
- [ ] **Missing measurements.** The suspended waiters benchmark is unverified with several workers,
  and `evented` has no optimized macOS results. Done when both are recorded in `bench/results/` or
  the notes say why not. Source: [[waiters-benchmark]] and the
  [evented benchmark notes](../bench/results/evented-notes.md).
- [ ] **README in step with the code.** It names two coroutine flavours and 9 unit tests; the
  package has four modules and many more tests. Done when the README matches [[Modules]].
  Source: [README](../README.md).

## In progress

No pull requests with code are open. Dependency updates are tracked in the
[dependency dashboard](https://github.com/pyrlyn/spindle/issues/31).
