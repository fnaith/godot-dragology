class_name EmbeddingTestUtils
extends RefCounted

static func make_drag_rect(p_id: String, p_pos: Vector2, p_size: Vector2 = Vector2(80, 40), p_state_key: String = "x") -> DragElement:
	var group = GroupElement.new("root")
	var rect = RectElement.new(p_id, {
		"x": 0, "y": 0, "width": p_size.x, "height": p_size.y,
		"fill": Color.WHITE, "stroke": Color.BLACK, "stroke_width": 1.0,
	})
	rect.transform = Transform2D(0, p_pos)
	rect.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.fixed({"dragged": true, "id": p_id})
	# Capture key for simple state commit; caller may override callback.
	rect.set_meta("state_key", p_state_key)
	group.add_child(rect)
	group.update_global_transforms()
	return group

static func make_simple_draggable(p_id: String = "box", p_start: Vector2 = Vector2(20, 20), p_size: Vector2 = Vector2(80, 40)) -> Callable:
	return func(state: Dictionary, _dragged_id: String) -> DragElement:
		var group = GroupElement.new("root")
		var rect = RectElement.new(p_id, {
			"x": 0, "y": 0, "width": p_size.x, "height": p_size.y,
			"fill": Color.WHITE, "stroke": Color.BLACK, "stroke_width": 1.0,
		})
		var pos = state.get("pos", p_start)
		rect.transform = Transform2D(0, pos)
		rect.drag_spec_callback = func() -> DragSpec:
			var s = state.duplicate(true)
			s["pos"] = pos
			s["dragged"] = true
			return DragSpecBuilder.fixed(s)
		group.add_child(rect)
		group.update_global_transforms()
		return group
