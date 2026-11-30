class_name DragSpecToBehavior
extends RefCounted

static func compile(p_spec, p_ctx: DragInitContext) -> Operator:
    if p_spec == null:
        return null
    # Allow raw state dicts as shorthand for fixed()
    if p_spec is Dictionary:
        return FixedOp.new(p_ctx, p_spec)

    var result: Operator = null

    # Compile base primitive
    match p_spec.type:
        DragSpec.Type.FIXED:
            result = FixedOp.new(p_ctx, p_spec.state)
        DragSpec.Type.VARY:
            result = VaryOp.new(p_ctx, p_spec.state, p_spec.params, p_spec.vary_opts)
        DragSpec.Type.CLOSEST:
            result = ClosestOp.new(p_ctx, p_spec.specs, p_spec.opts)
        DragSpec.Type.BETWEEN:
            result = BetweenOp.new(p_ctx, p_spec.specs, p_spec.opts)
        DragSpec.Type.DROP_TARGET:
            result = DropTargetOp.new(p_ctx, p_spec.opts.get("target_id", ""), p_spec.state)
        DragSpec.Type.SWITCH_TO_STATE_AND_FOLLOW:
            result = SwitchToStateAndFollowOp.new(p_ctx, p_spec.state, p_spec.opts.get("id", ""), p_spec.opts.get("follow_spec", null))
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
    if p_spec.floating:
        result = WithFloatingOp.new(p_ctx, result, p_spec.floating_opts)
    if p_spec.when_far_spec:
        var bg_op = compile(p_spec.when_far_spec, p_ctx)
        if bg_op:
            result = WhenFarOp.new(p_ctx, result, bg_op, p_spec.when_far_opts)
    if p_spec.snap_radius >= 0:
        result = WithSnapRadiusOp.new(p_ctx, result, p_spec.snap_radius)
    if p_spec.drop_transition != "":
        result = WithDropTransitionOp.new(p_ctx, result, p_spec.drop_transition)
    if p_spec.branch_transition >= 0:
        result = WithBranchTransitionOp.new(p_ctx, result, p_spec.branch_transition)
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

    return result
