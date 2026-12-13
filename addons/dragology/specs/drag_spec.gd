class_name DragSpec
extends RefCounted

enum Type {
    FIXED,
    VARY,
    VARY_FUNC,
    CLOSEST,
    BETWEEN,
    DROP_TARGET,
    SWITCH_TO_STATE_AND_FOLLOW,
    REACT_TO,
    CUSTOM,
}

var type: Type = Type.FIXED
var state: Dictionary = {}
var params: Array = []
var vary_opts: Dictionary = {}
var specs: Array = []
var opts: Dictionary = {}

# Modifiers (chainable)
var inner = null
var modifier: String = ""
var modifier_args: Dictionary = {}

var floating: bool = false
var floating_opts: Dictionary = {}
var when_far_spec = null
var when_far_opts: Dictionary = {}
var snap_radius: float = -1.0
var drop_transition: String = ""
var branch_transition: float = -1.0
var branch_transition_opts: Dictionary = {}
var on_drop_func: Callable
var during_func: Callable
var overlay_func: Callable
var overlay_element: DragElement = null
var change_result_func: Callable
var has_chaining: bool = false
var custom_factory: Callable
var custom_modifiers: Array = []
var init_context_patch = null # Callable(ctx)->Dictionary or Dictionary
# reactTo
var react_getter: Callable
var react_callback: Callable
# varyFunc
var vary_init_params: Array = []
var vary_state_from_params: Callable
# changeFrame/changeGap
var change_frame_func: Callable
var change_gap_func: Callable

func _init(p_type: int = 0) -> void:
    type = p_type as Type

# --- Modifier chain methods ---

func with_floating(p_opts: Dictionary = {}) -> DragSpec:
    floating = true
    floating_opts = p_opts.duplicate(true)
    return self

func when_far(p_bg_spec: DragSpec, p_opts: Dictionary = {}) -> DragSpec:
    when_far_spec = p_bg_spec
    when_far_opts = p_opts.duplicate(true)
    return self

func with_snap_radius(p_radius: float, p_opts: Dictionary = {}) -> DragSpec:
    snap_radius = p_radius
    opts.merge(p_opts, true)
    return self

func on_drop(p_func: Callable) -> DragSpec:
    on_drop_func = p_func
    return self

func during(p_func: Callable) -> DragSpec:
    during_func = p_func
    return self

func change_result(p_func: Callable) -> DragSpec:
    change_result_func = p_func
    return self

func with_overlay(p_overlay) -> DragSpec:
    if p_overlay is Callable:
        overlay_func = p_overlay
    elif p_overlay is DragElement:
        overlay_element = p_overlay
    return self

func with_branch_transition(p_ms: float, p_opts: Dictionary = {}) -> DragSpec:
    branch_transition = p_ms
    branch_transition_opts = p_opts.duplicate(true)
    return self

func with_drop_transition(p_mode: String) -> DragSpec:
    drop_transition = p_mode
    return self

func with_chaining() -> DragSpec:
    has_chaining = true
    return self

func change_frame(p_func: Callable) -> DragSpec:
    change_frame_func = p_func
    return self

func change_gap(p_func: Callable) -> DragSpec:
    change_gap_func = p_func
    return self

func with_modifier(p_modifier_factory: Callable) -> DragSpec:
    # p_modifier_factory: func(ctx: DragInitContext, inner: Operator) -> Modifier
    custom_modifiers.append(p_modifier_factory)
    return self

func with_init_context(p_patch) -> DragSpec:
    init_context_patch = p_patch
    return self

func _to_string() -> String:
    return "DragSpec(type=%d, floating=%s, snap_radius=%f)" % [type, floating, snap_radius]
