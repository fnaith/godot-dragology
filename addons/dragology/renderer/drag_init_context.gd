class_name DragInitContext
extends RefCounted

var draggable: Callable = Callable()       # (state: Dictionary) -> DragElement
var dragged_path: String = ""
var dragged_id: String = ""
var anchor_pos: Vector2 = Vector2.ZERO
var pointer_start: Vector2 = Vector2.ZERO
var start_state: Dictionary = {}
# Optional host-aware metadata (additive, backward-compatible).
var screen_pointer_start: Vector2 = Vector2.INF
var local_pointer_start: Vector2 = Vector2.INF
var input_device: int = -1
var host_space: String = ""
