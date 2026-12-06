extends Node2D

## Ported from upstream Dragology demo: stretchy-rot.

var controller: DragController = null

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"angle": 0.0, "scaleX": 1.0}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var angle = float(p_state.get("angle", 0.0))
	var sx = float(p_state.get("scaleX", 1.0))
	var sy = 1.0 / sx if absf(sx) > 0.001 else 1.0

	var c = CircleElement.new("shape", {
		"cx": 0.0, "cy": 0.0, "r": 50.0, "fill": Color("#add8e6"),
	})
	var t = Transform2D(deg_to_rad(angle), Vector2(100, 100))
	var s = Transform2D(0.0, Vector2.ZERO, 0.0, Vector2(sx, sy))
	c.transform = t * s
	c.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.vary(p_state.duplicate(true), [["angle"], ["scaleX"]])
	root.add_child(c)
	return root
