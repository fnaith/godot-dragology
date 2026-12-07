extends Node2D

## Ported/adapted from upstream Dragology demo: graspable-math.
## Adaptation: highly simplified core (drag a term across equals sign to flip side/sign via closest states).
## Omitted: general expression AST/manipulation engine, factoring/log/power rules, rich rendering.

var controller: DragController = null

func _initial() -> Dictionary:
	return {
		"lhs": [{"id":"x","label":"x","sign":1}, {"id":"three","label":"3","sign":1}],
		"rhs": [{"id":"seven","label":"7","sign":1}],
	}

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _initial()
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_R and controller != null:
		controller.state = _initial()

func _clone_terms(arr: Array) -> Array:
	var out = []
	for t in arr:
		out.append((t as Dictionary).duplicate(true))
	return out

func _without(arr: Array, id: String) -> Array:
	var out = []
	for t in arr:
		if str((t as Dictionary).get("id","")) != id:
			out.append((t as Dictionary).duplicate(true))
	return out

func _find(arr: Array, id: String) -> Dictionary:
	for t in arr:
		if str((t as Dictionary).get("id","")) == id:
			return (t as Dictionary).duplicate(true)
	return {}

func _flip_sign(term: Dictionary) -> Dictionary:
	var t = term.duplicate(true)
	t["sign"] = -int(t.get("sign",1))
	return t

func _term_text(t: Dictionary, first: bool) -> String:
	var label = str(t.get("label",""))
	var sign = int(t.get("sign",1))
	if first:
		return ("- " if sign < 0 else "") + label
	return ("+ " if sign > 0 else "- ") + label

func _render_side(root: DragElement, side_name: String, terms: Array, x0: float, y: float, p_state: Dictionary) -> float:
	var x = x0
	if terms.size() == 0:
		root.add_child(TextElement.new(side_name+"-zero", {"text":"0","x":x,"y":y,"font_size":22,"fill":Color("#111827")}))
		return x + 20.0
	for i in range(terms.size()):
		var t: Dictionary = terms[i]
		var tid = str(t.get("id",""))
		var txt = _term_text(t, i == 0)
		var g = GroupElement.new(side_name+"-"+tid)
		var label = TextElement.new(side_name+"-txt-"+tid, {"text":txt, "x":x, "y":y, "font_size":22, "fill":Color("#2563eb")})
		label.drag_spec_callback = func() -> DragSpec:
			var lhs: Array = p_state.get("lhs", [])
			var rhs: Array = p_state.get("rhs", [])
			var in_lhs = not _find(lhs, tid).is_empty()
			var source = lhs if in_lhs else rhs
			var other = rhs if in_lhs else lhs
			var term = _find(source, tid)
			if term.is_empty():
				return DragSpecBuilder.fixed(p_state)
			var moved = p_state.duplicate(true)
			if in_lhs:
				moved["lhs"] = _without(lhs, tid)
				var nr = _clone_terms(rhs)
				nr.append(_flip_sign(term))
				moved["rhs"] = nr
			else:
				moved["rhs"] = _without(rhs, tid)
				var nl = _clone_terms(lhs)
				nl.append(_flip_sign(term))
				moved["lhs"] = nl
			# also allow staying put
			return DragSpecBuilder.closest([DragSpecBuilder.fixed(p_state.duplicate(true)), DragSpecBuilder.fixed(moved)])
		g.add_child(label)
		root.add_child(g)
		x += float(txt.length()) * 13.0 + 10.0
	return x

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("title", {"text":"Graspable math (simplified)", "x":20.0,"y":30.0,"font_size":16,"fill":Color("#111827")}))
	root.add_child(TextElement.new("hint", {"text":"drag a term across = to move it (sign flips)", "x":20.0,"y":50.0,"font_size":11,"fill":Color("#6b7280")}))

	var y = 140.0
	var x = 60.0
	x = _render_side(root, "lhs", p_state.get("lhs", []), x, y, p_state)
	root.add_child(TextElement.new("eq", {"text":"=", "x":x+10.0, "y":y, "font_size":22, "fill":Color("#111827")}))
	_render_side(root, "rhs", p_state.get("rhs", []), x+40.0, y, p_state)

	return root
