extends Node2D

## Ported from upstream Dragology demo: angle.

var controller: DragController = null

const CENTER = Vector2(100, 100)
const RADIUS = 100.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"angle": 0.0}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var angle = float(p_state.get("angle", 0.0))
	var knob_pos = Vector2(RADIUS, 0).rotated(deg_to_rad(angle)) + CENTER

	var line = LineElement.new("line", {
		"x1": CENTER.x, "y1": CENTER.y, "x2": knob_pos.x, "y2": knob_pos.y,
		"stroke": Color.BLACK, "stroke_width": 4.0,
	})
	root.add_child(line)

	var knob = CircleElement.new("knob", {
		"cx": knob_pos.x, "cy": knob_pos.y, "r": 20.0, "fill": Color.BLACK,
	})
	knob.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.vary(p_state.duplicate(true), [["angle"]])
	root.add_child(knob)
	return root
