extends Node2D

## Ported/adapted from upstream Dragology demo: nodes-and-noodles.
## Stress type: node graph + continuous wire geometry, connector drag.
## Adaptation: SVG paths approximated with LineElement segments; withInitContext used for switchToStateAndFollow anchor.

var controller: DragController = null

const NODE_W = 90.0
const NODE_HEADER = 20.0
const PORT_SPACING = 22.0
const PORT_R = 5.0

const NODE_TYPES = {
	"mix": {"label": "Mix", "inputs": ["a", "b"], "outputs": ["out"]},
	"filter": {"label": "Filter", "inputs": ["in"], "outputs": ["out"]},
	"output": {"label": "Output", "inputs": ["in"], "outputs": []},
}

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _initial_state()
	controller.draggable = _render_draggable
	add_child(controller)

func _initial_state() -> Dictionary:
	return {
		"nodes": {
			"A": {"type": "mix", "x": 20.0, "y": 30.0},
			"B": {"type": "filter", "x": 200.0, "y": 10.0},
			"C": {"type": "output", "x": 380.0, "y": 40.0},
		},
		"wires": {
			"w1": {
				"from": {"type": "on-port", "nodeId": "A", "port": "out"},
				"to": {"type": "on-port", "nodeId": "B", "port": "in"},
			},
			"w2": {
				"from": {"type": "on-port", "nodeId": "B", "port": "out"},
				"to": {"type": "free", "x": 340.0, "y": 130.0},
			},
		},
	}

func _node_height(node_type: String) -> float:
	var nt: Dictionary = NODE_TYPES.get(node_type, {})
	var inputs: Array = nt.get("inputs", [])
	var outputs: Array = nt.get("outputs", [])
	var max_ports = max(max(inputs.size(), outputs.size()), 1)
	return NODE_HEADER + max_ports * PORT_SPACING + 6.0

func _port_y(count: int, idx: int, h: float) -> float:
	var start_y = NODE_HEADER + (h - NODE_HEADER - count * PORT_SPACING) / 2.0 + PORT_SPACING / 2.0
	return start_y + idx * PORT_SPACING

func _local_port_pos(node_type: String, port: String) -> Vector2:
	var nt: Dictionary = NODE_TYPES.get(node_type, {})
	var h = _node_height(node_type)
	var outputs: Array = nt.get("outputs", [])
	var inputs: Array = nt.get("inputs", [])
	var out_idx = outputs.find(port)
	if out_idx >= 0:
		return Vector2(NODE_W, _port_y(outputs.size(), out_idx, h))
	var in_idx = inputs.find(port)
	return Vector2(0.0, _port_y(inputs.size(), in_idx, h))

func _port_pos(state: Dictionary, node_id: String, port: String) -> Vector2:
	var node: Dictionary = state.get("nodes", {}).get(node_id, {})
	var lp = _local_port_pos(str(node.get("type", "")), port)
	return Vector2(float(node.get("x", 0.0)) + lp.x, float(node.get("y", 0.0)) + lp.y)

func _end_pos(state: Dictionary, end: Dictionary) -> Vector2:
	if str(end.get("type", "")) == "on-port":
		return _port_pos(state, str(end.get("nodeId", "")), str(end.get("port", "")))
	return Vector2(float(end.get("x", 0.0)), float(end.get("y", 0.0)))

func _next_wire_id(state: Dictionary) -> String:
	var i = 0
	while state.get("wires", {}).has("w%d" % i):
		i += 1
	return "w%d" % i

func _all_ports(state: Dictionary, side: String) -> Array:
	var out = []
	var nodes: Dictionary = state.get("nodes", {})
	for node_id in nodes.keys():
		var node: Dictionary = nodes[node_id]
		var nt: Dictionary = NODE_TYPES.get(str(node.get("type", "")), {})
		var ports: Array = nt.get("inputs" if side == "in" else "outputs", [])
		for p in ports:
			out.append({"nodeId": str(node_id), "port": str(p)})
	return out

func _bezier_path_d(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, steps: int = 16) -> String:
	var d = "M %.2f %.2f" % [p0.x, p0.y]
	for i in range(1, steps + 1):
		var t = float(i) / float(steps)
		var it = 1.0 - t
		var p = p0 * it * it * it + p1 * 3.0 * it * it * t + p2 * 3.0 * it * t * t + p3 * t * t * t
		d += " L %.2f %.2f" % [p.x, p.y]
	return d

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var frame = RectElement.new("outer-frame", {
		"x": 4.0, "y": 4.0, "width": 592.0, "height": 282.0,
		"fill": Color(0, 0, 0, 0), "stroke": Color("#666666"), "stroke_width": 3.0,
		"rx": 4.0, "ry": 4.0,
	})
	root.add_child(frame)
	var wires: Dictionary = p_state.get("wires", {})
	for wid in wires.keys():
		var wire: Dictionary = wires[wid]
		root.add_child(_render_wire(str(wid), wire, p_state, p_dragged_id))

	var nodes: Dictionary = p_state.get("nodes", {})
	for nid in nodes.keys():
		root.add_child(_render_node(str(nid), nodes[nid], p_state, p_dragged_id))
	return root

func _render_wire(wid: String, wire: Dictionary, p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var from_end: Dictionary = wire.get("from", {})
	var to_end: Dictionary = wire.get("to", {})
	var fpos = _end_pos(p_state, from_end)
	var tpos = _end_pos(p_state, to_end)
	var dx = maxf(absf(tpos.x - fpos.x) * 0.4, 30.0)
	var d = _bezier_path_d(fpos, fpos + Vector2(dx, 0), tpos - Vector2(dx, 0), tpos)

	var g = GroupElement.new("wire-" + wid)
	g.props["dragologyZIndex"] = 3
	var path_el = PathElement.new("wire-path-" + wid, {
		"d": d, "stroke": Color("#aaa"), "stroke_width": 2.0, "fill": Color.TRANSPARENT,
	})
	g.add_child(path_el)

	var from_r = 6.0 if str(from_end.get("type","")) == "free" else PORT_R
	var to_r = 6.0 if str(to_end.get("type","")) == "free" else PORT_R
	var from_fill = Color("#ccc") if str(from_end.get("type","")) == "free" else Color.TRANSPARENT
	var to_fill = Color("#ccc") if str(to_end.get("type","")) == "free" else Color.TRANSPARENT
	var from_stroke = Color("#999") if str(from_end.get("type","")) == "free" else Color.TRANSPARENT
	var to_stroke = Color("#999") if str(to_end.get("type","")) == "free" else Color.TRANSPARENT

	var from_c = CircleElement.new("wire-%s-from" % wid, {
		"cx": fpos.x, "cy": fpos.y, "r": from_r, "fill": from_fill, "stroke": from_stroke, "stroke_width": 1.0,
	})
	from_c.drag_spec_callback = func() -> DragSpec:
		return _end_drag_spec(wid, "from", p_state)
	g.add_child(from_c)

	var to_c = CircleElement.new("wire-%s-to" % wid, {
		"cx": tpos.x, "cy": tpos.y, "r": to_r, "fill": to_fill, "stroke": to_stroke, "stroke_width": 1.0,
	})
	to_c.drag_spec_callback = func() -> DragSpec:
		return _end_drag_spec(wid, "to", p_state)
	g.add_child(to_c)
	return g

func _end_drag_spec(wire_id: String, end_key: String, p_state: Dictionary) -> DragSpec:
	var side = "in" if end_key == "to" else "out"
	var snap_specs = []
	for p in _all_ports(p_state, side):
		var ns = p_state.duplicate(true)
		ns["wires"] = p_state["wires"].duplicate(true)
		var nw = p_state["wires"][wire_id].duplicate(true)
		nw[end_key] = {"type": "on-port", "nodeId": str(p["nodeId"]), "port": str(p["port"])}
		ns["wires"][wire_id] = nw
		snap_specs.append(DragSpecBuilder.fixed(ns))

	var end_pos = _end_pos(p_state, p_state["wires"][wire_id][end_key])
	var free_state = p_state.duplicate(true)
	free_state["wires"] = p_state["wires"].duplicate(true)
	var fw = p_state["wires"][wire_id].duplicate(true)
	fw[end_key] = {"type": "free", "x": end_pos.x, "y": end_pos.y}
	free_state["wires"][wire_id] = fw
	var vary_spec = DragSpecBuilder.vary(free_state, [["wires", wire_id, end_key, "x"], ["wires", wire_id, end_key, "y"]])

	var fw_after = free_state["wires"][wire_id]
	if str(fw_after.get("from", {}).get("type","")) == "free" and str(fw_after.get("to", {}).get("type","")) == "free":
		vary_spec = vary_spec.on_drop(func(s: Dictionary):
			var ns2 = s.duplicate(true)
			ns2["wires"] = s.get("wires", {}).duplicate(true)
			ns2["wires"].erase(wire_id)
			return ns2
		)

	return DragSpecBuilder.closest(snap_specs).when_far(vary_spec, {"gap": 20.0})

func _render_node(nid: String, node: Dictionary, p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var ntype = str(node.get("type", "mix"))
	var nt: Dictionary = NODE_TYPES.get(ntype, NODE_TYPES["mix"])
	var h = _node_height(ntype)
	var is_dragged = p_dragged_id == ("node-" + nid)
	var g = GroupElement.new("node-" + nid)
	g.transform = Transform2D(0, Vector2(float(node.get("x", 0.0)), float(node.get("y", 0.0))))
	g.props["dragologyZIndex"] = 5 if is_dragged else 1
	g.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.vary(p_state.duplicate(true), [["nodes", nid, "x"], ["nodes", nid, "y"]])

	var bg = RectElement.new("node-bg-" + nid, {
		"x": 0.0, "y": 0.0, "width": NODE_W, "height": h,
		"rx": 5.0, "ry": 5.0, "fill": Color("#fdfdfd"), "stroke": Color("#888888"), "stroke_width": 2.0,
	})
	g.add_child(bg)
	var header_line = LineElement.new("node-header-" + nid, {
		"x1": 0.0, "y1": NODE_HEADER, "x2": NODE_W, "y2": NODE_HEADER, "stroke": Color("#ddd"), "stroke_width": 1.0,
	})
	g.add_child(header_line)
	var label = TextElement.new("node-label-" + nid, {
		"text": str(nt.get("label", ntype)), "x": NODE_W / 2.0, "y": NODE_HEADER / 2.0 + 4.0,
		"font_size": 11, "fill": Color("#444"), "horizontal_align": 1,
	})
	g.add_child(label)

	# ports
	for side in ["in", "out"]:
		var ports: Array = nt.get("inputs" if side == "in" else "outputs", [])
		var colors = [Color("#4a9eff"), Color("#c0d8f0")] if side == "in" else [Color("#ff6b4a"), Color("#f0c8c0")]
		for port in ports:
			var lp = _local_port_pos(ntype, str(port))
			var wire_end_key = "to" if side == "in" else "from"
			var connected = false
			for wk in p_state.get("wires", {}).keys():
				var w: Dictionary = p_state["wires"][wk]
				var e: Dictionary = w.get(wire_end_key, {})
				if str(e.get("type","")) == "on-port" and str(e.get("nodeId","")) == nid and str(e.get("port","")) == str(port):
					connected = true
					break
			var port_id = "%s-%s-%s" % ["port" if side == "in" else "oport", nid, str(port)]
			var pc = CircleElement.new(port_id, {
				"cx": lp.x, "cy": lp.y, "r": PORT_R,
				"fill": colors[0] if connected else colors[1],
				"stroke": Color.WHITE, "stroke_width": 1.5,
			})
			if not connected:
				pc.drag_spec_callback = func() -> DragSpec:
					return _start_wire_drag(nid, str(port), side, p_state)
			g.add_child(pc)
			var tx = lp.x + (PORT_R + 4.0 if side == "in" else -(PORT_R + 4.0))
			var txt = TextElement.new("port-label-%s-%s-%s" % [nid, side, str(port)], {
				"text": str(port), "x": tx, "y": lp.y + 3.0, "font_size": 9, "fill": Color("#999"),
				"horizontal_align": 0 if side == "in" else 2,
			})
			g.add_child(txt)
	return g

func _start_wire_drag(node_id: String, port: String, side: String, p_state: Dictionary) -> DragSpec:
	var ppos = _port_pos(p_state, node_id, port)
	var wid = _next_wire_id(p_state)
	var fixed_end = {"type": "on-port", "nodeId": node_id, "port": port}
	var free_end = {"type": "free", "x": ppos.x, "y": ppos.y}
	var new_state = p_state.duplicate(true)
	new_state["wires"] = p_state.get("wires", {}).duplicate(true)
	if side == "out":
		new_state["wires"][wid] = {"from": fixed_end, "to": free_end}
	else:
		new_state["wires"][wid] = {"from": free_end, "to": fixed_end}
	var free_end_key = "to" if side == "out" else "from"
	var follow_id = "wire-%s-%s" % [wid, free_end_key]
	return DragSpecBuilder.switch_to_state_and_follow(new_state, follow_id).with_init_context({"anchor_pos": Vector2.ZERO})
