class_name ReactToOp
extends Modifier

var _getter: Callable
var _callback: Callable
var _current_value = null
var _has_value := false
var _change_count := 0

func _init(p_ctx: DragInitContext = null, p_getter: Callable = Callable(), p_callback: Callable = Callable()) -> void:
	super._init(p_ctx, null)
	_getter = p_getter
	_callback = p_callback
	name = "reactTo"

func frame(p_frame: DragFrame) -> DragResult:
	var value = _getter.call() if _getter.is_valid() else null
	if not _has_value or not _values_equal(value, _current_value):
		_current_value = value
		_has_value = true
		_change_count += 1
		if _callback.is_valid():
			var spec = _callback.call(value)
			inner = DragSpecToBehavior.compile(spec, ctx) if spec != null else null
	if inner:
		return inner.frame(p_frame)
	return null

func _values_equal(a, b) -> bool:
	if typeof(a) != typeof(b):
		return false
	if a is Dictionary or a is Array:
		return str(a) == str(b)
	return a == b
