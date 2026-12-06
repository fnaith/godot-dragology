class_name ChangeFrameOp
extends Modifier

var _fn: Callable

func _init(p_ctx: DragInitContext = null, p_inner: Operator = null, p_fn: Callable = Callable()) -> void:
	super._init(p_ctx, p_inner)
	_fn = p_fn
	name = "changeFrame"

func frame(p_frame: DragFrame) -> DragResult:
	var f = p_frame
	if _fn.is_valid():
		var out = _fn.call(p_frame)
		if out is DragFrame:
			f = out
		elif out is Dictionary:
			f = DragFrame.new()
			f.pointer = out.get("pointer", p_frame.pointer)
			f.time = float(out.get("time", p_frame.time))
			f.delta = out.get("delta", p_frame.delta)
			f.button = int(out.get("button", p_frame.button))
			f.modifiers = out.get("modifiers", p_frame.modifiers) if out.get("modifiers", null) is Dictionary else p_frame.modifiers.duplicate(true)
			f.pointer_id = int(out.get("pointer_id", p_frame.pointer_id))
			f.device_type = str(out.get("device_type", p_frame.device_type))
	return inner.frame(f) if inner else null
