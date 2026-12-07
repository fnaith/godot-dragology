# Proposal

## Why

After 005, demo inventory is complete (92 ported / 14 not-applicable / 0 todo) but 25 ported demos remain `close` in `docs/upstream-demo-parity.md`. These have known gaps (missing interaction semantics, controls, or visual affordances) that should be narrowed where feasible, with evidence-based reclassification.

## What Changes

- Upgrade all 25 currently-`close` demos (see list below) toward upstream behavior/simplicity parity.
- For each demo: inspect upstream source in `../dragology/src/demos` (read-only), implement feasible gap fixes, run harness, and update parity verdict/rationale.
- Reclassify to `equivalent` only when core behavior/simplicity nearly match upstream; otherwise keep `close` with narrowed, concrete rationale.
- Keep existing Node2D behavior and public dragology API stable (small additive API only if justified by a specific demo gap).

Close demos in scope (25):
`aztec-diamond`, `braid`, `catalan-explorer`, `chain-of-links`, `face-creator`, `frobenius-algebra`, `frobenius-tangle`, `gantt`, `gears`, `git-graph-surgery`, `graph`, `graspable-math`, `layout-editor`, `permutation-lab`, `pivot-table`, `plane-partition`, `rectangle`, `robot-arm`, `simple-triangle`, `sokoban`, `sprouting-tree`, `tableaux`, `tromino`, `two-kinds-of-tree`, `zx-string-diagram`.

## Capabilities

### New Capabilities
- None.

### Modified Capabilities
- `demo-parity`: close-demo upgrade pass requires per-demo gap review and evidence-based verdict updates for remaining close demos.

## Impact

- Affected code: `addons/dragology/examples/*` for the 25 demos (and only minimal shared addon code if a real gap requires it).
- Tests: `tests/test_examples.gd` / focused tests as needed; `python harness/run.py` must pass.
- Docs: `docs/upstream-demo-parity.md` updated per demo.
- Reference: `../dragology/src/demos` (read-only).
- Out of scope: ADR-0002 Phase 3 touch/multitouch work, web-only demos, unrelated core redesign, and pixel-perfect visual cloning.
- Architectural constraint: follow ADR-0001 protocol/speculative-rendering model; no parallel demo-only drag systems.
