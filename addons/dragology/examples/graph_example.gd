extends Node2D

## Ported/adapted from upstream Dragology demo: graph.
## Adaptation: simplified node drag + create/delete + alt-create-edge core; endpoint substate drag and fancy routing omitted.

var controller: DragController = null
var _next_id := 100

const NODE_R = 20.0

func _initial() -> Dictionary:
	return {
		"nodes": {"1":{"x":80.0,"y":100.0},"2":{"x":287.0,"y":73.0},"3":{"x":274.0,"y":200.0},"4":{"x":126.0,"y":240.0}},
		"edges": {"1":{"from":"1","to":"2"},"2":{"from":"2","to":"3"},"3":{"from":"3","to":"4"},"4":{"from":"4","to":"1"}},
	}

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _initial()
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_R and controller != null:
		controller.state = _initial()

func _node_center(state: Dictionary, ep) -> Vector2:
	if ep is String:
		var n: Dictionary = (state.get("nodes", {}) as Dictionary).get(ep, {})
		return Vector2(float(n.get("x",0.0)), float(n.get("y",0.0)))
	if ep is Dictionary:
		return Vector2(float(ep.get("x",0.0)), float(ep.get("y",0.0)))
	return Vector2.ZERO

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("hint", {"text":'drag nodes; Alt=add edge (simplified); drag to trash to delete',"x":10.0,"y":16.0,"font_size":11,"fill":Color("#6b7280")}))
	var nodes: Dictionary = p_state.get("nodes", {})
	var edges: Dictionary = p_state.get("edges", {})

	# edges
	for key in edges.keys():
		var e: Dictionary = edges[key]
		var from_c = _node_center(p_state, e.get("from"))
		var to_c = _node_center(p_state, e.get("to"))
		var dir = (to_c - from_c)
		if dir.length() < 0.001:
			dir = Vector2(1,0)
		var nd = dir.normalized()
		var start = from_c + nd * (NODE_R + 4.0)
		var end = to_c - nd * (NODE_R + 8.0)
		root.add_child(LineElement.new("edge-%s" % str(key), {"x1":start.x,"y1":start.y,"x2":end.x,"y2":end.y,"stroke":Color.BLACK,"stroke_width":2.0}))
		# simple arrowhead
		var tip = to_c - nd * (NODE_R + 2.0)
		var side = Vector2(-nd.y, nd.x)
		var a = tip
		var b = tip - nd * 12.0 + side * 5.0
		var cpt = tip - nd * 12.0 - side * 5.0
		root.add_child(PolygonElement.new("head-%s" % str(key), {"points": PackedVector2Array([a,b,cpt]), "fill": Color.BLACK, "stroke": Color.BLACK, "stroke_width":1.0}))
		# draggable free endpoints
		for end_name in ["from","to"]:
			var ep = e.get(end_name)
			if ep is Dictionary:
				var p = Vector2(float(ep.get("x",0.0)), float(ep.get("y",0.0)))
				var h = CircleElement.new("edge-%s-%s" % [str(key), end_name], {"cx":p.x,"cy":p.y,"r":6.0,"fill":Color("#60a5fa"),"stroke":Color.BLACK,"stroke_width":1.0})
				var edge_key = str(key)
				var end_key = str(end_name)
				h.drag_spec_callback = func() -> DragSpec:
					return DragSpecBuilder.vary(p_state.duplicate(true), [["edges", edge_key, end_key, "x"], ["edges", edge_key, end_key, "y"]])
				root.add_child(h)

	# nodes
	for key in nodes.keys():
		var node: Dictionary = nodes[key]
		var g = GroupElement.new("node-" + str(key))
		g.transform = Transform2D(0, Vector2(float(node.get("x",0.0)), float(node.get("y",0.0))))
		g.add_child(CircleElement.new("node-%s-target" % str(key), {"cx":0.0,"cy":0.0,"r":NODE_R+15.0,"fill":Color.TRANSPARENT}))
		var handle = CircleElement.new("node-%s-handle" % str(key), {"cx":0.0,"cy":0.0,"r":NODE_R,"fill":Color.BLACK})
		var node_id = str(key)
		handle.drag_spec_callback = func() -> DragSpec:
			return DragSpecBuilder.react_to(func(): return Input.is_key_pressed(KEY_ALT), func(alt_down):
				if bool(alt_down):
					var new_id = "e%d" % _next_id
					_next_id += 1
					var ns = p_state.duplicate(true)
					ns["edges"] = (ns.get("edges", {}) as Dictionary).duplicate(true)
					ns["edges"][new_id] = {"from": node_id, "to": {"x": float(node.get("x",0.0))+30.0, "y": float(node.get("y",0.0))-30.0}}
					return DragSpecBuilder.switch_to_state_and_follow(ns, "edge-%s-to" % new_id, DragSpecBuilder.vary(ns, [["edges", new_id, "to", "x"], ["edges", new_id, "to", "y"]]))
				else:
					var without = p_state.duplicate(true)
					without["nodes"] = (without.get("nodes", {}) as Dictionary).duplicate(true)
					without["edges"] = (without.get("edges", {}) as Dictionary).duplicate(true)
					(without["nodes"] as Dictionary).erase(node_id)
					var to_del = []
					for ek in (without["edges"] as Dictionary).keys():
						var ed: Dictionary = without["edges"][ek]
						if str(ed.get("from","")) == node_id or str(ed.get("to","")) == node_id:
							to_del.append(ek)
					for ek in to_del:
						(without["edges"] as Dictionary).erase(ek)
					return DragSpecBuilder.closest([
						DragSpecBuilder.vary(p_state.duplicate(true), [["nodes", node_id, "x"], ["nodes", node_id, "y"]]),
						DragSpecBuilder.drop_target("create-and-destroy", without)
					])
			)
		g.add_child(handle)
		root.add_child(g)

	# create/destroy
	var cad = GroupElement.new("create-and-destroy")
	cad.transform = Transform2D(0, Vector2(NODE_R + 15.0, NODE_R + 15.0))
	cad.add_child(CircleElement.new("cad-bg", {"cx":0.0,"cy":0.0,"r":NODE_R,"fill":Color.WHITE,"stroke":Color.BLACK,"stroke_width":2.0}))
	cad.add_child(LineElement.new("cad-h", {"x1":10.0,"y1":0.0,"x2":-10.0,"y2":0.0,"stroke":Color.BLACK,"stroke_width":2.0}))
	if not str(p_dragged_id).begins_with("node-"):
		cad.add_child(LineElement.new("cad-v", {"x1":0.0,"y1":10.0,"x2":0.0,"y2":-10.0,"stroke":Color.BLACK,"stroke_width":2.0}))
	cad.drag_spec_callback = func() -> DragSpec:
		var new_id = "n%d" % _next_id
		_next_id += 1
		var ns = p_state.duplicate(true)
		ns["nodes"] = (ns.get("nodes", {}) as Dictionary).duplicate(true)
		(ns["nodes"] as Dictionary)[new_id] = {"x": NODE_R + 15.0, "y": NODE_R + 15.0}
		return DragSpecBuilder.switch_to_state_and_follow(ns, "node-%s-handle" % new_id, DragSpecBuilder.vary(ns, [["nodes", new_id, "x"], ["nodes", new_id, "y"]]))
	root.add_child(cad)
	return root
