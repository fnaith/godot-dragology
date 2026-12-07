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
- [x] 2.3 `sokoban`: review level-edit toggle gap; implement feasible toggle or narrow rationale.
  - Verify: manual smoke + harness pass.
- [x] 2.4 `tromino`: review remaining mode/config gap; implement feasible toggle/UI parity or narrow rationale.
  - Verify: manual smoke + harness pass.
- [x] 2.5 `aztec-diamond`: review height overlay/config gap; implement feasible subset or narrow rationale.
  - Verify: manual smoke + harness pass.
- [x] 2.6 `sprouting-tree`: review compact-layout toggle gap; implement feasible toggle or narrow rationale.
  - Verify: manual smoke + harness pass.
- [x] 2.7 `two-kinds-of-tree`: review layout/enumeration gap; implement feasible improvement or narrow rationale.
  - Verify: manual smoke + harness pass.
- [x] 2.8 `rectangle`: review hover affordance gap; implement feasible Godot hover cue or narrow rationale.
  - Verify: manual smoke + harness pass.
- [x] 2.9 `simple-triangle`: review split-vs-combined mode presentation; implement feasible mode selector/scene parity improvement or narrow rationale.
  - Verify: manual smoke + harness pass.

## 3. Mid behavior demos

- [x] 3.1 `gears`: review visual/interaction gap vs upstream; implement feasible behavior/visual improvement.
  - Verify: manual smoke (rotate/mesh/drag) + harness pass.
- [x] 3.2 `git-graph-surgery`: review missing commit operations/UI; implement one defensible behavior improvement (beyond detach) if feasible.
  - Verify: manual smoke + harness pass.
- [x] 3.3 `robot-arm`: review balls/bin/grab/drop gap; implement feasible subset or narrow rationale.
  - Verify: manual smoke + harness pass.

## 4. Large semantic demos (batch 1)

- [ ] 4.1 `gantt`: inspect upstream; implement feasible missing behavior/control subset; update parity.
  - Verify: manual smoke + harness pass.
- [ ] 4.2 `layout-editor`: inspect upstream; implement feasible missing behavior/control subset; update parity.
  - Verify: manual smoke + harness pass.
- [ ] 4.3 `permutation-lab`: inspect upstream; implement feasible missing behavior/control subset; update parity.
  - Verify: manual smoke + harness pass.
- [ ] 4.4 `pivot-table`: inspect upstream; implement feasible missing behavior/control subset; update parity.
  - Verify: manual smoke + harness pass.
- [ ] 4.5 `graspable-math`: inspect upstream; implement feasible missing behavior/control subset; update parity.
  - Verify: manual smoke + harness pass.

## 5. Large semantic demos (batch 2)

- [ ] 5.1 `braid`: inspect upstream; implement feasible missing behavior/control subset; update parity.
  - Verify: manual smoke + harness pass.
- [ ] 5.2 `catalan-explorer`: inspect upstream; implement feasible missing behavior/control subset; update parity.
  - Verify: manual smoke + harness pass.
- [ ] 5.3 `face-creator`: inspect upstream; implement feasible missing behavior/control subset; update parity.
  - Verify: manual smoke + harness pass.
- [ ] 5.4 `frobenius-algebra`: inspect upstream; implement feasible missing behavior/control subset; update parity.
  - Verify: manual smoke + harness pass.
- [ ] 5.5 `frobenius-tangle`: inspect upstream; implement feasible missing behavior/control subset; update parity.
  - Verify: manual smoke + harness pass.
- [ ] 5.6 `tableaux`: inspect upstream; implement feasible missing behavior/control subset; update parity.
  - Verify: manual smoke + harness pass.
- [ ] 5.7 `zx-string-diagram`: inspect upstream; implement feasible missing behavior/control subset; update parity.
  - Verify: manual smoke + harness pass.

## 6. Wrap-up

- [ ] 6.1 Update `docs/upstream-demo-parity.md` for all touched demos (verdict + evidence-based rationale).
  - Verify: every demo changed in this pass has a matching parity row update.
- [x] 6.2 Run full harness.
  - Verify: `python harness/run.py` passes.
- [ ] 6.3 Manual smoke in Godot 4.7 `addons/dragology/examples/demos_gallery.tscn` for touched demos.
  - Verify: claimed interactions/controls work; no obvious runtime errors.
