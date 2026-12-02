# Design

## Context

See `proposal.md` - Why. The addon already has 6 study examples, 3 acceptance mini-games, and a green harness (`harness/run.py`). ADR-0001 defines perf targets; ADR-0002 governs host embedding. Upstream demos live in `C:\Users\fnaith\Documents\dragology\dragology\src\demos` (read-only reference). Current hot paths include `addons/dragology/renderer/sync_layer.gd` and `addons/dragology/renderer/speculative_renderer.gd`.

## Goals / Non-Goals

**Goals:**
- Provide a repeatable headless perf baseline for representative complex scenes.
- Port high-value complex perf demos after feasibility check, starting with `card-piles`.
- Optimize only hotspot-backed paths with before/after evidence and no behavior regression.

**Non-Goals:**
- Study demo parity for `study-switch-clickable`, `study-timeline-substate`, `study-timeline-embed` (deferred).
- Porting all upstream demos or Nursery/demo-internal demos.
- Implementing ADR-0002 Phase 3 input abstraction/facade.
- Adding new drag semantics unrelated to measured perf hotspots.

## Decisions

### 1) Perf baseline harness
- **Decision**: Add a headless perf baseline runner, separate from pass/fail correctness harness.
  - **Runner**: `harness/perf_baseline.py` invokes Godot headless scene/script runs and writes JSON report to `harness/perf_baselines/<timestamp>.json` (gitignored) and optional `--output`.
  - **Scenario definition**: `tests/perf/perf_scenarios.gd` or `tests/perf/scenarios/*.gd` with fixed `seed`, `warmup_frames`, `measure_frames`, `input_script`, `scene_path`.
  - **Metrics**: `init_ms`, `avg_frame_ms`, `p95_frame_ms`, `max_frame_ms`, `sync_ms_avg` (if instrumented), `node_count`, `alloc_hint`/counters where cheap. Report machine metadata.
  - **Pass criteria**: baseline command exits 0 when scenarios run; regression threshold is comparison-based (`--compare <baseline.json>`), not hard-fail by default initially.
- **Rationale**: Correctness harness should stay deterministic/fast; perf needs repeatable measurement and comparison artifacts.
- **Alternatives**:
  - *Add perf assertions into `harness/run.py`*: flaky across machines. Rejected as default gate.
  - *Manual profiler only*: not repeatable. Rejected.

### 2) Representative complex perf suite
- **Decision**: Start with existing complex scenes plus selected candidates after feasibility check.
  - **Initial included**: `reorderable_list_example`, `timeline_example`, `embedding_showcase_example`, `card_hand_manager_example`.
  - **Feasibility record**: `docs/perf-baseline.md` table with status `included|candidate|deferred|excluded` and reason.
- **Rationale**: Covers list density, overlap/z-index, embedding, and continuous updates without committing to unportable demos.

#### Feasibility assessment (2026-12-02, static scan)
Method: upstream source size + quick API grep (`substate/embed/reactTo/whenFar/dropTarget/switchToStateAndFollow/useEffect/foreignObject`) + manual read of priority candidates. Not a full port proof.

| Demo | Stress type | Key APIs/deps | Godot feasibility | Recommendation |
|---|---|---|---|---|
| `nodes-and-noodles` | Node graph, continuous wire geometry, connector drag | `closest`, `vary`, `fixed`, `switchToStateAndFollow`, `whenFar`, `onDrop`, `withInitContext` | **Medium**: core ops mostly present; `withInitContext` missing in addon - needs workaround or small additive API; wire redraw cost good for sync perf | **Included (004)** |
| `card-piles` | Overlap/z-index, pile recompute, multi-drag | `vary`, `during` | **High**: APIs present; recompute logic is plain GDScript; small initial scene, can scale card count | **Included (004)** |
| `lists-in-lists` | Nested reorderable lists, hit-test, layout rebuild | `closest`, `vary`, `withFloating`, `whenFar`, `amb/produceAmb` | **Medium**: drag ops present; `amb` not in Godot but enumerable with loops; recursive layout port cost medium | **Included (004)** |
| `gantt` | Many bars/deps, constraints, drop targets, schedule recompute | `vary[constraint]`, `between`, `closest`, `dropTarget`, `whenFar`, `withFloating[ghost]`, `withSnapRadius`, `withBranchTransition`, `onClick/setState` | **Medium**: most drag ops present; click/lane grip/drop semantics need careful mapping; good representative scheduler stress | **Candidate** |
| `tactile-tessellations` | Polygon snap, z-index, palette spawn, trash drop | `closest`, `dropTarget`, `switchToStateAndFollow`, `vary`, `whenFar`, `withInitContext` | **Medium**: math/geometry portable; missing `withInitContext`; good geometry-heavy case | **Included (004)** |
| `two-kinds-of-tree` | Tree transform/reorder | needs detailed read | **Unknown-Medium**: likely structure-heavy; evaluate after priority batch | Candidate |
| `rush-hour` | Grid constraints | likely `vary/closest` | **Medium-Low value**: small scene, likely insufficient perf stress | Deferred for perf |
| `scheduler` | Time blocks | likely timeline-like | **Medium**: possible overlap with timeline/gantt; lower priority | Deferred |
| `tromino` | Puzzle placement | needs read | **Unknown**: rule-heavy; perf value uncertain | Deferred |
| `gears` | Rotation/linkage | needs read | **Unknown**: may test rotation math more than Dragology hot path | Deferred |
| `regex-nfa-sync` | Upstream file not found in quick scan | unknown | **Unknown**: confirm actual demo path/name before planning | Deferred pending lookup |
| `layout-editor` | Editor-like layout | large (22.5KB) | **Medium-Low**: likely UI-heavy, higher port cost | Deferred |
| `pivot-table` | Data/table UI | large (22.4KB) | **Low**: likely DOM/data-heavy, poor Dragology renderer perf signal | Excluded for perf baseline |
| `catalan-explorer` | Combinatorial explorer | very large (44KB) | **Low-Medium**: high port cost; only if trimmed to stress scene | Deferred |
| `permutation-lab` | Many combinatorial objects | very large (65.6KB) | **Low-Medium**: high port cost; possible only as trimmed perf scene | Deferred |
| `braid` | Animated/interactive visual | large (74.1KB), `useEffect` | **Low**: animation/effect semantics hurt deterministic headless measurement | Excluded for perf baseline |
| `plane-partition` | Projection/stacking puzzle | 15.4KB, `dropTarget,switchToStateAndFollow` | **Medium**: feasible but visual complexity high | Deferred |
| `aztec-diamond` | Tiling/generation | 19.7KB | **Medium-Low**: may be generation-heavy, less drag-hotspot representative | Deferred |
| `knot` | Topological interaction | 19.6KB, `reactTo` | **Low now**: `reactTo` not present in Godot port; high semantic gap | Deferred pending API/support |

### 3) Perf demo port strategy
- **Decision**: Port four perf demos as normal examples under `addons/dragology/examples/`, with Godot-equivalent adaptations for missing upstream helpers.
  - `card-piles`: `vary`+`during` map directly; scale card count for stress.
  - `lists-in-lists`: replace `amb/produceAmb` with deterministic loop enumeration.
  - `nodes-and-noodles`: handle `withInitContext` via small additive API or controlled workaround; keep wire/connector updates measurable.
  - `tactile-tessellations`: handle `withInitContext` via small additive API or controlled workaround; preserve snap/drop/spawn behavior.
- **Rationale**: Covers overlap/z-index, nested reorder/hit-test, continuous connector geometry, and polygon snap/drop stress with acceptable port risk.
- **Alternatives**:
  - *Port many demos at once*: high cost and unclear signal. Rejected for >4 in first wave.
  - *Only synthetic microbench*: misses real drag/spec/sync behavior. Rejected.

### 4) Optimization policy
- **Decision**: Optimize only after baseline identifies hotspot. Candidate fixes:
  - `SyncLayer`: reuse `_free_pool`, avoid per-frame polygon rebuild for unchanged circle/path, cache parsed path tokens/points by `path_data`, skip reorder when stacking unchanged.
  - `SpeculativeRenderer`: reduce allocations in `layer_elements` hot path; preserve output shape.
  - Hosts/session: avoid unnecessary deep duplicates in hot paths where safe.
- **Rationale**: Keeps behavior stable and avoids speculative micro-optimizations.
- **Alternatives**:
  - *Optimize everything up front*: high regression risk. Rejected.

## Risks / Trade-offs

- [Perf numbers vary by machine/load] → Fixed scenario params, warmup, multiple samples, machine metadata, compare same-machine baselines.
- [Upstream complex demos require missing APIs] → Feasibility gate before port; mark deferred with reason instead of partial parity claims.
- [Optimization changes visual behavior] → Keep example smoke/behavior tests green; add targeted regression tests for SyncLayer pooling/reorder/path cache.
- [Perf demo port cost grows] → Limit first wave to `card-piles` + one gap-driven demo.

## Migration Plan

1. Add perf baseline runner/scenario definitions/docs; capture initial baseline JSON.
2. Port `card-piles` and `lists-in-lists` with smoke/behavior/perf wiring; capture baseline.
3. Add `withInitContext` adaptation if needed; port `nodes-and-noodles` and `tactile-tessellations`; capture full-suite baseline.
4. Apply hotspot optimizations one by one with before/after metrics.

Rollback: revert individual optimization/demo commits; keep baseline tooling if harmless.

## Open Questions

- Should perf comparison become a soft CI gate with machine-specific thresholds, or remain local/manual until variance is understood?
