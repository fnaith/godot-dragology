extends Node2D

## Ported/adapted from upstream Dragology demo: frobenius-algebra.
## Adaptation: highly simplified core (drag generators vertically to reorder levels; basic wires drawn).
## Omitted: algebra axiom drags (assoc/unit/frobenius/snake), puzzle goals, isomorphism check, full interaction semantics.

var controller: DragController = null

const LEFT = 120.0
const TOP = 80.0
const ROW_H = 70.0
const X0 = 220.0

func _initial() -> Dictionary:
	return {
		"nodes": [
			{"id":"m1","label":"mu","x":X0,"y":TOP},
			{"id":"d1","label":"delta","x":X0,"y":TOP+ROW_H},
			{"id":"m2","label":"mu","x":X0,"y":TOP+ROW_H*2.0},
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

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("title", {"text":"Frobenius algebra (simplified)", "x":20.0,"y":28.0,"font_size":16,"fill":Color("#111827")}))
	root.add_child(TextElement.new("hint", {"text":"drag generators vertically (level reorder core)", "x":20.0,"y":48.0,"font_size":11,"fill":Color("#6b7280")}))

	# boundary lines
	root.add_child(LineElement.new("top", {"x1":LEFT,"y1":TOP-30.0,"x2":LEFT+220.0,"y2":TOP-30.0,"stroke":Color("#d1d5db"),"stroke_width":1.0}))
	root.add_child(LineElement.new("bot", {"x1":LEFT,"y1":TOP+ROW_H*3.0,"x2":LEFT+220.0,"y2":TOP+ROW_H*3.0,"stroke":Color("#d1d5db"),"stroke_width":1.0}))

	var nodes = _sorted_nodes(p_state)
	# wires (simple vertical spine)
	root.add_child(LineElement.new("spine", {"x1":X0,"y1":TOP-30.0,"x2":X0,"y2":TOP+ROW_H*3.0,"stroke":Color("#374151"),"stroke_width":2.0}))
	for i in range(nodes.size()):
		var n: Dictionary = nodes[i]
		var y = TOP + float(i) * ROW_H
		var x = float(n.get("x",X0))
		# ports
		root.add_child(LineElement.new("l-%s" % str(n.get("id")), {"x1":x-24.0,"y1":y-18.0,"x2":x,"y2":y,"stroke":Color("#374151"),"stroke_width":2.0}))
		root.add_child(LineElement.new("r-%s" % str(n.get("id")), {"x1":x+24.0,"y1":y-18.0,"x2":x,"y2":y,"stroke":Color("#374151"),"stroke_width":2.0}))
		root.add_child(LineElement.new("o-%s" % str(n.get("id")), {"x1":x,"y1":y,"x2":x,"y2":y+24.0,"stroke":Color("#374151"),"stroke_width":2.0}))
		var g = GroupElement.new("node-" + str(n.get("id")))
		var dot = CircleElement.new("dot-" + str(n.get("id")), {"cx":x,"cy":y,"r":10.0,"fill":Color.WHITE,"stroke":Color("#111827"),"stroke_width":2.0})
		var nid = str(n.get("id"))
		dot.drag_spec_callback = func() -> DragSpec:
			# drag vertically by reordering through fixed target states
			var specs = []
			for j in range(nodes.size()):
				var reordered = []
				for k in range(nodes.size()):
					if k == j:
						reordered.append(nodes[i].duplicate(true))
					if k == i:
						continue
					reordered.append(nodes[k].duplicate(true))
				# normalize by assigning y slots
				for k in range(reordered.size()):
					(reordered[k] as Dictionary)["y"] = TOP + float(k) * ROW_H
				specs.append(DragSpecBuilder.fixed({"nodes": reordered}))
			return DragSpecBuilder.closest(specs)
		g.add_child(dot)
		g.add_child(TextElement.new("lab-" + str(n.get("id")), {"text":str(n.get("label","")), "x":x+14.0,"y":y+4.0,"font_size":11,"fill":Color("#374151")}))
		root.add_child(g)

	return root
