# Embedding Support Matrix (ADR-0002 Phase 2)

Status: Phase 2 wrapped up (2026-12-06). Documented cases covered by headless harness tests; untested combinations remain Conditional/Unsupported.

This matrix tracks Dragology embedding support for common Godot host contexts. See [ADR-0002](decisions/0002-godot-native-interaction-and-embedding-strategy.md).

## Matrix

| Case | Host | Status | Test coverage | Notes |
|------|------|--------|---------------|-------|
| Camera2D zoom/offset | Node2D `DragController` | Supported | `tests/test_embedding_camera2d.tscn` | Uses canvas-transform event mapping; verified screen->world mapping, drag, and drop commit |
| CanvasLayer | Node2D `DragController` | Supported | `tests/test_embedding_canvaslayer.tscn` | Supported: host and draggables in same `CanvasLayer`; canvas-transform event mapping verified |
| Scaled/transformed Control container | Control `ControlDragController` | Supported | `tests/test_embedding_scaled_control.tscn` | GUI input mapped via `get_global_transform_with_canvas().affine_inverse() * event.global_position` |
| SubViewportContainer | Control `ControlDragController` | Conditional | `tests/test_embedding_subviewport.tscn` | Supported: Control host inside `SubViewportContainer` with `stretch=true`, fixed SubViewport size. Other SubViewport/Node2D-in-SubViewport/nested combinations are Conditional/Unsupported until tested. |

## Phase 1 Compatibility

Phase 1 supported cases remain supported:
- Node2D host in normal 2D scene.
- Control host in normal UI tree.
- Existing Phase 1 tests and mini-games must remain green.

## Status Legend

- **Supported**: Covered by passing headless tests and documented configuration.
- **Conditional**: Works in specific documented configuration; limitations noted.
- **Unsupported**: Not supported in this phase; behavior not guaranteed.
- **TBD**: Not yet evaluated/implemented.

## Notes

- Node2D host pointer mapping uses `get_canvas_transform().affine_inverse() * event.position` for camera/layer-aware world coordinates.
- Control host pointer mapping uses `get_global_transform_with_canvas().affine_inverse() * event.global_position` for scaled/transformed UI robustness.
- Untested nested/complex embedding combinations should be treated as Conditional/Unsupported until covered by passing tests.
