class_name ImageElement
extends DragElement

var texture: Texture2D = null
var x: float = 0.0
var y: float = 0.0
var width: float = 100.0
var height: float = 100.0
var opacity: float = 1.0

func _init(p_id: String = "", p_props: Dictionary = {}) -> void:
    super._init(p_id)
    texture = p_props.get("texture", null)
    x = p_props.get("x", 0.0); y = p_props.get("y", 0.0)
    width = p_props.get("width", 100.0); height = p_props.get("height", 100.0)
    opacity = p_props.get("opacity", 1.0)
    props = p_props.duplicate(true)
    props["texture"] = texture; props["x"] = x; props["y"] = y
    props["width"] = width; props["height"] = height; props["opacity"] = opacity

func _dragology_get_interpolatable_props() -> Dictionary:
    return {
        "position": global_transform.origin, "rotation": global_transform.get_rotation(),
        "scale": global_transform.get_scale(),
        "x": x, "y": y, "width": width, "height": height, "opacity": opacity,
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
    opacity = lerpf(p_start.get("opacity", 1.0), p_end.get("opacity", 1.0), p_t)
    props["x"] = x; props["y"] = y; props["width"] = width
    props["height"] = height; props["opacity"] = opacity
    super._dragology_interpolate_props(p_start, p_end, p_t)

func _reset_for_pool() -> void:
    super._reset_for_pool()
    texture = null; x = 0.0; y = 0.0; width = 100.0; height = 100.0; opacity = 1.0

func _clone(p_clone_children: bool = true) -> DragElement:
    var c = ImageElement.new(id, props)
    c.parent = parent; c.transform = transform; c.global_transform = global_transform
    c.stacking_path = stacking_path.duplicate(); c.z_index_override = z_index_override
    c.drag_spec_callback = drag_spec_callback
    c.texture = texture; c.x = x; c.y = y; c.width = width; c.height = height; c.opacity = opacity
    for child in children: c.add_child(child._clone())
    return c
