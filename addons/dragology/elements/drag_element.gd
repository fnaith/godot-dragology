class_name DragElement
extends RefCounted

## Identity & Hierarchy
var id: String = ""
var parent: DragElement = null
var children: Array[DragElement] = []

## Transform (local space)
var transform: Transform2D = Transform2D.IDENTITY
var global_transform: Transform2D = Transform2D.IDENTITY

## Stacking / Z-Index
var stacking_path: Array[int] = []
var z_index_override: int = 0

## Visual Properties (interpolatable subset)
var props: Dictionary = {}

## Drag Spec Callback
var drag_spec_callback: Callable = Callable()

## Pool Management
var _in_pool: bool = false

func _init(p_id: String = "") -> void:
    id = p_id

func add_child(child: DragElement) -> void:
    child.parent = self
    children.append(child)

func remove_child(child: DragElement) -> void:
    children.erase(child)
    child.parent = null

func _compute_global_transform() -> Transform2D:
    if parent:
        return parent.global_transform * transform
    return transform

func update_global_transforms() -> void:
    global_transform = _compute_global_transform()
    for child in children:
        child.update_global_transforms()

# --- Component Protocol (duck-typed, override in subclasses) ---

func _dragology_get_interpolatable_props() -> Dictionary:
    return {
        "position": global_transform.origin,
        "rotation": global_transform.get_rotation(),
        "scale": global_transform.get_scale(),
    }

func _dragology_get_bounds() -> Rect2:
    # Abstract - subclasses must override
    return Rect2(0, 0, 0, 0)

func _dragology_get_local_offset() -> Vector2:
    return Vector2.ZERO

func _dragology_interpolate_props(start_props: Dictionary, end_props: Dictionary, t: float) -> void:
    var start_pos = start_props.get("position", Vector2.ZERO)
    var end_pos = end_props.get("position", Vector2.ZERO)
    var start_rot = start_props.get("rotation", 0.0)
    var end_rot = end_props.get("rotation", 0.0)
    var start_scale = start_props.get("scale", Vector2.ONE)
    var end_scale = end_props.get("scale", Vector2.ONE)

    var interp_pos = start_pos.lerp(end_pos, t)
    var interp_rot = _lerp_angle(start_rot, end_rot, t)
    var interp_scale = start_scale.lerp(end_scale, t)

    transform = Transform2D(interp_rot, interp_pos).scaled(interp_scale)

func _lerp_angle(a: float, b: float, t: float) -> float:
    var delta = fmod(b - a, TAU)
    if delta > PI:
        delta -= TAU
    if delta < -PI:
        delta += TAU
    return a + delta * t

# --- Pool Support ---

func _reset_for_pool() -> void:
    id = ""
    parent = null
    children.clear()
    transform = Transform2D.IDENTITY
    global_transform = Transform2D.IDENTITY
    stacking_path.clear()
    z_index_override = 0
    props.clear()
    drag_spec_callback = Callable()
    _in_pool = false

func _clone(p_clone_children: bool = true) -> DragElement:
    var clone = DragElement.new(id)
    clone.parent = parent
    clone.transform = transform
    clone.global_transform = global_transform
    clone.stacking_path = stacking_path.duplicate()
    clone.z_index_override = z_index_override
    clone.props = props.duplicate(true)
    clone.drag_spec_callback = drag_spec_callback
    if p_clone_children:
        for child in children:
            clone.add_child(child._clone())
    return clone

func _to_string() -> String:
    return "DragElement(id=%s, children=%d)" % [id, children.size()]
