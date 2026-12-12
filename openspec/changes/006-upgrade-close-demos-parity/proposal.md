# Proposal

## Why

After 005, demo inventory is complete (92 ported / 14 not-applicable / 0 todo) but 25 ported demos remain `close` in `docs/upstream-demo-parity.md`. These have known gaps (missing interaction semantics, controls, or visual affordances) that should be narrowed where feasible, with evidence-based reclassification.

## What Changes

- Upgrade all 25 currently-`close` demos (see list below) toward upstream behavior/simplicity parity.
- For each demo: inspect upstream source in `../dragology/src/demos` (read-only), implement feasible gap fixes, run harness, and update parity verdict/rationale.
- Reclassify to `equivalent` only when core behavior/simplicity nearly match upstream; otherwise keep `close` with narrowed, concrete rationale.
- Keep existing Node2D behavior and public dragology API stable (small additive API only if justified by a specific demo gap).
- Define the Godot custom component API (wrapper-first) and the promotion rule/default alternative for core built-ins (ADR 0003), so demo-specific visuals (e.g. batched draw for twisted-trees) have a documented path without ad-hoc core growth.

Close demos in scope (25):
`aztec-diamond`, `braid`, `catalan-explorer`, `chain-of-links`, `face-creator`, `frobenius-algebra`, `frobenius-tangle`, `gantt`, `gears`, `git-graph-surgery`, `graph`, `graspable-math`, `layout-editor`, `permutation-lab`, `pivot-table`, `plane-partition`, `rectangle`, `robot-arm`, `simple-triangle`, `sokoban`, `sprouting-tree`, `tabula`, `tangle`, `todo`, `undo-tree`.

## Capabilities

### Modified Capabilities
- `demo-parity`: close remaining behavior/affordance gaps for the 25 close demos and update evidence/rationales.

### New Capabilities
- `custom-components`: define custom component protocol usage, wrapper-vs-builtin promotion rules, and the default batched-draw alternative for web/SVGX-style composed visuals.

## Impact

- Affected code: `addons/dragology/examples/*` for the 25 close demos (and any small shared helper they already use), plus `docs/upstream-demo-parity.md` verdicts/rationales.
- ADR/spec: `docs/decisions/0003-custom-component-api-and-builtin-promotion.md` and `openspec/changes/006-upgrade-close-demos-parity/specs/custom-components/spec.md`.
- No runtime core changes expected for the parity fixes; custom-component work is spec/ADR-first. Any future core builtin promotion must satisfy ADR 0003 criteria and be covered by tests.
