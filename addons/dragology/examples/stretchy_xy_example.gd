extends Node2D

## Ported from upstream Dragology demo: stretchy-xy.

var controller: DragController = null

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"scaleX": 1.0, "scaleY": 1.0}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var sx = float(p_state.get("scaleX", 1.0))
	var sy = float(p_state.get("scaleY", 1.0))

	var handle = CircleElement.new("handle", {
		"cx": 0.0, "cy": 0.0, "r": 50.0, "fill": Color("#add8e6"),
	})
	handle.transform = Transform2D(0.0, Vector2(100, 100), 0.0, Vector2(sx, sy))
	handle.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.vary(p_state.duplicate(true), [["scaleX"], ["scaleY"]])
	root.add_child(handle)

	var outline = CircleElement.new("outline", {
		"cx": 0.0, "cy": 0.0, "r": 1.0, "fill": Color.TRANSPARENT,
		"stroke": Color.BLACK, "stroke_width": 4.0,
	})
	outline.transform = Transform2D(0.0, Vector2(100, 100), 0.0, Vector2(absf(sx) * 50.0, absf(sy) * 50.0))
	root.add_child(outline)

	return root
