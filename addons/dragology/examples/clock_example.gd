extends Node2D

## Ported from upstream Dragology demo: clock.

var controller: DragController = null

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"hours": 4.333333}
	controller.draggable = _render_draggable
	add_child(controller)

func _hand(p_name: String, p_deg: float, p_length: float, p_width: float, p_state: Dictionary) -> DragElement:
	var g = GroupElement.new(p_name)
	g.transform = Transform2D(deg_to_rad(p_deg), Vector2(100, 100))
	g.add_child(LineElement.new(p_name + "-line", {
		"x1": 0.0, "y1": 0.0, "x2": p_length, "y2": 0.0,
		"stroke": Color.BLACK, "stroke_width": p_width,
	}))
	var knob = CircleElement.new(p_name + "-knob", {"cx": 0.0, "cy": 0.0, "r": 10.0, "fill": Color.BLACK})
	knob.transform = Transform2D(0, Vector2(p_length, 0))
	knob.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.vary(p_state.duplicate(true), [["hours"]])
	g.add_child(knob)
	return g

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var hours = float(p_state.get("hours", 0.0))
	root.add_child(_hand("hour", hours * 360.0 / 12.0 - 90.0, 60.0, 6.0, p_state))
	root.add_child(_hand("minute", hours * 360.0 - 90.0, 80.0, 4.0, p_state))
	root.add_child(_hand("second", hours * 60.0 * 360.0 - 90.0, 90.0, 2.0, p_state))
	return root
