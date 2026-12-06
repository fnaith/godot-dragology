extends Node2D

## Ported from upstream Dragology demo: constrained-slider.

var controller: DragController = null

const TRACK_LEFT = 20.0
const TRACK_RIGHT = 280.0
const TRACK_Y = 50.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"value": 50.0}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var value = float(p_state.get("value", 50.0))
	var knob_x = TRACK_LEFT + (value / 100.0) * (TRACK_RIGHT - TRACK_LEFT)

	root.add_child(LineElement.new("track", {
		"x1": TRACK_LEFT, "y1": TRACK_Y, "x2": TRACK_RIGHT, "y2": TRACK_Y,
		"stroke": Color("#cccccc"), "stroke_width": 4.0,
	}))
	root.add_child(LineElement.new("range", {
		"x1": TRACK_LEFT + 0.2 * (TRACK_RIGHT - TRACK_LEFT), "y1": TRACK_Y,
		"x2": TRACK_LEFT + 0.8 * (TRACK_RIGHT - TRACK_LEFT), "y2": TRACK_Y,
		"stroke": Color("#44aa99"), "stroke_width": 4.0,
	}))
	root.add_child(TextElement.new("l0", {"text": "0", "x": TRACK_LEFT, "y": TRACK_Y + 25.0, "font_size": 12, "fill": Color("#999999"), "text_anchor": "middle"}))
	root.add_child(TextElement.new("l100", {"text": "100", "x": TRACK_RIGHT, "y": TRACK_Y + 25.0, "font_size": 12, "fill": Color("#999999"), "text_anchor": "middle"}))
	root.add_child(TextElement.new("l20", {"text": "20", "x": TRACK_LEFT + 0.2 * (TRACK_RIGHT - TRACK_LEFT), "y": TRACK_Y - 15.0, "font_size": 11, "fill": Color("#44aa99"), "text_anchor": "middle"}))
	root.add_child(TextElement.new("l80", {"text": "80", "x": TRACK_LEFT + 0.8 * (TRACK_RIGHT - TRACK_LEFT), "y": TRACK_Y - 15.0, "font_size": 11, "fill": Color("#44aa99"), "text_anchor": "middle"}))

	var knob = CircleElement.new("knob", {"cx": 0.0, "cy": 0.0, "r": 12.0, "fill": Color.BLACK})
	knob.transform = Transform2D(0, Vector2(knob_x, TRACK_Y))
	knob.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.vary(p_state.duplicate(true), [["value"]], {
			"constraint": func(s): return [20.0 - float(s.get("value", 0.0)), float(s.get("value", 0.0)) - 80.0],
		})
	root.add_child(knob)

	root.add_child(TextElement.new("value", {
		"text": str(int(round(value))), "x": knob_x, "y": TRACK_Y + 40.0,
		"font_size": 13, "fill": Color.BLACK, "text_anchor": "middle",
	}))
	return root
