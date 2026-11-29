class_name SyncLayer
extends Node

var canvas: Node = null
var node_pool: Dictionary = {}       # { id: Node }
var _managed_ids: Array[String] = []
var _free_pool: Array[Node] = []    # Reusable nodes
const MAX_FREE_POOL = 100

func sync(p_layered: Dictionary) -> void:
    var by_id = p_layered.by_id if p_layered.has("by_id") else p_layered
    var current_ids = by_id.keys()

    # 1. Remove stale nodes
    for id in _managed_ids.duplicate():
        if id not in current_ids:
            _remove_node(id)

    # 2. Create or update nodes
    for id in current_ids:
        var layer = by_id[id]
        if not node_pool.has(id):
            _create_node(id, layer)
        _update_node(id, layer)

    # 3. Reorder by stacking_path
    _reorder_nodes(by_id)

func _create_node(p_id: String, p_layer: Dictionary) -> void:
    var element = p_layer.element
    var node: Node = null

    if element is CustomElementWrapper:
        node = element.wrapped_node
    else:
        node = _create_builtin_node(element)

    if node == null:
        push_error("SyncLayer: cannot create node for element type %s" % element.get_class())
        return

    node.name = p_id
    if canvas:
        canvas.add_child(node)
    node_pool[p_id] = node
    _managed_ids.append(p_id)

func _create_builtin_node(p_element: DragElement) -> Node:
    if p_element is RectElement:
        var cr = ColorRect.new()
        cr.color = p_element.props.get("fill", Color.WHITE)
        return cr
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
        var op = float(p_element.props.get("opacity", 1.0))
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
    elif p_element is GroupElement:
        return Node2D.new()
    return null

func _update_node(p_id: String, p_layer: Dictionary) -> void:
    var node = node_pool.get(p_id, null)
    if node == null:
        return
    var element = p_layer.element

    if element is CustomElementWrapper:
        _update_custom_node(node, element)
    else:
        _update_builtin_node(node, element)

    # Apply stacking path as z_index
    var stacking_path = p_layer.get("stacking_path", [])
    _apply_stacking_path(node, stacking_path)

func _update_builtin_node(p_node: Node, p_element: DragElement) -> void:
    # SpeculativeRenderer bakes accumulated transform into element.transform.
    # Props like x/y/cx/cy are local offsets within that baked transform.
    var t = p_element.transform

    if p_element is RectElement and p_node is ColorRect:
        p_node.position = t * Vector2(p_element.x, p_element.y)
        p_node.rotation = t.get_rotation()
        p_node.scale = t.get_scale()
        p_node.size = Vector2(p_element.width, p_element.height)
        p_node.color = p_element.fill
    elif p_element is CircleElement:
        var container: Node2D = null
        if p_node is Node2D:
            container = p_node as Node2D
        container.position = t * Vector2(p_element.cx, p_element.cy)
        container.rotation = t.get_rotation()
        container.scale = t.get_scale()
        var points = PackedVector2Array()
        var r = p_element.r
        for i in range(32):
            var angle = TAU * i / 32.0
            points.append(Vector2(cos(angle) * r, sin(angle) * r))
        var op = float(p_element.props.get("opacity", p_element.opacity))
        var fill_c = p_element.fill
        fill_c.a *= op
        var fill_node = container.get_node_or_null("fill")
        if fill_node == null and container is Polygon2D:
            fill_node = container
        if fill_node is Polygon2D:
            (fill_node as Polygon2D).polygon = points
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
        p_node.transform = t
        p_node.points = PackedVector2Array([Vector2(p_element.x1, p_element.y1), Vector2(p_element.x2, p_element.y2)])
        p_node.default_color = p_element.stroke
        p_node.width = p_element.stroke_width
    elif p_element is PolygonElement and p_node is Polygon2D:
        p_node.transform = t
        p_node.polygon = p_element.points
        p_node.color = p_element.fill
    elif p_element is TextElement and p_node is Label:
        var pos = t * Vector2(p_element.x, p_element.y)
        p_node.rotation = t.get_rotation()
        p_node.scale = t.get_scale()
        p_node.text = p_element.text
        p_node.add_theme_font_size_override("font_size", p_element.font_size)
        var fc = p_element.fill
        p_node.add_theme_color_override("font_color", fc)
        var anchor = p_element.props.get("text_anchor", p_element.props.get("textAnchor", "start"))
        var baseline = p_element.props.get("dominant_baseline", p_element.props.get("dominantBaseline", "auto"))
        if anchor == "middle" and (baseline == "central" or baseline == "middle"):
            p_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            p_node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
            var box = Vector2(400, 100)
            p_node.size = box
            p_node.position = pos - box / 2.0
        elif anchor == "middle":
            p_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            p_node.vertical_alignment = VERTICAL_ALIGNMENT_TOP
            var box = Vector2(400, 100)
            p_node.size = box
            p_node.position = Vector2(pos.x - box.x / 2.0, pos.y)
        else:
            p_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
            p_node.vertical_alignment = VERTICAL_ALIGNMENT_TOP
            p_node.size = Vector2(0, 0)
            p_node.grow_horizontal = Control.GROW_DIRECTION_END
            p_node.grow_vertical = Control.GROW_DIRECTION_END
            p_node.position = pos
    elif p_element is ImageElement and p_node is Sprite2D:
        p_node.position = t * Vector2(p_element.x, p_element.y)
        p_node.rotation = t.get_rotation()
        p_node.scale = t.get_scale()
        if p_element.texture:
            p_node.texture = p_element.texture
    elif p_node is Node2D:
        p_node.transform = t
    elif p_node is Control:
        p_node.position = t.origin
        p_node.rotation = t.get_rotation()
        p_node.scale = t.get_scale()

func _update_custom_node(p_node: Node, p_element: CustomElementWrapper) -> void:
    var props = p_element._dragology_get_interpolatable_props()
    if p_node.has_method("_dragology_interpolate_props"):
        # Node handles its own interpolation (already done by engine)
        pass
    # Direct property assignment for known props
    for key in props:
        if key in p_node:
            p_node.set(key, props[key])

func _apply_stacking_path(p_node: Node, p_stacking_path: Array) -> void:
    if p_stacking_path.size() == 1 and p_stacking_path[0] is int:
        var z = p_stacking_path[0]
        if z < 0 and p_stacking_path.size() == 1:
            # Absolute path "/N"
            p_node.z_index = z
        else:
            p_node.z_index = z
    else:
        # Flatten relative path
        var flat = 0
        for z in p_stacking_path:
            flat = flat * 100 + z
        p_node.z_index = flat

func _remove_node(p_id: String) -> void:
    if node_pool.has(p_id):
        var node = node_pool[p_id]
        if node.get_parent():
            node.get_parent().remove_child(node)
        if _free_pool.size() < MAX_FREE_POOL:
            _free_pool.append(node)
        else:
            node.queue_free()
        node_pool.erase(p_id)
        _managed_ids.erase(p_id)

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
        if node and canvas:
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