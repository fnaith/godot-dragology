class_name DragFrame
extends RefCounted

# Canonical host-space pointer used by operators.
var pointer: Vector2 = Vector2.ZERO
# Optional host-aware metadata (additive, backward-compatible).
var screen_pointer: Vector2 = Vector2.INF
var local_pointer: Vector2 = Vector2.INF
var input_device: int = -1
var host_space: String = ""
var time: float = 0.0
var delta: Vector2 = Vector2.ZERO
var button: int = 0
var modifiers: Dictionary = {}
var pointer_id: int = 0
var device_type: String = "mouse"

func _init(p_pointer: Vector2 = Vector2.ZERO, p_meta: Dictionary = {}) -> void:
	pointer = p_pointer
	screen_pointer = p_meta.get("screen_pointer", Vector2.INF)
	local_pointer = p_meta.get("local_pointer", Vector2.INF)
	input_device = int(p_meta.get("input_device", -1))
	host_space = str(p_meta.get("host_space", ""))
	time = float(p_meta.get("time", 0.0))
	var d = p_meta.get("delta", Vector2.ZERO)
	delta = d if d is Vector2 else Vector2.ZERO
	button = int(p_meta.get("button", 0))
	var m = p_meta.get("modifiers", {})
	modifiers = m.duplicate(true) if m is Dictionary else {}
	pointer_id = int(p_meta.get("pointer_id", 0))
	device_type = str(p_meta.get("device_type", "mouse"))
