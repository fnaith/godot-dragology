class_name ClosestOp
extends Primitive

var _specs: Array
var _opts: Dictionary
var _children: Array[Operator] = []
var _stickiness: float = 0.0
var _current_branch: int = -1
var _lock_past: float = -1.0
var _locked: bool = false

func _init(p_ctx: DragInitContext, p_specs: Array, p_opts: Dictionary = {}) -> void:
    super._init(p_ctx)
    _specs = p_specs.duplicate()
    _opts = p_opts.duplicate(true)
    for spec in _specs:
        _children.append(DragSpecToBehavior.compile(spec, p_ctx))
    name = "closest"
    _stickiness = p_opts.get("stickiness", 0.0)
    _lock_past = p_opts.get("lockPast", -1.0)

func frame(p_frame: DragFrame) -> DragResult:
    var results: Array[DragResult] = []
    for child in _children:
        if child:
            results.append(child.frame(p_frame))
        else:
            results.append(null)

    # lockPast: if locked, check if returned home
    if _lock_past > 0 and _locked and _current_branch >= 0 and _current_branch < results.size():
        var cur = results[_current_branch]
        if cur:
            var grab = cur.grab_pos if cur.grab_pos != Vector2(INF, INF) else _compute_grab_pos(cur.preview)
            if grab.distance_to(ctx.anchor_pos) < _lock_past:
                _locked = false

    var best_idx: int
    if _locked and _current_branch >= 0 and _current_branch < results.size() and results[_current_branch] != null:
        best_idx = _current_branch
    else:
        best_idx = _find_closest(results)

    if best_idx < 0 or best_idx >= results.size() or results[best_idx] == null:
        var fallback = DragResult.new()
        fallback.preview = ctx.draggable.call(ctx.start_state, ctx.dragged_id)
        fallback.drop_state = ctx.start_state
        fallback.gap = INF
        fallback.active_path = "closest:none"
        fallback.grab_pos = _compute_grab_pos(fallback.preview)
        return fallback

    var best = results[best_idx]
    best.active_path = "closest:" + str(best_idx)
    _current_branch = best_idx
    if best.grab_pos == Vector2(INF, INF):
        best.grab_pos = _compute_grab_pos(best.preview)

    # lockPast: lock if moved past threshold
    if _lock_past > 0 and not _locked:
        var grab = best.grab_pos
        if grab != Vector2(INF, INF) and grab.distance_to(ctx.anchor_pos) > _lock_past:
            _locked = true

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