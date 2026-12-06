extends Node2D

## Ported from upstream Dragology demo: angle-via-transform.

var controller: DragController = null

const RADIUS = 100.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"angle": 0.0}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.transform = Transform2D(0, Vector2(100, 100))

	var rot = GroupElement.new("rot")
	rot.transform = Transform2D(deg_to_rad(float(p_state.get("angle", 0.0))), Vector2.ZERO)
	root.add_child(rot)

	rot.add_child(LineElement.new("line", {
		"x1": 0.0, "y1": 0.0, "x2": RADIUS, "y2": 0.0,
		"stroke": Color.BLACK, "stroke_width": 4.0,
	}))

	var knob = CircleElement.new("knob", {"cx": 0.0, "cy": 0.0, "r": 20.0, "fill": Color.BLACK})
	knob.transform = Transform2D(0, Vector2(RADIUS, 0))
	knob.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.vary(p_state.duplicate(true), [["angle"]])
	rot.add_child(knob)
	return root
