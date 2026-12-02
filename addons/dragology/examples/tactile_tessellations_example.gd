extends Node2D

## Ported/adapted from upstream Dragology demo: tactile-tessellations.
## Stress type: polygon snap, z-index, palette spawn, trash drop.

var controller: DragController = null

const SIDE = 50.0
const OVERLAP_EPSILON = 2.0
const PALETTE_W = 480.0
const PALETTE_H = 150.0
const PALETTE_BASELINE = 135.0

const SHAPES_DEF = [
	{"n": 3, "x": 50.0},
	{"n": 4, "x": 140.0},
	{"n": 6, "x": 245.0},
	{"n": 8, "x": 370.0},
]

var _next_id := 1

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"shapes": []}
	controller.draggable = _render_draggable
	add_child(controller)

func _shape_vertices(n: int) -> PackedVector2Array:
	var r = SIDE / (2.0 * sin(PI / float(n)))
	var pts = PackedVector2Array()
	for i in range(n):
		var angle_deg = (360.0 * (float(i) - 0.5)) / float(n) + 90.0
		var a = deg_to_rad(angle_deg)
		pts.append(Vector2(cos(a) * r, sin(a) * r))
	return pts

func _world_verts(kind_n: int, pos: Vector2, rot_deg: float) -> PackedVector2Array:
	var local = _shape_vertices(kind_n)
	var out = PackedVector2Array()
	var rot = deg_to_rad(rot_deg)
	for v in local:
		out.append(v.rotated(rot) + pos)
	return out

func _world_edges(kind_n: int, pos: Vector2, rot_deg: float) -> Array:
	var verts = _world_verts(kind_n, pos, rot_deg)
	var edges = []
	for i in range(verts.size()):
		edges.append({"a": verts[i], "b": verts[(i + 1) % verts.size()]})
	return edges

func _edge_mid(e: Dictionary) -> Vector2:
	var a: Vector2 = e["a"]
	var b: Vector2 = e["b"]
	return (a + b) * 0.5

func _edge_dir(e: Dictionary) -> Vector2:
	var a: Vector2 = e["a"]
	var b: Vector2 = e["b"]
	return (b - a).normalized()

func _edge_len(e: Dictionary) -> float:
	var a: Vector2 = e["a"]
	var b: Vector2 = e["b"]
	return a.distance_to(b)

func _get_axes(verts: PackedVector2Array) -> Array:
	var axes = []
	for i in range(verts.size()):
		var nxt = verts[(i + 1) % verts.size()]
		var edge = nxt - verts[i]
		axes.append(Vector2(-edge.y, edge.x).normalized())
	return axes

func _project(verts: PackedVector2Array, axis: Vector2) -> Array:
	var min_v = INF
	var max_v = -INF
	for v in verts:
		var d = v.dot(axis)
		min_v = minf(min_v, d)
		max_v = maxf(max_v, d)
	return [min_v, max_v]

func _polygons_overlap(a: PackedVector2Array, b: PackedVector2Array, eps: float) -> bool:
	var axes = _get_axes(a)
	axes.append_array(_get_axes(b))
	for axis in axes:
		var pa = _project(a, axis)
		var pb = _project(b, axis)
		if float(pa[1]) - eps <= float(pb[0]) or float(pb[1]) - eps <= float(pa[0]):
			return false
	return true

func _overlaps_any(kind_n: int, pos: Vector2, rot_deg: float, shapes: Array, exclude_id: String) -> bool:
	var new_verts = _world_verts(kind_n, pos, rot_deg)
	for s in shapes:
		if str(s.get("id","")) == exclude_id:
			continue
		var ev = _world_verts(int(s.get("kind_n", 3)), Vector2(float(s.get("x",0)), float(s.get("y",0))), float(s.get("rotDeg",0)))
		if _polygons_overlap(new_verts, ev, OVERLAP_EPSILON):
			return true
	return false

func _normalize_angle_rad(r: float) -> float:
	var out = fmod(r + PI, TAU) - PI
	if out < -PI:
		out += TAU
	return out

func _compute_snaps(kind_n: int, shapes: Array, exclude_id: String) -> Array:
	var snaps = []
	var new_edges_at_zero = _world_edges(kind_n, Vector2.ZERO, 0.0)
	for s in shapes:
		if str(s.get("id","")) == exclude_id:
			continue
		var existing_edges = _world_edges(int(s.get("kind_n",3)), Vector2(float(s.get("x",0)), float(s.get("y",0))), float(s.get("rotDeg",0)))
		for existing_edge in existing_edges:
			var e_len = _edge_len(existing_edge)
			var exist_dir = _edge_dir(existing_edge)
			var target_dir = exist_dir * -1.0
			var target_angle = atan2(target_dir.y, target_dir.x)
			var compatible = []
			for ne in new_edges_at_zero:
				if absf(_edge_len(ne) - e_len) <= 0.1:
					compatible.append(ne)
			if compatible.is_empty():
				continue
			# Pick the new edge closest in angle (least rotation needed), per existing edge.
			var best_ne = compatible[0]
			var best_rot = INF
			for ne in compatible:
				var nd = _edge_dir(ne)
				var rot = _normalize_angle_rad(target_angle - atan2(nd.y, nd.x))
				if absf(rot) < absf(best_rot):
					best_rot = rot
					best_ne = ne
			var rot_deg = rad_to_deg(best_rot)
			var a_r: Vector2 = (best_ne["a"] as Vector2).rotated(best_rot)
			var b_r: Vector2 = (best_ne["b"] as Vector2).rotated(best_rot)
			var new_mid = (a_r + b_r) * 0.5
			var exist_mid = _edge_mid(existing_edge)
			var pos = exist_mid - new_mid
			var norm_rot = fmod(rot_deg, 360.0)
			if norm_rot < 0.0:
				norm_rot += 360.0
			if not _overlaps_any(kind_n, pos, norm_rot, shapes, exclude_id):
				snaps.append({"pos": pos, "rotDeg": norm_rot})
	return snaps

func _fill_color(n: int) -> Color:
	match n:
		3: return Color("#fca5a5")
		4: return Color("#93c5fd")
		6: return Color("#86efac")
		8: return Color("#fde68a")
	return Color.WHITE

func _stroke_color(n: int) -> Color:
	match n:
		3: return Color("#ef4444")
		4: return Color("#3b82f6")
		6: return Color("#16a34a")
		8: return Color("#ca8a04")
	return Color.BLACK

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var shapes: Array = p_state.get("shapes", [])

	# Canvas shapes
	for i in range(shapes.size()):
		var s: Dictionary = shapes[i]
		var sid = str(s.get("id",""))
		var kind_n = int(s.get("kind_n", 3))
		var is_dragged = p_dragged_id == ("shape-" + sid)
		var g = GroupElement.new("shape-" + sid)
		g.transform = Transform2D(deg_to_rad(float(s.get("rotDeg", 0.0))), Vector2(float(s.get("x",0.0)), float(s.get("y",0.0))))
		g.props["dragologyZIndex"] = 10 if is_dragged else 1
		var poly = PolygonElement.new("poly-" + sid, {
			"points": _shape_vertices(kind_n),
			"fill": _fill_color(kind_n),
			"stroke": _stroke_color(kind_n),
			"stroke_width": 2.0,
		})
		g.add_child(poly)
		g.drag_spec_callback = func() -> DragSpec:
			return _shape_drag_spec(sid, i, kind_n, p_state)
		root.add_child(g)

	# Trash bin
	var trash = GroupElement.new("trash-bin")
	trash.transform = Transform2D(0, Vector2(540, 10))
	var trash_bg = RectElement.new("trash-bg", {
		"x": 0.0, "y": 0.0, "width": 50.0, "height": 50.0,
		"fill": Color("#ffeeee"), "stroke": Color("#999999"), "stroke_width": 2.0, "rx": 4.0, "ry": 4.0,
	})
	trash.add_child(trash_bg)
	var trash_txt = TextElement.new("trash-txt", {
		"text": "X", "x": 25.0, "y": 30.0, "font_size": 24, "fill": Color("#666666"), "horizontal_align": 1,
	})
	trash.add_child(trash_txt)
	root.add_child(trash)

	# Palette background
	var pal = GroupElement.new("palette")
	var pal_bg = RectElement.new("palette-bg", {
		"x": 0.0, "y": 0.0, "width": PALETTE_W, "height": PALETTE_H,
		"fill": Color("#f9fafb"), "stroke": Color("#e5e7eb"), "stroke_width": 1.0,
	})
	pal.add_child(pal_bg)
	var pal_line = LineElement.new("palette-line", {
		"x1": 0.0, "y1": PALETTE_H, "x2": PALETTE_W, "y2": PALETTE_H,
		"stroke": Color("#e5e7eb"), "stroke_width": 1.0,
	})
	pal.add_child(pal_line)
	var pal_label = TextElement.new("palette-label", {
		"text": "DRAG TO ADD", "x": 10.0, "y": 14.0, "font_size": 9, "fill": Color("#aaaaaa"),
	})
	pal.add_child(pal_label)
	root.add_child(pal)

	# Palette items
	for def in SHAPES_DEF:
		var n = int(def["n"])
		var verts = _shape_vertices(n)
		var bottom = -INF
		for v in verts:
			bottom = maxf(bottom, v.y)
		var py = PALETTE_BASELINE - bottom
		var pg = GroupElement.new("palette-%d" % n)
		pg.transform = Transform2D(0, Vector2(float(def["x"]), py))
		var ppoly = PolygonElement.new("palette-poly-%d" % n, {
			"points": verts,
			"fill": _fill_color(n),
			"stroke": _stroke_color(n),
			"stroke_width": 2.0,
			"opacity": 0.8,
		})
		pg.add_child(ppoly)
		var spawn_x = float(def["x"])
		var spawn_y = py
		pg.drag_spec_callback = func() -> DragSpec:
			var new_id = "s%d" % _next_id
			_next_id += 1
			var new_state = p_state.duplicate(true)
			var new_shapes = []
			for ss in p_state.get("shapes", []):
				new_shapes.append(ss.duplicate(true))
			new_shapes.append({"id": new_id, "kind_n": n, "x": spawn_x, "y": spawn_y, "rotDeg": 0.0})
			new_state["shapes"] = new_shapes
			return DragSpecBuilder.switch_to_state_and_follow(new_state, "shape-" + new_id)
		root.add_child(pg)

	return root

func _shape_drag_spec(sid: String, idx: int, kind_n: int, p_state: Dictionary) -> DragSpec:
	var shapes: Array = p_state.get("shapes", [])
	var snaps = _compute_snaps(kind_n, shapes, sid)
	var snap_specs = []
	for snap in snaps:
		var ns = p_state.duplicate(true)
		var nshapes = []
		for ss in p_state.get("shapes", []):
			nshapes.append(ss.duplicate(true))
		# find current index by id (safer than captured idx)
		var cur_idx = -1
		for j in range(nshapes.size()):
			if str(nshapes[j].get("id","")) == sid:
				cur_idx = j
				break
		if cur_idx < 0:
			continue
		nshapes[cur_idx]["x"] = float(snap["pos"].x)
		nshapes[cur_idx]["y"] = float(snap["pos"].y)
		nshapes[cur_idx]["rotDeg"] = float(snap["rotDeg"])
		ns["shapes"] = nshapes
		snap_specs.append(DragSpecBuilder.fixed(ns))

	var state_without = p_state.duplicate(true)
	var sw_shapes = []
	for ss in p_state.get("shapes", []):
		if str(ss.get("id","")) == sid:
			continue
		sw_shapes.append(ss.duplicate(true))
	state_without["shapes"] = sw_shapes
	snap_specs.append(DragSpecBuilder.drop_target("trash-bg", state_without))

	var vary_spec = DragSpecBuilder.vary(p_state.duplicate(true), [["shapes", idx, "x"], ["shapes", idx, "y"]])
	return DragSpecBuilder.closest(snap_specs).when_far(vary_spec, {"gap": 30.0}).with_init_context({"anchor_pos": Vector2.ZERO}).with_branch_transition(150)
