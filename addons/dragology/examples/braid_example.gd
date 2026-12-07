extends Node2D

## Ported/adapted from upstream Dragology demo: braid.
## Adaptation: highly simplified core (drag crossings to commute far-apart generators in a small braid word).
## Omitted: full braid group UI, Reidemeister moves, closure/conjugation/stabilization, cross-section, coloring.

var controller: DragController = null

const N = 4 # strands
const LEFT = 80.0
const TOP = 90.0
const COL_W = 70.0
const ROW_H = 50.0

func _initial() -> Dictionary:
	return {"word": [
		{"i":0,"sign":1},
		{"i":2,"sign":1},
		{"i":1,"sign":1},
		{"i":0,"sign":-1},
	]}

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _initial()
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_R and controller != null:
		controller.state = _initial()

func _can_swap(a: Dictionary, b: Dictionary) -> bool:
	return absi(int(a.get("i",0)) - int(b.get("i",0))) >= 2

func _swap_word(word: Array, idx: int) -> Array:
	var out = []
	for k in range(word.size()):
		out.append((word[k] as Dictionary).duplicate(true))
	var tmp = out[idx]
	out[idx] = out[idx+1]
	out[idx+1] = tmp
	return out

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("hint", {"text":"drag crossing (R=reset)", "x":10.0,"y":16.0,"font_size":11,"fill":Color("#6b7280")}))
	root.add_child(TextElement.new("title", {"text":"Braid (simplified)", "x":20.0,"y":28.0,"font_size":16,"fill":Color("#111827")}))
	root.add_child(TextElement.new("hint", {"text":"drag a crossing; far-apart crossings can commute", "x":20.0,"y":48.0,"font_size":11,"fill":Color("#6b7280")}))

	var word: Array = p_state.get("word", [])
	# draw strands baseline
	for r in range(N):
		var y = TOP + float(r) * ROW_H
		root.add_child(LineElement.new("base-%d" % r, {"x1":LEFT-20.0,"y1":y,"x2":LEFT+float(word.size())*COL_W+20.0,"y2":y,"stroke":Color("#d1d5db"),"stroke_width":2.0}))

	# draw crossings
	for idx in range(word.size()):
		var letter: Dictionary = word[idx]
		var i = int(letter.get("i",0))
		var sign = int(letter.get("sign",1))
		var x = LEFT + float(idx) * COL_W
		var y0 = TOP + float(i) * ROW_H
		var y1 = TOP + float(i+1) * ROW_H
		var g = GroupElement.new("cross-%d" % idx)
		g.props["dragologyZIndex"] = 10 if p_dragged_id == ("cross-%d" % idx) else 1
		# crossing lines (simple over/under cue by color/width)
		var over_first = sign > 0
		var l1 = LineElement.new("c-%d-a" % idx, {"x1":x,"y1":y0,"x2":x+COL_W,"y2":y1,"stroke":Color("#2563eb") if over_first else Color("#ef4444"),"stroke_width":3.0})
		var l2 = LineElement.new("c-%d-b" % idx, {"x1":x,"y1":y1,"x2":x+COL_W,"y2":y0,"stroke":Color("#ef4444") if over_first else Color("#2563eb"),"stroke_width":3.0})
		# draggable handle
		var handle = RectElement.new("h-%d" % idx, {"x":x+10.0,"y":y0-8.0,"width":COL_W-20.0,"height":(y1-y0)+16.0,"fill":Color(1,1,1,0.0),"stroke":Color.TRANSPARENT,"stroke_width":0.0})
		handle.drag_spec_callback = func() -> DragSpec:
			var specs = [DragSpecBuilder.fixed(p_state.duplicate(true))]
			# commute with left
			if idx > 0 and _can_swap(letter, word[idx-1] as Dictionary):
				var ns = p_state.duplicate(true)
				ns["word"] = _swap_word(word, idx-1)
				specs.append(DragSpecBuilder.fixed(ns))
			# commute with right
			if idx < word.size() - 1 and _can_swap(letter, word[idx+1] as Dictionary):
				var ns2 = p_state.duplicate(true)
				ns2["word"] = _swap_word(word, idx)
				specs.append(DragSpecBuilder.fixed(ns2))
			return DragSpecBuilder.closest(specs)
		g.add_child(l1)
		g.add_child(l2)
		g.add_child(handle)
		root.add_child(g)

	# labels
	var labels = []
	for w in word:
		var wd: Dictionary = w
		var sname = "s%d" % int(wd.get("i",0))
		if int(wd.get("sign",1)) < 0: sname += "^-1"
		labels.append(sname)
	root.add_child(TextElement.new("word", {"text":"word: " + " ".join(labels), "x":20.0,"y":TOP+float(N)*ROW_H+10.0,"font_size":12,"fill":Color("#374151")}))
	return root
