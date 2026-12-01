# Design

## Context

See `proposal.md` - Why. The addon already has 6 study examples, 3 acceptance mini-games, and a green harness (`harness/run.py`). ADR-0001 defines core types/operators and perf targets; ADR-0002 governs host embedding. Upstream study demos live in `C:\Users\fnaith\Documents\dragology\dragology\src\demos` (read-only reference). Current hot paths include `addons/dragology/renderer/sync_layer.gd` and `addons/dragology/renderer/speculative_renderer.gd`.

## Goals / Non-Goals

**Goals:**
- Add the 3 missing study demos with user-visible parity where feasible.
- Provide a repeatable headless perf baseline for representative complex scenes.
- Optimize only hotspot-backed paths with before/after evidence and no behavior regression.

**Non-Goals:**
- Porting all upstream demos or Nursery/demo-internal demos.
- Implementing ADR-0002 Phase 3 input abstraction/facade.
- Adding `substate`/`embed` core APIs unless design evidence shows example-only adaptation is insufficient.

## Decisions

### 1) Study demo implementation strategy
- **Decision**: Port missing study demos as normal examples under `addons/dragology/examples/`, preferring Godot-equivalent composition over new core DSL APIs.
- **Rationale**: `DragSpecBuilder` currently has no `substate`/`embed`; adding them expands core surface and semantics. The missing demos can preserve behavior with existing state/spec patterns.
- **Alternatives**:
  - *Add `substate`/`embed` to core*: closer upstream API parity, but higher risk and larger test surface. Rejected for first pass.
  - *Skip non-portable study demos*: conflicts with selected scope. Rejected.

### 2) `study-switch-clickable` click handling
- **Decision**: Implement click toggle in the example layer first, without changing drag start semantics globally. Preferred pattern: a transparent `Control`/input area for click toggle plus existing draggable knob path, or example-local input check that only toggles on a short press with no drag movement. If example-local handling is flaky, add an optional `DragElement.click_callback: Callable` and host tap detection with explicit threshold (`DRAG_THRESHOLD_PX`, `TAP_MAX_MS`) behind opt-in behavior.
- **Rationale**: Preserves existing drag behavior. Upstream `onClick` is separate from drag spec; Godot host currently begins drag on pointer down.
- **Alternatives**:
  - *Always start drag then treat tiny movement as click*: risks accidental toggles/behavior changes. Rejected.
  - *Global click callback on all elements now*: possible, but requires careful host semantics and tests. Deferred unless needed.

### 3) `study-timeline-substate` and `study-timeline-embed` adaptation
- **Decision**:
  - `study-timeline-substate`: build per-block specs directly from `state.blocks[i]` (existing timeline pattern), documenting equivalence to upstream `d.substate`.
  - `study-timeline-embed`: compose parent timeline and block builder as GDScript callables/functions returning `DragElement`, documenting equivalence to upstream `embed()`.
- **Rationale**: Both preserve observable behavior (horizontal vary + track closest + branch transition) with current APIs.
- **Deviation from upstream**: No `substate`/`embed` runtime/API; composition is expressed in GDScript. Document in example header/tests.

### 4) Performance baseline harness
- **Decision**: Add a headless perf baseline runner, separate from pass/fail correctness harness.
  - **Runner**: `harness/perf_baseline.py` invokes Godot headless scene/script runs and writes JSON report to `harness/perf_baselines/<timestamp>.json` (gitignored) and optional `--output`.
  - **Scenario definition**: `tests/perf/perf_scenarios.gd` or `tests/perf/scenarios/*.gd` with fixed `seed`, `warmup_frames`, `measure_frames`, `input_script`, `scene_path`.
  - **Metrics**: `init_ms`, `avg_frame_ms`, `p95_frame_ms`, `max_frame_ms`, `sync_ms_avg` (if instrumented), `node_count`, `alloc_hint`/counters where cheap. Report machine metadata.
  - **Pass criteria**: baseline command exits 0 when scenarios run; regression threshold is comparison-based (`--compare <baseline.json>`), not hard-fail by default initially.
- **Rationale**: Correctness harness should stay deterministic/fast; perf needs repeatable measurement and comparison artifacts.
- **Alternatives**:
  - *Add perf assertions into `harness/run.py`*: flaky across machines. Rejected as default gate.
  - *Manual profiler only*: not repeatable. Rejected.

### 5) Representative complex perf suite
- **Decision**: Start with existing complex scenes plus selected candidates after feasibility check.
  - **Initial included**: `reorderable_list_example`, `timeline_example`, `embedding_showcase_example`, `card_hand_manager_example`.
  - **Candidate evaluation set**: `canvas-of-lists`, `kanban`, `card-piles`, `nodes-and-noodles`; `graph` deferred pending `substate/reactTo` dependency check.
  - **Feasibility record**: `docs/perf-baseline.md` table with status `included|candidate|deferred|excluded` and reason.
- **Rationale**: Covers list density, overlap/z-index, embedding, and continuous updates without committing to unportable demos.

### 6) Optimization policy
- **Decision**: Optimize only after baseline identifies hotspot. Candidate fixes:
  - `SyncLayer`: reuse `_free_pool`, avoid per-frame polygon rebuild for unchanged circle/path, cache parsed path tokens/points by `path_data`, skip reorder when stacking unchanged.
  - `SpeculativeRenderer`: reduce allocations in `layer_elements` hot path; preserve output shape.
  - Hosts/session: avoid unnecessary deep duplicates in hot paths where safe.
- **Rationale**: Keeps behavior stable and avoids speculative micro-optimizations.
- **Alternatives**:
  - *Optimize everything up front*: high regression risk. Rejected.

## Risks / Trade-offs

- [Click/tap conflicts with drag start] → Keep click opt-in/example-local; add movement/time thresholds before any host-wide behavior.
- [Perf numbers vary by machine/load] → Fixed scenario params, warmup, multiple samples, machine metadata, compare same-machine baselines.
- [Upstream complex demos require missing APIs] → Feasibility gate before port; mark deferred with reason instead of partial parity claims.
- [Optimization changes visual behavior] → Keep example smoke/behavior tests green; add targeted regression tests for SyncLayer pooling/reorder/path cache.

## Migration Plan

1. Add study demo examples + smoke/behavior tests; wire into harness.
2. Add perf baseline runner/scenario definitions/docs; capture initial baseline JSON.
3. Evaluate complex candidates; port feasible ones into perf suite/examples as separate tasks.
4. Apply hotspot optimizations one by one with before/after metrics.

Rollback: revert individual optimization/demo commits; keep baseline tooling if harmless.

## Open Questions

- Should perf comparison become a soft CI gate with machine-specific thresholds, or remain local/manual until variance is understood?
