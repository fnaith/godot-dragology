# Tasks

## 1. Study switch clickable example

- [ ] 1.1 Add `addons/dragology/examples/switch_clickable_example.gd/.tscn` implementing drag-between on/off and click-to-toggle behavior, and verify the scene loads headlessly and toggles state on a click input.
- [ ] 1.2 Add automated coverage for click-toggle and drag-commit behavior in `tests/` (new test or extension), and verify the test passes via `python harness/run.py` or the targeted Godot headless test command.
- [ ] 1.3 Register the example in `tests/test_examples.gd` and document the Godot click handling in the example header, and verify example smoke includes the new scene.

## 2. Study timeline substate/embed examples

- [ ] 2.1 Add `addons/dragology/examples/timeline_substate_example.gd/.tscn` using Godot-equivalent direct block-state spec composition, and verify horizontal drag and track switching work in a headless behavior test.
- [ ] 2.2 Add `addons/dragology/examples/timeline_embed_example.gd/.tscn` using Godot-equivalent callable/composition for block builders, and verify horizontal drag and track switching work in a headless behavior test.
- [ ] 2.3 Register both timeline examples in `tests/test_examples.gd`, add adaptation notes in example headers/docs, and verify example smoke tests pass for both scenes.

## 3. Performance baseline harness

- [ ] 3.1 Create a headless perf baseline runner (`harness/perf_baseline.py`) and scenario definition format under `tests/perf/` with fixed warmup/measure/input parameters, and verify a sample scenario runs and emits JSON metrics.
- [ ] 3.2 Define the initial representative suite using existing complex examples (`reorderable_list_example`, `timeline_example`, `embedding_showcase_example`, `card_hand_manager_example`) and document metrics/report format in `docs/perf-baseline.md`, and verify the runner can execute the suite and write a baseline report.
- [ ] 3.3 Add a comparison mode or documented comparison procedure for before/after reports, and verify comparing two sample JSON outputs produces a readable delta summary.

## 4. Complex candidate evaluation and perf suite expansion

- [ ] 4.1 Evaluate upstream candidates `canvas-of-lists`, `kanban`, `card-piles`, `nodes-and-noodles`, and `graph` for Godot feasibility/dependencies, and verify `docs/perf-baseline.md` records status (`included|candidate|deferred|excluded`) with reasons.
- [ ] 4.2 Port the highest-value feasible candidate(s) into `addons/dragology/examples/` and/or perf scenarios with smoke/behavior tests as needed, and verify each added scene loads and runs in the perf baseline workflow.
- [ ] 4.3 Update harness/suite wiring so selected perf scenes are discoverable and documented, and verify `python harness/run.py` remains green after additions.

## 5. Hotspot optimizations (baseline-driven)

- [ ] 5.1 Capture baseline metrics for the selected suite and identify top hotspots from SyncLayer/SpeculativeRenderer/session traces, and verify the baseline report/artifact is saved and referenced in `docs/perf-baseline.md`.
- [ ] 5.2 Implement the first justified optimization (candidate: SyncLayer free-pool reuse and unchanged-geometry fast paths) with targeted regression tests, and verify before/after metrics and `python harness/run.py` show no behavior regression.
- [ ] 5.3 Implement the next justified optimization only if baseline still shows hotspot (candidate: SpeculativeRenderer allocation reduction or reorder dirty fast path) with targeted tests, and verify before/after metrics and full harness pass.

## Workflow follow-up

- Review the plan and request apply when ready; do not implement during this proposal workflow.
- Archive the change after implementation and review requirements are satisfied, and verify archived specs/results.
