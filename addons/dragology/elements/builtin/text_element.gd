class_name TextElement
extends DragElement

var text: String = ""
var x: float = 0.0
var y: float = 0.0
var font_size: int = 16
var font: Font = null
var fill: Color = Color.BLACK
var opacity: float = 1.0
var horizontal_align: int = 0  # 0=left, 1=center, 2=right

func _init(p_id: String = "", p_props: Dictionary = {}) -> void:
    super._init(p_id)
    text = p_props.get("text", "")
    x = p_props.get("x", 0.0); y = p_props.get("y", 0.0)
    font_size = p_props.get("font_size", 16)
    font = p_props.get("font", null)
    fill = p_props.get("fill", Color.BLACK)
    opacity = p_props.get("opacity", 1.0)
    horizontal_align = p_props.get("horizontal_align", 0)
    props = p_props.duplicate(true)
    props["text"] = text; props["x"] = x; props["y"] = y
    props["font_size"] = font_size; props["fill"] = fill
    props["opacity"] = opacity

func _dragology_get_interpolatable_props() -> Dictionary:
    return {
        "position": global_transform.origin, "rotation": global_transform.get_rotation(),
        "scale": global_transform.get_scale(),
        "x": x, "y": y, "font_size": font_size, "fill": fill, "opacity": opacity,
    }

func _dragology_get_bounds() -> Rect2:
    if not font or text == "":
        return Rect2(0, 0, 0, 0)
    var size = font.get_string_size(text, font_size)
    return Rect2(x, y - size.y, size.x, size.y)

func _dragology_get_local_offset() -> Vector2:
    return Vector2(x, y)

func _dragology_interpolate_props(p_start: Dictionary, p_end: Dictionary, p_t: float) -> void:
    x = lerpf(p_start.get("x", 0.0), p_end.get("x", 0.0), p_t)
    y = lerpf(p_start.get("y", 0.0), p_end.get("y", 0.0), p_t)
    font_size = int(lerpf(p_start.get("font_size", 16), p_end.get("font_size", 16), p_t))
    fill = p_start.get("fill", Color.BLACK).lerp(p_end.get("fill", Color.BLACK), p_t)
    opacity = lerpf(p_start.get("opacity", 1.0), p_end.get("opacity", 1.0), p_t)
    # Text content: take from nearest (unblended side), don't interpolate
    text = p_start.get("text", "") if p_t < 0.5 else p_end.get("text", "")
    props["x"] = x; props["y"] = y; props["font_size"] = font_size
    props["fill"] = fill; props["opacity"] = opacity; props["text"] = text
    super._dragology_interpolate_props(p_start, p_end, p_t)

func _reset_for_pool() -> void:
    super._reset_for_pool()
    text = ""; x = 0.0; y = 0.0; font_size = 16
    font = null; fill = Color.BLACK; opacity = 1.0

func _clone(p_clone_children: bool = true) -> DragElement:
    var c = TextElement.new(id, props)
    c.parent = parent; c.transform = transform; c.global_transform = global_transform
    c.stacking_path = stacking_path.duplicate(); c.z_index_override = z_index_override
    c.drag_spec_callback = drag_spec_callback
    c.text = text; c.x = x; c.y = y; c.font_size = font_size; c.font = font
    c.fill = fill; c.opacity = opacity; c.horizontal_align = horizontal_align
    for child in children: c.add_child(child._clone())
    return c
