extends Node2D

## Ported from upstream Dragology demo: point-on-curve.

var controller: DragController = null

const SCALE = 100.0
const A = 1.1
const C = 1.0
var A_PX = A * SCALE
var C_PX = C * SCALE
var CENTER = Vector2(200, 150)
var F1 = Vector2.ZERO
var F2 = Vector2.ZERO

func _ready() -> void:
	F1 = CENTER + Vector2(-C_PX, 0)
	F2 = CENTER + Vector2(C_PX, 0)
	var r0 = sqrt(C_PX * C_PX + A_PX * A_PX)
	controller = DragController.new()
	controller.initial_state = {"x": CENTER.x + r0, "y": CENTER.y}
	controller.draggable = _render_draggable
	add_child(controller)

func _cassini_path(n: int) -> String:
	var parts = []
	for i in range(n):
		var theta = (2.0 * PI * float(i)) / float(n)
		var cos2t = cos(2.0 * theta)
		var sin2t = sin(2.0 * theta)
		var inside = pow(A_PX, 4) - pow(C_PX, 4) * sin2t * sin2t
		var r2 = C_PX * C_PX * cos2t + sqrt(maxf(inside, 0.0))
		if r2 < 0:
			continue
		var r = sqrt(r2)
		var p = CENTER + Vector2(r * cos(theta), r * sin(theta))
		if parts.is_empty():
			parts.append("M%s %s" % [p.x, p.y])
		else:
			parts.append("L%s %s" % [p.x, p.y])
	parts.append("Z")
	return "".join(parts)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(PathElement.new("curve", {"d": _cassini_path(200), "fill": Color.TRANSPARENT, "stroke": Color("#cccccc"), "stroke_width": 2.0}))
	var dot = CircleElement.new("point", {"cx":0.0,"cy":0.0,"r":14.0,"fill":Color.BLACK})
	dot.transform = Transform2D(0, Vector2(float(p_state.get("x",0.0)), float(p_state.get("y",0.0))))
	dot.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.vary(p_state.duplicate(true), [["x"], ["y"]], {
			"constraint": func(s: Dictionary):
				var p = Vector2(float(s.get("x",0.0)), float(s.get("y",0.0)))
				return DragSpecBuilder.equal(p.distance_to(F1) * p.distance_to(F2), A_PX * A_PX)
		})
	root.add_child(dot)
	# foci markers (visual aid)
	root.add_child(CircleElement.new("f1", {"cx":F1.x,"cy":F1.y,"r":3.0,"fill":Color("#999999")}))
	root.add_child(CircleElement.new("f2", {"cx":F2.x,"cy":F2.y,"r":3.0,"fill":Color("#999999")}))
	return root
