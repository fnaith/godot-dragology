class_name ChangeGapOp
extends Modifier

var _fn: Callable

func _init(p_ctx: DragInitContext = null, p_inner: Operator = null, p_fn: Callable = Callable()) -> void:
	super._init(p_ctx, p_inner)
	_fn = p_fn
	name = "changeGap"

func frame(p_frame: DragFrame) -> DragResult:
	var result = inner.frame(p_frame) if inner else null
	if result == null or not _fn.is_valid():
		return result
	var out = _fn.call(result.gap)
	if out is float or out is int:
		result.gap = float(out)
	return result
