# Tasks

## 1. Characterization and baseline

- [ ] 1.1 Add/confirm characterization tests for current Node2D `DragController` lifecycle (pointer down/move/up, hit-test miss, drop commit, drop transition) and verify they pass with `python harness/run.py` or targeted headless test scene.
- [ ] 1.2 Document Phase 1 support boundary assumptions in change notes/design references (Node2D host, Control host MVP; no interleaved canvas, no full multitouch/SubViewport matrix) and verify the notes match ADR-0002 Phase 1 scope.

## 2. Shared drag session and pointer context

- [ ] 2.1 Extract host-agnostic drag lifecycle into a shared core (recommended `addons/dragology/core/drag_session.gd`) while keeping `DragController` as Node2D facade; verify existing Node2D example/harness tests still pass.
- [ ] 2.2 Extend `DragFrame` and `DragInitContext` additively with host-aware pointer context fields/accessors while preserving `pointer`/`pointer_start` Vector2 semantics; add/update unit tests proving existing operator/frame consumers remain compatible.
- [ ] 2.3 Add/update docs/comments for the shared session and pointer-context contract and verify public GDScript API references in design/tasks remain accurate.

## 3. Control wrapper and Control host MVP

- [ ] 3.1 Implement Control adaptor/wrapper (recommended `addons/dragology/elements/control_element_wrapper.gd`) that extracts bounds/interpolatable props and applies write-back for common Control properties; add tests for default wrapper extract/apply behavior.
- [ ] 3.2 Add custom Control wrapper hook/override path for extract/apply (and optional hit-test/bounds override if needed) and verify with a test using a custom Control property.
- [ ] 3.3 Implement Control host (recommended `addons/dragology/hosts/control_drag_controller.gd`) with Control input mapping, hit-test, drag lifecycle delegation to shared core, and drop-state commit; add headless tests for press/drag/release and miss cases.

## 4. Sync, acceptance mini-games, and docs

- [ ] 4.1 Extend `SyncLayer`/display abstraction to support Control host preview rendering/write-back boundaries without changing Node2D sync behavior; add/adjust tests covering Node2D sync regression and Control sync path.
- [ ] 4.2 Add Node2D acceptance mini-game `Mini Inventory` under `addons/dragology/examples/` (minimal scope: drag items to inventory slots, valid/invalid drop, state commit) and register smoke coverage; verify it passes headless smoke run.
- [ ] 4.3 Add Control acceptance mini-game `Card Hand Manager` under `addons/dragology/examples/` (minimal scope: drag/reorder/play card, Control mapping/wrapper, z-order, state commit) and register smoke coverage; verify it passes headless smoke run.
- [ ] 4.4 Document Control host usage, wrapper hook contract, Phase 1 support matrix/limitations, and the two mini-game acceptance targets; verify docs reference ADR-0002 and match implemented API names.

## 5. Integration verification

- [ ] 5.1 Run `python harness/run.py` and confirm all existing Node2D suites plus new Control tests/examples pass; record any flaky failures with reproduction notes.
- [ ] 5.2 Run `godot --headless --path . --editor --quit` (or project-standard plugin check) to verify addon loads cleanly after Phase 1 changes.

## Workflow follow-up

- Review planning artifacts against ADR-0002 before implementation.
- After implementation is complete, run OpenSpec apply/archive workflow as requested and verify acceptance/examples remain green.
