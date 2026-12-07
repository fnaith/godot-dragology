extends Node2D

## Ported/adapted from upstream Dragology demo: plane-partition.
## Adaptation: fixed box size (4x4x4), no config/randomize UI, no hints toggle.

var controller: DragController = null
var _next_id := 1

const A = 4
const B = 4
const C = 4
const S = 30.0
var EI = Vector2(sqrt(3.0)/2.0, 0.5) * S
var EJ = Vector2(-sqrt(3.0)/2.0, 0.5) * S
var EK = Vector2(0, -1) * S
const FACE_TOP = Color("#f6d55c")
const FACE_I = Color("#3caea3")
const FACE_J = Color("#ed553b")
const EDGE = Color("#333333")
const SPARE_GAP = 60.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _make_initial_state(false)
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := event as InputEventKey
	if k.keycode == KEY_R:
		controller.state = _make_initial_state(true)
	elif k.keycode == KEY_T:
		controller.state = _make_initial_state(false)

func _new_id() -> String:
	var id = "c%d" % _next_id
	_next_id += 1
	return id

func _heights(state: Dictionary) -> Array:
	var h = []
	for i in range(A):
		var row = []
		for j in range(B):
			row.append(0)
		h.append(row)
	for id in (state.get("cubes", {}) as Dictionary).keys():
		var cube: Dictionary = state["cubes"][id]
		var i = int(cube.get("i",0)); var j = int(cube.get("j",0)); var k = int(cube.get("k",0))
		h[i][j] = maxi(h[i][j], k + 1)
	return h

func _removable_cube_ids(state: Dictionary) -> Array:
	var h = _heights(state)
	var out = []
	for id in (state.get("cubes", {}) as Dictionary).keys():
		var cube: Dictionary = state["cubes"][id]
		var i=int(cube["i"]); var j=int(cube["j"]); var k=int(cube["k"])
		if k == h[i][j] - 1:
			var h_ip1 = h[i+1][j] if i+1 < A else 0
			var h_jp1 = h[i][j+1] if j+1 < B else 0
			if h_ip1 <= k and h_jp1 <= k:
				out.append(str(id))
	return out

func _addable_positions(state: Dictionary) -> Array:
	var h = _heights(state)
	var out = []
	for i in range(A):
		for j in range(B):
			var k = h[i][j]
			var h_im1 = 999 if i-1 < 0 else h[i-1][j]
			var h_jm1 = 999 if j-1 < 0 else h[i][j-1]
			if k < C and h_im1 > k and h_jm1 > k:
				out.append({"i":i,"j":j,"k":k})
	return out

func _make_initial_state(randomize: bool=false) -> Dictionary:
	var state = {"a":A,"b":B,"c":C,"cubes":{}}
	# staircase
	for i in range(A):
		for j in range(B):
			var h = clampi(C + 1 - i - j, 0, C)
			for k in range(h):
				state["cubes"][_new_id()] = {"i":i,"j":j,"k":k}
	if randomize:
		# random walk add/remove
		for step in range(A*B*C*8):
			var count = (state.get("cubes",{}) as Dictionary).size()
			var addable = _addable_positions(state)
			var removable = _removable_cube_ids(state)
			var want_add = randf() < (0.8 if count < (A*B*C)/2 else 0.4)
			if want_add and addable.size() > 0:
				var pos = addable[randi() % addable.size()]
				state["cubes"][_new_id()] = {"i":int(pos["i"]),"j":int(pos["j"]),"k":int(pos["k"])}
			elif (not want_add) and removable.size() > 0:
				var rid = removable[randi() % removable.size()]
				(state["cubes"] as Dictionary).erase(rid)
			elif addable.size() > 0:
				var pos2 = addable[randi() % addable.size()]
				state["cubes"][_new_id()] = {"i":int(pos2["i"]),"j":int(pos2["j"]),"k":int(pos2["k"])}
	return state

func _proj(i: float, j: float, k: float) -> Vector2:
	return EI * i + EJ * j + EK * k

func _lozenge_points(pts: Array) -> PackedVector2Array:
	var out = PackedVector2Array()
	for p in pts:
		out.append(_proj(float(p[0]), float(p[1]), float(p[2])))
	return out

func _layout() -> Dictionary:
	var left = -float(B) * (sqrt(3.0)/2.0) * S
	var right = float(A) * (sqrt(3.0)/2.0) * S
	var top = -float(C) * S
	var bottom = ((float(A) + float(B)) / 2.0) * S
	var margin = 24.0
	var spare_x = right + SPARE_GAP + S
	return {
		"origin": Vector2(margin - left, margin - top),
		"width": spare_x - left + sqrt(3.0)*S + 2*margin,
		"height": bottom - top + 2*margin,
		"spare": Vector2(spare_x, (top + bottom) / 2.0 + S/2.0),
	}

func _add_cube_faces(g: DragElement, prefix: String, ghost: bool=false) -> void:
	var stroke = EDGE
	var props_common = {"stroke": stroke, "stroke_width": 1.0}
	var top_props = props_common.duplicate(); top_props["points"] = _lozenge_points([[0,0,1],[1,0,1],[1,1,1],[0,1,1]]); top_props["fill"] = FACE_TOP
	var i_props = props_common.duplicate(); i_props["points"] = _lozenge_points([[1,0,0],[1,1,0],[1,1,1],[1,0,1]]); i_props["fill"] = FACE_I
	var j_props = props_common.duplicate(); j_props["points"] = _lozenge_points([[0,1,0],[1,1,0],[1,1,1],[0,1,1]]); j_props["fill"] = FACE_J
	if ghost:
		for d in [top_props,i_props,j_props]:
			d["fill"] = Color.WHITE
			d["opacity"] = 0.45
	g.add_child(PolygonElement.new(prefix+"-top", top_props))
	g.add_child(PolygonElement.new(prefix+"-i", i_props))
	g.add_child(PolygonElement.new(prefix+"-j", j_props))

func _draw_box(root: DragElement) -> void:
	# floor
	for i in range(A):
		for j in range(B):
			var p = PolygonElement.new("floor-%d-%d" % [i,j], {"points": _lozenge_points([[i,j,0],[i+1,j,0],[i+1,j+1,0],[i,j+1,0]]), "fill": Color("#e8e4da"), "stroke": Color("#cccccc"), "stroke_width":1.0})
			root.add_child(p)
	# left wall (i=0)
	for j in range(B):
		for k in range(C):
			root.add_child(PolygonElement.new("lw-%d-%d" % [j,k], {"points": _lozenge_points([[0,j,k],[0,j+1,k],[0,j+1,k+1],[0,j,k+1]]), "fill": FACE_I, "stroke": EDGE, "stroke_width":1.0}))
	# right wall (j=0)
	for i in range(A):
		for k in range(C):
			root.add_child(PolygonElement.new("rw-%d-%d" % [i,k], {"points": _lozenge_points([[i,0,k],[i+1,0,k],[i+1,0,k+1],[i,0,k+1]]), "fill": FACE_J, "stroke": EDGE, "stroke_width":1.0}))

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var lay = _layout()
	root.transform = Transform2D(0, lay["origin"])
	root.add_child(TextElement.new("hint", {"text":"R=randomize  T=reset", "x":0.0, "y":-10.0, "font_size":11, "fill":Color("#6b7280")}))
	_draw_box(root)

	var removable = _removable_cube_ids(p_state)
	var addable = _addable_positions(p_state)

	# cubes sorted back-to-front
	var entries = []
	for id in (p_state.get("cubes", {}) as Dictionary).keys():
		var cube: Dictionary = p_state["cubes"][id]
		entries.append({"id":str(id),"cube":cube,"depth":int(cube["i"])+int(cube["j"])+int(cube["k"])})
	entries.sort_custom(func(a,b): return int(a["depth"]) < int(b["depth"]))

	for e in entries:
		var id = str(e["id"]); var cube: Dictionary = e["cube"]
		var i=int(cube["i"]); var j=int(cube["j"]); var k=int(cube["k"])
		var g = GroupElement.new("cube-" + id)
		g.transform = Transform2D(0, _proj(i,j,k))
		g.props["dragologyZIndex"] = 1000 if p_dragged_id == ("cube-" + id) else (1 + i + j + k)
		_add_cube_faces(g, "face-" + id, false)
		if id in removable:
			g.drag_spec_callback = func() -> DragSpec:
				var without = p_state.duplicate(true)
				var wcubes = (without.get("cubes",{}) as Dictionary).duplicate(true)
				wcubes.erase(id)
				without["cubes"] = wcubes
				var targets = []
				for pos in _addable_positions(without):
					var ns = without.duplicate(true)
					var ncubes = (ns.get("cubes",{}) as Dictionary).duplicate(true)
					ncubes[id] = {"i":int(pos["i"]),"j":int(pos["j"]),"k":int(pos["k"])}
					ns["cubes"] = ncubes
					targets.append(DragSpecBuilder.fixed(ns))
				var inner = DragSpecBuilder.closest([
					DragSpecBuilder.closest(targets).with_floating() if targets.size() > 0 else DragSpecBuilder.fixed(without).with_floating(),
					DragSpecBuilder.drop_target("spare-bin", without)
				])
				return inner.when_far(DragSpecBuilder.fixed(p_state).with_floating())
		root.add_child(g)

	# hints
	for pos in addable:
		var hg = GroupElement.new("hint-%d-%d-%d" % [int(pos["i"]),int(pos["j"]),int(pos["k"])])
		hg.transform = Transform2D(0, _proj(int(pos["i"]),int(pos["j"]),int(pos["k"])))
		_add_cube_faces(hg, "hintf-%d-%d-%d" % [int(pos["i"]),int(pos["j"]),int(pos["k"])], true)
		root.add_child(hg)

	# spare bin
	var spare: Vector2 = lay["spare"]
	var bin_g = GroupElement.new("spare-bin")
	bin_g.transform = Transform2D(0, spare)
	bin_g.add_child(CircleElement.new("spare-bg", {"cx":0.0,"cy":S/2.0,"r":S*1.1,"fill":Color("#f5f5f5"),"stroke":Color("#bbbbbb"),"stroke_width":1.0}))
	bin_g.add_child(TextElement.new("spare-label", {"text":"spare cubes","x":0.0,"y":S*1.75+4.0,"font_size":11,"fill":Color("#888888"),"text_anchor":"middle"}))
	var spare_cube = GroupElement.new("spare-cube")
	_add_cube_faces(spare_cube, "spare-face", false)
	if addable.size() > 0:
		spare_cube.drag_spec_callback = func() -> DragSpec:
			var new_id = _new_id()
			var with_cube_at = func(pos: Dictionary) -> Dictionary:
				var ns = p_state.duplicate(true)
				var ncubes = (ns.get("cubes",{}) as Dictionary).duplicate(true)
				ncubes[new_id] = {"i":int(pos["i"]),"j":int(pos["j"]),"k":int(pos["k"])}
				ns["cubes"] = ncubes
				return ns
			var targets = []
			for pos in addable:
				targets.append(DragSpecBuilder.fixed(with_cube_at.call(pos)))
			var follow = DragSpecBuilder.closest(targets).with_floating().when_far(DragSpecBuilder.fixed(p_state).with_floating())
			return DragSpecBuilder.switch_to_state_and_follow(with_cube_at.call(addable[0]), "cube-" + new_id, follow)
	bin_g.add_child(spare_cube)
	root.add_child(bin_g)

	return root
