class_name ClosestOp
extends Primitive

var _specs: Array
var _opts: Dictionary
var _children: Array[Operator] = []
var _stickiness: float = 0.0
var _current_branch: int = -1

func _init(p_ctx: DragInitContext, p_specs: Array, p_opts: Dictionary = {}) -> void:
    super._init(p_ctx)
    _specs = p_specs.duplicate()
    _opts = p_opts.duplicate(true)
    for spec in _specs:
        _children.append(DragSpecToBehavior.compile(spec, p_ctx))
    name = "closest"
    _stickiness = p_opts.get("stickiness", 0.0)

func frame(p_frame: DragFrame) -> DragResult:
    var results: Array[DragResult] = []
    for child in _children:
        if child:
            results.append(child.frame(p_frame))
        else:
            results.append(null)

    # Find closest (smallest gap), with stickiness preference
    var best_idx = _find_closest(results)
    if best_idx < 0 or best_idx >= results.size() or results[best_idx] == null:
        var fallback = DragResult.new()
        fallback.preview = ctx.draggable.call(ctx.start_state)
        fallback.drop_state = ctx.start_state
        fallback.gap = INF
        fallback.active_path = "closest:none"
        return fallback

    var best = results[best_idx]
    best.active_path = "closest:" + str(best_idx)
    _current_branch = best_idx
    return best

func _find_closest(p_results: Array[DragResult]) -> int:
    var best_idx = -1
    var best_gap = INF
    for i in range(p_results.size()):
        if p_results[i] == null:
            continue
        var gap = p_results[i].gap
        # Stickiness: prefer current branch if gap is close
        if _stickiness > 0 and i == _current_branch:
            gap -= _stickiness
        if gap < best_gap:
            best_gap = gap
            best_idx = i
    return best_idx

func tree_view(p_props: Dictionary = {}) -> Dictionary:
    var children_views: Array = []
    for child in _children:
        if child:
            children_views.append(child.tree_view(p_props))
    var result = super.tree_view(p_props)
    result["label"] = "closest"
    result["children"] = children_views
    return result

func overlay_vis(p_props: Dictionary = {}) -> Array:
    var marks: Array = []
    for child in _children:
        if child:
            marks.append_array(child.overlay_vis(p_props))
    return marks