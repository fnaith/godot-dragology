extends Node2D
## Ported from upstream Dragology demo: simple-triangle (between.withFloating mode).
var controller: DragController = null
const POS = [Vector2(10,10), Vector2(100,10), Vector2(55,90)]
const SIZE = 40.0
func _ready() -> void:
	controller = DragController.new(); controller.initial_state = {"posIndex":0}; controller.draggable = _render_draggable; add_child(controller)
func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	for i in range(POS.size()):
		var p = POS[i]
		root.add_child(RectElement.new("bg-%d" % i,{"x":p.x,"y":p.y,"width":SIZE,"height":SIZE,"rx":4.0,"ry":4.0,"fill":Color.TRANSPARENT,"stroke":Color("#cbd5e1"),"stroke_width":1.0}))
	var cur = POS[int(p_state.get("posIndex",0))]
	var sq = RectElement.new("switch",{"x":0.0,"y":0.0,"width":SIZE,"height":SIZE,"rx":4.0,"ry":4.0,"fill":Color("#4a90d9"),"stroke":Color("#2f6aa8"),"stroke_width":1.0})
	sq.transform = Transform2D(0,cur)
	sq.drag_spec_callback = func() -> DragSpec:
		var specs=[]; for i in range(POS.size()): specs.append(DragSpecBuilder.fixed({"posIndex":i}))
		return DragSpecBuilder.between(specs).with_floating()
	root.add_child(sq)
	return root
