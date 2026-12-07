extends Node2D

## Ported/adapted from upstream Dragology demo: tableaux (jeu de taquin section).
## Adaptation: simplified JDT core (drag the hole through legal slides via closest states).
## Omitted: full explanatory essay, RSK, row-insertion stepper, shape/filling editors, rich UI.

var controller: DragController = null

const S = 40.0
const ORIGIN = Vector2(60, 90)

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _initial_state()
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_R and controller != null:
		controller.state = _initial_state()

func _initial_state() -> Dictionary:
	return {
		"mu": [2,1,0,0],
		"hole": {"r":0,"c":1},
		"boxes": {
			"a": {"r":0,"c":2,"value":1},
			"b": {"r":0,"c":3,"value":3},
			"c": {"r":1,"c":1,"value":2},
			"d": {"r":1,"c":2,"value":5},
			"e": {"r":2,"c":0,"value":4},
			"f": {"r":2,"c":1,"value":6},
			"g": {"r":2,"c":2,"value":8},
			"h": {"r":3,"c":0,"value":7},
		}
	}

func _box_at(state: Dictionary, r: int, c: int) -> String:
	for id in (state.get("boxes",{}) as Dictionary).keys():
		var b: Dictionary = state["boxes"][id]
		if int(b.get("r",-99)) == r and int(b.get("c",-99)) == c:
			return str(id)
	return ""

func _is_hole(state: Dictionary, r: int, c: int) -> bool:
	var hole = state.get("hole", null)
	if hole == null: return false
	var h: Dictionary = hole
	return int(h.get("r",-99)) == r and int(h.get("c",-99)) == c

func _next_val(state: Dictionary, r: int, c: int, dr: int, dc: int) -> Variant:
	var rr = r + dr
	var cc = c + dc
	var id = _box_at(state, rr, cc)
	if id == "" and _is_hole(state, rr, cc):
		id = _box_at(state, rr + dr, cc + dc)
	if id == "":
		return null
	return int((state["boxes"][id] as Dictionary).get("value",0))

func _valid(state: Dictionary) -> bool:
	for id in (state.get("boxes",{}) as Dictionary).keys():
		var b: Dictionary = state["boxes"][id]
		var r = int(b.get("r",0)); var c = int(b.get("c",0)); var v = int(b.get("value",0))
		var right = _next_val(state, r, c, 0, 1)
		if right != null and int(right) < v: return false
		var below = _next_val(state, r, c, 1, 0)
		if below != null and int(below) <= v: return false
	return true

func _slide(state: Dictionary, r: int, c: int) -> Variant:
	var hole = state.get("hole", null)
	if hole == null: return null
	var id = _box_at(state, r, c)
	if id == "": return null
	var ns = state.duplicate(true)
	var h: Dictionary = ns["hole"]
	var hr = int(h.get("r",0)); var hc = int(h.get("c",0))
	(ns["boxes"][id] as Dictionary)["r"] = hr
	(ns["boxes"][id] as Dictionary)["c"] = hc
	ns["hole"] = {"r":r, "c":c}
	return ns

func _legal_slides(state: Dictionary) -> Array:
	var out = []
	var hole = state.get("hole", null)
	if hole == null: return out
	var h: Dictionary = hole
	var r = int(h.get("r",0)); var c = int(h.get("c",0))
	for d in [[0,1],[1,0],[0,-1],[-1,0]]:
		var ns = _slide(state, r + int(d[0]), c + int(d[1]))
		if ns != null and _valid(ns):
			out.append(ns)
	return out

func _cell(root: DragElement, id: String, r: int, c: int, label: String, fill: Color, stroke: Color, draggable_cb = null) -> void:
	var g = GroupElement.new(id)
	g.transform = Transform2D(0, ORIGIN + Vector2(float(c)*S, float(r)*S))
	var rect = RectElement.new(id+"-rect", {"x":0.0,"y":0.0,"width":S,"height":S,"fill":fill,"stroke":stroke,"stroke_width":1.5})
	if draggable_cb != null:
		rect.drag_spec_callback = draggable_cb
	g.add_child(rect)
	g.add_child(TextElement.new(id+"-txt", {"text":label,"x":S/2.0,"y":S/2.0+5.0,"font_size":16,"fill":Color("#111827"),"text_anchor":"middle"}))
	root.add_child(g)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("title", {"text":"Tableaux / jeu de taquin (simplified)", "x":20.0,"y":28.0,"font_size":16,"fill":Color("#111827")}))
	root.add_child(TextElement.new("hint", {"text":"drag the hole (gray) to slide; only legal JDT slides", "x":20.0,"y":48.0,"font_size":11,"fill":Color("#6b7280")}))

	# mu region
	var mu: Array = p_state.get("mu", [2,1,0,0])
	for r in range(mu.size()):
		for c in range(int(mu[r])):
			var g = GroupElement.new("mu-%d-%d" % [r,c])
			g.transform = Transform2D(0, ORIGIN + Vector2(float(c)*S, float(r)*S))
			g.add_child(RectElement.new("mu-r-%d-%d" % [r,c], {"x":0.0,"y":0.0,"width":S,"height":S,"fill":Color("#f3f4f6"),"stroke":Color("#e5e7eb"),"stroke_width":1.0}))
			root.add_child(g)

	# boxes
	for id in (p_state.get("boxes",{}) as Dictionary).keys():
		var b: Dictionary = p_state["boxes"][id]
		_cell(root, "box-" + str(id), int(b.get("r",0)), int(b.get("c",0)), str(int(b.get("value",0))), Color.WHITE, Color("#333333"), null)

	# hole
	var hole = p_state.get("hole", null)
	if hole != null:
		var h: Dictionary = hole
		var hr = int(h.get("r",0)); var hc = int(h.get("c",0))
		_cell(root, "hole", hr, hc, "", Color("#d1d5db"), Color("#6b7280"), func() -> DragSpec:
			var specs = [DragSpecBuilder.fixed(p_state.duplicate(true))]
			for ns in _legal_slides(p_state):
				specs.append(DragSpecBuilder.fixed(ns))
			return DragSpecBuilder.closest(specs)
		)

	return root
