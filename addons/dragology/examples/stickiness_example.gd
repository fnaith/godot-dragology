extends Node2D

## Ported from upstream Dragology demo: stickiness.
## Adaptation: fixed stickiness value (no UI selector).

var controller: DragController = null

const POSITIONS = [Vector2(30, 50), Vector2(130, 50), Vector2(230, 50)]
const SIZE = 40.0
const STICKINESS = 30.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"pos": 0}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	for i in range(POSITIONS.size()):
		var pos = POSITIONS[i]
		root.add_child(RectElement.new("slot-%d" % i, {
			"x": pos.x, "y": pos.y, "width": SIZE, "height": SIZE,
			"rx": 6.0, "ry": 6.0, "fill": Color.TRANSPARENT, "stroke": Color("#cbd5e1"), "stroke_width": 1.0,
		}))
	var idx = int(p_state.get("pos", 0))
	var knob = RectElement.new("dot", {
		"x": 0.0, "y": 0.0, "width": SIZE, "height": SIZE,
		"rx": 6.0, "ry": 6.0, "fill": Color("#4a90d9"), "stroke": Color("#2f6aa8"), "stroke_width": 1.0,
	})
	knob.transform = Transform2D(0, POSITIONS[clampi(idx,0,2)])
	knob.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.closest([
			DragSpecBuilder.fixed({"pos": 0}),
			DragSpecBuilder.fixed({"pos": 1}),
			DragSpecBuilder.fixed({"pos": 2}),
		], {"stickiness": STICKINESS})
	root.add_child(knob)
	return root
