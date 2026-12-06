extends Node2D

## Ported from upstream Dragology demo: spinny.

var controller: DragController = null

const TILE_SIZE = 50.0
const RADIUS = 100.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"perm": ["A", "B", "C", "D"]}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.transform = Transform2D(0, Vector2(130, 130))
	root.add_child(CircleElement.new("ring", {
		"cx": 0.0, "cy": 0.0, "r": RADIUS, "fill": Color.TRANSPARENT,
		"stroke": Color("#eeeeee"), "stroke_width": 8.0,
	}))
	var perm: Array = p_state.get("perm", ["A","B","C","D"]).duplicate()
	for i in range(perm.size()):
		var label = str(perm[i])
		var angle_deg = (float(i) / float(perm.size())) * 360.0 + 180.0
		var g = GroupElement.new(label)
		g.transform = Transform2D(deg_to_rad(angle_deg), Vector2.ZERO) * Transform2D(0, Vector2(RADIUS, 0)) * Transform2D(deg_to_rad(-angle_deg), Vector2.ZERO)
		g.props["dragologyZIndex"] = 1
		g.add_child(CircleElement.new("c-" + label, {"cx": 0.0, "cy": 0.0, "r": TILE_SIZE / 2.0, "fill": Color.WHITE, "stroke": Color.BLACK, "stroke_width": 2.0}))
		g.add_child(TextElement.new("t-" + label, {"text": label, "x": 0.0, "y": 5.0, "font_size": 14, "fill": Color.BLACK, "text_anchor": "middle"}))
		g.drag_spec_callback = func() -> DragSpec:
			var state1 = {"perm": perm.duplicate()}
			var first = state1["perm"].pop_front()
			state1["perm"].push_back(first)
			var state2 = {"perm": perm.duplicate()}
			var last = state2["perm"].pop_back()
			state2["perm"].push_front(last)
			return DragSpecBuilder.closest([
				DragSpecBuilder.between([p_state.duplicate(true), state1]),
				DragSpecBuilder.between([p_state.duplicate(true), state2]),
			]).with_snap_radius(10, {"chain": true})
		root.add_child(g)
	return root
