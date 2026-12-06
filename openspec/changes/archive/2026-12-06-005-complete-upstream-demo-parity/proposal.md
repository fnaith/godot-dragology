# Proposal

## Why

The addon ports core Dragology behavior, but upstream demo coverage is incomplete and there is no systematic proof that ported demos stay as simple as the originals. A full parity pass reduces demo gaps and prevents avoidable GDScript boilerplate.

## What Changes

- Inventory all upstream Dragology demos from `../dragology` (read-only) and classify each as `ported`, `todo`, or `not-applicable` with reason.
- Port remaining portable upstream demos into `addons/dragology/examples/` (scene + script) with matching behavior/structure where Godot allows.
- Add/adjust smoke and focused behavior checks so newly ported demos load and key interactions work.
- Produce a pairwise simplicity comparison report (`docs/upstream-demo-parity.md`) for each upstream demo: upstream source vs addon source, size/structure notes, and `equivalent / close / less-simple` verdict with reasons.
- Keep already-ported demos unless a mismatch or avoidable complexity is found; record any intentional Godot deviations.

## Capabilities

### New Capabilities
- `demo-parity`: Full upstream demo inventory, port coverage, and pairwise upstream-vs-addon simplicity/behavior parity reporting.

### Modified Capabilities
- None.

## Impact

- Affected code: `addons/dragology/examples/*` (new/updated demo scenes/scripts), possibly small demo-support helpers in addon code if required by parity.
- Tests: `tests/test_examples.gd` and/or focused demo tests under `tests/`.
- Docs: `docs/upstream-demo-parity.md` (new parity + simplicity report).
- Dependencies/reference: read-only upstream source in `../dragology`.
- Out of scope: new core drag semantics unrelated to demo parity, API redesign, ADR-0002 Phase 3 touch/multitouch work, and web-only demos with no meaningful Godot equivalent (must be documented as `not-applicable`).
- Architectural constraint: follow ADR-0001 protocol/speculative-rendering model; do not introduce parallel demo-only drag systems.
