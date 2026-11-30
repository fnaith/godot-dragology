class_name DragSpecBuilder
extends RefCounted

# Primitives

static func fixed(p_state: Dictionary) -> DragSpec:
    var spec = DragSpec.new(DragSpec.Type.FIXED)
    spec.state = p_state.duplicate(true)
    return spec

static func vary(p_state: Dictionary, p_params: Array, p_opts: Dictionary = {}) -> DragSpec:
    var spec = DragSpec.new(DragSpec.Type.VARY)
    spec.state = p_state.duplicate(true)
    spec.params = p_params.duplicate(true)
    spec.vary_opts = p_opts.duplicate(true)
    return spec

static func closest(p_specs: Array, p_opts: Dictionary = {}) -> DragSpec:
    var spec = DragSpec.new(DragSpec.Type.CLOSEST)
    spec.specs = p_specs.duplicate()
    spec.opts = p_opts.duplicate(true)
    return spec

static func between(p_specs: Array, p_opts: Dictionary = {}) -> DragSpec:
    var spec = DragSpec.new(DragSpec.Type.BETWEEN)
    spec.specs = p_specs.duplicate()
    spec.opts = p_opts.duplicate(true)
    return spec

static func drop_target(p_target_id: String, p_state: Dictionary) -> DragSpec:
    var spec = DragSpec.new(DragSpec.Type.DROP_TARGET)
    spec.opts["target_id"] = p_target_id
    spec.state = p_state.duplicate(true)
    return spec

static func switch_to_state_and_follow(p_state: Dictionary, p_id: String, p_spec = null) -> DragSpec:
    var spec = DragSpec.new(DragSpec.Type.SWITCH_TO_STATE_AND_FOLLOW)
    spec.state = p_state.duplicate(true)
    spec.opts["id"] = p_id
    if p_spec:
        spec.opts["follow_spec"] = p_spec
    return spec

static func custom(p_factory: Callable) -> DragSpec:
    # p_factory: func(ctx: DragInitContext) -> Operator
    var spec = DragSpec.new(DragSpec.Type.CUSTOM)
    spec.custom_factory = p_factory
    return spec
