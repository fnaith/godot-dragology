extends Node2D

## Ported from upstream Dragology demo: lock-past (default lockPast=20).

var controller: DragController = null

const HUB = Vector2(150, 130)
const SPOKE_LENGTH = 110.0
const ANGLES = [0.0, 30.0, 60.0, 150.0, 240.0]
const LOCK_PAST = 20.0

func _leaves() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for a in ANGLES:
		out.append(HUB + Vector2.from_angle(deg_to_rad(a)) * SPOKE_LENGTH)
	return out

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"at": null}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var leaves = _leaves()
	for leaf in leaves:
		root.add_child(LineElement.new("", {"x1": HUB.x, "y1": HUB.y, "x2": leaf.x, "y2": leaf.y, "stroke": Color("#cbd5e1"), "stroke_width": 2.0}))
		root.add_child(CircleElement.new("", {"cx": leaf.x, "cy": leaf.y, "r": 14.0, "fill": Color.TRANSPARENT, "stroke": Color("#cbd5e1"), "stroke_width": 1.0}))
	root.add_child(CircleElement.new("", {"cx": HUB.x, "cy": HUB.y, "r": 14.0, "fill": Color.TRANSPARENT, "stroke": Color("#cbd5e1"), "stroke_width": 1.0}))

	var at = p_state.get("at", null)
	var pos = HUB if at == null else leaves[int(at)]
	var dot = CircleElement.new("dot", {"cx": 0.0, "cy": 0.0, "r": 12.0, "fill": Color("#3b82f6")})
	dot.transform = Transform2D(0, pos)
	dot.drag_spec_callback = func() -> DragSpec:
		if at == null:
			var specs = []
			for i in range(leaves.size()):
				specs.append(DragSpecBuilder.between([{"at": null}, {"at": i}]))
			return DragSpecBuilder.closest(specs, {"lockPast": LOCK_PAST}).with_chaining()
		return DragSpecBuilder.between([{"at": at}, {"at": null}]).with_chaining()
	root.add_child(dot)
	return root
