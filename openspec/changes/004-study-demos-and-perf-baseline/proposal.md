# Proposal

## Why

ADR-0001 defines 6 study examples as the Phase 1 acceptance gate, but the upstream Dragology study set includes 3 additional study demos (`study-switch-clickable`, `study-timeline-substate`, `study-timeline-embed`) that are not yet ported. At the same time, ADR-0001 sets performance targets (<16ms frame, bounded init), but there is no fixed baseline harness or representative complex-scene suite to measure optimization work reliably.

## What Changes

- Add Godot example ports for the 3 missing study demos, adapted to existing Dragology addon APIs where upstream uses experimental `substate`/`embed` patterns.
- Extend acceptance/example smoke coverage to include the new study demos and document any intentional Godot adaptation from upstream behavior.
- Define a performance baseline workflow: fixed headless measurement harness, representative scene suite, stable metrics/output format, and before/after comparison rules.
- Select a small complex demo perf suite (existing complex examples + 3-4 feasible upstream candidates) for measurement; port candidates only after feasibility check.
- Apply performance optimizations only when baseline evidence identifies hotspots; preserve drag behavior and keep harness green.

## Capabilities

### New Capabilities
- `performance-baseline`: Headless performance measurement harness, representative scene suite, metric/report format, and regression-comparison rules for Dragology drag/sync hotspots.

### Modified Capabilities
- `acceptance_examples`: Add the remaining study demos to acceptance coverage and clarify verification expectations for study-demo parity/adaptation.

## Impact

- **Code**: `addons/dragology/examples/` (new study/perf example scenes/scripts), `tests/` (example smoke/behavior/perf harness tests), `harness/run.py` (suite wiring), and hotspot-targeted files such as `addons/dragology/renderer/sync_layer.gd`, `addons/dragology/renderer/speculative_renderer.gd` only when justified by baseline.
- **APIs**: No intentional public API break. Missing upstream `substate`/`embed` may be implemented as Godot-equivalent example composition first; core API additions only if justified by design.
- **Docs/ADRs**: References ADR-0001; records any deviation from upstream study demo implementation patterns.

## Out of Scope

- Porting the full upstream demoList (~100+ demos) or Nursery/demo-internal demos.
- ADR-0002 Phase 3 touch/multitouch/pointer-index abstraction, editor/debug affordances, or unified facade.
- New drag semantics unrelated to study-demo parity or measured perf hotspots.
- Claiming perf improvements without fixed before/after baseline data.
