class_name DragDelaunay
extends RefCounted

var points: PackedVector2Array
var _triangles: PackedInt32Array  # triplets of point indices
var _halfedges: PackedInt32Array  # delaunator-style halfedge opposites
var _hull: PackedInt32Array  # point indices in hull order

var coincident_pair: Variant = null  # {indexA, indexB} or null

func _init(p_points: Array) -> void:
	points = PackedVector2Array()
	for p in p_points:
		points.append(Vector2(p))
	coincident_pair = find_coincident_points(p_points)
	_build()

static func find_coincident_points(p_points: Array) -> Variant:
	# Returns {"indexA": int, "indexB": int} for first coincident pair found, or null.
	# Matches upstream CoincidentPointsError semantics (exact coordinate equality).
	for i in range(p_points.size()):
		var pi = Vector2(p_points[i])
		for j in range(i + 1, p_points.size()):
			var pj = Vector2(p_points[j])
			if pi.x == pj.x and pi.y == pj.y:
				return {"indexA": i, "indexB": j}
	return null

func _build() -> void:
	_triangles = PackedInt32Array()
	_halfedges = PackedInt32Array()
	_hull = PackedInt32Array()
	if points.size() < 2:
		if points.size() == 1:
			_hull = PackedInt32Array([0])
		return
	if _is_collinear():
		_build_collinear_hull()
		return
	if points.size() >= 3:
		_triangles = Geometry2D.triangulate_delaunay(points)
		_normalize_winding()
		_build_halfedges()
		var hull_pts = Geometry2D.convex_hull(points)
		_hull = _map_hull(hull_pts)
	if _hull.is_empty():
		_build_collinear_hull()

func _normalize_winding() -> void:
	# Normalize to CW winding (delaunator convention) for halfedge/NN algorithms
	for t in range(0, _triangles.size(), 3):
		var i0 = _triangles[t]
		var i1 = _triangles[t + 1]
		var i2 = _triangles[t + 2]
		var p0 = points[i0]
		var p1 = points[i1]
		var p2 = points[i2]
		var orient = (p1.x - p0.x) * (p2.y - p0.y) - (p1.y - p0.y) * (p2.x - p0.x)
		if orient > 0.0: # CCW -> swap to CW
			_triangles[t + 1] = i2
			_triangles[t + 2] = i1

func _build_halfedges() -> void:
	var n = _triangles.size()
	_halfedges = PackedInt32Array()
	_halfedges.resize(n)
	for i in range(n):
		_halfedges[i] = -1
	# Map edge (src,dst) -> halfedge index. halfedge i goes src=triangles[i], dst=triangles[next(i)]
	var edge_map: Dictionary = {}
	for e in range(n):
		var src = _triangles[e]
		var dst = _triangles[_next_he(e)]
		var key = str(src) + "," + str(dst)
		edge_map[key] = e
	for e in range(n):
		var src = _triangles[e]
		var dst = _triangles[_next_he(e)]
		var opp_key = str(dst) + "," + str(src)
		if edge_map.has(opp_key):
			_halfedges[e] = int(edge_map[opp_key])

func _next_he(e: int) -> int:
	return e - 2 if e % 3 == 2 else e + 1

func _is_collinear() -> bool:
	if points.size() <= 2:
		return true
	var a = points[0]
	var b_idx = 1
	for i in range(1, points.size()):
		if points[i].distance_squared_to(a) > points[b_idx].distance_squared_to(a):
			b_idx = i
	var ab = points[b_idx] - a
	if ab.length_squared() < 1e-20:
		return true
	for i in range(1, points.size()):
		var c = points[i]
		var cross = ab.x * (c.y - a.y) - ab.y * (c.x - a.x)
		var scale = ab.length() * (c - a).length() + 1.0
		if abs(cross) > 1e-8 * scale:
			return false
	return true

func _build_collinear_hull() -> void:
	var n = points.size()
	if n == 0:
		_hull = PackedInt32Array()
		return
	var a = points[0]
	var b_idx = 0
	for i in range(1, n):
		if points[i].distance_squared_to(a) > points[b_idx].distance_squared_to(a):
			b_idx = i
	var axis = points[b_idx] - a
	if axis.length_squared() < 1e-20:
		_hull = PackedInt32Array([0])
		return
	var idxs: Array = []
	for i in range(n):
		idxs.append(i)
	idxs.sort_custom(func(i, j): return (points[i] - a).dot(axis) < (points[j] - a).dot(axis))
	var forward = idxs.duplicate()
	var back: Array = []
	for i in range(forward.size() - 2, 0, -1):
		back.append(forward[i])
	var hull_arr = forward + back
	_hull = PackedInt32Array(hull_arr)

func _map_hull(hull_pts: PackedVector2Array) -> PackedInt32Array:
	var out = PackedInt32Array()
	for hp in hull_pts:
		var best = -1
		var best_d = INF
		for i in range(points.size()):
			var d = points[i].distance_squared_to(hp)
			if d < best_d:
				best_d = d
				best = i
		if best >= 0 and (out.is_empty() or out[out.size() - 1] != best):
			out.append(best)
	if out.size() > 1 and out[0] == out[out.size() - 1]:
		out.resize(out.size() - 1)
	return out

func num_points() -> int:
	return points.size()

func find_triangle(pt: Vector2) -> int:
	# Returns triangle index (0-based among triangles) containing pt, or -1.
	if _triangles.size() < 3:
		return -1
	for t in range(0, _triangles.size(), 3):
		var i0 = _triangles[t]
		var i1 = _triangles[t + 1]
		var i2 = _triangles[t + 2]
		var bc = _barycentric(pt, points[i0], points[i1], points[i2])
		if bc != null and bc.l0 >= -1e-9 and bc.l1 >= -1e-9 and bc.l2 >= -1e-9:
			return int(t / 3)
	return -1

func project_onto_convex_hull(pt: Vector2) -> Dictionary:
	var n = points.size()
	if n == 0:
		return {"type": "vertex", "pt_idx": -1, "projected": pt, "dist": INF}
	if n == 1:
		return {"type": "vertex", "pt_idx": 0, "projected": points[0], "dist": pt.distance_to(points[0])}

	if _triangles.size() >= 3 and not _is_collinear():
		for t in range(0, _triangles.size(), 3):
			var i0 = _triangles[t]
			var i1 = _triangles[t + 1]
			var i2 = _triangles[t + 2]
			var bc = _barycentric(pt, points[i0], points[i1], points[i2])
			if bc != null and bc.l0 >= -1e-6 and bc.l1 >= -1e-6 and bc.l2 >= -1e-6:
				return {
					"type": "triangle",
					"pt_idx0": i0, "pt_idx1": i1, "pt_idx2": i2,
					"l0": bc.l0, "l1": bc.l1, "l2": bc.l2,
					"projected": pt, "dist": 0.0,
				}

	return _project_onto_hull(pt)

func _project_onto_hull(pt: Vector2) -> Dictionary:
	var best_d2 = INF
	var best_type = "vertex"
	var best_idx = 0
	var best_i0 = 0
	var best_i1 = 0
	var best_t = 0.0
	var best_proj = Vector2.ZERO

	var hull = _hull
	if hull.is_empty():
		hull = PackedInt32Array()
		for i in range(points.size()):
			hull.append(i)

	for i in range(hull.size()):
		var iA = hull[i]
		var iB = hull[(i + 1) % hull.size()]
		var a = points[iA]
		var b = points[iB]
		var ab = b - a
		var ab2 = ab.length_squared()
		if ab2 < 1e-20:
			var d2 = pt.distance_squared_to(a)
			if d2 < best_d2:
				best_d2 = d2
				best_type = "vertex"
				best_idx = iA
				best_proj = a
			continue
		var t = clampf((pt - a).dot(ab) / ab2, 0.0, 1.0)
		var proj = a + ab * t
		var d2 = pt.distance_squared_to(proj)
		if d2 < best_d2:
			best_d2 = d2
			best_proj = proj
			if t < 1e-6:
				best_type = "vertex"
				best_idx = iA
			elif t > 1.0 - 1e-6:
				best_type = "vertex"
				best_idx = iB
			else:
				best_type = "edge"
				best_i0 = iA
				best_i1 = iB
				best_t = t

	var dist = sqrt(best_d2)
	if best_type == "vertex":
		return {"type": "vertex", "pt_idx": best_idx, "projected": best_proj, "dist": dist}
	return {"type": "edge", "pt_idx0": best_i0, "pt_idx1": best_i1, "t": best_t, "projected": best_proj, "dist": dist}

func _barycentric(pt: Vector2, p0: Vector2, p1: Vector2, p2: Vector2):
	var den = (p1.y - p2.y) * (p0.x - p2.x) + (p2.x - p1.x) * (p0.y - p2.y)
	if abs(den) < 1e-20:
		return null
	var l0 = ((p1.y - p2.y) * (pt.x - p2.x) + (p2.x - p1.x) * (pt.y - p2.y)) / den
	var l1 = ((p2.y - p0.y) * (pt.x - p2.x) + (p0.x - p2.x) * (pt.y - p2.y)) / den
	var l2 = 1.0 - l0 - l1
	return {"l0": l0, "l1": l1, "l2": l2}

static func weights_from_projection(proj: Dictionary) -> Dictionary:
	var weights: Dictionary = {}
	match proj.get("type", ""):
		"vertex":
			weights[proj.pt_idx] = 1.0
		"edge":
			weights[proj.pt_idx0] = 1.0 - proj.t
			weights[proj.pt_idx1] = proj.t
		"triangle":
			weights[proj.pt_idx0] = proj.l0
			weights[proj.pt_idx1] = proj.l1
			weights[proj.pt_idx2] = proj.l2
	return weights
