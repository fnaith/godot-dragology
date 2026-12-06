extends Node2D

## Ported from upstream Dragology demo: switch-with-sharpness.

var controller: DragController = null

const SHARPNESS_LEVELS = [1.0, 1.5, 2.0, 3.0, 5.0, 10.0]
const COLS = 3
const SWITCH_W = 120.0
const SWITCH_H = 60.0
const CELL_W = 180.0
const CELL_H = 110.0
const PAD_X = 20.0
const PAD_Y = 20.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"status": "off"}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var status = str(p_state.get("status", "off"))
	for i in range(SHARPNESS_LEVELS.size()):
		var sharpness = SHARPNESS_LEVELS[i]
		var col = i % COLS
		var row = int(floor(float(i) / float(COLS)))
		var x = PAD_X + col * CELL_W
		var y = PAD_Y + row * CELL_H
		var g = GroupElement.new("sw-" + str(i))
		g.transform = Transform2D(0, Vector2(x, y))
		g.add_child(TextElement.new("label-" + str(i), {
			"text": "sharpness: %s" % str(sharpness), "x": 0.0, "y": -6.0,
			"font_size": 11, "fill": Color("#999999"),
		}))
		g.add_child(RectElement.new("track-" + str(i), {
			"x": 0.0, "y": 0.0, "width": SWITCH_W, "height": SWITCH_H, "rx": 30.0, "ry": 30.0,
			"fill": Color("#22c55e") if status == "on" else Color("#d1d5db"),
		}))
		var knob = CircleElement.new("knob-" + str(i), {
			"cx": 0.0, "cy": 0.0, "r": 26.0, "fill": Color.WHITE,
			"stroke": Color("#e5e7eb"), "stroke_width": 1.0,
		})
		knob.transform = Transform2D(0, Vector2(90.0 if status == "on" else 30.0, 30.0))
		knob.drag_spec_callback = func() -> DragSpec:
			return DragSpecBuilder.between([{"status": "off"}, {"status": "on"}], {"sharpness": sharpness})
		g.add_child(knob)
		root.add_child(g)
	return root
