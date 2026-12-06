extends Node2D

## Ported from upstream Dragology demo: bezier.

var controller: DragController = null

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {
		"p0":{"x":50.0,"y":50.0},
		"p1":{"x":200.0,"y":50.0},
		"p2":{"x":100.0,"y":200.0},
		"p3":{"x":300.0,"y":200.0},
	}
	controller.draggable = _render_draggable
	add_child(controller)

func _pt(s: Dictionary, key: String) -> Vector2:
	var p: Dictionary = s.get(key, {})
	return Vector2(float(p.get("x",0.0)), float(p.get("y",0.0)))

func _eval_bezier(s: Dictionary, t: float) -> Vector2:
	var p0=_pt(s,"p0"); var p1=_pt(s,"p1"); var p2=_pt(s,"p2"); var p3=_pt(s,"p3")
	var mt = 1.0 - t
	var mt2 = mt*mt; var mt3 = mt2*mt
	var t2 = t*t; var t3 = t2*t
	return p0*mt3 + p1*(3.0*mt2*t) + p2*(3.0*mt*t2) + p3*t3

func _bezier_path(s: Dictionary) -> String:
	var p0=_pt(s,"p0"); var p1=_pt(s,"p1"); var p2=_pt(s,"p2"); var p3=_pt(s,"p3")
	return "M %s %s C %s %s, %s %s, %s %s" % [p0.x,p0.y,p1.x,p1.y,p2.x,p2.y,p3.x,p3.y]

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var p0=_pt(p_state,"p0"); var p1=_pt(p_state,"p1"); var p2=_pt(p_state,"p2"); var p3=_pt(p_state,"p3")

	root.add_child(LineElement.new("l01", {"x1":p0.x,"y1":p0.y,"x2":p1.x,"y2":p1.y,"stroke":Color("#cccccc"),"stroke_width":1.0}))
	root.add_child(LineElement.new("l32", {"x1":p3.x,"y1":p3.y,"x2":p2.x,"y2":p2.y,"stroke":Color("#cccccc"),"stroke_width":1.0}))
	root.add_child(PathElement.new("curve", {"d": _bezier_path(p_state), "fill": Color.TRANSPARENT, "stroke": Color("#1e40af"), "stroke_width": 6.0}))

	for i in range(9):
		var t = float(i+1) / 10.0
		var pt = _eval_bezier(p_state, t)
		var is_dragged = p_dragged_id == ("curve-t-%s" % t)
		var h = CircleElement.new("curve-t-%s" % t, {"cx":0.0,"cy":0.0,"r":8.0 if is_dragged else 12.0,"fill":Color(0.145,0.388,0.921,0.3) if is_dragged else Color.TRANSPARENT})
		h.transform = Transform2D(0, pt)
		var tval = t
		h.drag_spec_callback = func() -> DragSpec:
			return DragSpecBuilder.vary(p_state.duplicate(true), [["p1","x"],["p1","y"],["p2","x"],["p2","y"]], {
				"pin": func(s): return [float(s["p2"]["x"]) - float(s["p1"]["x"]), float(s["p2"]["y"]) - float(s["p1"]["y"])]
			})
		root.add_child(h)

	var c1 = CircleElement.new("control-p1", {"cx":0.0,"cy":0.0,"r":8.0,"fill":Color("#f59e0b") if p_dragged_id=="control-p1" else Color("#fbbf24"),"stroke":Color("#92400e"),"stroke_width":2.0})
	c1.transform = Transform2D(0, p1)
	c1.drag_spec_callback = func() -> DragSpec: return DragSpecBuilder.vary(p_state.duplicate(true), [["p1","x"],["p1","y"]])
	root.add_child(c1)
	var c2 = CircleElement.new("control-p2", {"cx":0.0,"cy":0.0,"r":8.0,"fill":Color("#f59e0b") if p_dragged_id=="control-p2" else Color("#fbbf24"),"stroke":Color("#92400e"),"stroke_width":2.0})
	c2.transform = Transform2D(0, p2)
	c2.drag_spec_callback = func() -> DragSpec: return DragSpecBuilder.vary(p_state.duplicate(true), [["p2","x"],["p2","y"]])
	root.add_child(c2)

	var e0 = CircleElement.new("endpoint-p0", {"cx":0.0,"cy":0.0,"r":12.0,"fill":Color("#dc2626") if p_dragged_id=="endpoint-p0" else Color("#ef4444"),"stroke":Color("#7f1d1d"),"stroke_width":2.0})
	e0.transform = Transform2D(0, p0)
	e0.drag_spec_callback = func() -> DragSpec: return DragSpecBuilder.vary(p_state.duplicate(true), [["p0","x"],["p0","y"]])
	root.add_child(e0)
	var e3 = CircleElement.new("endpoint-p3", {"cx":0.0,"cy":0.0,"r":12.0,"fill":Color("#dc2626") if p_dragged_id=="endpoint-p3" else Color("#ef4444"),"stroke":Color("#7f1d1d"),"stroke_width":2.0})
	e3.transform = Transform2D(0, p3)
	e3.drag_spec_callback = func() -> DragSpec: return DragSpecBuilder.vary(p_state.duplicate(true), [["p3","x"],["p3","y"]])
	root.add_child(e3)

	for item in [["P0",p0,-17.0],["P1",p1,-13.0],["P2",p2,-13.0],["P3",p3,-17.0]]:
		root.add_child(TextElement.new("label-"+item[0], {"text":item[0],"x":item[1].x,"y":item[1].y+item[2],"font_size":12,"fill":Color("#666666"),"text_anchor":"middle"}))
	return root
