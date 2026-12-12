class_name SyncLayer
extends Node

var canvas: Node = null
var node_pool: Dictionary = {}       # { id: Node }
var _managed_ids: Array[String] = []
var _free_pool: Array[Node] = []    # Reusable nodes
const MAX_FREE_POOL = 100
var _path_cache: Dictionary = {}    # { path_data: {points, closed} }
const MAX_PATH_CACHE = 256
var _elem_sig: Dictionary = {}      # { id: int } content signature
var _stack_sig: Dictionary = {}     # { id: int } stacking signature

func _exit_tree() -> void:
	for n in _free_pool:
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			n.free()
	_free_pool.clear()
	node_pool.clear()
	_managed_ids.clear()
	_path_cache.clear()
	_elem_sig.clear()
	_stack_sig.clear()
	canvas = null

func sync(p_layered: Dictionary) -> void:
	var by_id = p_layered.by_id if p_layered.has("by_id") else p_layered
	var current_ids = by_id.keys()
	var current_set = {}
	for id in current_ids:
		current_set[id] = true
	var need_reorder = false

	# 1. Remove stale nodes
	for id in _managed_ids.duplicate():
		if not current_set.has(id):
			_remove_node(id)
			need_reorder = true

	# 2. Create or update nodes
	for id in current_ids:
		var layer = by_id[id]
		var is_new = not node_pool.has(id)
		if is_new:
			_create_node(id, layer)
			need_reorder = true
		var r = _update_node(id, layer, is_new)
		if r == 2:
			need_reorder = true

	# 3. Reorder by stacking_path only when structure/stacking changed
	if need_reorder:
		_reorder_nodes(by_id)

func _create_node(p_id: String, p_layer: Dictionary) -> void:
	var element = p_layer.element
	var node: Node = null

	if element is CustomElementWrapper:
		node = element.wrapped_node
	else:
		node = _create_builtin_node(element, float(p_layer.get("opacity", element.props.get("opacity", 1.0))))

	if node == null:
		push_error("SyncLayer: cannot create node for element type %s" % element.get_class())
		return

	if node is Control:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var external = node.get_parent() != null and node.get_parent() != canvas
	node.set_meta("_dragology_external", external)
	if not external:
		node.name = p_id
		if canvas and node.get_parent() != canvas:
			canvas.add_child(node)
	node_pool[p_id] = node
	_managed_ids.append(p_id)

func _create_builtin_node(p_element: DragElement, p_acc_op: float = 1.0) -> Node:
	if p_element is RectElement:
		var container = Node2D.new()
		var frx = float(p_element.props.get("rx", 0.0))
		var fry = float(p_element.props.get("ry", frx))
		var fill_c = p_element.props.get("fill", Color.WHITE)
		if frx > 0.0 or fry > 0.0:
			var poly = Polygon2D.new()
			poly.name = "fill"
			poly.polygon = _rounded_rect_points(p_element.width, p_element.height, frx, fry, 0.0)
			poly.color = fill_c
			container.add_child(poly)
		else:
			var cr = ColorRect.new()
			cr.name = "fill"
			cr.color = fill_c
			cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			container.add_child(cr)
		var stroke_w = float(p_element.props.get("stroke_width", 0.0))
		var stroke_c = p_element.props.get("stroke", Color.TRANSPARENT)
		if stroke_w > 0.0 and stroke_c.a > 0.0:
			var line = Line2D.new()
			line.name = "stroke"
			line.width = stroke_w
			line.default_color = stroke_c
			line.closed = true
			container.add_child(line)
		return container
	elif p_element is CircleElement:
		var container = Node2D.new()
		var poly = Polygon2D.new()
		poly.name = "fill"
		var points = PackedVector2Array()
		var r = p_element.props.get("r", 50.0)
		for i in range(32):
			var angle = TAU * i / 32.0
			points.append(Vector2(cos(angle) * r, sin(angle) * r))
		poly.polygon = points
		var fill_c = p_element.props.get("fill", Color.WHITE)
		var op = p_acc_op
		fill_c.a *= op
		poly.color = fill_c
		container.add_child(poly)
		var stroke_w = float(p_element.props.get("stroke_width", 0.0))
		var stroke_c = p_element.props.get("stroke", Color.TRANSPARENT)
		if stroke_w > 0 and stroke_c.a > 0:
			var line = Line2D.new()
			line.name = "stroke"
			var lp = points.duplicate()
			lp.append(points[0])
			line.points = lp
			stroke_c.a *= op
			line.default_color = stroke_c
			line.width = stroke_w
			line.closed = true
			container.add_child(line)
		return container
	elif p_element is LineElement:
		var line = Line2D.new()
		line.points = PackedVector2Array([Vector2(p_element.x1, p_element.y1), Vector2(p_element.x2, p_element.y2)])
		line.default_color = p_element.props.get("stroke", Color.BLACK)
		line.width = p_element.props.get("stroke_width", 1.0)
		return line
	elif p_element is PolygonElement:
		var poly = Polygon2D.new()
		poly.polygon = p_element.props.get("points", PackedVector2Array())
		poly.color = p_element.props.get("fill", Color.WHITE)
		return poly
	elif p_element is TextElement:
		var label = Label.new()
		label.text = p_element.props.get("text", "")
		label.add_theme_font_size_override("font_size", p_element.props.get("font_size", 16))
		return label
	elif p_element is ImageElement:
		var sprite = Sprite2D.new()
		sprite.texture = p_element.props.get("texture", null)
		return sprite
	elif p_element is PathElement:
		var container = Node2D.new()
		var fill_poly = Polygon2D.new()
		fill_poly.name = "fill"
		container.add_child(fill_poly)
		var stroke_line = Line2D.new()
		stroke_line.name = "stroke"
		container.add_child(stroke_line)
		return container
	elif p_element is GroupElement:
		return Node2D.new()
	return null

# Returns: 0 = unchanged, 1 = content updated, 2 = stacking changed (needs reorder)
func _update_node(p_id: String, p_layer: Dictionary, p_force: bool = false) -> int:
	var node = node_pool.get(p_id, null)
	if node == null:
		return 0
	var element = p_layer.element
	var stacking_path = p_layer.get("stacking_path", [])
	var acc_t: Transform2D = p_layer.get("accumulated_transform", element.transform)
	var acc_op: float = float(p_layer.get("opacity", element.props.get("opacity", 1.0)))
	var content_sig = _content_sig(element, acc_t, acc_op)
	var stack_sig = hash(stacking_path)

	var old_content = _elem_sig.get(p_id, -1)
	var old_stack = _stack_sig.get(p_id, -1)
	var content_changed = p_force or old_content != content_sig
	var stack_changed = p_force or old_stack != stack_sig

	if not content_changed and not stack_changed:
		return 0

	if content_changed:
		_elem_sig[p_id] = content_sig
		if element is CustomElementWrapper:
			_update_custom_node(node, element)
		else:
			_update_builtin_node(node, element, acc_t, acc_op)

	if stack_changed:
		_stack_sig[p_id] = stack_sig
		_apply_stacking_path(node, stacking_path)
		return 2
	return 1

func _content_sig(p_element: DragElement, p_acc_t: Transform2D, p_acc_op: float) -> int:
	# Avoid hashing full props dict for common built-ins.
	if p_element is RectElement:
		return hash(["RectElement", p_acc_t, p_element.x, p_element.y, p_element.width, p_element.height, p_element.props.get("rx",0.0), p_element.props.get("ry",p_element.props.get("rx",0.0)), p_element.fill, p_element.stroke, p_element.stroke_width, p_acc_op])
	if p_element is CircleElement:
		return hash(["CircleElement", p_acc_t, p_element.cx, p_element.cy, p_element.r, p_element.fill, p_element.stroke, p_element.stroke_width, p_acc_op])
	if p_element is LineElement:
		return hash(["LineElement", p_acc_t, p_element.x1, p_element.y1, p_element.x2, p_element.y2, p_element.stroke, p_element.stroke_width, p_acc_op])
	if p_element is TextElement:
		return hash(["TextElement", p_acc_t, p_element.x, p_element.y, p_element.text, p_element.font_size, p_element.fill, p_acc_op, p_element.props.get("text_anchor", ""), p_element.props.get("dominant_baseline", "")])
	if p_element is ImageElement:
		return hash(["ImageElement", p_acc_t, p_element.x, p_element.y, p_element.width, p_element.height, p_element.props.get("src", ""), p_acc_op])
	if p_element is PolygonElement:
		return hash(["PolygonElement", p_acc_t, p_element.points, p_element.fill, p_element.stroke, p_element.stroke_width, p_acc_op])
	if p_element is PathElement:
		return hash(["PathElement", p_acc_t, p_element.path_data, p_element.fill, p_element.stroke, p_element.stroke_width, p_acc_op])
	if p_element is GroupElement:
		return hash(["GroupElement", p_acc_t, p_acc_op])
	if p_element is CustomElementWrapper:
		return hash(["CustomElementWrapper", p_acc_t, p_element.props])
	return hash([p_element.get_class(), p_acc_t, p_element.props])

func _update_builtin_node(p_node: Node, p_element: DragElement, p_acc_t: Transform2D = Transform2D.IDENTITY, p_acc_op: float = 1.0) -> void:
	# SpeculativeRenderer bakes accumulated transform into element.transform (or layer.accumulated_transform).
	# Props like x/y/cx/cy are local offsets within that baked transform.
	var t = p_acc_t

	if p_element is RectElement:
		var pos = t * Vector2(p_element.x, p_element.y)
		var rot = t.get_rotation()
		var scl = t.get_scale()
		var sz = Vector2(p_element.width, p_element.height)
		if p_node is ColorRect:
			# Legacy/fallback
			if p_node.position != pos:
				p_node.position = pos
			if p_node.rotation != rot:
				p_node.rotation = rot
			if p_node.scale != scl:
				p_node.scale = scl
			var pivot = p_element.props.get("pivot_offset", Vector2.ZERO)
			if p_node.pivot_offset != pivot:
				p_node.pivot_offset = pivot
			if p_node.size != sz:
				p_node.size = sz
			if p_node.color != p_element.fill:
				p_node.color = p_element.fill
		elif p_node is Node2D:
			var container = p_node as Node2D
			if container.position != pos:
				container.position = pos
			if container.rotation != rot:
				container.rotation = rot
			if container.scale != scl:
				container.scale = scl
			var frx = float(p_element.props.get("rx", 0.0))
			var fry = float(p_element.props.get("ry", frx))
			var fill_node = container.get_node_or_null("fill")
			if fill_node is ColorRect:
				var cr = fill_node as ColorRect
				if cr.size != sz:
					cr.size = sz
				if cr.color != p_element.fill:
					cr.color = p_element.fill
			elif fill_node is Polygon2D:
				var poly = fill_node as Polygon2D
				var fp = _rounded_rect_points(sz.x, sz.y, frx, fry, 0.0)
				if poly.polygon != fp:
					poly.polygon = fp
				if poly.color != p_element.fill:
					poly.color = p_element.fill
			var stroke_w = float(p_element.props.get("stroke_width", 0.0))
			var stroke_c = p_element.stroke
			stroke_c.a *= p_acc_op
			var stroke_node = container.get_node_or_null("stroke")
			if stroke_w > 0.0 and stroke_c.a > 0.0:
				if stroke_node == null:
					stroke_node = Line2D.new()
					stroke_node.name = "stroke"
					stroke_node.closed = true
					container.add_child(stroke_node)
				var ln = stroke_node as Line2D
				var o = stroke_w / 2.0
				var pts = _rounded_rect_points(sz.x, sz.y, frx, fry, o) if (frx > 0.0 or fry > 0.0) else PackedVector2Array([
					Vector2(-o, -o), Vector2(sz.x + o, -o), Vector2(sz.x + o, sz.y + o), Vector2(-o, sz.y + o), Vector2(-o, -o)
				])
				if ln.points != pts:
					ln.points = pts
				if ln.default_color != stroke_c:
					ln.default_color = stroke_c
				if ln.width != stroke_w:
					ln.width = stroke_w
				ln.visible = true
			elif stroke_node != null:
				stroke_node.visible = false
	elif p_element is CircleElement:
		var container: Node2D = null
		if p_node is Node2D:
			container = p_node as Node2D
		container.position = t * Vector2(p_element.cx, p_element.cy)
		container.rotation = t.get_rotation()
		container.scale = t.get_scale()
		var r = p_element.r
		var points: PackedVector2Array
		var cached_r = container.get_meta("_dg_circle_r", NAN)
		var fill_node = container.get_node_or_null("fill")
		if fill_node == null and container is Polygon2D:
			fill_node = container
		if is_equal_approx(cached_r, r) and fill_node is Polygon2D and (fill_node as Polygon2D).polygon.size() == 32:
			points = (fill_node as Polygon2D).polygon
		else:
			points = PackedVector2Array()
			for i in range(32):
				var angle = TAU * i / 32.0
				points.append(Vector2(cos(angle) * r, sin(angle) * r))
			if fill_node is Polygon2D:
				(fill_node as Polygon2D).polygon = points
			container.set_meta("_dg_circle_r", r)
		var op = p_acc_op
		var fill_c = p_element.fill
		fill_c.a *= op
		if fill_node is Polygon2D:
			(fill_node as Polygon2D).color = fill_c
		var stroke_w = float(p_element.props.get("stroke_width", p_element.stroke_width))
		var stroke_c = p_element.stroke
		stroke_c.a *= op
		var stroke_node = container.get_node_or_null("stroke")
		if stroke_w > 0 and stroke_c.a > 0:
			if stroke_node == null:
				stroke_node = Line2D.new()
				stroke_node.name = "stroke"
				container.add_child(stroke_node)
			var lp = points.duplicate()
			lp.append(points[0])
			(stroke_node as Line2D).points = lp
			(stroke_node as Line2D).default_color = stroke_c
			(stroke_node as Line2D).width = stroke_w
			(stroke_node as Line2D).closed = true
			(stroke_node as Line2D).visible = true
		elif stroke_node != null:
			stroke_node.visible = false
	elif p_element is LineElement and p_node is Line2D:
		if p_node.transform != t:
			p_node.transform = t
		var pts = PackedVector2Array([Vector2(p_element.x1, p_element.y1), Vector2(p_element.x2, p_element.y2)])
		if p_node.points != pts:
			p_node.points = pts
		if p_node.default_color != p_element.stroke:
			p_node.default_color = p_element.stroke
		if p_node.width != p_element.stroke_width:
			p_node.width = p_element.stroke_width
	elif p_element is PolygonElement and p_node is Polygon2D:
		if p_node.transform != t:
			p_node.transform = t
		if p_node.polygon != p_element.points:
			p_node.polygon = p_element.points
		if p_node.color != p_element.fill:
			p_node.color = p_element.fill
	elif p_element is TextElement and p_node is Label:
		var pos = t * Vector2(p_element.x, p_element.y)
		var rot = t.get_rotation()
		if p_node.rotation != rot:
			p_node.rotation = rot
		var scl = t.get_scale()
		if p_node.scale != scl:
			p_node.scale = scl
		if p_node.text != p_element.text:
			p_node.text = p_element.text
		if p_node.get_theme_font_size("font_size") != p_element.font_size:
			p_node.add_theme_font_size_override("font_size", p_element.font_size)
		var fc = p_element.fill
		if p_node.get_theme_color("font_color") != fc:
			p_node.add_theme_color_override("font_color", fc)
		var anchor = p_element.props.get("text_anchor", p_element.props.get("textAnchor", "start"))
		var baseline = p_element.props.get("dominant_baseline", p_element.props.get("dominantBaseline", "auto"))
		if anchor == "middle" and (baseline == "central" or baseline == "middle"):
			if p_node.horizontal_alignment != HORIZONTAL_ALIGNMENT_CENTER:
				p_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if p_node.vertical_alignment != VERTICAL_ALIGNMENT_CENTER:
				p_node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			var box = Vector2(400, 100)
			if p_node.size != box:
				p_node.size = box
			var pivot = box / 2.0
			if p_node.pivot_offset != pivot:
				p_node.pivot_offset = pivot
			var target_pos = pos - box / 2.0
			if p_node.position != target_pos:
				p_node.position = target_pos
		elif anchor == "middle":
			if p_node.horizontal_alignment != HORIZONTAL_ALIGNMENT_CENTER:
				p_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if p_node.vertical_alignment != VERTICAL_ALIGNMENT_TOP:
				p_node.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			var box = Vector2(400, 100)
			if p_node.size != box:
				p_node.size = box
			var target_pos = Vector2(pos.x - box.x / 2.0, pos.y)
			if p_node.position != target_pos:
				p_node.position = target_pos
		else:
			if p_node.horizontal_alignment != HORIZONTAL_ALIGNMENT_LEFT:
				p_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			if p_node.vertical_alignment != VERTICAL_ALIGNMENT_TOP:
				p_node.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			if p_node.size != Vector2(0, 0):
				p_node.size = Vector2(0, 0)
			if p_node.grow_horizontal != Control.GROW_DIRECTION_END:
				p_node.grow_horizontal = Control.GROW_DIRECTION_END
			if p_node.grow_vertical != Control.GROW_DIRECTION_END:
				p_node.grow_vertical = Control.GROW_DIRECTION_END
			if p_node.position != pos:
				p_node.position = pos
	elif p_element is ImageElement and p_node is Sprite2D:
		var pos = t * Vector2(p_element.x, p_element.y)
		if p_node.position != pos:
			p_node.position = pos
		var rot = t.get_rotation()
		if p_node.rotation != rot:
			p_node.rotation = rot
		var scl = t.get_scale()
		if p_node.scale != scl:
			p_node.scale = scl
		if p_element.texture and p_node.texture != p_element.texture:
			p_node.texture = p_element.texture
	elif p_element is PathElement and p_node is Node2D:
		if p_node.transform != t:
			p_node.transform = t
		var pd: String = p_element.path_data
		var parsed
		if _path_cache.has(pd):
			parsed = _path_cache[pd]
		else:
			parsed = _parse_simple_path(pd)
			if _path_cache.size() >= MAX_PATH_CACHE:
				_path_cache.clear()
			_path_cache[pd] = parsed
		var pts: PackedVector2Array = parsed.get("points", PackedVector2Array())
		var closed: bool = parsed.get("closed", false)
		var op = p_acc_op
		var fill_c = p_element.fill
		fill_c.a *= op
		var stroke_c = p_element.stroke
		stroke_c.a *= op
		var fill_node = p_node.get_node_or_null("fill")
		if fill_node is Polygon2D:
			if closed and pts.size() >= 3 and fill_c.a > 0.0:
				fill_node.polygon = pts
				fill_node.color = fill_c
				fill_node.visible = true
			else:
				fill_node.visible = false
		var stroke_node = p_node.get_node_or_null("stroke")
		if stroke_node is Line2D:
			var sw = float(p_element.props.get("stroke_width", p_element.stroke_width))
			if pts.size() >= 2 and sw > 0.0 and stroke_c.a > 0.0:
				var line_pts = pts.duplicate()
				if closed and line_pts.size() > 0 and line_pts[0] != line_pts[line_pts.size() - 1]:
					line_pts.append(line_pts[0])
				stroke_node.points = line_pts
				stroke_node.default_color = stroke_c
				stroke_node.width = sw
				stroke_node.closed = closed
				stroke_node.visible = true
			else:
				stroke_node.visible = false
	elif p_node is Node2D:
		if p_node.transform != t:
			p_node.transform = t
	elif p_node is Control:
		if p_node.position != t.origin:
			p_node.position = t.origin
		var rot = t.get_rotation()
		if p_node.rotation != rot:
			p_node.rotation = rot
		var scl = t.get_scale()
		if p_node.scale != scl:
			p_node.scale = scl

func _update_custom_node(p_node: Node, p_element: CustomElementWrapper) -> void:
	var props = p_element._dragology_get_interpolatable_props()
	# Preferred explicit hook for custom/batched nodes (Tier 1 wrapper protocol).
	if p_node.has_method("_dragology_apply_props"):
		var apply_props = p_element.props if not p_element.props.is_empty() else props
		p_node._dragology_apply_props(apply_props)
	elif p_node.has_method("_dragology_interpolate_props"):
		# Node handles its own interpolation (already done by engine)
		pass
	# Direct property assignment for known props
	for key in props:
		if key in p_node:
			p_node.set(key, props[key])

func _apply_stacking_path(p_node: Node, p_stacking_path: Array) -> void:
	# Absolute single-value path "/N"
	if p_stacking_path.size() == 1 and p_stacking_path[0] is int:
		p_node.z_index = clampi(int(p_stacking_path[0]), RenderingServer.CANVAS_ITEM_Z_MIN, RenderingServer.CANVAS_ITEM_Z_MAX)
		return
	# Relative paths: ordering handled by _reorder_nodes/move_child.
	# Keep z_index in safe range; use first z component for behind-parent hint.
	var z = 0
	if p_stacking_path.size() > 0:
		z = int(p_stacking_path[0])
	p_node.z_index = clampi(z, RenderingServer.CANVAS_ITEM_Z_MIN, RenderingServer.CANVAS_ITEM_Z_MAX)

func _remove_node(p_id: String) -> void:
	if node_pool.has(p_id):
		var node = node_pool[p_id]
		var external = node.has_meta("_dragology_external") and bool(node.get_meta("_dragology_external"))
		if not external:
			if node.get_parent():
				node.get_parent().remove_child(node)
			if _free_pool.size() < MAX_FREE_POOL:
				_free_pool.append(node)
			else:
				node.queue_free()
		if node.has_meta("_dragology_external"):
			node.remove_meta("_dragology_external")
		node_pool.erase(p_id)
		_managed_ids.erase(p_id)
	_elem_sig.erase(p_id)
	_stack_sig.erase(p_id)

func _reorder_nodes(p_by_id: Dictionary) -> void:
	var sorted_ids = p_by_id.keys()
	var order: Dictionary = {}
	for i in range(sorted_ids.size()):
		order[sorted_ids[i]] = i
	sorted_ids.sort_custom(func(a, b):
		var pa = p_by_id[a].get("stacking_path", [])
		var pb = p_by_id[b].get("stacking_path", [])
		if _compare_stacking_paths(pa, pb):
			return true
		if _compare_stacking_paths(pb, pa):
			return false
		return order.get(a, 0) < order.get(b, 0)
	)
	for i in range(sorted_ids.size()):
		var node = node_pool.get(sorted_ids[i], null)
		if node and canvas and node.get_parent() == canvas:
			if node.get_index() != i:
				canvas.move_child(node, i)

func _compare_stacking_paths(p_a: Array, p_b: Array) -> bool:
	var len = min(p_a.size(), p_b.size())
	for i in range(len):
		if p_a[i] != p_b[i]:
			return p_a[i] < p_b[i]
	if p_a.size() == p_b.size():
		return false
	if p_a.size() > p_b.size():
		# a is deeper; if extra z < 0, a is behind parent
		return p_a[len] < 0
	# b is deeper; if extra z >= 0, parent a comes before child b
	return p_b[len] >= 0

func _parse_simple_path(p_d: String) -> Dictionary:
	var points := PackedVector2Array()
	var closed := false
	if p_d == null or p_d.strip_edges() == "":
		return {"points": points, "closed": closed}
	var tokens := _tokenize_path(p_d)
	var i := 0
	var cmd := ""
	var cur := Vector2.ZERO
	var start := Vector2.ZERO
	while i < tokens.size():
		var tkn = tokens[i]
		if tkn is String and tkn.length() == 1 and ((tkn >= "A" and tkn <= "Z") or (tkn >= "a" and tkn <= "z")):
			cmd = tkn
			i += 1
			if cmd == "Z" or cmd == "z":
				closed = true
				if points.size() > 0:
					cur = start
			continue
		# Implicit command repeat: M->L, m->l
		var effective_cmd = cmd
		if cmd == "":
			i += 1
			continue
		if cmd == "M":
			if i + 1 < tokens.size():
				cur = Vector2(float(tokens[i]), float(tokens[i + 1]))
				points.append(cur)
				start = cur
				cmd = "L"
				i += 2
			else:
				i += 1
		elif cmd == "m":
			if i + 1 < tokens.size():
				cur = cur + Vector2(float(tokens[i]), float(tokens[i + 1]))
				points.append(cur)
				start = cur
				cmd = "l"
				i += 2
			else:
				i += 1
		elif cmd == "L":
			if i + 1 < tokens.size():
				cur = Vector2(float(tokens[i]), float(tokens[i + 1]))
				points.append(cur)
				i += 2
			else:
				i += 1
		elif cmd == "l":
			if i + 1 < tokens.size():
				cur = cur + Vector2(float(tokens[i]), float(tokens[i + 1]))
				points.append(cur)
				i += 2
			else:
				i += 1
		elif cmd == "H":
			cur.x = float(tokens[i])
			points.append(cur)
			i += 1
		elif cmd == "h":
			cur.x += float(tokens[i])
			points.append(cur)
			i += 1
		elif cmd == "V":
			cur.y = float(tokens[i])
			points.append(cur)
			i += 1
		elif cmd == "v":
			cur.y += float(tokens[i])
			points.append(cur)
			i += 1
		elif cmd == "C":
			if i + 5 < tokens.size():
				var c1 = Vector2(float(tokens[i]), float(tokens[i+1]))
				var c2 = Vector2(float(tokens[i+2]), float(tokens[i+3]))
				var endp = Vector2(float(tokens[i+4]), float(tokens[i+5]))
				for step in range(1, 13):
					var t = float(step) / 12.0
					var mt = 1.0 - t
					points.append(mt*mt*mt*cur + 3.0*mt*mt*t*c1 + 3.0*mt*t*t*c2 + t*t*t*endp)
				cur = endp
				i += 6
			else:
				i += 1
		elif cmd == "c":
			if i + 5 < tokens.size():
				var c1 = cur + Vector2(float(tokens[i]), float(tokens[i+1]))
				var c2 = cur + Vector2(float(tokens[i+2]), float(tokens[i+3]))
				var endp = cur + Vector2(float(tokens[i+4]), float(tokens[i+5]))
				for step in range(1, 13):
					var t = float(step) / 12.0
					var mt = 1.0 - t
					points.append(mt*mt*mt*cur + 3.0*mt*mt*t*c1 + 3.0*mt*t*t*c2 + t*t*t*endp)
				cur = endp
				i += 6
			else:
				i += 1
		else:
			# Unsupported command - skip token to avoid infinite loop
			i += 1
	return {"points": points, "closed": closed}

static func _rounded_rect_points(w: float, h: float, rx: float, ry: float, o: float = 0.0, segs: int = 6) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var x0 = -o
	var y0 = -o
	var x1 = w + o
	var y1 = h + o
	var rxa = mini(maxf(rx + o, 0.0), (x1 - x0) / 2.0)
	var rya = mini(maxf(ry + o, 0.0), (y1 - y0) / 2.0)
	for i in range(segs + 1):
		var ang = deg_to_rad(-90.0 + 90.0 * float(i) / float(segs))
		pts.append(Vector2(x1 - rxa + cos(ang) * rxa, y0 + rya + sin(ang) * rya))
	for i in range(segs + 1):
		var ang = deg_to_rad(90.0 * float(i) / float(segs))
		pts.append(Vector2(x1 - rxa + cos(ang) * rxa, y1 - rya + sin(ang) * rya))
	for i in range(segs + 1):
		var ang = deg_to_rad(90.0 + 90.0 * float(i) / float(segs))
		pts.append(Vector2(x0 + rxa + cos(ang) * rxa, y1 - rya + sin(ang) * rya))
	for i in range(segs + 1):
		var ang = deg_to_rad(180.0 + 90.0 * float(i) / float(segs))
		pts.append(Vector2(x0 + rxa + cos(ang) * rxa, y0 + rya + sin(ang) * rya))
	return pts

func _tokenize_path(p_d: String) -> Array:
	var tokens: Array = []
	var regex = RegEx.new()
	regex.compile("[A-Za-z]|-?\\d*\\.?\\d+(?:[eE][-+]?\\d+)?")
	for m in regex.search_all(p_d):
		var s = m.get_string()
		if s.length() == 1 and ((s >= "A" and s <= "Z") or (s >= "a" and s <= "z")):
			tokens.append(s)
		else:
			tokens.append(float(s))
	return tokens
