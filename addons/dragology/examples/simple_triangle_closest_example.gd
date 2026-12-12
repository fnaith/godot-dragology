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
		# smooth glide along the nearest edge (grab-point triangle); never enters interior
		var off = Vector2(SIZE / 2.0, SIZE / 2.0)
		return DragSpecBuilder.between(specs).change_frame(func(frame):
			var ptr = frame.pointer
			var best = ptr
			var best_d = INF
			for i in range(POS.size()):
				var a: Vector2 = POS[i] + off
				var b: Vector2 = POS[(i + 1) % POS.size()] + off
				var ab = b - a
				var len2 = ab.length_squared()
				if len2 < 0.0001:
					continue
				var t = clampf((ptr - a).dot(ab) / len2, 0.0, 1.0)
				var proj = a + ab * t
				var d = ptr.distance_squared_to(proj)
				if d < best_d:
					best_d = d
					best = proj
			return {"pointer": best}
		)
	root.add_child(sq)
	return root
