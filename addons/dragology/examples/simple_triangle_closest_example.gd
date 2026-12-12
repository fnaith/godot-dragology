extends Node2D
## Ported from upstream Dragology demo: simple-triangle (d.closest mode).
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
	# guide bar: from triangle center to the active vertex (upstream: CENTER->POSITIONS[posIndex], stroke #cbd5e1 width 6)
	var center = (POS[0] + POS[1] + POS[2]) / 3.0
	var o = float(SIZE) / 2.0
	root.add_child(LineElement.new("guide", {"x1":center.x+o,"y1":center.y+o,"x2":cur.x+o,"y2":cur.y+o,"stroke":Color("#cbd5e1"),"stroke_width":6.0}))
	var sq = RectElement.new("switch",{"x":0.0,"y":0.0,"width":SIZE,"height":SIZE,"rx":4.0,"ry":4.0,"fill":Color.BLACK})
	sq.transform = Transform2D(0,cur)
	sq.drag_spec_callback = func() -> DragSpec:
		var specs=[]; for i in range(POS.size()): specs.append(DragSpecBuilder.fixed({"posIndex":i}))
		# smooth glide toward the nearest vertex, with snap so it settles on vertices
		return DragSpecBuilder.between(specs).with_snap_radius(6.0)
	root.add_child(sq)
	return root
