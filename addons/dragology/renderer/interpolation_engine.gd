class_name InterpolationEngine
extends RefCounted

## Binary interpolation between two LayeredDragElements
static func lerp_layered(p_a: Dictionary, p_b: Dictionary, p_t: float, p_unblended_from: String = "a") -> Dictionary:
    var a_src = p_a.by_id if p_a.has("by_id") else p_a
    var b_src = p_b.by_id if p_b.has("by_id") else p_b
    # Bidirectional emerge augmentation (matches upstream lerpLayered)
    var a_by_id: Dictionary = a_src.duplicate()
    var b_by_id: Dictionary = b_src.duplicate()
    augment_with_emerging(a_by_id, b_src, a_src)
    augment_with_emerging(b_by_id, a_src, b_src)

    var result_by_id: Dictionary = {}
    var all_keys = _union_keys(a_by_id, b_by_id)

    for key in all_keys:
        var a_val = a_by_id.get(key, null)
        var b_val = b_by_id.get(key, null)

        if a_val and b_val:
            var lerped = lerp_element(a_val.element, b_val.element, p_t, p_unblended_from)
            result_by_id[key] = { "element": lerped, "stacking_path": (b_val.stacking_path if p_unblended_from == "b" else a_val.stacking_path) }
        elif a_val:
            var faded = fade_element(a_val.element, 1.0 - p_t)
            if faded:
                result_by_id[key] = { "element": faded, "stacking_path": a_val.stacking_path }
        elif b_val:
            var faded = fade_element(b_val.element, p_t)
            if faded:
                result_by_id[key] = { "element": faded, "stacking_path": b_val.stacking_path }

    # Merge descendents
    var descendents = _merge_descendents(
        p_a.get("descendents", {}) if p_a.has("descendents") else {},
        p_b.get("descendents", {}) if p_b.has("descendents") else {}
    )

    return { "by_id": result_by_id, "descendents": descendents }

## Element-level interpolation
static func lerp_element(p_a: DragElement, p_b: DragElement, p_t: float, p_unblended_from: String = "a") -> DragElement:
    if p_a.get_class() != p_b.get_class():
        push_error("Cannot lerp between different element types: %s vs %s" % [p_a.get_class(), p_b.get_class()])
        return p_a

    # Custom elements use protocol
    if p_a is CustomElementWrapper:
        return _lerp_component_element(p_a, p_b, p_t, p_unblended_from)

    var result = p_a._clone()
    result.id = p_a.id

    # Lerp transform
    result.transform = TransformUtils.lerp_transform(p_a.transform, p_b.transform, p_t)

    # Lerp props
    var all_keys = _union_keys(p_a.props, p_b.props)
    for key in all_keys:
        if key == "children" or key == "transform":
            continue
        if key.begins_with("data-") or key.begins_with("dragology") or key.begins_with("on"):
            if p_unblended_from == "b":
                result.props[key] = p_b.props.get(key)
            else:
                result.props[key] = p_a.props.get(key)
            continue

        var val_a = p_a.props.get(key)
        var val_b = p_b.props.get(key)
        result.props[key] = _lerp_value(key, val_a, val_b, p_t)

    # Sync typed fields from props
    _sync_props_to_fields(result)

    # Lerp children
    result.children.clear()
    for child in _lerp_children(p_a.children, p_b.children, p_t, p_unblended_from):
        result.children.append(child)

    result.update_global_transforms()
    return result

static func _lerp_value(p_key: String, p_val_a, p_val_b, p_t: float):
    if p_val_a == p_val_b:
        return p_val_a

    if p_val_a is float and p_val_b is float:
        return lerpf(p_val_a, p_val_b, p_t)
    if p_val_a is int and p_val_b is int:
        return lerpf(float(p_val_a), float(p_val_b), p_t)
    if p_val_a is Color and p_val_b is Color:
        return p_val_a.lerp(p_val_b, p_t)
    if p_val_a is Vector2 and p_val_b is Vector2:
        return p_val_a.lerp(p_val_b, p_t)

    if p_val_a is String and p_val_b is String:
        var num_a = p_val_a.to_float()
        var num_b = p_val_b.to_float()
        if not is_nan(num_a) and not is_nan(num_b):
            return str(lerpf(num_a, num_b, p_t))

    # Default: take from side A
    return p_val_a

static func _lerp_key(p_elem: DragElement) -> String:
    if p_elem == null:
        return ""
    var k = str(p_elem.props.get("dragologyKey", ""))
    if k != "":
        return k
    return str(p_elem.id)

static func _lerp_children(p_children_a: Array, p_children_b: Array, p_t: float, p_unblended_from: String) -> Array:
    var result: Array = []
    # Pair by lerp key (dragologyKey prop or id) when available, fallback to index
    var b_by_key: Dictionary = {}
    var b_used: Dictionary = {}
    var has_keys = false
    for b in p_children_b:
        var bk = _lerp_key(b)
        if bk != "":
            b_by_key[bk] = b
            has_keys = true

    if has_keys:
        # Use B (target) order so inserted items don't jump to the end during transition.
        var a_by_key: Dictionary = {}
        for a in p_children_a:
            var ak = _lerp_key(a)
            if ak != "":
                a_by_key[ak] = a
        for b in p_children_b:
            var bk = _lerp_key(b)
            if bk != "" and b_used.has(bk):
                continue
            var a = a_by_key.get(bk, null) if bk != "" else null
            if a != null:
                b_used[bk] = true
                result.append(lerp_element(a, b, p_t, p_unblended_from))
            elif bk != "":
                # New in B: fade in at B's position/order.
                b_used[bk] = true
                var faded = fade_element(b, p_t)
                if faded:
                    result.append(faded)
            else:
                # Unkeyed: keep B's version (avoid A+B duplicate).
                result.append(b._clone())
        # Keep A-only keyed children (fading out) so removals animate.
        var a_faded: Dictionary = {}
        for a in p_children_a:
            var ak = _lerp_key(a)
            if ak != "" and not b_used.has(ak) and not a_faded.has(ak):
                a_faded[ak] = true
                var faded = fade_element(a, 1.0 - p_t)
                if faded:
                    result.append(faded)
        return result

    # Fallback: index pairing
    var max_len = max(p_children_a.size(), p_children_b.size())
    for i in range(max_len):
        var child_a = p_children_a[i] if i < p_children_a.size() else null
        var child_b = p_children_b[i] if i < p_children_b.size() else null
        if child_a and child_b:
            result.append(lerp_element(child_a, child_b, p_t, p_unblended_from))
        elif child_a:
            var faded = fade_element(child_a, 1.0 - p_t)
            if faded:
                result.append(faded)
        elif child_b:
            var faded = fade_element(child_b, p_t)
            if faded:
                result.append(faded)
    return result

static func _lerp_component_element(p_a: DragElement, p_b: DragElement, p_t: float, p_unblended_from: String) -> DragElement:
    # Custom element: use protocol
    var result = p_a._clone()
    var start_props = p_a._dragology_get_interpolatable_props()
    var end_props = p_b._dragology_get_interpolatable_props()
    result._dragology_interpolate_props(start_props, end_props, p_t)
    # Preserve element.props from chosen side (e.g. batched draw payload passed via wrapper.props).
    var src = p_b if p_unblended_from == "b" else p_a
    if src and src.props is Dictionary and not src.props.is_empty():
        result.props = src.props.duplicate(true)
    result.transform = TransformUtils.lerp_transform(p_a.transform, p_b.transform, p_t)
    return result

## Weighted interpolation (N states)
static func lerp_layered_weighted(p_items: Array, p_weights: Dictionary) -> Dictionary:
    var entries = []
    for idx in p_weights:
        var w = p_weights[idx]
        if w > 1e-10:
            entries.append({ "idx": idx, "w": w })
    entries.sort_custom(func(a, b): return a.idx < b.idx)

    if entries.is_empty():
        return p_items[0]
    if entries.size() == 1:
        return p_items[entries[0].idx]

    # Nearest state (heaviest weight)
    var nearest_idx = entries[0].idx
    var max_w = entries[0].w
    for e in entries:
        if e.w > max_w:
            max_w = e.w
            nearest_idx = e.idx

    var acc = p_items[entries[0].idx]
    var acc_weight = entries[0].w

    for i in range(1, entries.size()):
        var idx = entries[i].idx
        var w = entries[i].w
        var t = w / (acc_weight + w)
        var unblended = "b" if idx == nearest_idx else "a"
        acc = lerp_layered(acc, p_items[idx], t, unblended)
        acc_weight += w

    return acc

## Fade element
static func fade_element(p_element: DragElement, p_factor: float) -> DragElement:
    if p_element is CustomElementWrapper:
        return p_element if p_factor >= 0.5 else null
    var base_opacity = float(p_element.props.get("opacity", p_element.opacity if "opacity" in p_element else 1.0))
    var opacity = base_opacity * p_factor
    if opacity <= 0.001:
        return null
    var result = p_element._clone()
    result.props["opacity"] = opacity
    if "opacity" in result:
        result.opacity = opacity
    return result

## Augment with emerging
static func augment_with_emerging(p_target: Dictionary, p_source: Dictionary, p_origins: Dictionary) -> void:
    var target_by_id = p_target.by_id if p_target.has("by_id") else p_target
    var source_by_id = p_source.by_id if p_source.has("by_id") else p_source
    var origins_by_id = p_origins.by_id if p_origins.has("by_id") else p_origins

    for key in source_by_id:
        if not target_by_id.has(key):
            var layer = source_by_id[key]
            var emerge_from = layer.element.props.get("dragologyEmergeFrom", "")
            if emerge_from != "" and origins_by_id.has(emerge_from):
                var origin_layer = origins_by_id[emerge_from]
                var synthetic = _create_synthetic_before(layer.element, origin_layer.element)
                target_by_id[key] = { "element": synthetic, "stacking_path": layer.stacking_path }

static func _create_synthetic_before(p_new: DragElement, p_origin: DragElement) -> DragElement:
    var result = p_new._clone()
    var emerge_mode = str(p_new.props.get("dragologyEmergeMode", ""))
    result.transform = p_origin.transform
    if emerge_mode == "clone":
        # Split/merge: appear at origin position with current opacity
        return result
    # Fallback: fade from origin with near-zero scale to avoid singular transforms
    result.transform = p_origin.transform.scaled_local(Vector2(0.001, 0.001))
    result.props["opacity"] = 0.0
    if "opacity" in result:
        result.opacity = 0.0
    return result

static func _sync_props_to_fields(p_element: DragElement) -> void:
    var props = p_element.props
    if p_element is RectElement:
        p_element.x = float(props.get("x", p_element.x))
        p_element.y = float(props.get("y", p_element.y))
        p_element.width = float(props.get("width", p_element.width))
        p_element.height = float(props.get("height", p_element.height))
        p_element.rx = float(props.get("rx", p_element.rx))
        p_element.ry = float(props.get("ry", p_element.ry))
        p_element.fill = props.get("fill", p_element.fill)
        p_element.stroke = props.get("stroke", p_element.stroke)
        p_element.stroke_width = float(props.get("stroke_width", p_element.stroke_width))
        p_element.opacity = float(props.get("opacity", p_element.opacity))
    elif p_element is CircleElement:
        p_element.cx = float(props.get("cx", p_element.cx))
        p_element.cy = float(props.get("cy", p_element.cy))
        p_element.r = float(props.get("r", p_element.r))
        p_element.fill = props.get("fill", p_element.fill)
        p_element.stroke = props.get("stroke", p_element.stroke)
        p_element.stroke_width = float(props.get("stroke_width", p_element.stroke_width))
        p_element.opacity = float(props.get("opacity", p_element.opacity))
    elif p_element is LineElement:
        p_element.x1 = float(props.get("x1", p_element.x1))
        p_element.y1 = float(props.get("y1", p_element.y1))
        p_element.x2 = float(props.get("x2", p_element.x2))
        p_element.y2 = float(props.get("y2", p_element.y2))
        p_element.stroke = props.get("stroke", p_element.stroke)
        p_element.stroke_width = float(props.get("stroke_width", p_element.stroke_width))
        p_element.opacity = float(props.get("opacity", p_element.opacity))
    elif p_element is PolygonElement:
        p_element.points = props.get("points", p_element.points)
        p_element.fill = props.get("fill", p_element.fill)
        p_element.stroke = props.get("stroke", p_element.stroke)
        p_element.stroke_width = float(props.get("stroke_width", p_element.stroke_width))
        p_element.opacity = float(props.get("opacity", p_element.opacity))
    elif p_element is TextElement:
        p_element.text = str(props.get("text", p_element.text))
        p_element.x = float(props.get("x", p_element.x))
        p_element.y = float(props.get("y", p_element.y))
        p_element.font_size = int(props.get("font_size", p_element.font_size))
        p_element.fill = props.get("fill", p_element.fill)
        p_element.opacity = float(props.get("opacity", p_element.opacity))
    elif p_element is ImageElement:
        p_element.x = float(props.get("x", p_element.x))
        p_element.y = float(props.get("y", p_element.y))
        p_element.width = float(props.get("width", p_element.width))
        p_element.height = float(props.get("height", p_element.height))
        p_element.opacity = float(props.get("opacity", p_element.opacity))

## Helpers
static func _union_keys(p_a: Dictionary, p_b: Dictionary) -> Array:
    var keys = {}
    for k in p_a:
        keys[k] = true
    for k in p_b:
        keys[k] = true
    return keys.keys()

static func _merge_descendents(p_a: Dictionary, p_b: Dictionary) -> Dictionary:
    var result = p_a.duplicate(true)
    for key in p_b:
        if result.has(key):
            for desc in p_b[key]:
                result[key][desc] = true
        else:
            result[key] = p_b[key].duplicate(true)
    return result
