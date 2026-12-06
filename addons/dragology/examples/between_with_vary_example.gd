extends Node2D

## Ported from upstream Dragology demo: between-with-vary.

var controller: DragController = null

const TRACK_LEFT = Vector2(50, 100)
const TRACK_RIGHT = Vector2(250, 100)
const ISLAND_POS = {"top": Vector2(150, 20), "bottom": Vector2(150, 180)}

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"mode": "slider", "value": 50.0}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var on_slider = str(p_state.get("mode", "slider")) == "slider"
	var knob_pos = TRACK_LEFT.lerp(TRACK_RIGHT, float(p_state.get("value", 50.0)) / 100.0) if on_slider else ISLAND_POS.get(str(p_state.get("id", "top")), ISLAND_POS["top"])

	var track = LineElement.new("track", {
		"x1": TRACK_LEFT.x, "y1": TRACK_LEFT.y, "x2": TRACK_RIGHT.x, "y2": TRACK_RIGHT.y,
		"stroke": Color("#cccccc") if on_slider else Color("#eeeeee"), "stroke_width": 4.0,
	})
	root.add_child(track)

	for key in ISLAND_POS.keys():
		var pos: Vector2 = ISLAND_POS[key]
		var is_active = (not on_slider) and str(p_state.get("id", "")) == key
		var g = GroupElement.new("island-" + key)
		g.transform = Transform2D(0, pos)
		g.add_child(RectElement.new("island-bg-" + key, {
			"x": -40.0, "y": -20.0, "width": 80.0, "height": 40.0, "rx": 8.0, "ry": 8.0,
			"fill": Color("#d0e8ff") if is_active else Color("#e8e8e8"),
			"stroke": Color("#8888bb") if is_active else Color("#bbbbbb"), "stroke_width": 1.0,
		}))
		g.add_child(TextElement.new("island-label-" + key, {
			"text": key, "x": 0.0, "y": 5.0, "font_size": 13, "fill": Color("#999999"),
			"text_anchor": "middle",
		}))
		root.add_child(g)

	if on_slider:
		root.add_child(TextElement.new("slider-label", {
			"text": str(int(round(float(p_state.get("value", 50.0))))),
			"x": knob_pos.x, "y": knob_pos.y - 22.0,
			"font_size": 12, "fill": Color("#666666"), "text_anchor": "middle",
		}))

	var knob = CircleElement.new("knob", {
		"cx": 0.0, "cy": 0.0, "r": 14.0, "fill": Color("#333333"),
	})
	knob.transform = Transform2D(0, knob_pos)
	knob.drag_spec_callback = func() -> DragSpec:
		var slider_spec = DragSpecBuilder.vary({"mode": "slider", "value": 50.0}, [["value"]], {
			"constraint": func(s): return [0.0 - float(s.get("value", 0.0)), float(s.get("value", 0.0)) - 100.0],
		})
		var island_specs = []
		for key in ISLAND_POS.keys():
			island_specs.append(DragSpecBuilder.fixed({"mode": "island", "id": key}))
		return DragSpecBuilder.between([slider_spec] + island_specs)
	root.add_child(knob)
	return root
