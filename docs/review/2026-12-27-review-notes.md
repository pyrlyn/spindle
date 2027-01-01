---
title: Review notes (Dec 27)
tags:
  - spindle
  - research
---

# Review notes (Dec 27)

Remarks from a review of `main` at `ffd8270`: the changes since Dec 24 (persistent `Pool` range
execution, owner-checked channel and semaphore APIs, the zbmk and paired benchmark scripts) and
a pass over `src/rt/queue.zig`, `src/io.zig` and `src/state_machine.zig`. No wrong results were
found; these are design and robustness points. Both are fixed since; the line numbers refer to the
reviewed commit.

## 1. `Pool.runRange` reports `error.Canceled` after finishing every range

[src/state_machine.zig](../../src/state_machine.zig) lines 341 (serial path) and 347 (parallel
path) check the cancel flag once more after the last range. If the flag is set while or after the
last range runs, `runRange` returns `error.Canceled` although every index of `[0, total)` ran
exactly once. The doc comment allows partial work on cancellation, but a caller cannot tell
"complete, then canceled" from "partial", so it has to redo or discard finished work.

Suggestion: return `error.Canceled` only when a range was actually skipped (serial: `start <
total` when the loop stops; parallel: the claim cursor stopped below `total`, or a worker
returned on the flag with ranges left), and add a test that sets the flag inside the last range.

## 2. `io.spawnEach` block bounds overflow for very large `n`

[src/io.zig](../../src/io.zig) line 44 computes `n * b / blocks` and `n * (b + 1) / blocks`.
The products overflow `usize` once `n` exceeds `maxInt(usize) / blocks` (a panic in safe builds).
Unreachable for any `n` that indexes memory today, but cheap to make exact, e.g. with
`std.math.mulWide` or `b * (n / blocks) + @min(b, n % blocks)`-style splitting.
