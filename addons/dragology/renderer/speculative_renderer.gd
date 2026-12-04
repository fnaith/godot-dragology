class_name SpeculativeRenderer
extends RefCounted

## Object Pool
var _pool: Array[DragElement] = []
const MAX_POOL_SIZE = 10000

## Core: Layer elements by ID
static func layer_elements(p_element: DragElement) -> Dictionary:
    # Returns { by_id: Dictionary, descendents: Dictionary }
    var by_id: Dictionary = {}
    var descendents: Dictionary = {}
    var root_with_extracted = _extract_id_nodes(
        p_element, by_id, descendents, "", Transform2D.IDENTITY, 1.0, []
    )
    if root_with_extracted:
        by_id[""] = { "element": root_with_extracted, "stacking_path": [] }
    return { "by_id": by_id, "descendents": descendents }

## Fast path for controller drag frames: no clone, no descendents, preserves children structure.
## Mutates transforms/opacity on source elements; caller must not reuse preview structure afterwards.
static func layer_elements_fast(p_element: DragElement) -> Dictionary:
    var by_id: Dictionary = {}
    _extract_id_nodes_fast(p_element, by_id, "", Transform2D.IDENTITY, 1.0, [], 0)
    return { "by_id": by_id, "descendents": {} }

static func _extract_id_nodes_fast(
    p_element: DragElement,
    p_by_id: Dictionary,
    p_ancestor_id: String,
    p_accumulated_transform: Transform2D,
    p_accumulated_opacity: float,
    p_stacking_path: Array,
    p_sibling_index: int = 0
) -> void:
    var current_id = p_element.id
    var element_transform = p_element.transform
    var new_accumulated = p_accumulated_transform * element_transform
    var element_opacity = float(p_element.props.get("opacity", 1.0))
    var new_opacity = p_accumulated_opacity * element_opacity

    var new_stacking_path = p_stacking_path
    if current_id != "":
        var z_index = p_element.props.get("dragologyZIndex", 0)
        if z_index is String and z_index.begins_with("/"):
            var abs_str = z_index.substr(1)
            if not _is_valid_abs_z_index(abs_str):
                new_stacking_path = [0]
            else:
                new_stacking_path = [int(abs_str)]
        elif z_index is String:
            new_stacking_path = p_stacking_path + [int(z_index) if z_index.is_valid_int() else 0, p_sibling_index]
        else:
            new_stacking_path = p_stacking_path + [int(z_index), p_sibling_index]

    # Recurse children (no structural mutation)
    for i in range(p_element.children.size()):
        _extract_id_nodes_fast(p_element.children[i], p_by_id, current_id if current_id != "" else p_ancestor_id, new_accumulated, new_opacity, new_stacking_path as Array[int], i)

    if current_id != "":
        p_element.transform = new_accumulated
        p_element.props["opacity"] = new_opacity if new_opacity != 1.0 else p_element.props.get("opacity", 1.0)
        p_by_id[current_id] = { "element": p_element, "stacking_path": new_stacking_path }
    elif p_element.parent == null:
        # root with no id
        p_element.transform = new_accumulated
        p_by_id[""] = { "element": p_element, "stacking_path": [] }

static func _extract_id_nodes(
    p_element: DragElement,
    p_by_id: Dictionary,
    p_descendents: Dictionary,
    p_ancestor_id: String,
    p_accumulated_transform: Transform2D,
    p_accumulated_opacity: float,
    p_stacking_path: Array,
    p_sibling_index: int = 0
) -> DragElement:
    var current_id = p_element.id
    var new_ancestor_id = current_id if current_id != "" else p_ancestor_id

    var element_transform = p_element.transform
    var new_accumulated = p_accumulated_transform * element_transform

    var element_opacity = p_element.props.get("opacity", 1.0)
    var new_opacity = p_accumulated_opacity * element_opacity

    # Validate: dragologyZIndex can only be set on nodes with ids (upstream parity)
    if p_element.props.has("dragologyZIndex") and current_id == "":
        push_warning("dragologyZIndex can only be set on elements with an id attribute. Found on <%s> without id." % p_element.get_class())

    var new_stacking_path = p_stacking_path
    if current_id != "":
        var z_index = p_element.props.get("dragologyZIndex", 0)
        if z_index is String and z_index.begins_with("/"):
            # Absolute path
            var abs_str = z_index.substr(1)
            if not _is_valid_abs_z_index(abs_str):
                push_warning("Invalid absolute dragologyZIndex \"%s\". Expected format: \"/<integer>\"." % str(z_index))
                new_stacking_path = [0]
            else:
                new_stacking_path = [int(abs_str)]
        elif z_index is String:
            new_stacking_path = p_stacking_path + [int(z_index) if z_index.is_valid_int() else 0, p_sibling_index]
        else:
            new_stacking_path = p_stacking_path + [int(z_index), p_sibling_index]

    # Process children
    var new_children: Array[DragElement] = []
    for i in range(p_element.children.size()):
        var child = p_element.children[i]
        var result = _extract_id_nodes(
            child, p_by_id, p_descendents, new_ancestor_id,
            new_accumulated, new_opacity, new_stacking_path as Array[int], i
        )
        if result:
            new_children.append(result)

    # Clone element with updated children
    var new_element = p_element._clone(false)
    new_element.children = new_children

    if current_id != "":
        if p_by_id.has(current_id):
            push_warning("Duplicate id \"%s\" found in SVG tree. Each element must have a unique id." % current_id)
            return new_element

        # Track descendent relationship
        if p_ancestor_id != "":
            if not p_descendents.has(p_ancestor_id):
                p_descendents[p_ancestor_id] = {}
            p_descendents[p_ancestor_id][current_id] = true
            # Transitive: add all of current_id's descendants
            if p_descendents.has(current_id):
                for desc in p_descendents[current_id]:
                    p_descendents[p_ancestor_id][desc] = true

        # Clone with accumulated transform/opacity
        new_element.transform = new_accumulated
        new_element.props["opacity"] = new_opacity if new_opacity != 1.0 else new_element.props.get("opacity", 1.0)

        p_by_id[current_id] = { "element": new_element, "stacking_path": new_stacking_path }
        return null  # Extracted, removed from parent

    return new_element

static func _is_valid_abs_z_index(p_str: String) -> bool:
    if p_str.is_empty():
        return false
    var s = p_str
    if s.begins_with("-"):
        s = s.substr(1)
    if s.is_empty():
        return false
    for i in range(s.length()):
        var c = s[i]
        if c < "0" or c > "9":
            return false
    return true

## Render multiple states
func render_states(p_render_func: Callable, p_states: Array[Dictionary]) -> Array[Dictionary]:
    var results: Array[Dictionary] = []
    for state in p_states:
        var element_tree = p_render_func.call(state)
        var layered = layer_elements(element_tree)
        results.append(layered)
    return results

## Pool Management
func _acquire(p_type: String, p_id: String, p_props: Dictionary) -> DragElement:
    if _pool.is_empty():
        return _create_new(p_type, p_id, p_props)
    var el = _pool.pop_back()
    el._reset_for_pool()
    el.id = p_id
    el.props = p_props.duplicate(true)
    el._in_pool = false
    return el

func _release(p_elements: Array[DragElement]) -> void:
    for el in p_elements:
        _release_recursive(el)
        if _pool.size() < MAX_POOL_SIZE:
            _pool.append(el)

func _release_recursive(p_el: DragElement) -> void:
    for child in p_el.children:
        _release_recursive(child)
    p_el._reset_for_pool()

func _create_new(p_type: String, p_id: String, p_props: Dictionary) -> DragElement:
    # Factory - delegates to builtin_factory
    # For now, create base DragElement
    var el = DragElement.new(p_id)
    el.props = p_props.duplicate(true)
    return el
