extends Node2D

## Ported from upstream Dragology demo: emerge-from.

var controller: DragController = null

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"right": false}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var right = bool(p_state.get("right", false))

	var dot = GroupElement.new("dot")
	dot.transform = Transform2D(0, Vector2(200.0 if right else 100.0, 20.0))
	dot.add_child(CircleElement.new("dot-circle", {"cx":0.0,"cy":0.0,"r":14.0,"fill":Color("#7cb3f0"),"stroke":Color("#4a90d9"),"stroke_width":2.0}))
	dot.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.between([DragSpecBuilder.fixed({"right": false}), DragSpecBuilder.fixed({"right": true})])
	root.add_child(dot)

	if right:
		var dot2 = GroupElement.new("dot2")
		dot2.transform = Transform2D(0, Vector2(200.0, 100.0))
		dot2.props["dragologyEmergeFrom"] = "dot"
		dot2.add_child(CircleElement.new("dot2-circle", {"cx":0.0,"cy":0.0,"r":14.0,"fill":Color("#f0a07c"),"stroke":Color("#d9824a"),"stroke_width":2.0}))
		root.add_child(dot2)
	return root
