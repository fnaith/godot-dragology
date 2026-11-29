class_name FixedOp
extends Primitive

var _state: Dictionary

func _init(p_ctx: DragInitContext, p_state: Dictionary) -> void:
    super._init(p_ctx)
    _state = p_state.duplicate(true)
    name = "fixed"

func frame(p_frame: DragFrame) -> DragResult:
    # Render at fixed state (need render func from ctx - placeholder)
    var result = DragResult.new()
    result.drop_state = _state.duplicate(true)
    result.gap = 0.0
    result.active_path = "fixed"
    return result