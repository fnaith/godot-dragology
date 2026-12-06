extends Node2D

## Ported from upstream Dragology demo: floating-dynamic-switch.

var controller: DragController = null

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"status": "off"}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.transform = Transform2D(0, Vector2(70, 70))
	root.add_child(RectElement.new("track", {
		"x": 0.0, "y": 0.0, "width": 120.0, "height": 60.0, "rx": 30.0, "ry": 30.0,
		"fill": Color("#22c55e") if str(p_state.get("status","off")) == "on" else Color("#d1d5db"),
	}))
	var knob = CircleElement.new("knob", {"cx": 0.0, "cy": 0.0, "r": 26.0, "fill": Color.WHITE, "stroke": Color("#e5e7eb"), "stroke_width": 1.0})
	knob.transform = Transform2D(0, Vector2(90 if str(p_state.get("status","off")) == "on" else 30, 30))
	knob.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.between([{"status":"off"},{"status":"on"}]).with_floating({
			"tether": func(dist): return sqrt(dist) / 4.0,
		})
	root.add_child(knob)
	return root
