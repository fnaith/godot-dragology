class_name WithBranchTransitionOp
extends Modifier

var _duration_ms: float = 100.0
var _previous_branch: String = ""
var _transition_start: int = 0

func _init(p_ctx: DragInitContext, p_inner: Operator, p_duration_ms: float) -> void:
    super._init(p_ctx, p_inner)
    _duration_ms = p_duration_ms
    name = "withBranchTransition"

func frame(p_frame: DragFrame) -> DragResult:
    var inner_result = inner.frame(p_frame) if inner else null
    if inner_result == null:
        return null
    var current_branch = inner_result.active_path
    if current_branch != _previous_branch and _previous_branch != "":
        _transition_start = Time.get_ticks_msec()
    _previous_branch = current_branch

    var elapsed = Time.get_ticks_msec() - _transition_start
    var progress = minf(1.0, elapsed / _duration_ms)

    var result = DragResult.new()
    result.preview = inner_result.preview
    result.drop_state = inner_result.drop_state
    result.gap = inner_result.gap
    result.active_path = inner_result.active_path
    result.grab_pos = inner_result.grab_pos
    if result.preview:
        result.preview.props["_branch_transition_progress"] = progress
    return result