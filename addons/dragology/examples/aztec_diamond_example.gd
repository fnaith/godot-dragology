extends Node2D

## Ported/adapted from upstream Dragology demo: aztec-diamond.
## Adaptation: fixed order/seed, no config UI, no height overlay; core flip-drag preserved.

var controller: DragController = null

var _n := 4
const CELL = 32.0
const INSET = 2.0
const COLORS = {
	"h-black": "#e63946",
	"h-white": "#f4a261",
	"v-black": "#457b9d",
	"v-white": "#2a9d8f",
}

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _make_initial_state(_n, 0)
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := event as InputEventKey
	if k.keycode == KEY_UP:
		_n = mini(_n + 1, 6)
		controller.state = _make_initial_state(_n, randi())
	elif k.keycode == KEY_DOWN:
		_n = maxi(_n - 1, 1)
		controller.state = _make_initial_state(_n, randi())
	elif k.keycode == KEY_R:
		controller.state = _make_initial_state(_n, randi())

func _in_diamond(n: int, x: int, y: int) -> bool:
	return absf(float(x) + 0.5) + absf(float(y) + 0.5) <= float(n)

func _cells(n: int) -> Array:
	var out = []
	for x in range(-n, n):
		for y in range(-n, n):
			if _in_diamond(n, x, y):
				out.append(Vector2i(x, y))
	return out

func _orientation(dom: Dictionary) -> String:
	return "h" if int(dom.get("angle", 0)) % 180 == 0 else "v"

func _cells_of(dom: Dictionary) -> Array:
	var x = int(dom.get("x",0)); var y = int(dom.get("y",0))
	if _orientation(dom) == "h":
		return [Vector2i(x,y), Vector2i(x+1,y)]
	return [Vector2i(x,y), Vector2i(x,y+1)]

func _cell_key(x: int, y: int) -> String:
	return "%d,%d" % [x,y]

func _coverage(state: Dictionary) -> Dictionary:
	var map = {}
	var dominoes: Dictionary = state.get("dominoes", {})
	for id in dominoes.keys():
		var dom: Dictionary = dominoes[id]
		for c in _cells_of(dom):
			map[_cell_key(c.x,c.y)] = str(id)
	return map

func _all_horizontal(n: int) -> Dictionary:
	var dominoes = {}
	var idx = 0
	for c in _cells(n):
		var x = c.x; var y = c.y
		var w = n - abs(int(floor(absf(float(y) + 0.5)))) # not quite
		# match upstream formula: w = n - Math.abs(y + 0.5) + 0.5
		var wf = float(n) - absf(float(y) + 0.5) + 0.5
		if int(floor(float(x) + wf)) % 2 == 0:
			dominoes["d%d" % idx] = {"x": x, "y": y, "angle": 0}
			idx += 1
	return {"n": n, "dominoes": dominoes, "turn": null}

func _all_vertical(n: int) -> Dictionary:
	var dominoes = {}
	var idx = 0
	for c in _cells(n):
		var x = c.x; var y = c.y
		var wf = float(n) - absf(float(x) + 0.5) + 0.5
		if int(floor(float(y) + wf)) % 2 == 0:
			dominoes["d%d" % idx] = {"x": x, "y": y, "angle": 90}
			idx += 1
	return {"n": n, "dominoes": dominoes, "turn": null}

func _screen(x: float, y: float) -> Vector2:
	return Vector2(x * CELL, -y * CELL)

func _domino_center(dom: Dictionary) -> Vector2:
	var x = float(dom.get("x",0)); var y = float(dom.get("y",0))
	if _orientation(dom) == "h":
		return _screen(x + 1.0, y + 0.5)
	return _screen(x + 0.5, y + 1.0)

func _block_center(bx: int, by: int) -> Vector2:
	return _screen(float(bx) + 1.0, float(by) + 1.0)

func _blocks_of(state: Dictionary, id: String, cov: Dictionary = {}) -> Array:
	if cov.is_empty(): cov = _coverage(state)
	var dominoes: Dictionary = state.get("dominoes", {})
	if not dominoes.has(id): return []
	var dom: Dictionary = dominoes[id]
	var o = _orientation(dom)
	var x = int(dom.get("x",0)); var y = int(dom.get("y",0))
	var out = []
	var candidates = []
	if o == "h":
		candidates = [[x,y],[x,y-1]]
	else:
		candidates = [[x,y],[x-1,y]]
	for cand in candidates:
		var bx = int(cand[0]); var by = int(cand[1])
		# partner cell
		var px = bx; var py = by
		# partnerAt logic
		var pid = ""
		if o == "h":
			# partner at (bx, by+1) for top, or (bx, by) for bottom candidate? wait
			pass
		# easier: recompute explicitly
	# explicit
	out.clear()
	if o == "h":
		# top block: partner is at (x, y+1) covering (x,y+1),(x+1,y+1)
		var pid_top = str(cov.get(_cell_key(x, y+1), ""))
		if pid_top != "" and pid_top != id:
			var p: Dictionary = dominoes.get(pid_top, {})
			if int(p.get("x",-999)) == x and int(p.get("y",-999)) == y+1 and _orientation(p) == "h":
				out.append({"bx": x, "by": y, "pid": pid_top})
		var pid_bot = str(cov.get(_cell_key(x, y-1), ""))
		if pid_bot != "" and pid_bot != id:
			var p2: Dictionary = dominoes.get(pid_bot, {})
			if int(p2.get("x",-999)) == x and int(p2.get("y",-999)) == y-1 and _orientation(p2) == "h":
				out.append({"bx": x, "by": y-1, "pid": pid_bot})
	else:
		var pid_right = str(cov.get(_cell_key(x+1, y), ""))
		if pid_right != "" and pid_right != id:
			var p: Dictionary = dominoes.get(pid_right, {})
			if int(p.get("x",-999)) == x+1 and int(p.get("y",-999)) == y and _orientation(p) == "v":
				out.append({"bx": x, "by": y, "pid": pid_right})
		var pid_left = str(cov.get(_cell_key(x-1, y), ""))
		if pid_left != "" and pid_left != id:
			var p2: Dictionary = dominoes.get(pid_left, {})
			if int(p2.get("x",-999)) == x-1 and int(p2.get("y",-999)) == y and _orientation(p2) == "v":
				out.append({"bx": x-1, "by": y, "pid": pid_left})
	return out

func _apply_turn(state: Dictionary, turn: Dictionary, spin: float) -> Dictionary:
	var ns = state.duplicate(true)
	var dominoes = (ns.get("dominoes", {}) as Dictionary).duplicate(true)
	for k in dominoes.keys(): dominoes[k] = (dominoes[k] as Dictionary).duplicate(true)
	ns["dominoes"] = dominoes
	var bc = _block_center(int(turn.get("bx",0)), int(turn.get("by",0)))
	var ids = turn.get("ids", [])
	for id in ids:
		if not dominoes.has(str(id)): continue
		var dom: Dictionary = dominoes[str(id)]
		var c = _domino_center(dom)
		var rel = c - bc
		var ang = deg_to_rad(spin)
		var rot = Vector2(rel.x * cos(ang) - rel.y * sin(ang), rel.x * sin(ang) + rel.y * cos(ang))
		var nc = bc + rot
		var angle = int(dom.get("angle",0)) + int(round(spin))
		var h = angle % 180 == 0
		var mx = nc.x / CELL
		var my = -nc.y / CELL
		dominoes[str(id)] = {
			"x": int(round(mx - 1.0)) if h else int(round(mx - 0.5)),
			"y": int(round(my - 0.5)) if h else int(round(my - 1.0)),
			"angle": angle,
		}
	ns["turn"] = null
	return ns

func _settle(state: Dictionary) -> Dictionary:
	var turn = state.get("turn", null)
	if turn == null: return state
	return _apply_turn(state, turn, round(float((turn as Dictionary).get("spin",0.0)) / 90.0) * 90.0)

func _make_initial_state(n: int, seed: int) -> Dictionary:
	return _all_horizontal(n)

func _color_key(dom: Dictionary) -> String:
	var o = _orientation(dom)
	var bw = "black" if (int(dom.get("x",0)) + int(dom.get("y",0))) % 2 == 0 else "white"
	return "%s-%s" % [o, bw]

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var n = int(p_state.get("n", _n))
	root.add_child(TextElement.new("hint", {"text":"size=%d (Up/Down) randomize=R" % n, "x":10.0,"y":16.0,"font_size":11,"fill":Color("#374151")}))
	var origin = Vector2((float(n) + 0.5) * CELL, (float(n) + 0.5) * CELL)
	root.transform = Transform2D(0, origin)
	var settled = _settle(p_state)
	var cov = _coverage(settled)
	var turn = p_state.get("turn", null)
	var dominoes: Dictionary = p_state.get("dominoes", {})
	for id in dominoes.keys():
		var dom: Dictionary = dominoes[id]
		var in_turn = turn != null and str(id) in (turn as Dictionary).get("ids", [])
		var c = _domino_center(dom)
		var pivot = _block_center(int((turn as Dictionary).get("bx",0)), int((turn as Dictionary).get("by",0))) if in_turn else c
		var spin = float((turn as Dictionary).get("spin",0.0)) if in_turn else 0.0
		var g = GroupElement.new("domino-" + str(id))
		# translate(pivot) * rotate(spin) * translate(c-pivot)
		var t1 = Transform2D(0, pivot)
		var r = Transform2D(deg_to_rad(spin), Vector2.ZERO)
		var t2 = Transform2D(0, c - pivot)
		g.transform = t1 * r * t2
		g.props["dragologyZIndex"] = 1 if (p_dragged_id == "domino-" + str(id)) else (0 if not in_turn else 0)

		var inner = GroupElement.new("inner-" + str(id))
		inner.transform = Transform2D(deg_to_rad(float(dom.get("angle",0))), Vector2.ZERO)
		inner.add_child(RectElement.new("rect-" + str(id), {
			"x": -CELL + INSET,
			"y": -CELL/2.0 + INSET,
			"width": 2.0*CELL - 2.0*INSET,
			"height": CELL - 2.0*INSET,
			"rx": 4.0, "ry": 4.0,
			"fill": Color(str(COLORS.get(_color_key(dom), "#888888"))),
			"stroke": Color("#1f2937"),
			"stroke_width": 1.0,
		}))
		g.add_child(inner)

		var can_flip = _blocks_of(settled, str(id), cov).size() > 0
		if can_flip:
			g.drag_spec_callback = func() -> DragSpec:
				var base = _settle(p_state)
				var specs = []
				for b in _blocks_of(base, str(id)):
					var bx = int(b["bx"]); var by = int(b["by"]); var pid = str(b["pid"])
					specs.append(DragSpecBuilder.vary_func([0.0], func(params: Array) -> Dictionary:
						var spin_v = float(params[0]) if params.size() > 0 else 0.0
						var ns = base.duplicate(true)
						ns["turn"] = {"bx": bx, "by": by, "ids": [str(id), pid], "spin": spin_v}
						return ns
					))
				if specs.is_empty():
					return DragSpecBuilder.fixed(p_state)
				return DragSpecBuilder.closest(specs, {"stickiness": 12.0}).with_branch_transition(120.0).on_drop(func(s): return _settle(s))
		root.add_child(g)
	return root
