extends Node2D

## Ported from upstream Dragology demo: linear-track.

var controller: DragController = null

const SQUARE_SIZE = 40.0
const TRACK_LENGTH = 60.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"value": false}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.transform = Transform2D(0, Vector2(20, 20))

	var track = LineElement.new("track", {
		"x1": SQUARE_SIZE / 2.0, "y1": SQUARE_SIZE / 2.0,
		"x2": TRACK_LENGTH + SQUARE_SIZE / 2.0, "y2": SQUARE_SIZE / 2.0,
		"stroke": Color("#cbd5e1"), "stroke_width": 6.0,
	})
	root.add_child(track)

	var knob = RectElement.new("switch", {
		"x": 0.0, "y": 0.0, "width": SQUARE_SIZE, "height": SQUARE_SIZE,
		"rx": 4.0, "ry": 4.0, "fill": Color("#333333"),
	})
	knob.transform = Transform2D(0, Vector2(TRACK_LENGTH if p_state.get("value", false) else 0.0, 0.0))
	knob.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.between([
			{"value": true},
			{"value": false},
		]).with_snap_radius(10).with_drop_transition("elastic-out")
	root.add_child(knob)

	return root
