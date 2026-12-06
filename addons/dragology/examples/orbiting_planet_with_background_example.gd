extends Node2D

## Ported from upstream Dragology demo: orbiting-planet-with-background.

var controller: DragController = null

const STARS = [
	{"x": 100.0, "y": 150.0, "color": Color("#e8b730"), "label": "A"},
	{"x": 300.0, "y": 100.0, "color": Color("#e05050"), "label": "B"},
	{"x": 250.0, "y": 280.0, "color": Color("#4080e0"), "label": "C"},
]
const ORBIT_RADIUS = 60.0
const STAR_RADIUS = 14.0
const PLANET_RADIUS = 8.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"mode": "orbiting", "currentStar": 0, "angle": 0.0}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var mode = str(p_state.get("mode", "orbiting"))
	var star_idx = int(p_state.get("currentStar", 0))
	var star = STARS[clampi(star_idx, 0, STARS.size()-1)]
	var angle = float(p_state.get("angle", 0.0))
	var planet_pos = Vector2(float(star["x"]), float(star["y"])) + Vector2.from_angle(angle) * ORBIT_RADIUS if mode == "orbiting" else Vector2(float(p_state.get("x", 0.0)), float(p_state.get("y", 0.0)))

	for s in STARS:
		root.add_child(CircleElement.new("", {"cx": s["x"], "cy": s["y"], "r": ORBIT_RADIUS, "fill": Color.TRANSPARENT, "stroke": Color("#c0c0c0"), "stroke_width": 1.0}))
	for s in STARS:
		var g = GroupElement.new("")
		g.transform = Transform2D(0, Vector2(float(s["x"]), float(s["y"])))
		g.add_child(CircleElement.new("", {"cx": 0.0, "cy": 0.0, "r": STAR_RADIUS, "fill": s["color"]}))
		g.add_child(TextElement.new("", {"text": str(s["label"]), "x": 0.0, "y": 4.0, "font_size": 12, "fill": Color.WHITE, "text_anchor": "middle"}))
		root.add_child(g)

	var planet = GroupElement.new("planet")
	planet.transform = Transform2D(0, planet_pos)
	planet.props["dragologyZIndex"] = 1
	planet.add_child(CircleElement.new("planet-dot", {"cx": 0.0, "cy": 0.0, "r": PLANET_RADIUS, "fill": Color("#888888") if mode == "free" else Color("#333333"), "stroke": Color("#666666"), "stroke_width": 1.0}))
	planet.drag_spec_callback = func() -> DragSpec:
		var a = angle
		var specs = []
		for i in range(STARS.size()):
			specs.append(DragSpecBuilder.vary({"mode": "orbiting", "currentStar": i, "angle": a}, [["angle"]]))
		return DragSpecBuilder.closest(specs).when_far(
			DragSpecBuilder.vary({"mode": "free", "x": planet_pos.x, "y": planet_pos.y}, [["x"], ["y"]]),
			{"gap": 50.0}
		)
	root.add_child(planet)
	return root
