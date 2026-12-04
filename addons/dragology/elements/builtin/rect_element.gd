class_name RectElement
extends DragElement

var x: float = 0.0
var y: float = 0.0
var width: float = 100.0
var height: float = 100.0
var rx: float = 0.0
var ry: float = 0.0
var fill: Color = Color.WHITE
var stroke: Color = Color.BLACK
var stroke_width: float = 1.0
var opacity: float = 1.0

func _init(p_id: String = "", p_props: Dictionary = {}) -> void:
    super._init(p_id)
    x = p_props.get("x", 0.0)
    y = p_props.get("y", 0.0)
    width = p_props.get("width", 100.0)
    height = p_props.get("height", 100.0)
    rx = p_props.get("rx", 0.0)
    ry = p_props.get("ry", 0.0)
    fill = p_props.get("fill", Color.WHITE)
    stroke = p_props.get("stroke", Color.BLACK)
    stroke_width = p_props.get("stroke_width", 1.0)
    opacity = p_props.get("opacity", 1.0)
    props = p_props.duplicate(true)
    props["x"] = x
    props["y"] = y
    props["width"] = width
    props["height"] = height
    props["rx"] = rx
    props["ry"] = ry
    props["fill"] = fill
    props["stroke"] = stroke
    props["stroke_width"] = stroke_width
    props["opacity"] = opacity

func _dragology_get_interpolatable_props() -> Dictionary:
    return {
        "position": global_transform.origin,
        "rotation": global_transform.get_rotation(),
        "scale": global_transform.get_scale(),
        "x": x, "y": y, "width": width, "height": height,
        "rx": rx, "ry": ry,
        "fill": fill, "stroke": stroke, "stroke_width": stroke_width,
        "opacity": opacity,
    }

func _dragology_get_bounds() -> Rect2:
    return Rect2(x, y, width, height)

func _dragology_get_local_offset() -> Vector2:
    return Vector2(x, y)

func _dragology_interpolate_props(p_start: Dictionary, p_end: Dictionary, p_t: float) -> void:
    x = lerpf(p_start.get("x", 0.0), p_end.get("x", 0.0), p_t)
    y = lerpf(p_start.get("y", 0.0), p_end.get("y", 0.0), p_t)
    width = lerpf(p_start.get("width", 100.0), p_end.get("width", 100.0), p_t)
    height = lerpf(p_start.get("height", 100.0), p_end.get("height", 100.0), p_t)
    rx = lerpf(p_start.get("rx", 0.0), p_end.get("rx", 0.0), p_t)
    ry = lerpf(p_start.get("ry", 0.0), p_end.get("ry", 0.0), p_t)
    fill = p_start.get("fill", Color.WHITE).lerp(p_end.get("fill", Color.WHITE), p_t)
    stroke = p_start.get("stroke", Color.BLACK).lerp(p_end.get("stroke", Color.BLACK), p_t)
    stroke_width = lerpf(p_start.get("stroke_width", 1.0), p_end.get("stroke_width", 1.0), p_t)
    opacity = lerpf(p_start.get("opacity", 1.0), p_end.get("opacity", 1.0), p_t)
    props["x"] = x; props["y"] = y; props["width"] = width; props["height"] = height
    props["rx"] = rx; props["ry"] = ry; props["fill"] = fill; props["stroke"] = stroke
    props["stroke_width"] = stroke_width; props["opacity"] = opacity
    super._dragology_interpolate_props(p_start, p_end, p_t)

func _reset_for_pool() -> void:
    super._reset_for_pool()
    x = 0.0; y = 0.0; width = 100.0; height = 100.0
    rx = 0.0; ry = 0.0
    fill = Color.WHITE; stroke = Color.BLACK; stroke_width = 1.0; opacity = 1.0

func _clone(p_clone_children: bool = true) -> DragElement:
    var c = RectElement.new(id, props)
    c.parent = parent
    c.transform = transform
    c.global_transform = global_transform
    c.stacking_path = stacking_path.duplicate()
    c.z_index_override = z_index_override
    c.drag_spec_callback = drag_spec_callback
    c.x = x; c.y = y; c.width = width; c.height = height
    c.rx = rx; c.ry = ry; c.fill = fill; c.stroke = stroke
    c.stroke_width = stroke_width; c.opacity = opacity
    if p_clone_children:
        for child in children:
            c.add_child(child._clone())
    return c
