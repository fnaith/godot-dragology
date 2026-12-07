extends Node2D

## Ported from upstream Dragology demo: graph.
## Node drag/create/delete, Alt-create edge, endpoint snap/detach/cleanup, curved routing.

var controller: DragController = null
var _next_id := 100

const NODE_R = 20.0
const ARROW_HEAD_LENGTH = 20.0
const MIN_GAP = 30.0

func _initial() -> Dictionary:
	return {
		"nodes": {
			"1": {"x": 80.0, "y": 100.0},
			"2": {"x": 287.0, "y": 73.0},
			"3": {"x": 274.0, "y": 200.0},
			"4": {"x": 126.0, "y": 240.0},
		},
		"edges": {
			"1": {"from": "1", "to": "2"},
			"2": {"from": "2", "to": "3"},
			"3": {"from": "3", "to": "4"},
			"4": {"from": "4", "to": "1"},
			"5": {"from": "1", "to": "1"},
			"6": {"from": "1", "to": "2"},
			"7": {"from": "2", "to": "1"},
			"8": {"from": "1", "to": "3"},
			"9": {"from": "3", "to": "4"},
			"10": {"from": "4", "to": "3"},
		},
	}

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _initial()
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_R and controller != null:
		controller.state = _initial()

func _is_node_ref(ep) -> bool:
	return ep is String

func _endpoint_center(state: Dictionary, ep) -> Vector2:
	if _is_node_ref(ep):
		var n: Dictionary = (state.get("nodes", {}) as Dictionary).get(str(ep), {})
		return Vector2(float(n.get("x", 0.0)), float(n.get("y", 0.0)))
	if ep is Dictionary:
		return Vector2(float(ep.get("x", 0.0)), float(ep.get("y", 0.0)))
	return Vector2.ZERO

func _state_with_endpoint(state: Dictionary, edge_key: String, end_name: String, value) -> Dictionary:
	var ns = state.duplicate(true)
	ns["edges"] = (ns.get("edges", {}) as Dictionary).duplicate(true)
	var edges: Dictionary = ns["edges"]
	var e = (edges.get(edge_key, {}) as Dictionary).duplicate(true)
	e[end_name] = value
	edges[edge_key] = e
	return ns

func _cleanup_loose_edges(state: Dictionary) -> Dictionary:
	var ns = state.duplicate(true)
	var edges_in: Dictionary = (ns.get("edges", {}) as Dictionary).duplicate(true)
	var to_del = []
	for k in edges_in.keys():
		var e: Dictionary = edges_in[k]
		if not _is_node_ref(e.get("from", "")) or not _is_node_ref(e.get("to", "")):
			to_del.append(k)
	for k in to_del:
		edges_in.erase(k)
	ns["edges"] = edges_in
	return ns

func _pair_key(edge: Dictionary, edge_key: String) -> String:
	var from_ep = edge.get("from")
	var to_ep = edge.get("to")
	if not _is_node_ref(from_ep) or not _is_node_ref(to_ep):
		return "free:%s" % edge_key
	var a = str(from_ep)
	var b = str(to_ep)
	if a == b:
		return "%s=>%s" % [a, b]
	var arr = [a, b]
	arr.sort()
	return "%s<>%s" % [arr[0], arr[1]]

func _angle_to_deg(from: Vector2, to: Vector2) -> float:
	return rad_to_deg((to - from).angle())

func _polar_deg(length: float, angle_deg: float) -> Vector2:
	var r = deg_to_rad(angle_deg)
	return Vector2(cos(r), sin(r)) * length

func _compute_port_angles(state: Dictionary) -> Dictionary:
	var edges: Dictionary = state.get("edges", {})
	var pair_groups: Dictionary = {}
	for edge_key in edges.keys():
		var edge: Dictionary = edges[edge_key]
		var pk = _pair_key(edge, str(edge_key))
		if not pair_groups.has(pk):
			pair_groups[pk] = []
		(pair_groups[pk] as Array).append(str(edge_key))

	var node_ports: Dictionary = {} # node_id -> Array of {edge_key,end,ideal}
	for edge_key in edges.keys():
		var edge: Dictionary = edges[edge_key]
		var group: Array = pair_groups.get(_pair_key(edge, str(edge_key)), [str(edge_key)])
		var tiebreak = 0.0
		if group.size() > 1:
			tiebreak = float(group.find(str(edge_key))) * 0.01
		var from_center = _endpoint_center(state, edge.get("from"))
		var to_center = _endpoint_center(state, edge.get("to"))

		if _is_node_ref(edge.get("from")) and _is_node_ref(edge.get("to")) and str(edge.get("from")) == str(edge.get("to")):
			var nid = str(edge.get("from"))
			if not node_ports.has(nid): node_ports[nid] = []
			(node_ports[nid] as Array).append({"edge_key": str(edge_key), "end": "from", "ideal": -90.0 - 17.0 + tiebreak})
			(node_ports[nid] as Array).append({"edge_key": str(edge_key), "end": "to", "ideal": -90.0 + 17.0 + tiebreak})
		else:
			if _is_node_ref(edge.get("from")):
				var nidf = str(edge.get("from"))
				if not node_ports.has(nidf): node_ports[nidf] = []
				(node_ports[nidf] as Array).append({"edge_key": str(edge_key), "end": "from", "ideal": _angle_to_deg(from_center, to_center) - tiebreak})
			if _is_node_ref(edge.get("to")):
				var nidt = str(edge.get("to"))
				if not node_ports.has(nidt): node_ports[nidt] = []
				(node_ports[nidt] as Array).append({"edge_key": str(edge_key), "end": "to", "ideal": _angle_to_deg(to_center, from_center) + tiebreak})

	var assigned: Dictionary = {}
	for nid in node_ports.keys():
		var ports: Array = node_ports[nid]
		ports.sort_custom(func(a, b): return float(a["ideal"]) < float(b["ideal"]))
		var angles = []
		for p in ports: angles.append(float(p["ideal"]))
		for _iter in range(10):
			for i in range(angles.size()):
				var next_i = (i + 1) % angles.size()
				var gap = angles[next_i] - angles[i]
				if next_i == 0:
					gap += 360.0
				if gap < MIN_GAP:
					var push = (MIN_GAP - gap) / 2.0
					angles[i] -= push
					angles[next_i] += push
		for i in range(ports.size()):
			assigned["%s-%s" % [str(ports[i]["edge_key"]), str(ports[i]["end"])]] = angles[i]
	return assigned

func _resolve_endpoint(state: Dictionary, ep, edge_key: String, end_name: String, other_center: Vector2, assigned_angles: Dictionary) -> Dictionary:
	if _is_node_ref(ep):
		var angle = float(assigned_angles.get("%s-%s" % [edge_key, end_name], _angle_to_deg(_endpoint_center(state, ep), other_center)))
		var dir = _polar_deg(1.0, angle)
		var center = _endpoint_center(state, ep)
		return {"pos": center + dir * (NODE_R + 5.0), "dir": dir}
	else:
		var pos = _endpoint_center(state, ep)
		var d = other_center - pos
		var dir = d.normalized() if d.length() > 0.001 else Vector2(1, 0)
		return {"pos": pos, "dir": dir}

func _endpoint_drag_spec(p_state: Dictionary, edge_key: String, end_name: String) -> DragSpec:
	var nodes: Dictionary = p_state.get("nodes", {})
	var candidates = []
	for nid in nodes.keys():
		candidates.append(DragSpecBuilder.drop_target("node-%s-target" % str(nid), _state_with_endpoint(p_state, edge_key, end_name, str(nid))))
	# free-point far spec
	var edges: Dictionary = p_state.get("edges", {})
	var edge: Dictionary = edges.get(edge_key, {})
	var pos = _endpoint_center(p_state, edge.get(end_name))
	var far_state = _state_with_endpoint(p_state, edge_key, end_name, {"x": pos.x, "y": pos.y})
	var vary_spec = DragSpecBuilder.vary(far_state, [["edges", edge_key, end_name, "x"], ["edges", edge_key, end_name, "y"]])
	return DragSpecBuilder.closest(candidates).when_far(vary_spec, {"gap": 15.0}).on_drop(func(s): return _cleanup_loose_edges(s))

func _path_d_cubic(p0: Vector2, c1: Vector2, c2: Vector2, p1: Vector2) -> String:
	return "M %s %s C %s %s %s %s %s %s" % [p0.x, p0.y, c1.x, c1.y, c2.x, c2.y, p1.x, p1.y]

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("hint", {"text": "drag nodes; Alt=add edge; drag endpoints to connect/detach (R=reset)", "x": 10.0, "y": 16.0, "font_size": 11, "fill": Color("#6b7280")}))

	var nodes: Dictionary = p_state.get("nodes", {})
	var edges: Dictionary = p_state.get("edges", {})
	var assigned_angles = _compute_port_angles(p_state)

	# edges
	for key in edges.keys():
		var edge: Dictionary = edges[key]
		var edge_key = str(key)
		var from_center = _endpoint_center(p_state, edge.get("from"))
		var to_center = _endpoint_center(p_state, edge.get("to"))
		var from_res = _resolve_endpoint(p_state, edge.get("from"), edge_key, "from", to_center, assigned_angles)
		var to_res = _resolve_endpoint(p_state, edge.get("to"), edge_key, "to", from_center, assigned_angles)
		var from_pos: Vector2 = from_res["pos"]
		var to_pos: Vector2 = to_res["pos"]
		var from_dir: Vector2 = from_res["dir"]
		var to_dir: Vector2 = to_res["dir"]

		var is_self_loop = _is_node_ref(edge.get("from")) and _is_node_ref(edge.get("to")) and str(edge.get("from")) == str(edge.get("to"))
		var edge_dist = from_pos.distance_to(to_pos)
		var handle_len = 40.0 if is_self_loop else edge_dist * 0.4
		var cp1 = from_pos + from_dir * handle_len
		var cp2 = to_pos + to_dir * handle_len

		var tail_pos = from_pos + (cp1 - from_pos).normalized() * 5.0 if _is_node_ref(edge.get("from")) else from_pos
		var head_len = ARROW_HEAD_LENGTH if is_self_loop else maxf(8.0, minf(ARROW_HEAD_LENGTH, edge_dist * 0.4))
		var arrow_dir = (to_pos - cp2).normalized() if (to_pos - cp2).length() > 0.001 else to_dir * -1.0
		var arrow_butt = to_pos - arrow_dir * head_len
		var cp2_adj = cp2 - arrow_dir * head_len

		root.add_child(PathElement.new("edge-%s" % edge_key, {"d": _path_d_cubic(tail_pos, cp1, cp2_adj, arrow_butt), "fill": Color.TRANSPARENT, "stroke": Color.BLACK, "stroke_width": 2.0}))

		# arrowhead
		var tip = to_pos
		var side = Vector2(-arrow_dir.y, arrow_dir.x)
		var base = tip - arrow_dir * head_len
		var pts = PackedVector2Array([tip, base + side * (head_len * 0.35), base - side * (head_len * 0.35)])
		var head = PolygonElement.new("head-%s" % edge_key, {"points": pts, "fill": Color.BLACK, "stroke": Color.BLACK, "stroke_width": 1.0})
		head.props["dragologyZIndex"] = 1
		head.drag_spec_callback = func() -> DragSpec:
			return _endpoint_drag_spec(p_state, edge_key, "to")
		root.add_child(head)

		# tail handle
		var tail = CircleElement.new("tail-%s" % edge_key, {"cx": tail_pos.x, "cy": tail_pos.y, "r": 8.0, "fill": Color.WHITE, "stroke": Color.BLACK, "stroke_width": 2.0})
		tail.props["dragologyZIndex"] = 1
		tail.drag_spec_callback = func() -> DragSpec:
			return _endpoint_drag_spec(p_state, edge_key, "from")
		root.add_child(tail)

	# nodes
	for key in nodes.keys():
		var node: Dictionary = nodes[key]
		var node_id = str(key)
		var g = GroupElement.new("node-" + node_id)
		g.transform = Transform2D(0, Vector2(float(node.get("x", 0.0)), float(node.get("y", 0.0))))
		var target = CircleElement.new("node-%s-target" % node_id, {"cx": 0.0, "cy": 0.0, "r": NODE_R + 15.0, "fill": Color.TRANSPARENT})
		target.props["dragologyZIndex"] = -1
		g.add_child(target)
		var handle = CircleElement.new("node-%s-handle" % node_id, {"cx": 0.0, "cy": 0.0, "r": NODE_R, "fill": Color.BLACK})
		handle.drag_spec_callback = func() -> DragSpec:
			return DragSpecBuilder.react_to(func(): return Input.is_key_pressed(KEY_ALT), func(alt_down):
				if bool(alt_down):
					var new_id = "e%d" % _next_id
					_next_id += 1
					var ns = p_state.duplicate(true)
					ns["edges"] = (ns.get("edges", {}) as Dictionary).duplicate(true)
					var from_node: Dictionary = (p_state.get("nodes", {}) as Dictionary).get(node_id, {})
					(ns["edges"] as Dictionary)[new_id] = {"from": node_id, "to": {"x": float(from_node.get("x", 0.0)) + 30.0, "y": float(from_node.get("y", 0.0)) - 30.0}}
					return DragSpecBuilder.switch_to_state_and_follow(ns, "head-%s" % new_id, _endpoint_drag_spec(ns, new_id, "to"))
				else:
					var without = p_state.duplicate(true)
					without["nodes"] = (without.get("nodes", {}) as Dictionary).duplicate(true)
					without["edges"] = (without.get("edges", {}) as Dictionary).duplicate(true)
					(without["nodes"] as Dictionary).erase(node_id)
					var to_del = []
					for ek in (without["edges"] as Dictionary).keys():
						var ed: Dictionary = without["edges"][ek]
						if str(ed.get("from", "")) == node_id or str(ed.get("to", "")) == node_id:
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
	cad.add_child(CircleElement.new("cad-bg", {"cx": 0.0, "cy": 0.0, "r": NODE_R, "fill": Color.WHITE, "stroke": Color.BLACK, "stroke_width": 2.0}))
	cad.add_child(LineElement.new("cad-h", {"x1": 10.0, "y1": 0.0, "x2": -10.0, "y2": 0.0, "stroke": Color.BLACK, "stroke_width": 2.0}))
	if not str(p_dragged_id).begins_with("node-"):
		cad.add_child(LineElement.new("cad-v", {"x1": 0.0, "y1": 10.0, "x2": 0.0, "y2": -10.0, "stroke": Color.BLACK, "stroke_width": 2.0}))
	cad.drag_spec_callback = func() -> DragSpec:
		var new_id = "n%d" % _next_id
		_next_id += 1
		var ns = p_state.duplicate(true)
		ns["nodes"] = (ns.get("nodes", {}) as Dictionary).duplicate(true)
		(ns["nodes"] as Dictionary)[new_id] = {"x": NODE_R + 15.0, "y": NODE_R + 15.0}
		return DragSpecBuilder.switch_to_state_and_follow(ns, "node-%s-handle" % new_id, DragSpecBuilder.vary(ns, [["nodes", new_id, "x"], ["nodes", new_id, "y"]]))
	root.add_child(cad)
	return root
