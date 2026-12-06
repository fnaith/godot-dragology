extends Node2D

## Ported/adapted from upstream Dragology demo: point-on-circle-via-constraint.
## Adaptation: uses angle parameterization (upstream notes this equivalent alternative)
## because numeric inequality constraints do not express exact equality directly.

var controller: DragController = null

const CENTER = Vector2(150, 150)
const RADIUS = 100.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"angle": 0.0}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(CircleElement.new("boundary", {
		"cx": CENTER.x, "cy": CENTER.y, "r": RADIUS,
		"fill": Color.TRANSPARENT, "stroke": Color("#cccccc"), "stroke_width": 2.0,
	}))
	var angle = float(p_state.get("angle", 0.0))
	var p = CENTER + Vector2.from_angle(angle) * RADIUS
	var point = CircleElement.new("point", {"cx": 0.0, "cy": 0.0, "r": 14.0, "fill": Color.BLACK})
	point.transform = Transform2D(0, p)
	point.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.vary(p_state.duplicate(true), [["angle"]])
	root.add_child(point)
	return root
