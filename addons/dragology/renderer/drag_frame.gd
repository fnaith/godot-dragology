class_name DragFrame
extends RefCounted

# Canonical host-space pointer used by operators.
var pointer: Vector2 = Vector2.ZERO
# Optional host-aware metadata (additive, backward-compatible).
var screen_pointer: Vector2 = Vector2.INF
var local_pointer: Vector2 = Vector2.INF
var input_device: int = -1
var host_space: String = ""

func _init(p_pointer: Vector2 = Vector2.ZERO, p_meta: Dictionary = {}) -> void:
	pointer = p_pointer
	screen_pointer = p_meta.get("screen_pointer", Vector2.INF)
	local_pointer = p_meta.get("local_pointer", Vector2.INF)
	input_device = int(p_meta.get("input_device", -1))
	host_space = str(p_meta.get("host_space", ""))
