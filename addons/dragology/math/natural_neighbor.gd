class_name NaturalNeighbor
extends RefCounted

## Natural neighbor (Sibson) interpolation ported from Tinfour/Dragology upstream.

static func weights(points: Array, query: Vector2, opts: Dictionary = {}) -> Variant:
	if points.size() < 3:
		return null
	var del = DragDelaunay.new(points)
	return weights_from_delaunay(del, query, opts)

static func weights_from_delaunay(delaunay: DragDelaunay, query: Vector2, opts: Dictionary = {}) -> Variant:
	var coincidence_tolerance2: float = float(opts.get("coincidenceTolerance2", 1e-20))
	var project_outside: bool = bool(opts.get("projectOutside", false))
	var pts: PackedVector2Array = delaunay.points
	var triangles: PackedInt32Array = delaunay._triangles
	var halfedges: PackedInt32Array = delaunay._halfedges
	var hull: PackedInt32Array = delaunay._hull
	var qx: float = query.x
	var qy: float = query.y

	# Check coincidence with nearest vertex
	var nearest = _find_nearest(pts, qx, qy)
	var dx = pts[nearest].x - qx
	var dy = pts[nearest].y - qy
	if dx * dx + dy * dy < coincidence_tolerance2:
		var w = {}
		w[nearest] = 1.0
		return {"weights": w, "barycentricDeviation": 0.0}

	# Hull edge check
	var hull_edge = _find_hull_edge(pts, hull, qx, qy)
	if hull_edge != null:
		return _hull_edge_weights(pts, hull_edge[0], hull_edge[1], qx, qy)

	# Enclosing triangle
	var enc_tri = _find_triangle(delaunay, Vector2(qx, qy))
	if enc_tri == -1:
		if not project_outside:
			return null
		var proj = delaunay.project_onto_convex_hull(Vector2(qx, qy))
		var ptype = proj.get("type", "")
		if ptype == "vertex":
			var wv = {}
			wv[int(proj["pt_idx"])] = 1.0
			return {"weights": wv, "barycentricDeviation": 0.0}
		if ptype == "edge":
			var we = {}
			var tval = float(proj.get("t", 0.0))
			we[int(proj["pt_idx0"])] = 1.0 - tval
			we[int(proj["pt_idx1"])] = tval
			return {"weights": we, "barycentricDeviation": 0.0}
		return null

	# Bowyer-Watson cavity
	var n_tri = int(triangles.size() / 3)
	var in_cavity: PackedByteArray = PackedByteArray()
	in_cavity.resize(n_tri)
	for i in range(n_tri):
		in_cavity[i] = 0
	var stack: Array[int] = [enc_tri]
	in_cavity[enc_tri] = 1
	while stack.size() > 0:
		var t = stack.pop_back()
		for j in range(3):
			var he = 3 * t + j
			var opp = halfedges[he] if he < halfedges.size() else -1
			if opp == -1:
				continue
			var ot = int(opp / 3)
			if in_cavity[ot] == 1:
				continue
			if _in_circumcircle(pts, triangles, ot, qx, qy):
				in_cavity[ot] = 1
				stack.append(ot)

	# Boundary edges
	var boundary_edges: Array[int] = []
	for t in range(n_tri):
		if in_cavity[t] != 1:
			continue
		for j in range(3):
			var he = 3 * t + j
			var opp = halfedges[he] if he < halfedges.size() else -1
			if opp == -1 or in_cavity[int(opp / 3)] != 1:
				boundary_edges.append(he)
	if boundary_edges.size() < 3:
		return null

	var polygon = _order_boundary(boundary_edges, triangles)
	if polygon == null:
		return null
	var n_edge = polygon.size()

	# Sibson coordinates
	var vert_idx: Array[int] = []
	var vx: Array[float] = []
	var vy: Array[float] = []
	vert_idx.resize(n_edge)
	vx.resize(n_edge)
	vy.resize(n_edge)
	for i in range(n_edge):
		var vi = triangles[polygon[i]]
		vert_idx[i] = vi
		vx[i] = pts[vi].x - qx
		vy[i] = pts[vi].y - qy

	var wts: Array[float] = []
	wts.resize(n_edge)
	for i in range(n_edge):
		wts[i] = 0.0
	var w_sum = 0.0
	var prev_c0 = null

	for i0 in range(n_edge):
		var i1 = (i0 + 1) % n_edge
		var i2 = (i1 + 1) % n_edge
		var ax = vx[i0]; var ay = vy[i0]
		var bx = vx[i1]; var by = vy[i1]
		var cx = vx[i2]; var cy = vy[i2]
		var mx0 = (ax + bx) / 2.0; var my0 = (ay + by) / 2.0
		var mx1 = (bx + cx) / 2.0; var my1 = (by + cy) / 2.0
		var c0 = prev_c0 if prev_c0 != null else _circumcenter(ax, ay, bx, by, 0.0, 0.0)
		var c1 = _circumcenter(bx, by, cx, cy, 0.0, 0.0)
		prev_c0 = c1

		var w_xy = mx0 * c0.y - c0.x * my0 + (c0.x * c1.y - c1.x * c0.y) + (c1.x * my1 - mx1 * c1.y)

		var e0 = polygon[i0]
		var e1 = polygon[i1]
		var n = _next_he(e0)
		var cur_cc = _tri_circumcenter(pts, triangles, n, qx, qy)
		var w_thiessen = mx0 * cur_cc.y - cur_cc.x * my0

		var safety = 0
		while n != e1 and safety < 1000:
			safety += 1
			var opp = halfedges[n] if n < halfedges.size() else -1
			if opp == -1:
				var src = triangles[n]
				var dst = triangles[_next_he(n)]
				var ex = pts[dst].x - pts[src].x
				var ey = pts[dst].y - pts[src].y
				var ln = sqrt(ex * ex + ey * ey)
				var scale = 1e8
				var mx = (pts[src].x + pts[dst].x) / 2.0 - qx
				var my = (pts[src].y + pts[dst].y) / 2.0 - qy
				var inf_cc = Vector2(mx + (ey / ln) * scale, my + (-ex / ln) * scale)
				w_thiessen += cur_cc.x * inf_cc.y - inf_cc.x * cur_cc.y
				cur_cc = inf_cc

				var m = _next_he(e1)
				var end_cc = _tri_circumcenter(pts, triangles, m, qx, qy)
				var rev_thiessen = 0.0
				var rev_safety = 0
				while rev_safety < 1000:
					rev_safety += 1
					var opp2 = halfedges[m] if m < halfedges.size() else -1
					if opp2 == -1:
						var src2 = triangles[m]
						var dst2 = triangles[_next_he(m)]
						var ex2 = pts[dst2].x - pts[src2].x
						var ey2 = pts[dst2].y - pts[src2].y
						var ln2 = sqrt(ex2 * ex2 + ey2 * ey2)
						var mx2 = (pts[src2].x + pts[dst2].x) / 2.0 - qx
						var my2 = (pts[src2].y + pts[dst2].y) / 2.0 - qy
						var inf_cc2 = Vector2(mx2 + (ey2 / ln2) * scale, my2 + (-ex2 / ln2) * scale)
						w_thiessen += cur_cc.x * inf_cc2.y - inf_cc2.x * cur_cc.y
						cur_cc = end_cc
						break
					m = _next_he(opp2)
					var cc2 = _tri_circumcenter(pts, triangles, m, qx, qy)
					rev_thiessen += end_cc.x * cc2.y - cc2.x * end_cc.y
					end_cc = cc2
				w_thiessen += rev_thiessen
				break
			n = _next_he(opp)
			var next_cc = _tri_circumcenter(pts, triangles, n, qx, qy)
			w_thiessen += cur_cc.x * next_cc.y - next_cc.x * cur_cc.y
			cur_cc = next_cc

		w_thiessen += cur_cc.x * my1 - mx1 * cur_cc.y

		var w_delta = w_xy - w_thiessen
		w_sum += w_delta
		wts[i1] += w_delta

	if absf(w_sum) < 1e-30:
		return null

	var result = {}
	for i in range(n_edge):
		result[vert_idx[i]] = wts[i] / w_sum

	var x_dev = 0.0
	var y_dev = 0.0
	for i in range(n_edge):
		var w = wts[i] / w_sum
		x_dev += w * vx[i]
		y_dev += w * vy[i]
	return {"weights": result, "barycentricDeviation": sqrt(x_dev * x_dev + y_dev * y_dev)}

# --- helpers ---

static func _next_he(e: int) -> int:
	return e - 2 if e % 3 == 2 else e + 1

static func _find_nearest(pts: PackedVector2Array, qx: float, qy: float) -> int:
	var best = 0
	var best_d2 = INF
	for i in range(pts.size()):
		var dx = pts[i].x - qx
		var dy = pts[i].y - qy
		var d2 = dx * dx + dy * dy
		if d2 < best_d2:
			best_d2 = d2
			best = i
	return best

static func _find_hull_edge(pts: PackedVector2Array, hull: PackedInt32Array, qx: float, qy: float, tolerance: float = 1e-10) -> Variant:
	for i in range(hull.size()):
		var iA = hull[i]
		var iB = hull[(i + 1) % hull.size()]
		var ax = pts[iA].x; var ay = pts[iA].y
		var bx = pts[iB].x; var by = pts[iB].y
		var abx = bx - ax; var aby = by - ay
		var ab2 = abx * abx + aby * aby
		if ab2 < 1e-30:
			continue
		var t = ((qx - ax) * abx + (qy - ay) * aby) / ab2
		if t < -tolerance or t > 1.0 + tolerance:
			continue
		var cross = (qx - ax) * aby - (qy - ay) * abx
		var dist2 = (cross * cross) / ab2
		if dist2 < tolerance * tolerance * ab2:
			return [iA, iB]
	return null

static func _hull_edge_weights(pts: PackedVector2Array, iA: int, iB: int, qx: float, qy: float) -> Dictionary:
	var ax = pts[iA].x; var ay = pts[iA].y
	var bx = pts[iB].x; var by = pts[iB].y
	var abx = bx - ax; var aby = by - ay
	var ab2 = abx * abx + aby * aby
	var t = ((qx - ax) * abx + (qy - ay) * aby) / ab2 if ab2 > 0 else 0.5
	var w = {}
	w[iA] = 1.0 - t
	w[iB] = t
	return {"weights": w, "barycentricDeviation": 0.0}

static func _order_boundary(edges: Array, triangles: PackedInt32Array) -> Variant:
	if edges.is_empty():
		return null
	var src_map: Dictionary = {}
	for he in edges:
		src_map[int(triangles[he])] = int(he)
	var ordered: Array[int] = []
	var cur = int(edges[0])
	for i in range(edges.size()):
		ordered.append(cur)
		var dst = int(triangles[_next_he(cur)])
		if not src_map.has(dst):
			return null
		cur = int(src_map[dst])
	if int(triangles[_next_he(ordered[ordered.size() - 1])]) != int(triangles[ordered[0]]):
		return null
	return ordered

static func _in_circumcircle(pts: PackedVector2Array, triangles: PackedInt32Array, t: int, qx: float, qy: float) -> bool:
	var i0 = triangles[3 * t]; var i1 = triangles[3 * t + 1]; var i2 = triangles[3 * t + 2]
	var ax = pts[i0].x - qx; var ay = pts[i0].y - qy
	var bx = pts[i1].x - qx; var by = pts[i1].y - qy
	var cx = pts[i2].x - qx; var cy = pts[i2].y - qy
	var det = (ax * ax + ay * ay) * (bx * cy - cx * by) + (bx * bx + by * by) * (cx * ay - ax * cy) + (cx * cx + cy * cy) * (ax * by - bx * ay)
	var orient = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)
	return orient * det > 0.0

static func _circumcenter(ax: float, ay: float, bx: float, by: float, cx: float, cy: float) -> Vector2:
	var D = 2.0 * (ax * (by - cy) + bx * (cy - ay) + cx * (ay - by))
	if absf(D) < 1e-30:
		return Vector2((ax + bx + cx) / 3.0, (ay + by + cy) / 3.0)
	var a2 = ax * ax + ay * ay
	var b2 = bx * bx + by * by
	var c2 = cx * cx + cy * cy
	return Vector2(
		(a2 * (by - cy) + b2 * (cy - ay) + c2 * (ay - by)) / D,
		(a2 * (cx - bx) + b2 * (ax - cx) + c2 * (bx - ax)) / D
	)

static func _tri_circumcenter(pts: PackedVector2Array, triangles: PackedInt32Array, he: int, qx: float, qy: float) -> Vector2:
	var t = int(he / 3)
	var i0 = triangles[3 * t]; var i1 = triangles[3 * t + 1]; var i2 = triangles[3 * t + 2]
	return _circumcenter(
		pts[i0].x - qx, pts[i0].y - qy,
		pts[i1].x - qx, pts[i1].y - qy,
		pts[i2].x - qx, pts[i2].y - qy
	)

static func _find_triangle(delaunay: DragDelaunay, q: Vector2) -> int:
	var triangles = delaunay._triangles
	var pts = delaunay.points
	for t in range(0, triangles.size(), 3):
		var i0 = triangles[t]; var i1 = triangles[t+1]; var i2 = triangles[t+2]
		var bc = delaunay._barycentric(q, pts[i0], pts[i1], pts[i2])
		if bc != null and bc.l0 >= -1e-9 and bc.l1 >= -1e-9 and bc.l2 >= -1e-9:
			return int(t / 3)
	return -1
