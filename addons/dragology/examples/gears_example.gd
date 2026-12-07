extends Node2D

## Ported from upstream Dragology demo: gears.

var controller: DragController = null

const W = 500.0
const H = 360.0
const TOOTH_MOD = 12.0
const MESH_TOL = 2.5

func _gear_radius(teeth: int) -> float:
	return (float(teeth) * TOOTH_MOD) / (2.0 * PI)

func _build_initial() -> Dictionary:
	var teeth_list = [22,14,28,18,12]
	var palette = ["#e74c3c","#f39c12","#27ae60","#3498db","#9b59b6"]
	var hubs = ["#c0392b","#d35400","#1e8449","#21618c","#6c3483"]
	var gears = {}
	var prev = Vector2(140, H/2.0)
	var prev_r = _gear_radius(teeth_list[0])
	for i in range(teeth_list.size()):
		var id = "gear-%d" % i
		var r = _gear_radius(teeth_list[i])
		var pos = prev if i == 0 else prev + Vector2(prev_r + r, 0).rotated(-0.4 if i % 2 == 0 else 0.4)
		gears[id] = {"id":id,"x":pos.x,"y":pos.y,"angle":0.0,"teeth":teeth_list[i],"color":palette[i],"hub":hubs[i]}
		prev = pos
		prev_r = r
	return _propagate_angles_absolute({"gears":gears}, "gear-0")

func _propagate_angles_absolute(state: Dictionary, from_id: String) -> Dictionary:
	var ns = state.duplicate(true)
	var gears = (ns.get("gears",{}) as Dictionary).duplicate(true)
	for k in gears.keys(): gears[k] = (gears[k] as Dictionary).duplicate(true)
	ns["gears"] = gears
	if not gears.has(from_id): return ns
	var visited = {from_id: true}
	var queue = [from_id]
	while queue.size() > 0:
		var pid = queue.pop_front()
		var p: Dictionary = gears[pid]
		var pR = _gear_radius(int(p["teeth"]))
		for cid in gears.keys():
			if visited.has(cid): continue
			var c: Dictionary = gears[cid]
			var cR = _gear_radius(int(c["teeth"]))
			var dist = Vector2(float(p["x"]),float(p["y"])).distance_to(Vector2(float(c["x"]),float(c["y"])))
			if absf(dist - (pR + cR)) < MESH_TOL:
				var alpha = rad_to_deg(atan2(float(c["y"])-float(p["y"]), float(c["x"])-float(p["x"])))
				c["angle"] = alpha + 180.0 - 180.0/float(c["teeth"]) - (float(p["angle"]) - alpha) * (float(p["teeth"]) / float(c["teeth"]))
				visited[cid] = true
				queue.append(cid)
	return ns

func _propagate_angle_delta(initial: Dictionary, current: Dictionary, from_id: String) -> Dictionary:
	var ns = current.duplicate(true)
	var gears = (ns.get("gears",{}) as Dictionary).duplicate(true)
	for k in gears.keys(): gears[k] = (gears[k] as Dictionary).duplicate(true)
	ns["gears"] = gears
	var init_gears: Dictionary = initial.get("gears", {})
	if not gears.has(from_id) or not init_gears.has(from_id): return ns
	var delta = float(gears[from_id]["angle"]) - float((init_gears[from_id] as Dictionary)["angle"])
	if delta == 0.0: return ns
	var visited = {from_id: true}
	var queue = [{"id": from_id, "ratio": 1.0}]
	while queue.size() > 0:
		var item = queue.pop_front()
		var id = str(item["id"]); var ratio = float(item["ratio"])
		var p: Dictionary = gears[id]
		var pR = _gear_radius(int(p["teeth"]))
		for cid in gears.keys():
			if visited.has(cid): continue
			var c: Dictionary = gears[cid]
			var dist = Vector2(float(p["x"]),float(p["y"])).distance_to(Vector2(float(c["x"]),float(c["y"])))
			if absf(dist - (pR + _gear_radius(int(c["teeth"])))) < MESH_TOL:
				var child_ratio = -ratio * (float(p["teeth"]) / float(c["teeth"]))
				c["angle"] = float((init_gears[cid] as Dictionary)["angle"]) + delta * child_ratio
				visited[cid] = true
				queue.append({"id": cid, "ratio": child_ratio})
	return ns

func _dock_constraint(state: Dictionary, idA: String, idB: String) -> Array:
	var gears: Dictionary = state.get("gears", {})
	var a: Dictionary = gears.get(idA, {})
	var b: Dictionary = gears.get(idB, {})
	var dock_dist = _gear_radius(int(a.get("teeth",1))) + _gear_radius(int(b.get("teeth",1)))
	var pa = Vector2(float(a.get("x",0)), float(a.get("y",0)))
	var pb = Vector2(float(b.get("x",0)), float(b.get("y",0)))
	var alpha = rad_to_deg(atan2(pb.y-pa.y, pb.x-pa.x))
	var out = []
	out.append_array(DragSpecBuilder.equal(pa.distance_to(pb), dock_dist))
	out.append_array(DragSpecBuilder.equal((float(a.get("angle",0.0)) - alpha) * float(a.get("teeth",1)) + (float(b.get("angle",0.0)) - (alpha + 180.0)) * float(b.get("teeth",1)), -180.0))
	return out

func _gear_shape(gear: Dictionary) -> GroupElement:
	var g = GroupElement.new("shape-" + str(gear.get("id","")))
	var r = _gear_radius(int(gear.get("teeth",12)))
	var r_outer = r + 4.0
	var r_inner = r - 4.0
	var teeth = int(gear.get("teeth",12))
	var tip = 0.35; var gap = 0.35; var flank = (1.0 - tip - gap) / 2.0
	var pts = PackedVector2Array()
	for t in range(teeth):
		var a0 = ((float(t) + (-tip/2.0 - flank)) / float(teeth)) * TAU
		var a1 = ((float(t) + (-tip/2.0)) / float(teeth)) * TAU
		var a2 = ((float(t) + (tip/2.0)) / float(teeth)) * TAU
		var a3 = ((float(t) + (tip/2.0 + flank)) / float(teeth)) * TAU
		pts.append(Vector2(r_inner*cos(a0), r_inner*sin(a0)))
		pts.append(Vector2(r_outer*cos(a1), r_outer*sin(a1)))
		pts.append(Vector2(r_outer*cos(a2), r_outer*sin(a2)))
		pts.append(Vector2(r_inner*cos(a3), r_inner*sin(a3)))
	g.add_child(PolygonElement.new("poly-" + str(gear.get("id","")), {"points": pts, "fill": Color(str(gear.get("color","#888"))), "stroke": Color("#222222"), "stroke_width": 1.2}))
	g.add_child(CircleElement.new("hubc-" + str(gear.get("id","")), {"cx":0.0,"cy":0.0,"r":r*0.45,"fill":Color(str(gear.get("hub","#555"))),"stroke":Color("#222222"),"stroke_width":1.0}))
	g.add_child(RectElement.new("slot-" + str(gear.get("id","")), {"x":-2.0,"y":-r*0.45,"width":4.0,"height":r*0.45 + r - 4.0,"fill":Color("#222222"),"opacity":0.7}))
	return g

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _build_initial()
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_R and controller != null:
		controller.state = _build_initial()

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("hint", {"text":"drag body=rotate, drag hub=move+mesh (R=reset)", "x":10.0,"y":16.0,"font_size":11,"fill":Color("#6b7280")}))
	var gears: Dictionary = p_state.get("gears", {})
	var ids = gears.keys()
	for id in ids:
		var gear: Dictionary = gears[id]
		var gg = GroupElement.new(str(id))
		gg.transform = Transform2D(deg_to_rad(float(gear.get("angle",0.0))), Vector2(float(gear.get("x",0.0)), float(gear.get("y",0.0))))
		gg.drag_spec_callback = func() -> DragSpec:
			return DragSpecBuilder.vary(p_state.duplicate(true), [["gears", str(id), "angle"]]).during(func(s): return _propagate_angle_delta(p_state, s, str(id)))
		# visible gear shape (always show in this port)
		var shape = _gear_shape(gear)
		gg.add_child(shape)
		var hub_r = maxf(10.0, _gear_radius(int(gear.get("teeth",12))) * 0.32)
		gg.add_child(TextElement.new("teeth-" + str(id), {"text":str(int(gear.get("teeth",0))), "x":0.0, "y":4.0, "font_size":10, "fill":Color.WHITE, "text_anchor":"middle"}))
		var hub = CircleElement.new("hub-" + str(id), {"cx":0.0,"cy":0.0,"r":hub_r,"fill":Color(1,1,1,0.15), "stroke":Color("#ffffff"), "stroke_width":1.0})
		hub.props["dragologyZIndex"] = 2 if p_dragged_id == ("hub-" + str(id)) else 1
		hub.drag_spec_callback = func() -> DragSpec:
			var other_ids = []
			for oid in ids:
				if str(oid) != str(id): other_ids.append(str(oid))
			var dock_branches = []
			for oid in other_ids:
				dock_branches.append(DragSpecBuilder.vary(p_state.duplicate(true), [["gears", str(id), "x"], ["gears", str(id), "y"], ["gears", str(id), "angle"]], {"constraint": func(s): return _dock_constraint(s, str(id), str(oid))}))
			return DragSpecBuilder.closest(dock_branches).when_far(DragSpecBuilder.vary(p_state.duplicate(true), [["gears", str(id), "x"], ["gears", str(id), "y"]]), {"gap": 10.0}).with_floating().with_init_context({"anchorPos": Vector2.ZERO})
		gg.add_child(hub)
		root.add_child(gg)
	return root
