# Tasks

## 1. Graph (behavior gap)

- [x] 1.1 Add graph endpoint helpers (`_is_node_ref`, `_endpoint_center`, `_state_with_endpoint`, `_cleanup_loose_edges`) in `addons/dragology/examples/graph_example.gd`.
  - Verify: script loads/compiles (harness smoke passes).
- [x] 1.2 Implement endpoint drag spec (closest node drop targets + whenFar free vary + onDrop loose-end cleanup) for attached/free endpoints; wire head/tail handles.
  - Verify: manual smoke - detach/snap/drop-delete works.
- [x] 1.3 Add curved bezier routing, self-loop, sibling port spreading; fix Alt-create to follow connectable head endpoint.
  - Verify: manual smoke - multi-edge/self-loop readable; Alt-connect works.
- [x] 1.4 Update graph parity row with evidence.
  - Verify: `docs/upstream-demo-parity.md` graph rationale matches observed behavior.

## 2. Small-control/affordance demos

- [x] 2.1 `chain-of-links`: review upstream 3-mode transition/chaining gap; implement feasible mode/transition parity or narrow rationale.
  - Verify: manual smoke + harness pass.
- [x] 2.2 `plane-partition`: review box-size/config/randomize behavior gap; implement feasible controls or narrow rationale.
  - Verify: manual smoke + harness pass.
- [x] 2.3 `sokoban`: add undo/reset (and win indicator if trivial); update parity.
  - Verify: manual smoke.
- [x] 2.4 `rectangle`: add corner-handle resize affordance parity.
  - Verify: manual smoke.
- [x] 2.5 `simple-triangle`: align active-variant behavior/transition feel to upstream modes as feasible.
  - Verify: manual smoke.
- [x] 2.6 `git-graph-surgery`: improve reparent/rebase affordance/semantics where feasible; narrow rationale.
  - Verify: manual smoke.
- [x] 2.7 `sprouting-tree`: add local insert affordance if feasible; else narrow rationale.
  - Verify: manual smoke.

## 3. Remaining close demos (review/fix/narrow)

- [x] 3.1 Review+fix/narrow: `aztec-diamond`, `braid`, `catalan-explorer`, `face-creator`.
  - Verify: harness pass; parity rationales updated.
- [x] 3.2 Review+fix/narrow: `frobenius-algebra`, `frobenius-tangle`, `gantt`, `gears`.
  - Verify: harness pass; parity rationales updated.
- [x] 3.3 Review+fix/narrow: `graspable-math`, `layout-editor`, `permutation-lab`, `pivot-table`.
  - Verify: harness pass; parity rationales updated.
- [x] 3.4 Review+fix/narrow: `robot-arm`, `tabula`, `tangle`, `todo`, `undo-tree`.
  - Verify: harness pass; parity rationales updated.

## 4. Evidence / parity

- [x] 4.1 Update `docs/upstream-demo-parity.md` for all 25 demos (verdict + concrete rationale).
  - Verify: no `close` row left without narrowed rationale; counts consistent.
- [x] 4.2 Run demo harness and record result.
  - Verify: `DEMO_HARNESS_SUMMARY ... failures=0`.

## 5. Truth alignment + spec sync (post-review)

- [x] 5.1 Sync `openspec/changes/006-upgrade-close-demos-parity/specs/demo-parity/spec.md` Purpose and scenario wording to the "25 currently-close demos" scope and real parity-report behavior.
  - Verify: spec Purpose/scenarios match proposal/scope and no longer claim "all ported demos" / "removed only when".
- [x] 5.2 Align `openspec/changes/006-upgrade-close-demos-parity/design.md` with actual implementation decisions (graph/manual endpoint spec vs `substate`; note helper extraction only if done).
  - Verify: design text contains no stale claim that contradicts shipped code.
- [x] 5.3 Update this task file to reflect real execution status (mark completed items `[x]` or split unfinished work) and fix the stale 2.3 verification note.
  - Verify: unchecked tasks (`[ ]`) represent only genuinely remaining work.
- [x] 5.4 Make parity-report close-rationale narrowing mechanically checkable.
  - Verify: either `docs/upstream-demo-parity.md` keeps a `Previous:`/before-after note for demos that remain `close`, or an equivalent change record is linked and the 4.1 verification is updated to that source.
- [x] 5.5 Record a concrete harness evidence reference for the final rerun (command + date/commit or log path) in change notes/parity evidence.
  - Verify: a reviewer can locate the passing run without rerunning blindly.

## 6. Real close-gap fixes (behavior)

- [x] 6.1 `tangle`: fix poke-handle local hit-testing so poke-drag is actionable (not only twist), then re-verify twist+poke.
  - Verify: manual smoke - twist handles rotate/offset and poke handles move crossing positions; harness pass.
- [x] 6.2 `undo-tree`: make history node dragging reorder/restore semantics (upstream-like) instead of free position-only move.
  - Verify: manual smoke - dragging a node changes active history order/selection meaningfully; harness pass.
- [x] 6.3 `gantt`: make dependency drag commit create/remove dependency (not preview-only).
  - Verify: manual smoke - drag link to target adds/removes dependency and constraint updates; harness pass.
- [x] 6.4 `layout-editor`: add real resize behavior (not move-only handles).
  - Verify: manual smoke - corner/edge handles resize block bounds; harness pass.
- [x] 6.5 `robot-arm`: make dragged joint angle drive connected chain pose (not only active-joint marker).
  - Verify: manual smoke - dragging a joint updates downstream link pose coherently; harness pass.

## 7. Cleanup / evidence

- [x] 7.1 Remove unused nearest-node helpers from `graph_example.gd` (`_nearest_node*`) or wire them in.
  - Verify: `rg _nearest_node addons/dragology/examples/graph_example.gd` shows no dead code.
- [x] 7.2 Update `docs/upstream-demo-parity.md` rows for demos changed in 6.x with concrete post-fix rationale.
  - Verify: changed rows describe actual behavior after fix.

## 8. Visual parity (P0/P1)

- [x] 8.1 P0 `tangle`: show real twisted/linked visual structure (not same-kind circle rows) while preserving twist/poke semantics.
  - Verify: manual smoke - rendering shows over/under/twist structure comparable to upstream concept; twist/poke still work.
- [x] 8.2 P1 `rectangle`: support full 4-corner resize (TL/TR/BL/BR), not BR-only.
  - Verify: manual smoke - each corner resizes expected edges.
- [x] 8.3 P1 `graph`: improve edge readability (port spread on node boundary / less overlap) while keeping endpoint semantics.
  - Verify: manual smoke - multiple edges on same node are visually separable.
- [x] 8.4 P1 `chain-of-links`: add visible follow-through/chaining motion (not only endpoint + mode switch).
  - Verify: manual smoke - moving in tug/chained mode shows propagation to neighboring links.
- [x] 8.5 P1 `todo`: remove drag-handle mismatch and make whole-item drag the primary affordance (match upstream).
  - Verify: manual smoke - item drags without relying on a dedicated handle.

## 9. Custom component API / default alternative (ADR 0003)

- [x] 9.1 Create ADR 0003 defining Tier 1 wrapper protocol, Tier 2 promotion rules, and default batched-draw alternative for web/SVGX-style composed visuals.
  - Verify: `docs/decisions/0003-custom-component-api-and-builtin-promotion.md` exists with status `proposed` and required sections; README index updated.
- [x] 9.2 Add OpenSpec 006 spec delta for `custom-components` capability.
  - Verify: `openspec/changes/006-upgrade-close-demos-parity/specs/custom-components/spec.md` exists with requirements/scenarios.
- [x] 9.3 Update 006 proposal/design/tasks to include the custom-component workstream and ADR 0003 reference.
  - Verify: proposal/design/tasks mention ADR 0003 and wrapper-vs-builtin rule.
- [x] 9.4 Implement a minimal batched-draw example using `CustomElementWrapper` + custom `Node2D._draw()` (pilot: twisted-trees or a small synthetic demo) following Tier 1 protocol.
  - Verify: `addons/dragology/examples/batched_draw_pilot_example.gd/.tscn` + `batched_draw_node.gd` load headless (`OK_INST=BatchedDrawPilotExample`); uses `CustomElementWrapper` + `Node2D._draw()`; no core builtin added. Manual drag check still recommended in editor.
- [x] 9.5 If pilot proves reusable and meets Tier 2 criteria, propose/promote a core builtin; otherwise record "stay Tier 1" evidence.
  - Verify: Recorded "stay Tier 1" (2026-12-12). Evidence: pilot (`batched_draw_pilot_example`) and twisted-trees fg-edge batching are demo-specific; no stable reusable prop schema across demos yet; perf gain came from reducing many line segments, not from a generic drawable primitive. Keep using `CustomElementWrapper + Node2D._draw()`; revisit Tier 2 only if >=2 demos need the same schema.
