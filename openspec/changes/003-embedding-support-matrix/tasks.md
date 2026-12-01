# Tasks

## 1. Baseline and support matrix

- [x] 1.1 Add embedding test scaffolding/helpers under `tests/` (scene setup for Node2D/Control hosts, pointer injection, deterministic state assertions) and verify the new helper smoke test runs headless.
- [x] 1.2 Create `docs/embedding-support-matrix.md` with Phase 2 case table (`Camera2D`, `CanvasLayer`, scaled Control container, `SubViewportContainer`) marked as TBD/Planned and link ADR-0002; verify the document references all four named cases and ADR-0002.

## 2. Node2D Camera2D and CanvasLayer embedding

- [x] 2.1 Implement/fix Node2D host pointer mapping for `Camera2D` zoom/offset cases as needed (keeping `DragFrame.pointer` host drag-space semantics) and add headless tests; verify Camera2D drag hit-test/preview/drop-commit pass.
- [x] 2.2 Implement/fix Node2D host support for documented `CanvasLayer` configurations and add headless tests; verify CanvasLayer drag hit-test/preview/drop-commit pass and update the support matrix rows with status and test file.

## 3. Scaled Control embedding

- [x] 3.1 Implement/fix `ControlDragController` pointer mapping for supported scaled/transformed Control containers and add headless tests covering press/drag/release and drop commit; verify scaled container tests pass.
- [x] 3.2 Update Control host docs/support matrix with scaled container status, constraints, and test references; verify docs match implemented behavior and test names.

## 4. SubViewport embedding and matrix completion

- [x] 4.1 Evaluate `SubViewportContainer` configurations headless; implement mapping fixes for cases that can be made correct, add tests for supported cases, and explicitly document conditional/unsupported cases; verify each supported SubViewport case has a passing test and unsupported cases are marked as not supported.
- [x] 4.2 Complete `docs/embedding-support-matrix.md` with final Supported/Conditional/Unsupported statuses, notes, and test coverage links; verify all four named Phase 2 cases are present and Phase 1 compatibility note is included.

## 5. Integration verification

- [x] 5.1 Run `python harness/run.py` and verify all existing suites, Phase 1 mini-games, and new embedding tests pass with no regressions.
- [x] 5.2 Run `godot --headless --path . --editor --quit` and verify the addon loads cleanly after Phase 2 changes.

## Workflow follow-up

- Archive the `003-embedding-support-matrix` change after review and implementation are complete.
- Verify archived result and updated specs/support-matrix docs.
