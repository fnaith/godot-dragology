class_name CircleElement
extends DragElement

var cx: float = 0.0
var cy: float = 0.0
var r: float = 50.0
var fill: Color = Color.WHITE
var stroke: Color = Color.BLACK
var stroke_width: float = 1.0
var opacity: float = 1.0

func _init(p_id: String = "", p_props: Dictionary = {}) -> void:
    super._init(p_id)
    cx = p_props.get("cx", 0.0)
    cy = p_props.get("cy", 0.0)
    r = p_props.get("r", 50.0)
    fill = p_props.get("fill", Color.WHITE)
    stroke = p_props.get("stroke", Color.BLACK)
    stroke_width = p_props.get("stroke_width", 1.0)
    opacity = p_props.get("opacity", 1.0)
    props = p_props.duplicate(true)
    props["cx"] = cx; props["cy"] = cy; props["r"] = r
    props["fill"] = fill; props["stroke"] = stroke
    props["stroke_width"] = stroke_width; props["opacity"] = opacity

func _dragology_get_interpolatable_props() -> Dictionary:
    return {
        "position": global_transform.origin, "rotation": global_transform.get_rotation(),
        "scale": global_transform.get_scale(),
        "cx": cx, "cy": cy, "r": r, "fill": fill, "stroke": stroke,
        "stroke_width": stroke_width, "opacity": opacity,
    }

func _dragology_get_bounds() -> Rect2:
    return Rect2(cx - r, cy - r, 2.0 * r, 2.0 * r)

func _dragology_interpolate_props(p_start: Dictionary, p_end: Dictionary, p_t: float) -> void:
    cx = lerpf(p_start.get("cx", 0.0), p_end.get("cx", 0.0), p_t)
    cy = lerpf(p_start.get("cy", 0.0), p_end.get("cy", 0.0), p_t)
    r = lerpf(p_start.get("r", 50.0), p_end.get("r", 50.0), p_t)
    fill = p_start.get("fill", Color.WHITE).lerp(p_end.get("fill", Color.WHITE), p_t)
    stroke = p_start.get("stroke", Color.BLACK).lerp(p_end.get("stroke", Color.BLACK), p_t)
    stroke_width = lerpf(p_start.get("stroke_width", 1.0), p_end.get("stroke_width", 1.0), p_t)
    opacity = lerpf(p_start.get("opacity", 1.0), p_end.get("opacity", 1.0), p_t)
    props["cx"] = cx; props["cy"] = cy; props["r"] = r
    props["fill"] = fill; props["stroke"] = stroke
    props["stroke_width"] = stroke_width; props["opacity"] = opacity
    super._dragology_interpolate_props(p_start, p_end, p_t)

func _reset_for_pool() -> void:
    super._reset_for_pool()
    cx = 0.0; cy = 0.0; r = 50.0
    fill = Color.WHITE; stroke = Color.BLACK; stroke_width = 1.0; opacity = 1.0

func _clone() -> DragElement:
    var c = CircleElement.new(id, props)
    c.parent = parent; c.transform = transform; c.global_transform = global_transform
    c.stacking_path = stacking_path.duplicate(); c.z_index_override = z_index_override
    c.drag_spec_callback = drag_spec_callback
    c.cx = cx; c.cy = cy; c.r = r; c.fill = fill; c.stroke = stroke
    c.stroke_width = stroke_width; c.opacity = opacity
    for child in children: c.add_child(child._clone())
    return c