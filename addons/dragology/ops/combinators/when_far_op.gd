class_name WhenFarOp
extends Operator

var _foreground: Operator
var _background: Operator
var _gap_in: float = 50.0
var _gap_out: float = 50.0
var _in_foreground: bool = true

func _init(p_ctx: DragInitContext, p_foreground: Operator, p_background: Operator, p_opts: Dictionary = {}) -> void:
    super._init(p_ctx)
    _foreground = p_foreground
    _background = p_background
    var gap = float(p_opts.get("gap", 50.0))
    _gap_in = float(p_opts.get("gapIn", gap))
    _gap_out = float(p_opts.get("gapOut", gap))
    if _gap_in > _gap_out:
        _gap_out = _gap_in
    name = "whenFar"

func frame(p_frame: DragFrame) -> DragResult:
    var fg_result = _foreground.frame(p_frame)
    var threshold = _gap_out if _in_foreground else _gap_in
    _in_foreground = fg_result != null and fg_result.gap <= threshold
    if _in_foreground:
        fg_result.active_path = "whenFar:fg"
        return fg_result
    var bg_result = _background.frame(p_frame)
    if bg_result:
        bg_result.active_path = "whenFar:bg"
        return bg_result
    if fg_result:
        fg_result.active_path = "whenFar:fg"
    return fg_result

func tree_view(p_props: Dictionary = {}) -> Dictionary:
    var result = super.tree_view(p_props)
    result["label"] = "whenFar"
    var children: Array = []
    if _foreground:
        children.append(_foreground.tree_view(p_props))
    if _background:
        children.append(_background.tree_view(p_props))
    result["children"] = children
    return result

func overlay_vis(p_props: Dictionary = {}) -> Array:
    var marks: Array = []
    if _foreground:
        marks.append_array(_foreground.overlay_vis(p_props))
    if _background:
        marks.append_array(_background.overlay_vis(p_props))
    return marks
