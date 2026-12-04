class_name LineElement
extends DragElement

var x1: float = 0.0
var y1: float = 0.0
var x2: float = 100.0
var y2: float = 100.0
var stroke: Color = Color.BLACK
var stroke_width: float = 1.0
var opacity: float = 1.0

func _init(p_id: String = "", p_props: Dictionary = {}) -> void:
    super._init(p_id)
    x1 = p_props.get("x1", 0.0); y1 = p_props.get("y1", 0.0)
    x2 = p_props.get("x2", 100.0); y2 = p_props.get("y2", 100.0)
    stroke = p_props.get("stroke", Color.BLACK)
    stroke_width = p_props.get("stroke_width", 1.0)
    opacity = p_props.get("opacity", 1.0)
    props = p_props.duplicate(true)
    props["x1"] = x1; props["y1"] = y1; props["x2"] = x2; props["y2"] = y2
    props["stroke"] = stroke; props["stroke_width"] = stroke_width; props["opacity"] = opacity

func _dragology_get_interpolatable_props() -> Dictionary:
    return {
        "position": global_transform.origin, "rotation": global_transform.get_rotation(),
        "scale": global_transform.get_scale(),
        "x1": x1, "y1": y1, "x2": x2, "y2": y2,
        "stroke": stroke, "stroke_width": stroke_width, "opacity": opacity,
    }

func _dragology_get_bounds() -> Rect2:
    return Rect2(minf(x1, x2), minf(y1, y2), absf(x1 - x2), absf(y1 - y2))

func _dragology_interpolate_props(p_start: Dictionary, p_end: Dictionary, p_t: float) -> void:
    x1 = lerpf(p_start.get("x1", 0.0), p_end.get("x1", 0.0), p_t)
    y1 = lerpf(p_start.get("y1", 0.0), p_end.get("y1", 0.0), p_t)
    x2 = lerpf(p_start.get("x2", 100.0), p_end.get("x2", 100.0), p_t)
    y2 = lerpf(p_start.get("y2", 100.0), p_end.get("y2", 100.0), p_t)
    stroke = p_start.get("stroke", Color.BLACK).lerp(p_end.get("stroke", Color.BLACK), p_t)
    stroke_width = lerpf(p_start.get("stroke_width", 1.0), p_end.get("stroke_width", 1.0), p_t)
    opacity = lerpf(p_start.get("opacity", 1.0), p_end.get("opacity", 1.0), p_t)
    props["x1"] = x1; props["y1"] = y1; props["x2"] = x2; props["y2"] = y2
    props["stroke"] = stroke; props["stroke_width"] = stroke_width; props["opacity"] = opacity
    super._dragology_interpolate_props(p_start, p_end, p_t)

func _reset_for_pool() -> void:
    super._reset_for_pool()
    x1 = 0.0; y1 = 0.0; x2 = 100.0; y2 = 100.0
    stroke = Color.BLACK; stroke_width = 1.0; opacity = 1.0

func _clone(p_clone_children: bool = true) -> DragElement:
    var c = LineElement.new(id, props)
    c.parent = parent; c.transform = transform; c.global_transform = global_transform
    c.stacking_path = stacking_path.duplicate(); c.z_index_override = z_index_override
    c.drag_spec_callback = drag_spec_callback
    c.x1 = x1; c.y1 = y1; c.x2 = x2; c.y2 = y2
    c.stroke = stroke; c.stroke_width = stroke_width; c.opacity = opacity
    for child in children: c.add_child(child._clone())
    return c
