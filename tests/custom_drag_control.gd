class_name CustomDragControl
extends Panel

var custom_value: float = 0.0

func _dragology_get_interpolatable_props() -> Dictionary:
	return {
		"position": position,
		"size": size,
		"custom_value": custom_value,
	}

func _dragology_apply_props(p_props: Dictionary) -> void:
	if p_props.has("position"):
		position = p_props["position"]
	if p_props.has("size"):
		size = p_props["size"]
	if p_props.has("custom_value"):
		custom_value = float(p_props["custom_value"])

func _dragology_interpolate_props(start_props: Dictionary, end_props: Dictionary, t: float) -> void:
	var interp = {
		"position": start_props.get("position", Vector2.ZERO).lerp(end_props.get("position", Vector2.ZERO), t),
		"size": start_props.get("size", Vector2.ZERO).lerp(end_props.get("size", Vector2.ZERO), t),
		"custom_value": lerpf(float(start_props.get("custom_value", 0.0)), float(end_props.get("custom_value", 0.0)), t),
	}
	_dragology_apply_props(interp)
