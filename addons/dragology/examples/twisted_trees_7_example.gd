extends Node2D

## Ported from upstream Dragology demo: twisted-trees (7-node).
## Drag fg nodes across bg tree to change tree morphism.

var controller: DragController = null

const BG_NODE_GAP = 18.0
const FG_NODE_SIZE = 22.0
const FG_NODE_GAP = 8.0
const BG_NODE_PADDING = 5.0

var _tree7: Dictionary
var _all_morphs_7: Array = []
var _node_by_id_cache := {}
var _node_dist_cache := {}

func _ready() -> void:
	_tree7 = _add_parents({
		"id": "root", "children": [
			{"id": "a", "children": [
				{"id": "a1", "children": []},
				{"id": "a2", "children": []},
			]},
			{"id": "b", "children": [
				{"id": "b1", "children": []},
				{"id": "b2", "children": []},
			]},
		],
	}, "")
	_all_morphs_7 = _get_all_morphs(_tree7, _tree7)
	_prewarm_dist_cache(_tree7)
	_build_groups(_all_morphs_7)
	_bg_draw_node = load("res://addons/dragology/examples/twisted_trees_draw_node.gd").new()
	controller = DragController.new()
	var initial_morph = _all_morphs_7[0] if not _all_morphs_7.is_empty() else {}
	controller.initial_state = {"morph": initial_morph, "highlightedBgNode": ""}
	controller.draggable = _render_draggable
	add_child(controller)

# --- tree utils ---

func _add_parents(node: Dictionary, parent_id: String) -> Dictionary:
	var n := {"id": str(node.get("id", "")), "parentId": parent_id, "children": []}
	var children_out: Array = []
	for child in node.get("children", []):
		children_out.append(_add_parents(child, n["id"]))
	n["children"] = children_out
	return n

func _nodes_in_tree(root: Dictionary) -> Array:
	var out: Array = []
	_visit_nodes(root, out)
	return out

func _visit_nodes(node: Dictionary, out: Array) -> void:
	out.append(node)
	for child in node.get("children", []):
		_visit_nodes(child, out)

func _get_node_by_id(tree: Dictionary, id: String) -> Dictionary:
	var key = str(id)
	if _node_by_id_cache.has(key):
		return _node_by_id_cache[key]
	for n in _nodes_in_tree(tree):
		var nid = str(n.get("id", ""))
		_node_by_id_cache[nid] = n
		if nid == key:
			return n
	return {}

func _build_parent_map(node: Dictionary, out: Dictionary) -> void:
	for c in node.get("children", []):
		out[str(c.get("id", ""))] = node
		_build_parent_map(c, out)

func _node_dist(a: Dictionary, b: Dictionary, root: Dictionary) -> int:
	var ka = str(a.get("id",""))
	var kb = str(b.get("id",""))
	var ck = ka + "|" + kb
	if _node_dist_cache.has(ck):
		return _node_dist_cache[ck]
	var parent_by_id := {}
	_build_parent_map(root, parent_by_id)
	var visited := {ka: true}
	var todo: Array = [[a, 0]]
	while not todo.is_empty():
		var cur = todo.pop_front()
		var node: Dictionary = cur[0]
		var dist: int = cur[1]
		var nid = str(node.get("id", ""))
		if nid == kb:
			_node_dist_cache[ck] = dist
			_node_dist_cache[kb + "|" + ka] = dist
			return dist
		var nexts: Array = []
		for c in node.get("children", []):
			nexts.append(c)
		if parent_by_id.has(nid):
			nexts.append(parent_by_id[nid])
		for nxt in nexts:
			var nid2 = str(nxt.get("id", ""))
			if not visited.has(nid2):
				visited[nid2] = true
				todo.append([nxt, dist + 1])
	_node_dist_cache[ck] = 9999
	return 9999

func _get_all_morphs(domain: Dictionary, codomain: Dictionary) -> Array:
	var results: Array = []
	var memo := {}
	for codomain_node in _nodes_in_tree(codomain):
		for m in _find_morphs_for_subtree(domain, codomain_node, memo):
			results.append(m)
	return results

func _find_morphs_for_subtree(domain_node: Dictionary, codomain_node: Dictionary, memo: Dictionary) -> Array:
	var key = str(domain_node.get("id", "")) + "->" + str(codomain_node.get("id", ""))
	if memo.has(key):
		return memo[key]
	var base := {str(domain_node.get("id", "")): str(codomain_node.get("id", ""))}
	var domain_children: Array = domain_node.get("children", [])
	if domain_children.is_empty():
		memo[key] = [base]
		return [base]
	var codomain_subtree_nodes = _nodes_in_tree(codomain_node)
	var child_morph_options: Array = []
	for domain_child in domain_children:
		var morphs_for_this_child: Array = []
		for codomain_target in codomain_subtree_nodes:
			for m in _find_morphs_for_subtree(domain_child, codomain_target, memo):
				morphs_for_this_child.append(m)
		child_morph_options.append(morphs_for_this_child)
	var combined = _cartesian_product(child_morph_options)
	var result: Array = []
	for child_morph_list in combined:
		var merged = base.duplicate(true)
		for child_morph in child_morph_list:
			for k in child_morph.keys():
				merged[str(k)] = str(child_morph[k])
		result.append(merged)
	memo[key] = result
	return result

func _cartesian_product(arrays: Array) -> Array:
	if arrays.is_empty():
		return [[]]
	if arrays.size() == 1:
		var out: Array = []
		for x in arrays[0]:
			out.append([x])
		return out
	var first: Array = arrays[0]
	var rest: Array = arrays.slice(1)
	var rest_product = _cartesian_product(rest)
	var result: Array = []
	for item in first:
		for rest_items in rest_product:
			var row: Array = [item]
			for r in rest_items:
				row.append(r)
			result.append(row)
	return result

func _overlap_intervals(a_length: float, a_anchor: float, b_length: float, b_anchor: float) -> Dictionary:
	if a_length >= b_length:
		var b_offset = maxf(0.0, minf(a_length - b_length, a_anchor - b_anchor))
		return {"aOffset": 0.0, "bOffset": b_offset, "length": a_length}
	var a_offset = maxf(0.0, minf(b_length - a_length, b_anchor - a_anchor))
	return {"aOffset": a_offset, "bOffset": 0.0, "length": b_length}


func _prewarm_dist_cache(tree: Dictionary) -> void:
	var nodes = _nodes_in_tree(tree)
	for a in nodes:
		for b in nodes:
			_node_dist(a, b, tree)
var _groups_by_node := {}
var _bg_draw_node: Node2D = null
var _last_deferred_edges: Array = []
var _last_centers: Dictionary = {}
var _last_bg_draw_payload: Dictionary = {"circles": [], "polylines": []}
var _idle_edges_applied := false

func _build_groups(all_morphs: Array) -> void:
	_groups_by_node = {}
	if all_morphs.is_empty():
		return
	var keys = (all_morphs[0] as Dictionary).keys()
	for node_id in keys:
		var g := {}
		for m in all_morphs:
			var k = str((m as Dictionary).get(node_id, ""))
			if not g.has(k):
				g[k] = []
			(g[k] as Array).append(m)
		_groups_by_node[str(node_id)] = g# --- drag spec ---

func _drag_spec(dragged_node_id: String, ctx: Dictionary) -> DragSpec:
	var morph: Dictionary = ctx.get("morph", {})
	var domain_ids: Array = morph.keys()
	var new_morphs: Array = []
	var groups: Dictionary = _groups_by_node.get(dragged_node_id, {})
	if groups.is_empty():
		# fallback
		var all_morphs: Array = ctx.get("allMorphs", [])
		var tmp := {}
		for m in all_morphs:
			var k = str(m.get(dragged_node_id, ""))
			if not tmp.has(k): tmp[k] = []
			(tmp[k] as Array).append(m)
		groups = tmp

	for k in groups.keys():
		var best = null
		var best_score = 999999
		for cand in groups[k]:
			var score = 0
			for node_id in domain_ids:
				var a = _get_node_by_id(ctx.get("codomainTree", {}), str(morph.get(node_id, "")))
				var b = _get_node_by_id(ctx.get("codomainTree", {}), str(cand.get(node_id, "")))
				if not a.is_empty() and not b.is_empty():
					score += _node_dist(a, b, ctx.get("codomainTree", {}))
			if score < best_score:
				best_score = score
				best = cand
		if best != null:
			new_morphs.append(best)

	var states: Array = []
	for m in new_morphs:
		states.append({"morph": m})
	return DragSpecBuilder.between(states, {"interpolation": "natural-neighbor"}).with_branch_transition(150).with_snap_radius(20.0, {"transition": true})


func _cardinal_path(points: Array) -> String:
	# Cardinal spline (tension 0), similar to d3 curveCardinal.
	if points.size() < 2:
		return ""
	if points.size() == 2:
		var a: Vector2 = points[0]
		var b: Vector2 = points[1]
		return "M %.2f %.2f L %.2f %.2f" % [a.x, a.y, b.x, b.y]
	var pts: Array = []
	pts.append(points[0])
	for p in points:
		pts.append(p)
	pts.append(points[points.size() - 1])
	var d = "M %.2f %.2f" % [pts[1].x, pts[1].y]
	for i in range(1, pts.size() - 2):
		var p0: Vector2 = pts[i - 1]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[i + 1]
		var p3: Vector2 = pts[i + 2]
		var cp1 = p1 + (p2 - p0) / 6.0
		var cp2 = p2 - (p3 - p1) / 6.0
		d += " C %.2f %.2f, %.2f %.2f, %.2f %.2f" % [cp1.x, cp1.y, cp2.x, cp2.y, p2.x, p2.y]
	return d
func _cardinal_points(points: Array, segments_per_curve: int = 8) -> Array:
	# Sample a cardinal spline (tension 0, d3-like) into polyline points.
	if points.size() < 2:
		return []
	if points.size() == 2:
		return [points[0], points[1]]
	var pts: Array = []
	pts.append(points[0])
	for p in points:
		pts.append(p)
	pts.append(points[points.size() - 1])
	var out: Array = []
	for i in range(1, pts.size() - 2):
		var p0: Vector2 = pts[i - 1]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[i + 1]
		var p3: Vector2 = pts[i + 2]
		var cp1 = p1 + (p2 - p0) / 6.0
		var cp2 = p2 - (p3 - p1) / 6.0
		for s in range(segments_per_curve + 1):
			if i > 1 and s == 0:
				continue
			var t = float(s) / float(segments_per_curve)
			var it = 1.0 - t
			var q = p1 * it * it * it + cp1 * 3.0 * it * it * t + cp2 * 3.0 * it * t * t + p2 * t * t * t
			out.append(q)
	return out

func _process(_delta: float) -> void:
	if controller == null or _bg_draw_node == null:
		return
	if not controller.sync_layer or not controller.sync_layer.node_pool:
		return
	if controller.status != DragController.Status.DRAGGING:
		if not _idle_edges_applied:
			_bg_draw_node.set_draw_props({"circles": [], "polylines": _last_bg_draw_payload.get("polylines", [])})
			_idle_edges_applied = true
		return
	_idle_edges_applied = false
	# Rebuild fg edges using actual interpolated node positions to avoid disconnects.
	var polylines: Array = []
	for e in _last_deferred_edges:
		var kind = str(e.get("kind", ""))
		var from_id = str(e.get("from_fg", ""))
		var to_id = str(e.get("to_fg", ""))
		var from_node = controller.sync_layer.node_pool.get(from_id, null)
		var to_node = controller.sync_layer.node_pool.get(to_id, null)
		if from_node == null or to_node == null:
			continue
		var from_l: Vector2 = (from_node as Node2D).position
		var to_l: Vector2 = (to_node as Node2D).position
		var pts: Array = []
		if kind == "direct":
			pts = _cardinal_points([from_l, from_l, to_l], 10)
		elif kind == "via":
			var inter = e.get("intermediate_abs", null)
			if inter is Vector2:
				pts = _cardinal_points([from_l, (inter as Vector2), to_l], 10)
		if pts.size() >= 2:
			polylines.append({"points": pts, "stroke": Color("black"), "width": 2.0})
	_bg_draw_node.set_draw_props({"circles": [], "polylines": polylines})

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("twisted-root")
	root.add_child(TextElement.new("hint", {
		"text": "drag nodes to change morphism (7-node twisted tree)",
		"x": 10.0, "y": 12.0, "font_size": 10, "fill": Color("#374151"),
	}))

	var morph: Dictionary = p_state.get("morph", {})
	if morph.is_empty() and not _all_morphs_7.is_empty():
		morph = _all_morphs_7[0]
	# Guard: ignore partially interpolated/invalid morphs (can happen during drag interpolation).
	var _valid_bg := {}
	for _n in _nodes_in_tree(_tree7):
		_valid_bg[str(_n.get("id", ""))] = true
	var _morph_ok := not morph.is_empty()
	for _k in morph.keys():
		if not _valid_bg.has(str(morph.get(_k, ""))):
			_morph_ok = false
			break
	if not _morph_ok:
		morph = _all_morphs_7[0] if not _all_morphs_7.is_empty() else {}

	var ctx := {
		"morph": morph.duplicate(true),
		"highlightedBgNode": str(p_state.get("highlightedBgNode", "")),
		"draggedId": p_dragged_id,
		"domainTree": _tree7,
		"codomainTree": _tree7,
		"allMorphs": _all_morphs_7,
	}
	var centers := {}
	var deferred_edges: Array = []
	var fg_nodes_out: Array = []
	var fg_edge_payload := {"circles": [], "polylines": []}
	var top = Vector2(6, 18)
	var bg = _draw_bg_subtree(_tree7, [_tree7], ctx, top, centers, deferred_edges, fg_nodes_out)
	var bg_wrap = GroupElement.new("bg-wrap")
	bg_wrap.transform = Transform2D(0, top)
	bg_wrap.add_child(bg["element"])
	root.add_child(bg_wrap)

	for e in deferred_edges:
		var kind = str(e.get("kind", ""))
		var from_id = str(e.get("from_fg", ""))
		var to_id = str(e.get("to_fg", ""))
		if kind == "":
			continue
		var from_c = centers.get("fg:%s" % from_id, null)
		var to_c = centers.get("fg:%s" % to_id, null)
		if not (from_c is Vector2) or not (to_c is Vector2):
			continue
		var from_l = (from_c as Vector2)
		var to_l = (to_c as Vector2)
		var pts: Array = []
		if kind == "direct":
			pts = _cardinal_points([from_l, from_l, to_l], 10)
		elif kind == "via":
			var inter = e.get("intermediate_abs", null)
			if inter is Vector2:
				pts = _cardinal_points([from_l, (inter as Vector2), to_l], 10)
		if pts.size() >= 2:
			fg_edge_payload["polylines"].append({"points": pts, "stroke": Color("black"), "width": 2.0})

	_last_deferred_edges = deferred_edges.duplicate(true)
	_last_centers = centers.duplicate(true)
	_last_bg_draw_payload = fg_edge_payload
	_idle_edges_applied = false
	# Batched fg edges only (bg uses interpolatable elements for smooth deformation)
	var fg_lines_wrap = CustomElementWrapper.new("twisted-fg-lines", _bg_draw_node)
	fg_lines_wrap.props = {"draw_payload": fg_edge_payload}
	root.add_child(fg_lines_wrap)

	# Render fg nodes at root level (draggable).
	for n in fg_nodes_out:
		var fg_id = str(n.get("id", ""))
		var center = n.get("center", Vector2.ZERO)
		var circle = CircleElement.new(fg_id, {
			"cx": 0.0,
			"cy": 0.0,
			"r": FG_NODE_SIZE / 2.0,
			"fill": Color("black"),
			"opacity": 1.0,
		})
		circle.transform = Transform2D(0, center)
		circle.drag_spec_callback = func() -> DragSpec:
			return _drag_spec(fg_id, ctx)
		root.add_child(circle)
	return root

func _draw_bg_subtree(bg_node: Dictionary, fg_nodes: Array, ctx: Dictionary, abs_origin: Vector2, centers: Dictionary, deferred_edges: Array, fg_nodes_out: Array = [], draw_payload: Dictionary = {}) -> Dictionary:
	var bg_id = str(bg_node.get("id", ""))
	var morph: Dictionary = ctx.get("morph", {})
	var fg_here: Array = []
	var fg_below: Array = []
	for n in fg_nodes:
		if str(morph.get(str(n.get("id", "")), "")) == bg_id:
			fg_here.append(n)
		else:
			fg_below.append(n)

	var bg_node_layout = _layout_bg_node_with_fg_nodes_inside(bg_node, fg_here, ctx)
	var fg_below_for_children: Array = fg_below.duplicate()
	for n in bg_node_layout.get("fgNodesBelow", []):
		fg_below_for_children.append(n)

	var children: Array = bg_node.get("children", [])
	var g = GroupElement.new("bg-node-group-%s" % bg_id)
	if children.is_empty():
		var bg_node_r = _draw_bg_node_with_fg_nodes_inside(bg_node, fg_here, ctx, abs_origin, centers, deferred_edges, fg_nodes_out, draw_payload)
		g.add_child(bg_node_r["element"])
		centers["bg:%s" % bg_id] = abs_origin + bg_node_r["rootCenter"]
		return {"element": g, "w": bg_node_r["w"], "h": bg_node_r["h"], "rootCenter": bg_node_r["rootCenter"]}

	var child_layouts: Array = []
	for child in children:
		child_layouts.append(_layout_bg_subtree(child, fg_below_for_children.duplicate(), ctx))
	var children_width = 0.0
	for i in range(child_layouts.size()):
		children_width += float(child_layouts[i]["w"])
		if i > 0:
			children_width += BG_NODE_GAP
	var ov = _overlap_intervals(float(bg_node_layout["w"]), float(bg_node_layout["w"]) / 2.0, children_width, children_width / 2.0)
	var a_offset = float(ov["aOffset"])
	var b_offset = float(ov["bOffset"])
	var width = float(ov["length"])

	var bg_node_r = _draw_bg_node_with_fg_nodes_inside(bg_node, fg_here, ctx, abs_origin + Vector2(a_offset, 0), centers, deferred_edges, fg_nodes_out, draw_payload)
	var bg_wrap = GroupElement.new("bg-node-wrap-%s" % bg_id)
	bg_wrap.transform = Transform2D(0, Vector2(a_offset, 0))
	bg_wrap.add_child(bg_node_r["element"])
	g.add_child(bg_wrap)
	var bg_center_abs = abs_origin + Vector2(a_offset, 0) + bg_node_r["rootCenter"]
	centers["bg:%s" % bg_id] = bg_center_abs

	var x = b_offset
	var y = float(bg_node_r["h"]) + BG_NODE_GAP
	var max_y = float(bg_node_r["h"])
	for i in range(children.size()):
		var child = children[i]
		var child_local_origin = Vector2(x, y)
		var child_r = _draw_bg_subtree(child, fg_below_for_children.duplicate(), ctx, abs_origin + child_local_origin, centers, deferred_edges, fg_nodes_out, draw_payload)
		var child_wrap = GroupElement.new("bg-child-wrap-%s" % str(child.get("id","")))
		child_wrap.transform = Transform2D(0, child_local_origin)
		child_wrap.add_child(child_r["element"])
		g.add_child(child_wrap)

		var child_center_abs = centers.get("bg:%s" % str(child.get("id","")), abs_origin + child_local_origin + child_r["rootCenter"])
		var bg_edge = LineElement.new("bg-edge-%s-%s" % [bg_id, str(child.get("id",""))], {
			"x1": (bg_center_abs - abs_origin).x,
			"y1": (bg_center_abs - abs_origin).y,
			"x2": (child_center_abs - abs_origin).x,
			"y2": (child_center_abs - abs_origin).y,
			"stroke": Color("lightgray"),
			"stroke_width": 12.0,
			"opacity": 1.0,
		})
		bg_edge.props["dragologyZIndex"] = -2
		g.add_child(bg_edge)
		x += float(child_r["w"]) + BG_NODE_GAP
		max_y = maxf(max_y, y + float(child_r["h"]))

	return {"element": g, "w": width, "h": max_y, "rootCenter": Vector2(a_offset, 0) + bg_node_r["rootCenter"]}

func _layout_bg_subtree(bg_node: Dictionary, fg_nodes: Array, ctx: Dictionary) -> Dictionary:
	# layout-only pass (no element creation, no centers). Used for sibling width calculation.
	var bg_id = str(bg_node.get("id", ""))
	var morph: Dictionary = ctx.get("morph", {})
	var fg_here: Array = []
	var fg_below: Array = []
	for n in fg_nodes:
		if str(morph.get(str(n.get("id", "")), "")) == bg_id:
			fg_here.append(n)
		else:
			fg_below.append(n)
	var bg_node_r = _layout_bg_node_with_fg_nodes_inside(bg_node, fg_here, ctx)
	for n in bg_node_r.get("fgNodesBelow", []):
		fg_below.append(n)
	var children: Array = bg_node.get("children", [])
	if children.is_empty():
		return {"w": bg_node_r["w"], "h": bg_node_r["h"], "rootCenter": bg_node_r["rootCenter"]}
	var child_rs: Array = []
	for child in children:
		child_rs.append(_layout_bg_subtree(child, fg_below.duplicate(), ctx))
	var children_width = 0.0
	for i in range(child_rs.size()):
		children_width += float(child_rs[i]["w"])
		if i > 0:
			children_width += BG_NODE_GAP
	var ov = _overlap_intervals(float(bg_node_r["w"]), float(bg_node_r["w"]) / 2.0, children_width, children_width / 2.0)
	var width = float(ov["length"])
	var y = float(bg_node_r["h"]) + BG_NODE_GAP
	var max_y = float(bg_node_r["h"])
	var x = float(ov["bOffset"])
	for i in range(child_rs.size()):
		var child_r = child_rs[i]
		max_y = maxf(max_y, y + float(child_r["h"]))
		x += float(child_r["w"]) + BG_NODE_GAP
	return {"w": width, "h": max_y, "rootCenter": Vector2(float(ov["aOffset"]), 0) + bg_node_r["rootCenter"]}

func _draw_bg_node_with_fg_nodes_inside(bg_node: Dictionary, fg_nodes_here: Array, ctx: Dictionary, abs_origin: Vector2, centers: Dictionary, deferred_edges: Array, fg_nodes_out: Array = [], draw_payload: Dictionary = {}) -> Dictionary:
	var bg_id = str(bg_node.get("id", ""))
	# layout pass (no side effects)
	var x = BG_NODE_PADDING
	var y = BG_NODE_PADDING
	var max_x = x + 10.0
	var max_y = y + 10.0
	var fg_nodes_below: Array = []
	for fg_node in fg_nodes_here:
		var lr = _layout_fg_subtree_in_bg_node(fg_node, bg_id, ctx)
		max_x = maxf(max_x, x + float(lr["w"]))
		max_y = maxf(max_y, y + float(lr["h"]))
		x += float(lr["w"]) + FG_NODE_GAP
		fg_nodes_below.append_array(lr.get("fgNodesBelow", []))
	max_x += BG_NODE_PADDING
	max_y += BG_NODE_PADDING
	var node_center_in_rect = Vector2(max_x / 2.0, max_y / 2.0)
	var circle_radius = node_center_in_rect.length()
	var node_center_in_circle = Vector2(circle_radius, circle_radius)
	var offset = node_center_in_circle - node_center_in_rect

	# draw pass (record centers/edges only)
	x = BG_NODE_PADDING
	y = BG_NODE_PADDING
	for fg_node in fg_nodes_here:
		var fg_abs = abs_origin + offset + Vector2(x, y)
		var r = _draw_fg_subtree_in_bg_node(fg_node, bg_id, ctx, fg_abs, centers, deferred_edges, fg_nodes_out)
		x += float(r["w"]) + FG_NODE_GAP

	var circle = CircleElement.new("bg-circle-%s" % bg_id, {
		"cx": node_center_in_circle.x,
		"cy": node_center_in_circle.y,
		"r": circle_radius,
		"fill": Color("#93c5fd") if str(ctx.get("highlightedBgNode", "")) == bg_id else Color("lightgray"),
		"stroke": Color.TRANSPARENT,
		"stroke_width": 0.0,
		"opacity": 1.0,
	})
	circle.props["dragologyZIndex"] = -1
	var g = GroupElement.new("bg-node-%s" % bg_id)
	g.add_child(circle)
	centers["bg:%s" % bg_id] = abs_origin + node_center_in_circle
	return {
		"element": g,
		"w": 2.0 * circle_radius,
		"h": 2.0 * circle_radius,
		"fgNodesBelow": fg_nodes_below,
		"rootCenter": node_center_in_circle,
	}
func _layout_bg_node_with_fg_nodes_inside(bg_node: Dictionary, fg_nodes_here: Array, ctx: Dictionary) -> Dictionary:
	var x = BG_NODE_PADDING
	var y = BG_NODE_PADDING
	var max_x = x + 10.0
	var max_y = y + 10.0
	var fg_nodes_below: Array = []
	for fg_node in fg_nodes_here:
		var r = _layout_fg_subtree_in_bg_node(fg_node, str(bg_node.get("id","")), ctx)
		max_x = maxf(max_x, x + float(r["w"]))
		max_y = maxf(max_y, y + float(r["h"]))
		x += float(r["w"]) + FG_NODE_GAP
		fg_nodes_below.append_array(r.get("fgNodesBelow", []))
	max_x += BG_NODE_PADDING
	max_y += BG_NODE_PADDING
	var node_center_in_rect = Vector2(max_x / 2.0, max_y / 2.0)
	var circle_radius = node_center_in_rect.length()
	var node_center_in_circle = Vector2(circle_radius, circle_radius)
	return {"w": 2.0 * circle_radius, "h": 2.0 * circle_radius, "fgNodesBelow": fg_nodes_below, "rootCenter": node_center_in_circle}

func _draw_fg_subtree_in_bg_node(fg_node: Dictionary, bg_node_id: String, ctx: Dictionary, abs_origin: Vector2, centers: Dictionary, deferred_edges: Array, fg_nodes_out: Array = []) -> Dictionary:
	var fg_id = str(fg_node.get("id", ""))
	var morph: Dictionary = ctx.get("morph", {})
	var children: Array = fg_node.get("children", [])

	var child_layouts: Array = []
	var children_x = 0.0
	var children_max_h = 0.0
	var fg_nodes_below: Array = []
	for i in range(children.size()):
		var child = children[i]
		if i > 0:
			children_x += FG_NODE_GAP
		var child_id = str(child.get("id", ""))
		if str(morph.get(child_id, "")) == bg_node_id:
			var lr = _layout_fg_subtree_in_bg_node(child, bg_node_id, ctx)
			child_layouts.append({"same": true, "child": child, "layout": lr, "x": children_x})
			children_x += float(lr["w"])
			children_max_h = maxf(children_max_h, float(lr["h"]))
			fg_nodes_below.append_array(lr.get("fgNodesBelow", []))
		else:
			child_layouts.append({"same": false, "child": child, "x": children_x})
			fg_nodes_below.append(child)

	var node_x = 0.0
	var children_transform = Vector2.ZERO
	if children_x < FG_NODE_SIZE:
		node_x = FG_NODE_SIZE / 2.0
		children_transform = Vector2((FG_NODE_SIZE - children_x) / 2.0, FG_NODE_SIZE + FG_NODE_GAP)
	else:
		node_x = children_x / 2.0
		children_transform = Vector2(0.0, FG_NODE_SIZE + FG_NODE_GAP)

	var node_center = Vector2(node_x, FG_NODE_SIZE / 2.0)
	centers["fg:%s" % fg_id] = abs_origin + node_center
	fg_nodes_out.append({"id": fg_id, "center": abs_origin + node_center})

	for item in child_layouts:
		var child = item["child"]
		var child_id = str(child.get("id", ""))
		var child_local_x = float(item["x"])
		var edge_key = "fg-edge-%s-%s" % [fg_id, child_id]
		if bool(item.get("same", false)):
			var child_abs = abs_origin + children_transform + Vector2(child_local_x, 0)
			_draw_fg_subtree_in_bg_node(child, bg_node_id, ctx, child_abs, centers, deferred_edges, fg_nodes_out)
			deferred_edges.append({"kind": "direct", "edge_key": edge_key, "from_fg": fg_id, "to_fg": child_id})
		else:
			var intermediate_abs = abs_origin + children_transform + Vector2(child_local_x, 0)
			deferred_edges.append({"kind": "via", "edge_key": edge_key, "from_fg": fg_id, "to_fg": child_id, "intermediate_abs": intermediate_abs})

	return {
		"fgNodesBelow": fg_nodes_below,
		"w": maxf(children_x, FG_NODE_SIZE),
		"h": FG_NODE_SIZE + (FG_NODE_GAP + children_max_h if children_max_h > 0 else 0.0),
		"nodeX": node_x,
	}

func _layout_fg_subtree_in_bg_node(fg_node: Dictionary, bg_node_id: String, ctx: Dictionary) -> Dictionary:
	var morph: Dictionary = ctx.get("morph", {})
	var children: Array = fg_node.get("children", [])
	var children_x = 0.0
	var children_max_h = 0.0
	var fg_nodes_below: Array = []
	for i in range(children.size()):
		var child = children[i]
		if i > 0:
			children_x += FG_NODE_GAP
		var child_id = str(child.get("id", ""))
		if str(morph.get(child_id, "")) == bg_node_id:
			var lr = _layout_fg_subtree_in_bg_node(child, bg_node_id, ctx)
			children_x += float(lr["w"])
			children_max_h = maxf(children_max_h, float(lr["h"]))
			fg_nodes_below.append_array(lr.get("fgNodesBelow", []))
		else:
			fg_nodes_below.append(child)
	var node_x = (FG_NODE_SIZE / 2.0) if children_x < FG_NODE_SIZE else (children_x / 2.0)
	return {"w": maxf(children_x, FG_NODE_SIZE), "h": FG_NODE_SIZE + (FG_NODE_GAP + children_max_h if children_max_h > 0 else 0.0), "nodeX": node_x, "fgNodesBelow": fg_nodes_below}
