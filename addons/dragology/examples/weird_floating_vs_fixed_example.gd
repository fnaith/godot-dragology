extends Node2D

## Ported from upstream Dragology demo: weird-floating-vs-fixed.

var controller: DragController = null

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"value": 0}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var value = int(p_state.get("value", 0))
	var knob = RectElement.new("switch", {
		"x": 0.0, "y": 0.0, "width": 100.0, "height": 100.0,
		"fill": Color("#4a90d9"), "stroke": Color("#2f6aa8"), "stroke_width": 1.0,
	})
	knob.transform = Transform2D(0, Vector2(value * 100.0, 0.0))
	knob.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.closest([
			DragSpecBuilder.fixed({"value": 0}),
			DragSpecBuilder.fixed({"value": 1}).with_floating({"ghost": {"opacity": 0.5}}),
			DragSpecBuilder.fixed({"value": 2}),
			DragSpecBuilder.fixed({"value": 3}).with_floating({"ghost": {"opacity": 0.5}}),
		])
	root.add_child(knob)
	return root
