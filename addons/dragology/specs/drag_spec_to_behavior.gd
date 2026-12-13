class_name DragSpecToBehavior
extends RefCounted

static func compile(p_spec, p_ctx: DragInitContext) -> Operator:
	if p_spec == null:
		return null
	# Allow raw state dicts as shorthand for fixed()
	if p_spec is Dictionary:
		return FixedOp.new(p_ctx, p_spec)

	if p_spec.init_context_patch != null:
		p_ctx = _apply_init_context_patch(p_ctx, p_spec.init_context_patch)

	var result: Operator = null

	# Compile base primitive
	match p_spec.type:
		DragSpec.Type.FIXED:
			result = FixedOp.new(p_ctx, p_spec.state)
		DragSpec.Type.VARY:
			result = VaryOp.new(p_ctx, p_spec.state, p_spec.params, p_spec.vary_opts)
		DragSpec.Type.VARY_FUNC:
			result = VaryFuncOp.new(p_ctx, p_spec.vary_init_params, p_spec.vary_state_from_params, p_spec.vary_opts)
		DragSpec.Type.CLOSEST:
			result = ClosestOp.new(p_ctx, p_spec.specs, p_spec.opts)
		DragSpec.Type.BETWEEN:
			result = BetweenOp.new(p_ctx, p_spec.specs, p_spec.opts)
		DragSpec.Type.DROP_TARGET:
			result = DropTargetOp.new(p_ctx, p_spec.opts.get("target_id", ""), p_spec.state)
		DragSpec.Type.SWITCH_TO_STATE_AND_FOLLOW:
			result = SwitchToStateAndFollowOp.new(p_ctx, p_spec.state, p_spec.opts.get("id", ""), p_spec.opts.get("follow_spec", null))
		DragSpec.Type.REACT_TO:
			result = ReactToOp.new(p_ctx, p_spec.react_getter, p_spec.react_callback)
		DragSpec.Type.CUSTOM:
			if p_spec.custom_factory.is_valid():
				result = p_spec.custom_factory.call(p_ctx)
				if result != null and not (result is FrameworkComposedOp):
					result = FrameworkComposedOp.new(p_ctx, result)

	if result == null:
		return null

	# Apply custom modifiers in order (upstream .with() semantics)
	for mod_factory in p_spec.custom_modifiers:
		if mod_factory is Callable and mod_factory.is_valid():
			var mod_result = mod_factory.call(p_ctx, result)
			if mod_result != null:
				result = mod_result
				if not (result is FrameworkComposedOp):
					result = FrameworkComposedOp.new(p_ctx, result)

	# Apply modifiers in order
	var _has_explicit_branch_transition = p_spec.branch_transition >= 0
	var _bt_opts: Dictionary = p_spec.branch_transition_opts if p_spec.branch_transition_opts is Dictionary else {}
	var _bt_wrap_when_far = bool(_bt_opts.get("wrap_when_far", false))
	var _bt_lerp_transform = bool(_bt_opts.get("lerp_transform", false)) if _bt_wrap_when_far else true
	if _has_explicit_branch_transition and not (_bt_wrap_when_far and p_spec.when_far_spec):
		result = WithBranchTransitionOp.new(p_ctx, result, p_spec.branch_transition)
	var _wrapped_when_far = false
	# For closest+whenFar, smooth only the closest (fg) side by default.
	if not _has_explicit_branch_transition and p_spec.when_far_spec and p_spec.type == DragSpec.Type.CLOSEST and p_spec.snap_radius < 0:
		result = WithBranchTransitionOp.new(p_ctx, result, 160.0)
	if p_spec.when_far_spec:
		var bg_op = compile(p_spec.when_far_spec, p_ctx)
		if bg_op:
			result = WhenFarOp.new(p_ctx, result, bg_op, p_spec.when_far_opts)
			_wrapped_when_far = true
	# Explicit transition that must cover fg<->bg switch (opt-in): wrap whole whenFar.
	if _has_explicit_branch_transition and _wrapped_when_far and _bt_wrap_when_far:
		result = WithBranchTransitionOp.new(p_ctx, result, p_spec.branch_transition, _bt_lerp_transform)
	# Default smooth transition for closest/whenFar layout switches (visual only; gap/grab logic preserved inside op).
	# Smooths row/slot layout changes (e.g. list length stretch) while floating keeps dragged item on pointer.
	if not _has_explicit_branch_transition and not _wrapped_when_far and p_spec.type == DragSpec.Type.CLOSEST and p_spec.snap_radius < 0:
		result = WithBranchTransitionOp.new(p_ctx, result, 160.0)
	if p_spec.floating:
		# Floating must be outermost among these so dragged element follows pointer
		# even when whenFar selects background.
		result = WithFloatingOp.new(p_ctx, result, p_spec.floating_opts)
	if p_spec.snap_radius >= 0:
		result = WithSnapRadiusOp.new(p_ctx, result, p_spec.snap_radius, p_spec.opts)
	if p_spec.drop_transition != "":
		result = WithDropTransitionOp.new(p_ctx, result, p_spec.drop_transition)
	if p_spec.on_drop_func:
		result = OnDropOp.new(p_ctx, result, p_spec.on_drop_func)
	if p_spec.during_func:
		result = DuringOp.new(p_ctx, result, p_spec.during_func)
	if p_spec.change_result_func.is_valid():
		result = ChangeResultOp.new(p_ctx, result, p_spec.change_result_func)
	if p_spec.overlay_func.is_valid() or p_spec.overlay_element != null:
		var ov = p_spec.overlay_element if p_spec.overlay_element != null else p_spec.overlay_func
		result = WithOverlayOp.new(p_ctx, result, ov)
	if p_spec.has_chaining:
		result = WithChainingOp.new(p_ctx, result)
	if p_spec.change_frame_func.is_valid():
		result = ChangeFrameOp.new(p_ctx, result, p_spec.change_frame_func)
	if p_spec.change_gap_func.is_valid():
		result = ChangeGapOp.new(p_ctx, result, p_spec.change_gap_func)

	return result

static func _apply_init_context_patch(p_ctx: DragInitContext, p_patch) -> DragInitContext:
	var patch: Dictionary = {}
	if p_patch is Callable and p_patch.is_valid():
		var v = p_patch.call(p_ctx)
		patch = v if v is Dictionary else {}
	elif p_patch is Dictionary:
		patch = p_patch
	var ctx = DragInitContext.new()
	if p_ctx:
		ctx.draggable = p_ctx.draggable
		ctx.dragged_path = p_ctx.dragged_path
		ctx.dragged_id = p_ctx.dragged_id
		ctx.anchor_pos = p_ctx.anchor_pos
		ctx.pointer_start = p_ctx.pointer_start
		ctx.start_state = p_ctx.start_state.duplicate(true)
		ctx.screen_pointer_start = p_ctx.screen_pointer_start
		ctx.local_pointer_start = p_ctx.local_pointer_start
		ctx.input_device = p_ctx.input_device
		ctx.host_space = p_ctx.host_space
	var key_map = {"anchorPos": "anchor_pos", "draggedId": "dragged_id", "draggedPath": "dragged_path", "pointerStart": "pointer_start", "startState": "start_state"}
	for k in patch.keys():
		var key = str(k)
		if key_map.has(key):
			key = key_map[key]
		if key in ctx:
			ctx.set(key, patch[key])
	return ctx
