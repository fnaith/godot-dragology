extends Node2D

## Ported/adapted from upstream Dragology demo: zx-string-diagram.
## Adaptation: simplified core (drag spiders vertically to reorder levels / move horizontally).
## Omitted: fusion/unfusion/Hopf/snake/phase-drag rewrite rules, puzzles, isomorphism badge, full UI.

var controller: DragController = null

const TOP = 90.0
const ROW_H = 70.0
const X0 = 220.0

func _initial() -> Dictionary:
	return {
		"nodes": [
			{"id":"z1","color":"Z","x":X0,"y":TOP,"phase":0},
			{"id":"x1","color":"X","x":X0+40.0,"y":TOP+ROW_H,"phase":1},
			{"id":"z2","color":"Z","x":X0,"y":TOP+ROW_H*2.0,"phase":2},
		]
	}

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _initial()
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_R and controller != null:
		controller.state = _initial()

func _sorted_nodes(state: Dictionary) -> Array:
	var nodes = []
	for n in (state.get("nodes", []) as Array):
		nodes.append((n as Dictionary).duplicate(true))
	nodes.sort_custom(func(a,b): return float(a.get("y",0.0)) < float(b.get("y",0.0)))
	return nodes

func _color_fill(c: String) -> Color:
	return Color("#d9f6d3") if c == "Z" else Color("#f6c8c8")

func _color_stroke(c: String) -> Color:
	return Color("#3f8f3a") if c == "Z" else Color("#b03a3a")

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("title", {"text":"ZX string diagram (simplified)", "x":20.0,"y":28.0,"font_size":16,"fill":Color("#111827")}))
	root.add_child(TextElement.new("hint", {"text":"drag spiders (level reorder / horizontal move)", "x":20.0,"y":48.0,"font_size":11,"fill":Color("#6b7280")}))

	# boundaries
	root.add_child(LineElement.new("in1", {"x1":X0,"y1":TOP-40.0,"x2":X0,"y2":TOP+ROW_H*3.0,"stroke":Color("#6b7280"),"stroke_width":2.0}))
	root.add_child(LineElement.new("in2", {"x1":X0+40.0,"y1":TOP-40.0,"x2":X0+40.0,"y2":TOP+ROW_H*3.0,"stroke":Color("#6b7280"),"stroke_width":2.0}))

	var nodes = _sorted_nodes(p_state)
	for i in range(nodes.size()):
		var n: Dictionary = nodes[i]
		var nid = str(n.get("id",""))
		var x = float(n.get("x",X0))
		var y = TOP + float(i) * ROW_H
		var col = str(n.get("color","Z"))
		var g = GroupElement.new("node-" + nid)
		var dot = CircleElement.new("dot-" + nid, {"cx":x,"cy":y,"r":14.0,"fill":_color_fill(col),"stroke":_color_stroke(col),"stroke_width":2.0})
		dot.drag_spec_callback = func() -> DragSpec:
			# horizontal move freely; vertical reorder by closest fixed states
			var specs = []
			for j in range(nodes.size()):
				var reordered = []
				for k in range(nodes.size()):
					if k == j:
						reordered.append(nodes[i].duplicate(true))
					if k == i:
						continue
					reordered.append(nodes[k].duplicate(true))
				for k in range(reordered.size()):
					(reordered[k] as Dictionary)["y"] = TOP + float(k) * ROW_H
				specs.append(DragSpecBuilder.fixed({"nodes": reordered}))
			var horizontal = DragSpecBuilder.vary(p_state.duplicate(true), [["nodes", _index_of_id(p_state, nid), "x"]])
			return DragSpecBuilder.closest([horizontal] + specs)
		g.add_child(dot)
		var phase = int(n.get("phase",0))
		var label = col + (" pi/%d" % [4] if phase != 0 else "")
		if phase != 0:
			label = "%s %d*pi/4" % [col, phase]
		else:
			label = col
		g.add_child(TextElement.new("lab-" + nid, {"text":label, "x":x-10.0,"y":y+5.0,"font_size":9,"fill":Color("#374151")}))
		root.add_child(g)

	return root

func _index_of_id(state: Dictionary, nid: String) -> int:
	var arr: Array = state.get("nodes", [])
	for i in range(arr.size()):
		if str((arr[i] as Dictionary).get("id","")) == nid:
			return i
	return 0
