class_name DragSpec
extends RefCounted

enum Type {
    FIXED,
    VARY,
    CLOSEST,
    BETWEEN,
    DROP_TARGET,
    SWITCH_TO_STATE_AND_FOLLOW,
}

var type: Type = Type.FIXED
var state: Dictionary = {}
var params: Array = []
var vary_opts: Dictionary = {}
var specs: Array[DragSpec] = []
var opts: Dictionary = {}

# Modifiers (chainable)
var inner: DragSpec = null
var modifier: String = ""
var modifier_args: Dictionary = {}

var floating: bool = false
var floating_opts: Dictionary = {}
var when_far: DragSpec = null
var when_far_opts: Dictionary = {}
var snap_radius: float = -1.0
var drop_transition: String = ""
var branch_transition: float = -1.0
var on_drop: Callable = Callable()
var during: Callable = Callable()
var overlay: Callable = Callable()
var with_chaining: bool = false

func _init(p_type: Type = Type.FIXED) -> void:
    type = p_type

# --- Modifier chain methods ---

func with_floating(p_opts: Dictionary = {}) -> DragSpec:
    floating = true
    floating_opts = p_opts.duplicate(true)
    return self

func when_far(p_bg_spec: DragSpec, p_opts: Dictionary = {}) -> DragSpec:
    when_far = p_bg_spec
    when_far_opts = p_opts.duplicate(true)
    return self

func with_snap_radius(p_radius: float, p_opts: Dictionary = {}) -> DragSpec:
    snap_radius = p_radius
    opts.merge(p_opts, true)
    return self

func on_drop(p_func: Callable) -> DragSpec:
    on_drop = p_func
    return self

func during(p_func: Callable) -> DragSpec:
    during = p_func
    return self

func with_overlay(p_func: Callable) -> DragSpec:
    overlay = p_func
    return self

func with_branch_transition(p_ms: float) -> DragSpec:
    branch_transition = p_ms
    return self

func with_drop_transition(p_mode: String) -> DragSpec:
    drop_transition = p_mode
    return self

func with_chaining() -> DragSpec:
    with_chaining = true
    return self

func _to_string() -> String:
    return "DragSpec(type=%s, floating=%s, snap_radius=%f)" % [Type.keys()[type], floating, snap_radius]