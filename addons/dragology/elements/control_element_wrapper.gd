class_name ControlElementWrapper
extends CustomElementWrapper

## Control adaptor/wrapper (ADR-0002). Wraps an existing Control as a DragElement
## snapshot for speculative rendering and write-back.

func _init(p_id: String = "", p_node: Node = null) -> void:
	super._init(p_id, p_node)

func control_node() -> Control:
	return wrapped_node as Control

func _dragology_get_interpolatable_props() -> Dictionary:
	var c = control_node()
	if c == null:
		return super._dragology_get_interpolatable_props()
	if c.has_method("_dragology_get_interpolatable_props"):
		return c._dragology_get_interpolatable_props()
	return _extract_control_props(c)

func _dragology_get_bounds() -> Rect2:
	var c = control_node()
	if c == null:
		return Rect2(0, 0, 0, 0)
	if c.has_method("_dragology_get_bounds"):
		return c._dragology_get_bounds()
	# Local bounds at origin; position is represented in props/transform.
	return Rect2(Vector2.ZERO, c.size)

func _dragology_interpolate_props(start_props: Dictionary, end_props: Dictionary, t: float) -> void:
	var c = control_node()
	if c != null and c.has_method("_dragology_interpolate_props"):
		c._dragology_interpolate_props(start_props, end_props, t)
		_sync_from_control(c)
		return
	var interp = interpolate_control_props(start_props, end_props, t)
	apply_control_props(c, interp)
	props = interp.duplicate(true)
	_sync_from_control(c)

func _extract_control_props(c: Control) -> Dictionary:
	return {
		"position": c.position,
		"size": c.size,
		"rotation": c.rotation,
		"scale": c.scale,
		"pivot_offset": c.pivot_offset,
		"modulate": c.modulate,
		"visible": c.visible,
	}

static func interpolate_control_props(start_props: Dictionary, end_props: Dictionary, t: float) -> Dictionary:
	return {
		"position": start_props.get("position", Vector2.ZERO).lerp(end_props.get("position", Vector2.ZERO), t),
		"size": start_props.get("size", Vector2.ZERO).lerp(end_props.get("size", Vector2.ZERO), t),
		"rotation": lerp_angle(float(start_props.get("rotation", 0.0)), float(end_props.get("rotation", 0.0)), t),
		"scale": start_props.get("scale", Vector2.ONE).lerp(end_props.get("scale", Vector2.ONE), t),
		"pivot_offset": start_props.get("pivot_offset", Vector2.ZERO).lerp(end_props.get("pivot_offset", Vector2.ZERO), t),
		"modulate": (start_props.get("modulate", Color.WHITE) as Color).lerp(end_props.get("modulate", Color.WHITE) as Color, t),
		"visible": end_props.get("visible", true) if t >= 1.0 else start_props.get("visible", true),
	}

static func apply_control_props(c: Control, p_props: Dictionary) -> void:
	if c == null:
		return
	if c.has_method("_dragology_apply_props"):
		c._dragology_apply_props(p_props)
		return
	if p_props.has("position"):
		c.position = p_props["position"]
	if p_props.has("size"):
		c.size = p_props["size"]
	if p_props.has("rotation"):
		c.rotation = float(p_props["rotation"])
	if p_props.has("scale"):
		c.scale = p_props["scale"]
	if p_props.has("pivot_offset"):
		c.pivot_offset = p_props["pivot_offset"]
	if p_props.has("modulate"):
		c.modulate = p_props["modulate"]
	if p_props.has("visible"):
		c.visible = bool(p_props["visible"])

func _sync_from_control(c: Control) -> void:
	if c == null:
		return
	# Keep DragElement transform in sync for renderer/sync consumers.
	transform = Transform2D(c.rotation, c.position).scaled(c.scale)
	global_transform = transform

func _clone(p_clone_children: bool = true) -> DragElement:
	var clone = ControlElementWrapper.new(id, wrapped_node)
	clone.parent = parent
	clone.transform = transform
	clone.global_transform = global_transform
	clone.stacking_path = stacking_path.duplicate()
	clone.z_index_override = z_index_override
	clone.props = props.duplicate(true)
	clone.drag_spec_callback = drag_spec_callback
	return clone
