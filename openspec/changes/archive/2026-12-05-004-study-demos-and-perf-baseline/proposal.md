# Proposal

## Why

ADR-0001 sets performance targets for the Dragology Godot addon (<16ms frame, bounded init), but there is no fixed headless baseline harness or representative complex-scene suite to measure optimization work reliably. Static feasibility assessment identified four upstream complex demos with good perf stress and acceptable port risk, which should be ported as a measured baseline suite.

## What Changes

- Define a performance baseline workflow: fixed headless measurement harness, representative scene suite, stable metrics/output format, and before/after comparison rules.
- Use existing complex examples as the initial suite and add four evaluated complex perf demo ports: `card-piles`, `nodes-and-noodles`, `lists-in-lists`, and `tactile-tessellations`.
- Handle required adaptations for missing upstream APIs/helpers (`amb` enumeration, `withInitContext` gap) with Godot-equivalent behavior or small additive API only when justified.
- Apply performance optimizations only when baseline evidence identifies hotspots; preserve drag behavior and keep harness green.

## Capabilities

### New Capabilities
- `performance-baseline`: Headless performance measurement harness, representative scene suite, four feasibility-tracked complex perf demo ports, metric/report format, and regression-comparison rules for Dragology drag/sync hotspots.

### Modified Capabilities
<!-- None. Study demo parity is deferred from this change. -->

## Impact

- **Code**: `harness/perf_baseline.py` (or equivalent), `tests/perf/`, `addons/dragology/examples/` (new perf demo ports), `tests/` (smoke/behavior/perf wiring), `harness/run.py`, and hotspot-targeted files such as `addons/dragology/renderer/sync_layer.gd`, `addons/dragology/renderer/speculative_renderer.gd` only when justified by baseline.
- **APIs**: No intentional public API break. Small additive API allowed only if needed for `withInitContext`-equivalent behavior and covered by tests.
- **Docs/ADRs**: References ADR-0001; updates perf feasibility records in `docs/perf-baseline.md`.

## Out of Scope

- Study demo parity for `study-switch-clickable`, `study-timeline-substate`, and `study-timeline-embed` (deferred to a future change).
- Porting the full upstream demoList (~100+ demos) or Nursery/demo-internal demos.
- ADR-0002 Phase 3 touch/multitouch/pointer-index abstraction, editor/debug affordances, or unified facade.
- Claiming perf improvements without fixed before/after baseline data.
