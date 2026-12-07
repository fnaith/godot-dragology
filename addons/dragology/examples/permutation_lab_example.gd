extends Node2D

## Ported/adapted from upstream Dragology demo: permutation-lab.
## Adaptation: simplified core (one-line permutation tiles draggable by adjacent swaps / free reorder via closest states).
## Omitted: 5-view sync, wiring/permutohedron/cycle views, mode toggles, word/braid UI.

var controller: DragController = null

const N = 5
const TILE = 48.0
const GAP = 6.0
const ORIGIN = Vector2(80, 120)

func _initial() -> Dictionary:
	return {"perm": [1,2,3,4,5]}

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _initial()
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_R and controller != null:
		controller.state = _initial()

func _all_perms(arr: Array) -> Array:
	# small N only
	if arr.size() <= 1:
		return [arr.duplicate()]
	var out = []
	for i in range(arr.size()):
		var rest = arr.duplicate()
		var v = rest[i]
		rest.remove_at(i)
		for p in _all_perms(rest):
			var np = [v]
			np.append_array(p)
			out.append(np)
	return out

func _swap_adjacent(perm: Array, i: int) -> Array:
	var out = perm.duplicate()
	var t = out[i]
	out[i] = out[i+1]
	out[i+1] = t
	return out

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("hint", {"text":"drag tiles to reorder (R=reset) - simplified permutation-lab core", "x":10.0,"y":16.0,"font_size":11,"fill":Color("#6b7280")}))
	root.add_child(TextElement.new("title", {"text":"Permutation (drag tiles)", "x":ORIGIN.x, "y":60.0, "font_size":16, "fill":Color("#111827")}))
	root.add_child(TextElement.new("hint", {"text":"simplified core port of permutation-lab", "x":ORIGIN.x, "y":82.0, "font_size":11, "fill":Color("#6b7280")}))

	var perm: Array = p_state.get("perm", [1,2,3,4,5])
	# slots
	for i in range(N):
		var x = ORIGIN.x + float(i) * (TILE + GAP)
		root.add_child(RectElement.new("slot-%d" % i, {"x":x, "y":ORIGIN.y, "width":TILE, "height":TILE, "rx":6.0, "ry":6.0, "fill":Color("#f3f4f6"), "stroke":Color("#d1d5db"), "stroke_width":1.0}))

	# draggable tiles by value identity
	for i in range(perm.size()):
		var val = int(perm[i])
		var x = ORIGIN.x + float(i) * (TILE + GAP)
		var g = GroupElement.new("tile-%d" % val)
		g.transform = Transform2D(0, Vector2(x, ORIGIN.y))
		g.props["dragologyZIndex"] = 10 if p_dragged_id == ("tile-%d" % val) else 1
		var rect = RectElement.new("tile-rect-%d" % val, {"x":0.0,"y":0.0,"width":TILE,"height":TILE,"rx":6.0,"ry":6.0,"fill":Color("#60a5fa"),"stroke":Color("#1d4ed8"),"stroke_width":1.5})
		rect.drag_spec_callback = func() -> DragSpec:
			# build adjacent-swap states from current perm
			var specs = [DragSpecBuilder.fixed(p_state.duplicate(true))]
			for j in range(perm.size() - 1):
				var ns = p_state.duplicate(true)
				ns["perm"] = _swap_adjacent(perm, j)
				specs.append(DragSpecBuilder.fixed(ns))
			# also allow any permutation (free mode approximation) but keep closest
			# to avoid huge lists feeling same as adjacent, include all perms as targets
			var allp = _all_perms([1,2,3,4,5])
			for ap in allp:
				var ns2 = p_state.duplicate(true)
				ns2["perm"] = ap
				specs.append(DragSpecBuilder.fixed(ns2))
			return DragSpecBuilder.closest(specs)
		g.add_child(rect)
		g.add_child(TextElement.new("tile-text-%d" % val, {"text":str(val), "x":TILE/2.0, "y":TILE/2.0+5.0, "font_size":18, "fill":Color.WHITE, "text_anchor":"middle"}))
		root.add_child(g)

	# show current one-line notation
	root.add_child(TextElement.new("permtext", {"text":"(" + " ".join(perm.map(func(v): return str(v))) + ")", "x":ORIGIN.x, "y":ORIGIN.y + TILE + 36.0, "font_size":14, "fill":Color("#374151")}))
	return root
