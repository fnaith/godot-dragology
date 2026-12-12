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
	var vi = clampi(int(p_state.get("posIndex",0)), 0, POS.size()-1)
	var cur = POS[vi]
	# guide bar: from triangle center to the active vertex
	var center = (POS[0] + POS[1] + POS[2]) / 3.0
	var o = float(SIZE) / 2.0
	root.add_child(LineElement.new("guide", {"x1":center.x+o,"y1":center.y+o,"x2":cur.x+o,"y2":cur.y+o,"stroke":Color("#cbd5e1"),"stroke_width":6.0}))
	var sq = RectElement.new("switch",{"x":0.0,"y":0.0,"width":SIZE,"height":SIZE,"rx":4.0,"ry":4.0,"fill":Color.BLACK})
	sq.transform = Transform2D(0,cur)
	sq.drag_spec_callback = func() -> DragSpec:
		# upstream closest equivalent: glide toward nearest vertex, clamped to hull edges in core.
		# clamp_to_edge keeps the square on triangle edges (never interior) with natural grab feel.
		var states = []
		for i in range(POS.size()):
			states.append(DragSpecBuilder.fixed({"posIndex": i}))
		return DragSpecBuilder.between(states, {"edge_lock": true})
	root.add_child(sq)
	return root
