extends Node2D

var controller: DragController = null

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"value": 100.0}
	controller.draggable = _render_draggable
	add_child(controller)

const W = 240.0
const H = 6.0
const R = 12.0

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var group = GroupElement.new("slider_root")
	group.transform = Transform2D(0, Vector2(456, 324))

	# Track
	var track = RectElement.new("track", {
		"x": 0, "y": -H / 2, "width": W, "height": H, "rx": H / 2, "ry": H / 2,
		"fill": Color("#e5e7eb"),
	})
	group.add_child(track)

	# Filled portion
	var filled = RectElement.new("filled", {
		"x": 0, "y": -H / 2, "width": p_state.value, "height": H, "rx": H / 2, "ry": H / 2,
		"fill": Color("#3b82f6"),
	})
	group.add_child(filled)

	# Thumb
	var thumb = CircleElement.new("thumb", {
		"cx": 0, "cy": 0, "r": R,
		"fill": Color.WHITE, "stroke": Color("#d1d5db"), "stroke_width": 1.5,
	})
	thumb.transform = Transform2D(0, Vector2(p_state.value, 0))
	thumb.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.vary(p_state, [["value"]], {
			"constraint": func(s: Dictionary):
				var v = s.value
				return [0.0 - v, v - W],
		})
	group.add_child(thumb)

	# Value readout
	var readout = TextElement.new("readout", {
		"text": str(int(round(p_state.value))),
		"x": p_state.value, "y": 28,
		"font_size": 13, "fill": Color("#374151"),
		"text_anchor": "middle", "dominant_baseline": "central",
	})
	group.add_child(readout)

	return group
