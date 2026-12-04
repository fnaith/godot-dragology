class_name PolygonElement
extends DragElement

var points: PackedVector2Array = PackedVector2Array()
var fill: Color = Color.WHITE
var stroke: Color = Color.BLACK
var stroke_width: float = 1.0
var opacity: float = 1.0
var is_polygon: bool = true  # false = polyline

func _init(p_id: String = "", p_props: Dictionary = {}) -> void:
    super._init(p_id)
    if p_props.has("points"):
        var pts = p_props["points"]
        if pts is PackedVector2Array:
            points = pts
        elif pts is Array:
            points = PackedVector2Array(pts)
    fill = p_props.get("fill", Color.WHITE)
    stroke = p_props.get("stroke", Color.BLACK)
    stroke_width = p_props.get("stroke_width", 1.0)
    opacity = p_props.get("opacity", 1.0)
    is_polygon = p_props.get("is_polygon", true)
    props = p_props.duplicate(true)
    props["points"] = points
    props["fill"] = fill; props["stroke"] = stroke
    props["stroke_width"] = stroke_width; props["opacity"] = opacity
    props["is_polygon"] = is_polygon

func _dragology_get_interpolatable_props() -> Dictionary:
    return {
        "position": global_transform.origin, "rotation": global_transform.get_rotation(),
        "scale": global_transform.get_scale(),
        "points": points, "fill": fill, "stroke": stroke,
        "stroke_width": stroke_width, "opacity": opacity,
    }

func _dragology_get_bounds() -> Rect2:
    if points.is_empty():
        return Rect2(0, 0, 0, 0)
    var min_x = INF; var min_y = INF; var max_x = -INF; var max_y = -INF
    for p in points:
        min_x = minf(min_x, p.x); min_y = minf(min_y, p.y)
        max_x = maxf(max_x, p.x); max_y = maxf(max_y, p.y)
    return Rect2(min_x, min_y, max_x - min_x, max_y - min_y)

func _dragology_interpolate_props(p_start: Dictionary, p_end: Dictionary, p_t: float) -> void:
    var start_pts = p_start.get("points", PackedVector2Array())
    var end_pts = p_end.get("points", PackedVector2Array())
    if start_pts.size() == end_pts.size():
        points = PackedVector2Array()
        for i in range(start_pts.size()):
            points.append(start_pts[i].lerp(end_pts[i], p_t))
    fill = p_start.get("fill", Color.WHITE).lerp(p_end.get("fill", Color.WHITE), p_t)
    stroke = p_start.get("stroke", Color.BLACK).lerp(p_end.get("stroke", Color.BLACK), p_t)
    stroke_width = lerpf(p_start.get("stroke_width", 1.0), p_end.get("stroke_width", 1.0), p_t)
    opacity = lerpf(p_start.get("opacity", 1.0), p_end.get("opacity", 1.0), p_t)
    props["points"] = points; props["fill"] = fill; props["stroke"] = stroke
    props["stroke_width"] = stroke_width; props["opacity"] = opacity
    super._dragology_interpolate_props(p_start, p_end, p_t)

func _reset_for_pool() -> void:
    super._reset_for_pool()
    points = PackedVector2Array(); fill = Color.WHITE; stroke = Color.BLACK
    stroke_width = 1.0; opacity = 1.0; is_polygon = true

func _clone(p_clone_children: bool = true) -> DragElement:
    var c = PolygonElement.new(id, props)
    c.parent = parent; c.transform = transform; c.global_transform = global_transform
    c.stacking_path = stacking_path.duplicate(); c.z_index_override = z_index_override
    c.drag_spec_callback = drag_spec_callback
    c.points = points; c.fill = fill; c.stroke = stroke
    c.stroke_width = stroke_width; c.opacity = opacity; c.is_polygon = is_polygon
    for child in children: c.add_child(child._clone())
    return c
