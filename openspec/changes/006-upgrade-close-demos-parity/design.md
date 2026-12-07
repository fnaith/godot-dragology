# Design

## Context

Upstream reference: `../dragology/src/demos` (read-only). Current parity: 92 ported / 14 not-applicable / 0 todo; 25 ported demos remain `close` (`docs/upstream-demo-parity.md`). Goal is to narrow each close gap with evidence; reclassify to `equivalent` only when core behavior/simplicity nearly match.

## Goals / Non-Goals

**Goals**
- Review all 25 close demos against upstream source.
- Implement feasible behavior/control/affordance fixes in existing example scripts.
- Update parity verdicts/rationales with concrete evidence.

**Non-Goals**
- No Phase 3 touch/multitouch work.
- No core redesign; no demo-only parallel drag system.
- No pixel-perfect clone; no forced `equivalent` when semantics/UI are genuinely simplified.

## Per-Demo Direction (initial)

### A. Clear behavior gaps (attempt upgrade first)
- `graph`: endpoint snap/detach/cleanup for attached+free endpoints (closest node `drop_target` + `when_far` vary `{x,y}`, gap 15 + `on_drop` loose-end removal); curved cubic routing, self-loop, sibling port spreading; Alt-create follows connectable head. No core `substate` needed (manual state construction).
- `git-graph-surgery`: deepen reparent semantics where feasible (branch/ghost affordances or clearer commit operations) while keeping simplified model; reclassify only if behavior gap materially closed.
- `gears`: keep constraints; improve mesh/visual affordances and any missing interaction (e.g. clearer hub/body behavior) only with evidence.
- `robot-arm`: evaluate addable grab/bin/ball subset; if too large, keep close with narrowed rationale.
- `simple-triangle`: consider one combined scene selector (or document why split scenes remain equivalent-enough/close).
- `rectangle`: hover-only affordance is a small visual gap; optional if Godot-side hover is clean.
- `two-kinds-of-tree` / `sprouting-tree` / `aztec-diamond` / `plane-partition` / `chain-of-links` / `sokoban` / `tromino`: small control/behavior gaps (modes, config, layout toggles, edit toggles) — upgrade where low-risk.

### B. Large semantic/UI simplifications (likely remain close unless scoped subfeature is added)
- `braid`, `catalan-explorer`, `face-creator`, `frobenius-algebra`, `frobenius-tangle`, `gantt`, `graspable-math`, `layout-editor`, `permutation-lab`, `pivot-table`, `tableaux`, `zx-string-diagram`.
- For these: inspect upstream, pick one defensible missing behavior (not full UI clone), implement if feasible, then record narrowed rationale.

## Implementation Rules

- Touch `addons/dragology/examples/<demo>_example.gd` (+ .tscn only if needed).
- Reuse existing operators (`vary/varyFunc/closest/between/whenFar/dropTarget/switchToStateAndFollow/reactTo/onDrop/during/...`).
- Add small additive core API only when blocked; document deviation.
- After each batch: update `docs/upstream-demo-parity.md`, run `python harness/run.py`, commit.

## Risks / Trade-offs

- Some demos are intentionally simplified; forcing equivalence may cause large regressions.
- No `substate` primitive means manual state composition in graph (acceptable, local).
- GUI feel can differ from web; use observable behavior as verdict evidence.

## Verification

- `python harness/run.py` passes after every batch.
- Per upgraded demo: manual smoke in Godot 4.7 (gallery scene) for claimed behaviors.
- Parity report updated with concrete rationale; `equivalent` only with evidence.
