class_name PathElement
extends DragElement

var path_data: String = ""
var fill: Color = Color.WHITE
var stroke: Color = Color.BLACK
var stroke_width: float = 1.0
var opacity: float = 1.0

func _init(p_id: String = "", p_props: Dictionary = {}) -> void:
    super._init(p_id)
    path_data = p_props.get("d", p_props.get("path_data", ""))
    fill = p_props.get("fill", Color.WHITE)
    stroke = p_props.get("stroke", Color.BLACK)
    stroke_width = p_props.get("stroke_width", 1.0)
    opacity = p_props.get("opacity", 1.0)
    props = p_props.duplicate(true)
    props["path_data"] = path_data; props["d"] = path_data
    props["fill"] = fill; props["stroke"] = stroke
    props["stroke_width"] = stroke_width; props["opacity"] = opacity

func _dragology_get_interpolatable_props() -> Dictionary:
    return {
        "position": global_transform.origin, "rotation": global_transform.get_rotation(),
        "scale": global_transform.get_scale(),
        "path_data": path_data, "fill": fill, "stroke": stroke,
        "stroke_width": stroke_width, "opacity": opacity,
    }

func _dragology_get_bounds() -> Rect2:
    # Phase 1: no precise bounds for paths
    return Rect2(0, 0, 0, 0)

func _dragology_interpolate_props(p_start: Dictionary, p_end: Dictionary, p_t: float) -> void:
    var start_path = p_start.get("path_data", p_start.get("d", ""))
    var end_path = p_end.get("path_data", p_end.get("d", ""))
    if start_path == end_path:
        path_data = start_path
    else:
        path_data = _interpolate_simple_path(start_path, end_path, p_t)
    fill = p_start.get("fill", Color.WHITE).lerp(p_end.get("fill", Color.WHITE), p_t)
    stroke = p_start.get("stroke", Color.BLACK).lerp(p_end.get("stroke", Color.BLACK), p_t)
    stroke_width = lerpf(p_start.get("stroke_width", 1.0), p_end.get("stroke_width", 1.0), p_t)
    opacity = lerpf(p_start.get("opacity", 1.0), p_end.get("opacity", 1.0), p_t)
    props["path_data"] = path_data; props["d"] = path_data
    props["fill"] = fill; props["stroke"] = stroke
    props["stroke_width"] = stroke_width; props["opacity"] = opacity
    super._dragology_interpolate_props(p_start, p_end, p_t)

func _interpolate_simple_path(p_a: String, p_b: String, p_t: float) -> String:
    # Phase 1: only supports simple paths with same segment count
    # Parse both as arrays of numbers, lerp each
    var nums_a = _extract_numbers(p_a)
    var nums_b = _extract_numbers(p_b)
    if nums_a.size() != nums_b.size():
        return p_a if p_t < 0.5 else p_b
    # Simple approach: replace numbers in path_a with lerped values
    var idx = 0
    var output = ""
    var num_buffer = ""
    for i in range(p_a.length()):
        var c = p_a[i]
        if c.is_valid_int() or c == "." or c == "-":
            num_buffer += c
        else:
            if num_buffer != "":
                var val_a = num_buffer.to_float()
                var val_b = nums_b[idx] if idx < nums_b.size() else val_a
                output += str(lerpf(val_a, val_b, p_t))
                idx += 1
                num_buffer = ""
            output += c
    if num_buffer != "":
        var val_a = num_buffer.to_float()
        var val_b = nums_b[idx] if idx < nums_b.size() else val_a
        output += str(lerpf(val_a, val_b, p_t))
    return output

func _extract_numbers(p_str: String) -> Array[float]:
    var nums: Array[float] = []
    var regex = RegEx.new()
    regex.compile("-?\\d+\\.?\\d*")
    for m in regex.search_all(p_str):
        nums.append(float(m.get_string()))
    return nums

func _reset_for_pool() -> void:
    super._reset_for_pool()
    path_data = ""; fill = Color.WHITE; stroke = Color.BLACK
    stroke_width = 1.0; opacity = 1.0

func _clone(p_clone_children: bool = true) -> DragElement:
    var c = PathElement.new(id, props)
    c.parent = parent; c.transform = transform; c.global_transform = global_transform
    c.stacking_path = stacking_path.duplicate(); c.z_index_override = z_index_override
    c.drag_spec_callback = drag_spec_callback
    c.path_data = path_data; c.fill = fill; c.stroke = stroke
    c.stroke_width = stroke_width; c.opacity = opacity
    for child in children: c.add_child(child._clone())
    return c
