# Tasks

## 1. Performance baseline harness

- [x] 1.1 Create a headless perf baseline runner (`harness/perf_baseline.py`) and scenario definition format under `tests/perf/` with fixed warmup/measure/input parameters, and verify a sample scenario runs and emits JSON metrics.
- [x] 1.2 Define the initial representative suite using existing complex examples (`reorderable_list_example`, `timeline_example`, `embedding_showcase_example`, `card_hand_manager_example`) and document metrics/report format in `docs/perf-baseline.md`, and verify the runner can execute the suite and write a baseline report.
- [x] 1.3 Add a comparison mode or documented comparison procedure for before/after reports, and verify comparing two sample JSON outputs produces a readable delta summary.

## 2. Perf demo ports - card-piles and lists-in-lists

- [x] 2.1 Implement `card-piles` perf demo/example with smoke/behavior tests and perf scenario wiring, and verify it loads in example smoke tests and runs in the perf baseline workflow.
- [x] 2.2 Implement `lists-in-lists` perf demo/example using Godot-equivalent deterministic placement enumeration (no `amb` dependency), with smoke/behavior tests and perf scenario wiring, and verify it loads and runs in the perf baseline workflow.
- [x] 2.3 Update `docs/perf-baseline.md` statuses/notes for `card-piles` and `lists-in-lists`, and verify baseline reports include both scenarios.

## 3. Perf demo ports - nodes-and-noodles and tactile-tessellations

- [x] 3.1 Implement required adaptation for missing `withInitContext` semantics (small additive API or documented workaround), with targeted tests, and verify existing drag behavior remains green.
- [x] 3.2 Implement `nodes-and-noodles` perf demo/example with smoke/behavior tests and perf scenario wiring, and verify connector drag/geometry updates run in the perf baseline workflow.
- [x] 3.3 Implement `tactile-tessellations` perf demo/example with smoke/behavior tests and perf scenario wiring, and verify snap/drop/spawn interactions run in the perf baseline workflow; update `docs/perf-baseline.md` statuses.

## 4. Hotspot optimizations (baseline-driven)

- [x] 4.1 Capture baseline metrics for the full suite (4 existing + 4 new perf demos) and identify top hotspots, and verify hotspot evidence is recorded in `docs/perf-baseline.md`.
- [x] 4.2 Implement the first justified optimization (candidate: SyncLayer free-pool reuse and unchanged-geometry fast paths) with targeted regression tests, and verify before/after metrics and `python harness/run.py` show no behavior regression. (Added SyncLayer path parse cache and CircleElement r/points reuse fast path; before/after idle baseline showed no significant change, no regression; harness green.)
- [x] 4.3 Fixed cross-scenario measurement accumulation and added resource cleanup. `harness/perf_baseline.py` now runs each scenario in a separate Godot process to avoid in-process accumulation; `SyncLayer`/`DragController`/`ControlDragController` now clear refs/free pools on exit. Clean before/after (same code, old in-process baseline vs new separate-process baseline): new perf demos p95/max improved from ~16ms to ~6.9ms (`baseline-full-004.json` vs `baseline-full-004-sep.json`), no behavior regression, `python harness/run.py` green.

## 5. Evidence and follow-up

- [x] 5.1 Capture before/after perf evidence for hotspot-driven optimizations and record in `docs/perf-baseline.md` (P0/P1/P2a/P2b/P2c + follow-up fixes; perf_stress drag total 33.71ms -> 9.23ms manual probe after correctness fixes).
- [x] 5.2 Record optimization limits/follow-ups: full draggable rebuild still runs per move; VaryOp linear cache was reverted for correctness (nonlinear/branch re-entry); next candidate is incremental preview/subtree reuse.

## Workflow follow-up

- Review the plan and request apply when ready; do not implement during this proposal workflow.
- Archive the change after implementation and review requirements are satisfied, and verify archived specs/results.
