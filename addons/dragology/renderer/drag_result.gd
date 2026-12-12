class_name DragResult
extends RefCounted

var preview: DragElement = null
var drop_state: Dictionary = {}
var gap: float = 0.0
var active_path: String = ""
var grab_pos: Vector2 = Vector2(INF, INF)
var needs_frame: bool = false
var chain_now: Dictionary = {}

func _init(p_preview: DragElement = null, p_drop_state: Dictionary = {}, p_gap: float = 0.0, p_active_path: String = "") -> void:
    preview = p_preview
    drop_state = p_drop_state.duplicate(true)
    gap = p_gap
    active_path = p_active_path
