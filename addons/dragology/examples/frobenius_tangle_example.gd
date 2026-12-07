extends Node2D

## Ported/adapted from upstream Dragology demo: frobenius-tangle.
## Adaptation: simplified core (drag mu/delta nodes freely in 2D over fixed wires).
## Omitted: commutativity/associativity/Frobenius axiom rewrites, puzzles, normal-form goals, click actions.

var controller: DragController = null

const LEFT = 60.0
const RIGHT = 420.0
const TOP = 70.0
const BOT = 320.0

func _initial() -> Dictionary:
	return {
		"nodes": {
			"m1": {"kind":"mu","x":180.0,"y":170.0},
			"d1": {"kind":"delta","x":300.0,"y":170.0},
		}
	}

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _initial()
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_R and controller != null:
		controller.state = _initial()

func _port_pos(node: Dictionary, port: String) -> Vector2:
	var x = float(node.get("x",0.0))
	var y = float(node.get("y",0.0))
	match port:
		"in0": return Vector2(x-14.0, y-18.0)
		"in1": return Vector2(x-14.0, y+18.0)
		"out": return Vector2(x+16.0, y)
		"in": return Vector2(x-16.0, y)
		"out0": return Vector2(x+14.0, y-18.0)
		"out1": return Vector2(x+14.0, y+18.0)
	return Vector2(x,y)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("title", {"text":"Frobenius tangle (simplified)", "x":20.0,"y":28.0,"font_size":16,"fill":Color("#111827")}))
	root.add_child(TextElement.new("hint", {"text":"drag nodes (isotopy core); axiom rewrites omitted", "x":20.0,"y":48.0,"font_size":11,"fill":Color("#6b7280")}))

	# banks
	root.add_child(RectElement.new("lbank", {"x":20.0,"y":TOP,"width":30.0,"height":BOT-TOP,"fill":Color("#f3f4f6"),"stroke":Color("#d1d5db"),"stroke_width":1.0}))
	root.add_child(RectElement.new("rbank", {"x":RIGHT,"y":TOP,"width":30.0,"height":BOT-TOP,"fill":Color("#f3f4f6"),"stroke":Color("#d1d5db"),"stroke_width":1.0}))

	var nodes: Dictionary = p_state.get("nodes", {})
	var m1: Dictionary = nodes.get("m1", {"x":180,"y":170})
	var d1: Dictionary = nodes.get("d1", {"x":300,"y":170})

	# wires
	var inA = Vector2(LEFT, TOP+60.0)
	var inB = Vector2(LEFT, TOP+170.0)
	var outA = Vector2(RIGHT, TOP+60.0)
	var outB = Vector2(RIGHT, TOP+170.0)
	root.add_child(LineElement.new("w1", {"x1":inA.x,"y1":inA.y,"x2":_port_pos(m1,"in0").x,"y2":_port_pos(m1,"in0").y,"stroke":Color("#3f3f46"),"stroke_width":2.0}))
	root.add_child(LineElement.new("w2", {"x1":inB.x,"y1":inB.y,"x2":_port_pos(m1,"in1").x,"y2":_port_pos(m1,"in1").y,"stroke":Color("#3f3f46"),"stroke_width":2.0}))
	root.add_child(LineElement.new("w3", {"x1":_port_pos(m1,"out").x,"y1":_port_pos(m1,"out").y,"x2":_port_pos(d1,"in").x,"y2":_port_pos(d1,"in").y,"stroke":Color("#3f3f46"),"stroke_width":2.0}))
	root.add_child(LineElement.new("w4", {"x1":_port_pos(d1,"out0").x,"y1":_port_pos(d1,"out0").y,"x2":outA.x,"y2":outA.y,"stroke":Color("#3f3f46"),"stroke_width":2.0}))
	root.add_child(LineElement.new("w5", {"x1":_port_pos(d1,"out1").x,"y1":_port_pos(d1,"out1").y,"x2":outB.x,"y2":outB.y,"stroke":Color("#3f3f46"),"stroke_width":2.0}))

	for nid in ["m1","d1"]:
		var n: Dictionary = nodes.get(nid, {})
		var x = float(n.get("x",0.0)); var y = float(n.get("y",0.0))
		var g = GroupElement.new("node-" + nid)
		var shape = CircleElement.new("shape-" + nid, {"cx":x,"cy":y,"r":12.0,"fill":Color.WHITE if nid=="m1" else Color("#52525b"),"stroke":Color("#111827"),"stroke_width":2.0})
		shape.drag_spec_callback = func() -> DragSpec:
			return DragSpecBuilder.vary(p_state.duplicate(true), [["nodes", nid, "x"], ["nodes", nid, "y"]])
		g.add_child(shape)
		g.add_child(TextElement.new("lab-" + nid, {"text":"mu" if nid=="m1" else "delta", "x":x-10.0,"y":y+28.0,"font_size":10,"fill":Color("#374151")}))
		root.add_child(g)

	return root
