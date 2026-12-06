extends Node2D

## Ported from upstream Dragology demo: point-in-circle.

var controller: DragController = null

const CENTER = Vector2(150, 150)
const RADIUS = 100.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"x": 150.0, "y": 150.0}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")

	root.add_child(CircleElement.new("boundary", {
		"cx": CENTER.x, "cy": CENTER.y, "r": RADIUS,
		"fill": Color.TRANSPARENT, "stroke": Color("#cccccc"), "stroke_width": 2.0,
	}))

	var p = Vector2(float(p_state.get("x", CENTER.x)), float(p_state.get("y", CENTER.y)))
	var point = CircleElement.new("point", {
		"cx": 0.0, "cy": 0.0, "r": 14.0, "fill": Color.BLACK,
	})
	point.transform = Transform2D(0, p)
	point.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.vary(p_state.duplicate(true), [["x"], ["y"]], {
			"constraint": func(s):
				var d = Vector2(float(s.get("x", 0.0)), float(s.get("y", 0.0))) - CENTER
				return [d.length_squared() - RADIUS * RADIUS],
		})
	root.add_child(point)
	return root
