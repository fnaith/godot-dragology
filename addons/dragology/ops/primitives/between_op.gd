class_name BetweenOp
extends Primitive

var _specs: Array
var _opts: Dictionary
var _clamp_to_edge: bool = false
var _edge_lock: bool = false
var _lock_start_idx: int = -1
var _lock_neighbor_idx: int = -1
var _at_vertex: bool = false
var _children: Array[Operator] = []

func _init(p_ctx: DragInitContext, p_specs: Array, p_opts: Dictionary = {}) -> void:
    super._init(p_ctx)
    _specs = p_specs.duplicate()
    _opts = p_opts.duplicate(true)
    _clamp_to_edge = bool(_opts.get("clamp_to_edge", false))
    _edge_lock = bool(_opts.get("edge_lock", false))
    for spec in _specs:
        _children.append(DragSpecToBehavior.compile(spec, p_ctx))
    name = "between"

func frame(p_frame: DragFrame) -> DragResult:
    var results: Array[DragResult] = []
    for child in _children:
        if child:
            results.append(child.frame(p_frame))
        else:
            results.append(null)

    # Collect layered items from each result
    var layered_items: Array = []
    var target_positions: Array[Vector2] = []
    for r in results:
        if r == null or r.preview == null:
            layered_items.append(null)
            target_positions.append(Vector2.ZERO)
            continue
        layered_items.append(SpeculativeRenderer.layer_elements(r.preview))
        r.preview.update_global_transforms()
        var elem = _find_element_by_id(r.preview, ctx.dragged_id)
        if elem:
            target_positions.append(elem.global_transform * ctx.anchor_pos)
        else:
            target_positions.append(Vector2.ZERO)

    # Compute weights
    var weights: Dictionary = {}
    if target_positions.size() == 0:
        pass
    elif target_positions.size() == 1:
        weights[0] = 1.0
    else:
        var interpolation = str(_opts.get("interpolation", "delaunay"))
        var del = DragDelaunay.new(target_positions)
        var ptr = p_frame.pointer
        if _edge_lock:
            ptr = _apply_edge_lock(target_positions, ptr)
        elif _clamp_to_edge:
            ptr = _clamp_pointer_to_hull_edge(del, ptr)
        if interpolation == "natural-neighbor":
            var nn = NaturalNeighbor.weights_from_delaunay(del, ptr, {"projectOutside": true})
            if nn != null and nn.has("weights"):
                weights = nn.weights
            else:
                var proj = del.project_onto_convex_hull(ptr)
                weights = DragDelaunay.weights_from_projection(proj)
        else:
            var proj = del.project_onto_convex_hull(ptr)
            weights = DragDelaunay.weights_from_projection(proj)
        # Visual rubberband for 2-point between: allow slight overshoot past ends
        if target_positions.size() == 2 and interpolation != "natural-neighbor":
            var a = target_positions[0]
            var b = target_positions[1]
            var ab = b - a
            var len2 = ab.length_squared()
            if len2 > 0.0001:
                var t_raw = (p_frame.pointer - a).dot(ab) / len2
                if t_raw < 0.0 or t_raw > 1.0:
                    var overshoot = t_raw - clampf(t_raw, 0.0, 1.0)
                    var rubber = overshoot * 0.18 / (1.0 + abs(overshoot) * 0.02)
                    var t_vis = clampf(t_raw, 0.0, 1.0) + rubber
                    weights[0] = 1.0 - t_vis
                    weights[1] = t_vis

    # Apply sharpness (upstream: pow(weight, sharpness) then normalize)
    var sharpness = _opts.get("sharpness", null)
    if sharpness != null:
        var sh = float(sharpness)
        if absf(sh - 1.0) > 0.0001:
            var has_overshoot = false
            for k in weights.keys():
                var w = float(weights[k])
                if w < -0.0001 or w > 1.0001:
                    has_overshoot = true
                    break
            if not has_overshoot:
                var total_w = 0.0
                for k in weights.keys():
                    var w = maxf(float(weights[k]), 0.0)
                    var nw = pow(w, sh)
                    weights[k] = nw
                    total_w += nw
                if total_w > 0.000001:
                    for k in weights.keys():
                        weights[k] = float(weights[k]) / total_w

    # Weighted interpolation of preview views
    var valid_items: Array = []
    var valid_weights: Dictionary = {}
    var idx_map: Array[int] = []
    for i in range(layered_items.size()):
        if layered_items[i] != null:
            valid_items.append(layered_items[i])
            idx_map.append(i)

    for i in range(valid_items.size()):
        var orig_idx = idx_map[i]
        valid_weights[i] = weights.get(orig_idx, 0.0)

    var interpolated = null
    if valid_items.size() > 0:
        interpolated = InterpolationEngine.lerp_layered_weighted(valid_items, valid_weights)

    # Build preview from interpolated layers (unlayer)
    var preview = null
    if interpolated:
        preview = _unlayer(interpolated)

    # Find nearest result for drop_state
    var nearest_idx = _nearest_index(weights)
    var drop_state = ctx.start_state
    if nearest_idx >= 0 and nearest_idx < results.size() and results[nearest_idx]:
        drop_state = results[nearest_idx].drop_state

    var result = DragResult.new()
    result.preview = preview
    result.drop_state = drop_state
    result.grab_pos = _compute_grab_pos(result.preview)
    result.gap = p_frame.pointer.distance_to(result.grab_pos) if result.grab_pos != Vector2(INF, INF) else _min_gap(results)
    result.active_path = "between"
    if _edge_lock and _at_vertex:
        result.chain_now = {"transition": false}
    return result

## Project pt onto the nearest hull edge. For points already outside the hull,
## project_onto_convex_hull returns an edge/vertex projection; for points inside
## (triangle projection), find the nearest edge by scanning hull segments.
## Lock drag to one edge from the start vertex: on first significant move pick
## the nearest other target, then clamp pointer to that segment for the whole drag.
func _apply_edge_lock(p_targets: Array, p_ptr: Vector2) -> Vector2:
    if p_targets.is_empty():
        return p_ptr
    if _lock_start_idx < 0 or _lock_start_idx >= p_targets.size():
        # init: nearest target to drag-start pointer
        var best = INF
        for i in range(p_targets.size()):
            var d = (p_targets[i] as Vector2).distance_squared_to(ctx.pointer_start)
            if d < best:
                best = d
                _lock_start_idx = i
    var start: Vector2 = p_targets[_lock_start_idx]
    # Wait until the pointer actually moved away from the start vertex.
    if p_ptr.distance_squared_to(start) < 25.0:
        return start
    # Reconsider the neighbor until the square has clearly left the start vertex.
    # This avoids an early jitter locking the wrong edge (e.g. bottom instead of right-top).
    var best = INF
    var candidate = -1
    for i in range(p_targets.size()):
        if i == _lock_start_idx:
            continue
        var d = p_ptr.distance_squared_to(p_targets[i])
        if d < best:
            best = d
            candidate = i
    var reconsider = _lock_neighbor_idx < 0 or _lock_neighbor_idx >= p_targets.size()
    if not reconsider:
        var e: Vector2 = p_targets[_lock_neighbor_idx]
        var ea = e - start
        var en2 = ea.length_squared()
        if en2 > 1e-20:
            var et = clampf((p_ptr - start).dot(ea) / en2, 0.0, 1.0)
            reconsider = et < 0.15
    if reconsider:
        _lock_neighbor_idx = candidate
    if _lock_neighbor_idx < 0 or _lock_neighbor_idx >= p_targets.size():
        return start
    var end: Vector2 = p_targets[_lock_neighbor_idx]
    var ab = end - start
    var len2 = ab.length_squared()
    if len2 < 1e-20:
        return start
    var t = clampf((p_ptr - start).dot(ab) / len2, 0.0, 1.0)
    _at_vertex = t >= 0.99
    return start + ab * t

func _clamp_pointer_to_hull_edge(p_del: DragDelaunay, p_pt: Vector2) -> Vector2:
    var proj = p_del.project_onto_convex_hull(p_pt)
    if str(proj.get("type", "")) != "triangle":
        return Vector2(proj.get("projected", p_pt))

    # scan hull edges for nearest projection
    var hull: PackedInt32Array = p_del._hull
    if hull.is_empty():
        return p_pt
    var pts: PackedVector2Array = p_del.points
    var best = p_pt
    var best_d = INF
    for i in range(hull.size()):
        var ia: int = hull[i]
        var ib: int = hull[(i + 1) % hull.size()]
        var a: Vector2 = pts[ia]
        var b: Vector2 = pts[ib]
        var ab = b - a
        var len2 = ab.length_squared()
        if len2 < 1e-20:
            continue
        var t = clampf((p_pt - a).dot(ab) / len2, 0.0, 1.0)
        var e = a + ab * t
        var d = p_pt.distance_squared_to(e)
        if d < best_d:
            best_d = d
            best = e
    return best

func _compute_segment_weights(p_pointer: Vector2, p_a: Vector2, p_b: Vector2) -> Dictionary:
    var ab = p_b - p_a
    var len2 = ab.length_squared()
    var t = 0.0
    if len2 > 0.0001:
        t = clampf((p_pointer - p_a).dot(ab) / len2, 0.0, 1.0)
    return {0: 1.0 - t, 1: t}

func _compute_weights(p_pointer: Vector2, p_targets: Array[Vector2]) -> Dictionary:
    # Simplified: inverse distance weighting
    var weights: Dictionary = {}
    var total = 0.0
    for i in range(p_targets.size()):
        var dist = p_pointer.distance_to(p_targets[i])
        var w = 1.0 / max(dist, 1.0)
        weights[i] = w
        total += w
    # Normalize
    if total > 0:
        for i in weights:
            weights[i] /= total
    return weights

func _nearest_index(p_weights: Dictionary) -> int:
    var best_idx = -1
    var best_w = -1.0
    for idx in p_weights:
        if p_weights[idx] > best_w:
            best_w = p_weights[idx]
            best_idx = idx
    return best_idx

func _min_gap(p_results: Array) -> float:
    var min_g = INF
    for r in p_results:
        if r and r.gap < min_g:
            min_g = r.gap
    return min_g

func _find_element_by_id(p_element: DragElement, p_id: String) -> DragElement:
    if p_element == null:
        return null
    if p_element.id == p_id:
        return p_element
    for child in p_element.children:
        var found = _find_element_by_id(child, p_id)
        if found:
            return found
    return null

func _unlayer(p_layered: Dictionary) -> DragElement:
    var by_id = p_layered.by_id if p_layered.has("by_id") else p_layered
    var descendents = p_layered.descendents if p_layered.has("descendents") else {}
    if by_id.is_empty():
        return null
    if by_id.has(""):
        return by_id[""].element

    # Find root: node not a descendent of any other node
    var all_ids: Array = by_id.keys()
    var is_descendent: Dictionary = {}
    for anc in descendents:
        for desc in descendents[anc]:
            is_descendent[desc] = true
    var root_id = ""
    for id in all_ids:
        if not is_descendent.has(id):
            root_id = id
            break
    if root_id == "":
        root_id = all_ids[0]

    # Build direct children map
    var direct_children: Dictionary = {} # parent_id -> [child_id]
    for id in all_ids:
        if id == root_id:
            continue
        # Find closest ancestor among all_ids
        var best_anc = ""
        for anc in all_ids:
            if anc == id:
                continue
            if descendents.has(anc) and descendents[anc].has(id):
                var is_closest = true
                for mid in all_ids:
                    if mid == anc or mid == id:
                        continue
                    if descendents.has(anc) and descendents[anc].has(mid) and descendents.has(mid) and descendents[mid].has(id):
                        is_closest = false
                        break
                if is_closest:
                    best_anc = anc
                    break
        if best_anc != "":
            if not direct_children.has(best_anc):
                direct_children[best_anc] = []
            direct_children[best_anc].append(id)

    return _rebuild_node(root_id, by_id, direct_children, Transform2D.IDENTITY, true)

func _rebuild_node(p_id: String, p_by_id: Dictionary, p_direct_children: Dictionary, p_parent_baked: Transform2D, p_is_root: bool) -> DragElement:
    var entry = p_by_id.get(p_id, null)
    if entry == null:
        return null
    var el = entry.element._clone()
    var baked = entry.element.transform
    if p_is_root:
        el.transform = baked
    else:
        el.transform = p_parent_baked.affine_inverse() * baked
    # Append extracted children
    var children_ids = p_direct_children.get(p_id, [])
    for cid in children_ids:
        var child = _rebuild_node(cid, p_by_id, p_direct_children, baked, false)
        if child:
            el.add_child(child)
    return el

func tree_view(p_props: Dictionary = {}) -> Dictionary:
    var children_views: Array = []
    for child in _children:
        if child:
            children_views.append(child.tree_view(p_props))
    var result = super.tree_view(p_props)
    result["label"] = "between"
    result["children"] = children_views
    return result

func overlay_vis(p_props: Dictionary = {}) -> Array:
    var marks: Array = []
    for child in _children:
        if child:
            marks.append_array(child.overlay_vis(p_props))
    return marks
