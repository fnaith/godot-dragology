class_name ClosestOp
extends Primitive

var _specs: Array
var _opts: Dictionary
var _children: Array[Operator] = []
var _stickiness: float = 0.0
var _current_branch: int = -1
var _lock_past: float = -1.0
var _locked: bool = false
var _cached_results: Array = []
var _cached_gaps: Array = []
var _last_eval_pointer: Array = []
var _last_eval_frame: Array = []
var _frame_count: int = 0

func _init(p_ctx: DragInitContext, p_specs: Array, p_opts: Dictionary = {}) -> void:
    super._init(p_ctx)
    _specs = p_specs.duplicate()
    _opts = p_opts.duplicate(true)
    for spec in _specs:
        _children.append(DragSpecToBehavior.compile(spec, p_ctx))
        _cached_results.append(null)
        _cached_gaps.append(INF)
        _last_eval_pointer.append(Vector2(INF, INF))
        _last_eval_frame.append(-999)
    name = "closest"
    _stickiness = float(p_opts.get("stickiness", 0.0))
    _lock_past = p_opts.get("lockPast", -1.0)

func frame(p_frame: DragFrame) -> DragResult:
    _frame_count += 1
    var n = _children.size()
    var results: Array[DragResult] = []
    results.resize(n)
    for i in range(n):
        results[i] = null

    # lockPast: if locked, check if returned home
    if _lock_past > 0 and _locked and _current_branch >= 0 and _current_branch < n:
        var cur = _eval_branch(_current_branch, p_frame)
        results[_current_branch] = cur
        if cur:
            var grab = cur.grab_pos if cur.grab_pos != Vector2(INF, INF) else _compute_grab_pos(cur.preview)
            if grab.distance_to(ctx.anchor_pos) < _lock_past:
                _locked = false
        if _locked and cur != null:
            # Stay locked - skip other branches
            cur.active_path = "closest:" + str(_current_branch)
            if cur.grab_pos == Vector2(INF, INF):
                cur.grab_pos = _compute_grab_pos(cur.preview)
            return cur

    # Evaluate current branch first
    var current_gap = INF
    if _current_branch >= 0 and _current_branch < n:
        var cr = _eval_branch(_current_branch, p_frame)
        results[_current_branch] = cr
        if cr:
            current_gap = cr.gap
            if _stickiness > 0:
                current_gap -= _stickiness

    for i in range(n):
        if i == _current_branch:
            continue
        var periodic = ((_frame_count + i) % 8) == 0
        if not periodic and _cached_results[i] != null:
            var moved = p_frame.pointer.distance_to(_last_eval_pointer[i])
            var lower_bound = maxf(0.0, _cached_gaps[i] - moved)
            if lower_bound > current_gap + 30.0:
                continue  # skip: can't beat current best
        results[i] = _eval_branch(i, p_frame)
        if results[i]:
            var g = results[i].gap
            if _stickiness > 0 and i == _current_branch:
                g -= _stickiness
            if g < current_gap:
                current_gap = g

    var best_idx = _find_closest(results)

    if best_idx < 0 or best_idx >= n or results[best_idx] == null:
        var fallback = DragResult.new()
        fallback.preview = ctx.draggable.call(ctx.start_state, ctx.dragged_id)
        fallback.drop_state = ctx.start_state
        fallback.gap = INF
        fallback.active_path = "closest:none"
        fallback.grab_pos = _compute_grab_pos(fallback.preview)
        return fallback

    var best = results[best_idx]
    # If best was a stale cached result, re-evaluate to get fresh preview
    if best_idx != _current_branch and _last_eval_pointer[best_idx].distance_to(p_frame.pointer) > 0.001:
        # Check if it was actually evaluated this frame
        pass  # _eval_branch already updated cache if evaluated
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

func _eval_branch(i: int, p_frame: DragFrame) -> DragResult:
    var child = _children[i]
    if child == null:
        return null
    var r = child.frame(p_frame)
    _cached_results[i] = r
    _cached_gaps[i] = r.gap if r else INF
    _last_eval_pointer[i] = p_frame.pointer
    _last_eval_frame[i] = _frame_count
    return r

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
