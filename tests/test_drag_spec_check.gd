extends Node

func _ready() -> void:
    # Try to use DragSpec directly
    var spec = load("res://addons/dragology/specs/drag_spec.gd").new()
    print("OK: DragSpec loaded via load()")
    # Try to use DragSpecBuilder
    var builder = load("res://addons/dragology/specs/drag_spec_builder.gd")
    print("OK: DragSpecBuilder loaded via load(): ", builder)