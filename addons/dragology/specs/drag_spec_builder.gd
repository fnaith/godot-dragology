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

static func vary_func(p_init_params: Array, p_state_from_params: Callable, p_opts: Dictionary = {}) -> DragSpec:
    var spec = DragSpec.new(DragSpec.Type.VARY_FUNC)
    spec.vary_init_params = p_init_params.duplicate(true)
    spec.vary_state_from_params = p_state_from_params
    spec.vary_opts = p_opts.duplicate(true)
    return spec

static func react_to(p_getter: Callable, p_callback: Callable) -> DragSpec:
    # p_callback: func(value) -> DragSpec
    var spec = DragSpec.new(DragSpec.Type.REACT_TO)
    spec.react_getter = p_getter
    spec.react_callback = p_callback
    return spec

static func equal(a: float, b: float) -> Array:
    # Returns COBYLA-style equality constraints: a<=b and b<=a.
    return [a - b, b - a]

static func less_than(a: float, b: float) -> float:
    return a - b

static func more_than(a: float, b: float) -> float:
    return b - a

static func in_order(nums: Array) -> Array:
    var out = []
    for i in range(nums.size() - 1):
        out.append(float(nums[i]) - float(nums[i + 1]))
    return out
