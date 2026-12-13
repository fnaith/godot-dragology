class_name WithFloatingOp
extends Modifier

var _dragged_id: String = ""
var _cached_elem: DragElement = null
var _cached_anchor: Vector2 = Vector2.ZERO
var _cached_global_xform: Transform2D = Transform2D.IDENTITY
var _ghost_opts = null
var _original_global_xform: Transform2D = Transform2D.IDENTITY
var _has_original_global_xform := false

func _init(p_ctx: DragInitContext, p_inner: Operator, p_opts: Dictionary = {}) -> void:
	super._init(p_ctx, p_inner)
	_dragged_id = p_ctx.dragged_id
	_ghost_opts = p_opts.get("ghost", null)
	name = "withFloating"

func frame(p_frame: DragFrame) -> DragResult:
	var inner_result = inner.frame(p_frame) if inner else null
	if inner_result == null:
		return null
	# Cache original (pre-drag) position for ghost placeholder.
	if not _has_original_global_xform and _ghost_opts != null and ctx and ctx.draggable.is_valid():
		var start_preview = ctx.draggable.call(ctx.start_state, ctx.dragged_id)
		if start_preview:
			start_preview.update_global_transforms()
			var orig = _find_element_by_id(start_preview, ctx.dragged_id)
			if orig:
				_original_global_xform = orig.global_transform
				_has_original_global_xform = true
	# Detach dragged element: make it follow pointer while preserving grab anchor.
	if inner_result.preview:
		inner_result.preview.update_global_transforms()
		var dragged_elem = _find_element_by_id(inner_result.preview, _dragged_id)
		if dragged_elem:
			_cached_elem = dragged_elem._clone()
			_cached_anchor = ctx.anchor_pos
			_cached_global_xform = dragged_elem.global_transform
			# Keep dragged visual fully following pointer; don't let transition fading hide it.
			dragged_elem.props["opacity"] = 1.0
			if "opacity" in dragged_elem:
				dragged_elem.opacity = 1.0
			dragged_elem.props["dragologyZIndex"] = 1000000
			# Lift to root so it isn't covered by sibling rows/lists.
			if dragged_elem.parent != null and dragged_elem.parent != inner_result.preview:
				var gp = dragged_elem.global_transform
				var old_parent = dragged_elem.parent
				var old_idx = old_parent.children.find(dragged_elem)
				old_parent.children.erase(dragged_elem)
				# Optional ghost placeholder at original position.
				if _ghost_opts != null:
					var ghost = _cached_elem._clone(true)
					_prefix_ids(ghost, "__ghost__")
					var gop = 0.3
					if _ghost_opts is Dictionary:
						gop = float((_ghost_opts as Dictionary).get("opacity", 0.3))
					elif _ghost_opts is float or _ghost_opts is int:
						gop = float(_ghost_opts)
					_set_opacity_recursive(ghost, gop)
					# Keep ghost at original global transform (visual original place).
					var gx = _original_global_xform if _has_original_global_xform else _cached_global_xform
					ghost.transform = gx
					inner_result.preview.add_child(ghost)
				inner_result.preview.add_child(dragged_elem)
				dragged_elem.transform = gp
				inner_result.preview.update_global_transforms()
			var anchor_global = dragged_elem.global_transform * ctx.anchor_pos
			var delta = p_frame.pointer - anchor_global
			dragged_elem.transform.origin += delta
		elif _cached_elem != null:
			# Element missing in inner preview (e.g. whenFar background). Keep it visible at pointer.
			# Clone preview to avoid polluting transition's stored _display_preview.
			inner_result.preview = inner_result.preview._clone(true)
			var floater = _cached_elem._clone()
			_prefix_ids(floater, "__float__")
			# Use cached global transform so nested local coords don't jump.
			floater.transform = _cached_global_xform
			var anchor_global_cached = floater.transform * _cached_anchor
			floater.transform.origin += (p_frame.pointer - anchor_global_cached)
			floater.props["opacity"] = 1.0
			if "opacity" in floater:
				floater.opacity = 1.0
			floater.props["dragologyZIndex"] = 1000000
			inner_result.preview.add_child(floater)
			inner_result.preview.update_global_transforms()
	var result = DragResult.new()
	result.preview = inner_result.preview
	result.drop_state = inner_result.drop_state
	result.gap = inner_result.gap
	result.active_path = inner_result.active_path
	result.grab_pos = p_frame.pointer
	return result

func _find_element_by_id(p_element: DragElement, p_id: String) -> DragElement:
	if p_element == null:
		return null
	if p_element.id == p_id:
		return p_element
	for child in p_element.children:
		var found = _find_element_by_id(child, p_id)
		if found:
			return found
	return null

func _prefix_ids(p_element: DragElement, p_prefix: String) -> void:
	if p_element == null:
		return
	if p_element.id != "":
		p_element.id = p_prefix + p_element.id
	for child in p_element.children:
		_prefix_ids(child, p_prefix)


func _set_opacity_recursive(p_element: DragElement, p_opacity: float) -> void:
	if p_element == null:
		return
	p_element.props["opacity"] = p_opacity
	if "opacity" in p_element:
		p_element.opacity = p_opacity
	for c in p_element.children:
		_set_opacity_recursive(c, p_opacity)
