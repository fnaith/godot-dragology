class_name Paths
extends RefCounted

static func get_at_path(p_obj: Variant, p_path: Array) -> Variant:
    var cur = p_obj
    for key in p_path:
        if cur is Dictionary:
            cur = cur.get(key)
        elif cur is Array:
            cur = cur[int(key)]
        else:
            push_error("Cannot traverse path: " + str(p_path))
            return null
    return cur

static func set_at_path(p_obj: Variant, p_path: Array, p_value: Variant) -> Variant:
    if p_path.is_empty():
        return p_value
    var first = p_path[0]
    var rest = p_path.slice(1)
    if rest.is_empty():
        if p_obj is Array:
            var new_arr = p_obj.duplicate()
            new_arr[int(first)] = p_value
            return new_arr
        elif p_obj is Dictionary:
            var new_dict = p_obj.duplicate(true)
            new_dict[first] = p_value
            return new_dict
        return p_obj
    if p_obj is Array:
        var new_arr = p_obj.duplicate()
        new_arr[int(first)] = set_at_path(new_arr[int(first)], rest, p_value)
        return new_arr
    elif p_obj is Dictionary:
        var new_dict = p_obj.duplicate(true)
        new_dict[first] = set_at_path(new_dict.get(first), rest, p_value)
        return new_dict
    return p_obj
