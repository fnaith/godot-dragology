class_name DragFrame
extends RefCounted

var pointer: Vector2 = Vector2.ZERO

func _init(p_pointer: Vector2 = Vector2.ZERO) -> void:
    pointer = p_pointer
