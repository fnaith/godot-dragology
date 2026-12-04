# Performance Baseline (Draft)

Status: draft (2026-12-02). This document records the initial perf-suite plan and static feasibility assessment for complex demo candidates. It is updated as feasibility spikes and baseline runs are completed.

## Goals

- Measure Dragology drag/sync behavior with fixed, repeatable headless scenarios.
- Compare before/after optimization results on the same machine and scenario parameters.
- Select perf scenes by stress type, not by demo count.

## Initial Suite (Planned)

| Scene | Source | Stress type | Status | Notes |
|---|---|---|---|---|
| `reorderable_list_example` | existing example | List reorder, hit-test, many elements | included | Existing example smoke-covered. |
| `timeline_example` | existing example | Closest+vary+branch transition | included | Existing example smoke-covered. |
| `embedding_showcase_example` | existing example | Embedding/transform contexts | included | Existing example smoke-covered. |
| `card_hand_manager_example` | existing example | Overlap, z-index, Control host | included | Existing mini-game smoke-covered. |

## Candidate Feasibility (Static Scan, 2026-12-02)

Method: upstream file size, quick API grep, and manual read of priority candidates. This is **not** a full port proof; APIs/semantics must be rechecked during implementation spike.

| Demo | Upstream signal | Stress type | Key APIs/deps | Godot feasibility | Status | Notes |
|---|---|---|---|---|---|---|
| `nodes-and-noodles` | 10.8KB, ids:6 | Node graph + continuous wire geometry | `closest,vary,fixed,switchToStateAndFollow,whenFar,onDrop,withInitContext` | Medium | ported (004) | Ported as `nodes_and_noodles_example`. `withInitContext` added as small additive API. Wire geometry approximated with PathElement L segments. |
| `card-piles` | 6.1KB, ids:2 | Overlap, pile recompute, z-index | `vary,during` | High | ported (004) | Ported as `card_piles_example`. Direct mapping of vary/during. |
| `lists-in-lists` | 7.4KB, ids:4 | Nested reorder, hit-test, layout rebuild | `closest,vary,withFloating,whenFar,amb/produceAmb` | Medium | ported (004) | Ported as `lists_in_lists_example`. `amb` replaced with deterministic loop enumeration. |
| `gantt` | 17.3KB, ids:10 | Many bars, deps, constraints, drop targets | `vary[constraint],between,closest,dropTarget,whenFar,withFloating[ghost],withSnapRadius,withBranchTransition,onClick` | Medium | candidate | Strong scheduler stress; click/drag semantics and ghost option need mapping. |
| `tactile-tessellations` | 10.3KB, ids:2 | Polygon snap, z-index, palette spawn | `closest,dropTarget,switchToStateAndFollow,vary,whenFar,withInitContext` | Medium | ported (004) | Ported as `tactile_tessellations_example`. Uses withInitContext, dropTarget, switchToStateAndFollow. |
| `two-kinds-of-tree` | 8.3KB, ids:6 | Tree transform/reorder | detailed read needed | Unknown-Medium | deferred | Evaluate after priority batch. |
| `rush-hour` | 4.7KB, ids:3 | Grid constraints | likely basic drag ops | Medium-Low value | deferred | Likely insufficient perf stress. |
| `scheduler` | 5.7KB, ids:5 | Time blocks | likely timeline-like | Medium | deferred | Overlaps timeline/gantt coverage. |
| `tromino` | 7.8KB, ids:1 | Puzzle placement | detailed read needed | Unknown | deferred | Rule-heavy; perf value uncertain. |
| `gears` | 7.1KB, ids:2 | Rotation/linkage | detailed read needed | Unknown | deferred | May test math more than Dragology hot paths. |
| `regex-nfa-sync` | not found in quick scan | Unknown | unknown | Unknown | deferred | Confirm upstream path/name before planning. |
| `layout-editor` | 22.5KB, ids:11 | Editor-like layout | detailed read needed | Medium-Low | deferred | Likely UI-heavy, higher port cost. |
| `pivot-table` | 22.4KB, ids:10 | Data/table UI | detailed read needed | Low | excluded | Poor Dragology renderer perf signal. |
| `catalan-explorer` | 44KB, ids:12 | Combinatorial explorer | detailed read needed | Low-Medium | deferred | High port cost; trim before considering. |
| `permutation-lab` | 65.6KB, ids:24 | Many objects/combinatorics | detailed read needed | Low-Medium | deferred | High port cost; only as trimmed perf scene. |
| `braid` | 74.1KB, ids:14 | Animated visual | `useEffect` | Low | excluded | Deterministic headless measurement difficult. |
| `plane-partition` | 15.4KB, ids:6 | Stacking/projection puzzle | `dropTarget,switchToStateAndFollow` | Medium | deferred | Visual complexity high. |
| `aztec-diamond` | 19.7KB, ids:4 | Tiling/generation | detailed read needed | Medium-Low | deferred | May be generation-heavy, less drag-hotspot representative. |
| `knot` | 19.6KB, ids:6 | Topological interaction | `reactTo` | Low now | deferred | `reactTo` semantic gap in current Godot port. |

## 004 Selected Perf Demo Ports

1. `card-piles` - overlap/recompute/z-index stress; high feasibility.
2. `lists-in-lists` - nested reorder/hit-test stress; replace `amb` with deterministic enumeration.
3. `nodes-and-noodles` - continuous connector geometry/sync stress; resolve `withInitContext` gap.
4. `tactile-tessellations` - polygon snap/drop/spawn stress; resolve `withInitContext` gap.

## Baseline Metrics

Report schema: `dragology.perf.v1`

- `init_ms` - scene load + instantiate + first frame
- `avg_frame_ms` - average frame time over measured frames
- `p95_frame_ms` - 95th percentile frame time
- `max_frame_ms` - max frame time
- `node_count` - total node count in instantiated scene
- `sync_ms_avg` - optional, if instrumented
- machine metadata: OS, processor, Godot version

## Runner

```bash
# run all scenarios
python harness/perf_baseline.py

# run one scenario
python harness/perf_baseline.py --scenario reorderable_list_example

# write to specific output
python harness/perf_baseline.py --output harness/perf_baselines/my.json

# compare two reports
python harness/perf_baseline.py --compare before.json after.json
```

Scenario definitions: `tests/perf/perf_scenarios.gd` (`name`, `scene_path`, `warmup_frames`, `measure_frames`, `seed`).
Default reports are written to `harness/perf_baselines/` (gitignored).

## Full Suite Baseline (004, 2026-12-02)

Command: `python harness/perf_baseline.py --output harness/perf_baselines/baseline-full-004-sep.json` (Godot headless, `--disable-vsync`, 30 warmup + 60 measured frames, seed 12345, **each scenario in a separate Godot process** to avoid cross-scenario accumulation).

| Scenario | init_ms | avg_frame_ms | p95_frame_ms | max_frame_ms | nodes |
|---|---:|---:|---:|---:|---:|
| `reorderable_list_example` | 192.43 | 6.898 | 6.910 | 6.917 | 24 |
| `timeline_example` | 193.40 | 6.899 | 6.911 | 6.922 | 31 |
| `embedding_showcase_example` | 218.40 | 6.899 | 6.915 | 6.952 | 78 |
| `card_hand_manager_example` | 193.54 | 6.899 | 6.913 | 6.919 | 19 |
| `card_piles_example` | 192.87 | 6.898 | 6.922 | 6.927 | 28 |
| `lists_in_lists_example` | 201.41 | 6.898 | 6.911 | 6.913 | 61 |
| `nodes_and_noodles_example` | 201.72 | 6.898 | 6.916 | 6.932 | 66 |
| `tactile_tessellations_example` | 209.12 | 6.899 | 6.910 | 6.930 | 23 |

Report: `harness/perf_baselines/baseline-full-004-sep.json` (gitignored, reproducible via command above).

### 4.3 Measurement/cleanup improvement (visible)

- Before: in-process full-suite run (`baseline-full-004.json`) showed new perf demos with p95/max ~15.9-16.5ms due to cross-scenario accumulation in one Godot process.
- After: separate-process run (`baseline-full-004-sep.json`) + SyncLayer/DragController cleanup on exit. New perf demos p95/max now ~6.91-6.93ms; avg ~6.898ms.
- Delta (p95): `card_piles_example` 15.956 -> 6.922 (-56.6%), `lists_in_lists_example` 15.932 -> 6.911 (-56.6%), `nodes_and_noodles_example` 16.013 -> 6.916 (-56.8%), `tactile_tessellations_example` 16.281 -> 6.910 (-57.6%).

## Hotspot Notes (baseline-driven)

- Initial in-process full-suite baseline showed 4 new perf demos with p95/max ~16ms (occasional spikes) while avg was ~7.7-7.8ms. Investigation showed cross-scenario accumulation in a single Godot process as the main measurement artifact.
- 4.3 (2026-12-02): ran each scenario in a separate Godot process (`harness/perf_baseline.py`) and added cleanup in `SyncLayer`/`DragController`/`ControlDragController` (clear refs, free free-pool nodes on exit). Clean baseline: all 8 scenarios stable at ~6.9ms avg/p95/max.
- 4.2 attempt (2026-12-02): added `SyncLayer` path parse cache (`_path_cache`, bounded) and `CircleElement` unchanged-radius points reuse. Before/after idle baseline showed no significant change (within noise); `python harness/run.py` remained green.
- Remaining optimization candidates (if future interactive profiling shows hotspots): `SpeculativeRenderer` allocation reduction, reorder dirty fast path, and demo-level per-frame rebuild avoidance.

## Next Steps

- [x] Capture initial baseline report for the 4 existing examples.
- [x] Port `card-piles` and `lists-in-lists`, then capture baseline (`harness/perf_baselines/baseline-with-cp-lil.json`).
- [x] Add `withInitContext` adaptation (additive `DragSpec.with_init_context` + compiler patch); port `nodes-and-noodles` and `tactile-tessellations`.
- [x] Capture full-suite baseline before optimization work (`baseline-full-004.json`).
- [x] 4.2: SyncLayer fast paths attempted; before/after no significant idle-baseline change, no regression.
- [x] 4.3: Separate-process perf baseline + SyncLayer/DragController cleanup eliminated cross-scenario accumulation spikes; clean baseline shows all 8 scenarios ~6.9ms avg/p95/max (see 4.3 section above).

## Profiling (perf_stress, 2026-12-03)

Scenario: `perf_stress_example` (12x8=96 tiles, 288 elements), vary drag, Godot 4.7.2 headless, `--disable-vsync`, 100-120 measured frames.

| Stage | Before | After P0 | After P0+P1 |
|---|---:|---:|---:|
| `draggable.call` (single render) | 2.06 ms | ~1.2 ms* | ~1.1 ms* |
| `SpeculativeRenderer.layer_elements` | 7.89 ms | 7.20 ms | 6.62 ms |
| `SyncLayer.sync` | 7.95 ms | 7.76 ms | 0.96 ms |
| `session.frame()` incl. VaryOp | 16.44 ms | 9.59 ms | 8.87 ms |
| End-to-end (frame+layer+sync) | 33.71 ms | 25.19 ms | 16.98 ms |
| Real `_on_pointer_move` total | n/a | n/a | 17.08 ms/move |

\* per-render cost varies slightly by run; P0 reduces render count, P1 mainly reduces sync/reorder.

Key findings:
- P0 (VaryOp/DistanceMinimizer linear fast path for unconstrained 1-2 params) reduced render work: ~33.71ms -> ~25.19ms.
- P1 (SyncLayer content/stack sig split, skip reorder when only content changed, typed content signature) reduced sync heavily: 7.76ms -> 0.96ms; end-to-end ~25.19ms -> ~16.98ms.
- P2a (dedupe duplicate pointer-driven frame in DragController/ControlDragController) reduced real move cost: `renders/move 8 -> 4`, `avg_move_total_ms 17.08 -> 13.36`.
- P2b-1 (shallow clone in SpeculativeRenderer) removed double child cloning; perf impact negligible in this benchmark (`13.36 -> 13.33`).
- P2b-2 (cached linear Jacobian for unconstrained 1-2 param VaryOp) reduced real move cost: `renders/move 4 -> 1`, `avg_move_total_ms 13.36 -> 7.64`.
- P2c (safe fast layer path for controller drag frames: no clone/descendents/structure rebuild) reduced drag-frame breakdown: `layer 5.07ms -> 0.58ms`, `total 7.71ms -> 3.09ms` (manual same-path probe).
- P2b-2 follow-up fix: removed unsafe Jacobian cache reuse (broke rotary/nonlinear and branch re-entry). Per-frame Jacobian solve restored correctness; manual same-path probe after fix: `render 7.68ms`, `layer 0.61ms`, `sync 0.80ms`, `total 9.23ms` (still far below original 33.71ms).
- P2a/P2c follow-up fix: branch-transition frames now bypass pointer dedupe (`needs_frame`), and fast layer path no longer mutates source preview transforms (fixes tactile drop jitter).
- P3 (safe incremental translation patch for unconstrained 2D identity-J vary): skip final full rebuild and patch cached preview transform when mapping is pure translation. perf_stress real move probe: `renders/move 4 -> 3`, `avg_move_total_ms 9.23ms(manual probe context) -> 7.37ms`.
- Remaining hot spots: 3 solve renders/frame in VaryOp + remaining full render/build for non-translation cases; next: skip solve renders for proven translation or incremental subtree reuse.
