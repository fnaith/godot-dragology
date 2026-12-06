extends Node2D

## Ported from upstream Dragology demo: magnetic-targets.

var controller: DragController = null

const TARGETS = [
	{"x": 90.0, "y": 140.0, "strength": 0.6, "color": "#95a5a6"},
	{"x": 210.0, "y": 55.0, "strength": 1.0, "color": "#c0392b"},
	{"x": 350.0, "y": 140.0, "strength": 2.5, "color": "#2980b9"},
]
const TARGET_R = 18.0
const HALO_BASE = 55.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"current": 1}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var cur = TARGETS[int(p_state.get("current", 0))]
	for i in range(TARGETS.size()):
		var t = TARGETS[i]
		var g = GroupElement.new("target-%d" % i)
		g.transform = Transform2D(0, Vector2(t["x"], t["y"]))
		g.add_child(CircleElement.new("halo-fill-%d" % i, {"cx":0.0,"cy":0.0,"r":HALO_BASE/float(t["strength"]),"fill":Color(str(t["color"])), "opacity":0.06}))
		g.add_child(CircleElement.new("halo-%d" % i, {"cx":0.0,"cy":0.0,"r":HALO_BASE/float(t["strength"]),"fill":Color.TRANSPARENT,"stroke":Color(str(t["color"])),"stroke_width":1.0,"opacity":0.35}))
		g.add_child(CircleElement.new("dot-%d" % i, {"cx":0.0,"cy":0.0,"r":TARGET_R,"fill":Color(str(t["color"])),"opacity":0.6}))
		g.add_child(TextElement.new("label-%d" % i, {"text":"?%.1f" % float(t["strength"]),"x":0.0,"y":TARGET_R+14.0,"font_size":11,"fill":Color("#555555"),"text_anchor":"middle"}))
		root.add_child(g)

	var puck = CircleElement.new("puck", {"cx":0.0,"cy":0.0,"r":12.0,"fill":Color("#333333"),"stroke":Color.WHITE,"stroke_width":2.0})
	puck.transform = Transform2D(0, Vector2(float(cur["x"]), float(cur["y"])))
	puck.props["dragologyZIndex"] = 2
	puck.drag_spec_callback = func() -> DragSpec:
		var specs = []
		for i in range(TARGETS.size()):
			var t = TARGETS[i]
			specs.append(DragSpecBuilder.fixed({"current": i}).change_gap(func(dist): return float(dist) * float(t["strength"])))
		return DragSpecBuilder.closest(specs)
	root.add_child(puck)
	return root
