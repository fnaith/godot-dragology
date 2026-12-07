extends Node2D

## Ported/adapted from upstream Dragology demo: catalan-explorer.
## Adaptation: simplified triangulation-only core (drag a diagonal to flip/rotate).
## Omitted: Dyck path/parens/tree/lattice/multi-view sync, config, randomize, labels.

var controller: DragController = null

const N = 7 # polygon vertices
const R = 120.0
const CENTER = Vector2(240, 200)

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _initial_state()
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_R and controller != null:
		controller.state = _initial_state()

func _leaf() -> Dictionary:
	return {"type":"leaf"}

func _node(id: String, left: Dictionary, right: Dictionary) -> Dictionary:
	return {"type":"node", "id":id, "left":left, "right":right}

func _initial_state() -> Dictionary:
	# A fixed triangulation tree for a 7-gon (5 internal nodes)
	# structure gives a fan-like then nested shape
	var t = _node("a",
		_leaf(),
		_node("b",
			_leaf(),
			_node("c",
				_leaf(),
				_node("d",
					_leaf(),
					_node("e", _leaf(), _leaf())
				)
			)
		)
	)
	return {"root": t}

func _is_leaf(t) -> bool:
	return not (t is Dictionary) or str((t as Dictionary).get("type","")) == "leaf"

func _clone(t):
	if _is_leaf(t):
		return _leaf()
	var d: Dictionary = t
	return {"type":"node","id":str(d.get("id","")),"left":_clone(d.get("left",_leaf())),"right":_clone(d.get("right",_leaf()))}

func _leaf_count(t) -> int:
	if _is_leaf(t): return 1
	return _leaf_count((t as Dictionary).get("left")) + _leaf_count((t as Dictionary).get("right"))

func _rotate_up(t, target: String):
	if _is_leaf(t):
		return _clone(t)
	var d: Dictionary = t
	var left = d.get("left", _leaf())
	var right = d.get("right", _leaf())
	# left child is target: x(y(A,B),C) -> y(A,x(B,C))
	if not _is_leaf(left) and str((left as Dictionary).get("id","")) == target:
		var y: Dictionary = left
		var A = y.get("left",_leaf()); var B = y.get("right",_leaf()); var C = right
		return _node(str(y.get("id","")), _clone(A), _node(str(d.get("id","")), _clone(B), _clone(C)))
	# right child is target: x(A,y(B,C)) -> y(x(A,B),C)
	if not _is_leaf(right) and str((right as Dictionary).get("id","")) == target:
		var y: Dictionary = right
		var A = left; var B = y.get("left",_leaf()); var C = y.get("right",_leaf())
		return _node(str(y.get("id","")), _node(str(d.get("id","")), _clone(A), _clone(B)), _clone(C))
	return _node(str(d.get("id","")), _rotate_up(left, target), _rotate_up(right, target))

func _can_rotate_up(t, target: String) -> bool:
	# target can rotate up if it is a direct child of some node
	if _is_leaf(t): return false
	var d: Dictionary = t
	var left = d.get("left", _leaf())
	var right = d.get("right", _leaf())
	if not _is_leaf(left) and str((left as Dictionary).get("id","")) == target:
		return true
	if not _is_leaf(right) and str((right as Dictionary).get("id","")) == target:
		return true
	return _can_rotate_up(left, target) or _can_rotate_up(right, target)

func _poly_points() -> Array:
	var pts = []
	for i in range(N):
		var a = -PI/2.0 + TAU * float(i) / float(N)
		pts.append(CENTER + Vector2(cos(a), sin(a)) * R)
	return pts

# Build diagonals from tree. Each internal node corresponds to a diagonal of polygon span (lo,hi)
func _collect_diagonals(t, lo: int, hi: int, out: Array) -> void:
	if _is_leaf(t):
		return
	var d: Dictionary = t
	var left = d.get("left", _leaf())
	var right = d.get("right", _leaf())
	var split = lo + _leaf_count(left)
	_collect_diagonals(left, lo, split, out)
	_collect_diagonals(right, split, hi, out)
	# diagonal connects lo and hi (mod N) for internal edge unless it's the root span boundary
	# In a standard triangulation mapping, node spans a polygon region; diagonal is (lo, hi)
	if not (lo == 0 and hi == N):
		out.append({"id": str(d.get("id","")), "lo": lo, "hi": hi % N, "loRaw":lo, "hiRaw":hi})
	# root also represents base edge but not draggable diagonal; skip

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("title", {"text":"Catalan explorer (triangulation core)", "x":20.0,"y":24.0,"font_size":15,"fill":Color("#111827")}))
	root.add_child(TextElement.new("hint", {"text":"drag a diagonal to flip", "x":20.0,"y":42.0,"font_size":11,"fill":Color("#6b7280")}))

	var pts = _poly_points()
	# polygon outline
	var poly = PackedVector2Array()
	for p in pts: poly.append(p)
	root.add_child(PolygonElement.new("poly", {"points": poly, "fill": Color("#f8fafc"), "stroke": Color("#334155"), "stroke_width": 2.0}))

	# labels
	for i in range(N):
		var p = pts[i]
		var dir = (p - CENTER).normalized()
		root.add_child(TextElement.new("v-%d" % i, {"text":str(i), "x":p.x + dir.x*14.0 - 4.0, "y":p.y + dir.y*14.0 + 4.0, "font_size":10, "fill":Color("#64748b")}))

	var tree = p_state.get("root", _leaf())
	var diags = []
	_collect_diagonals(tree, 0, N, diags)

	for d in diags:
		var lo = int(d["lo"])
		var hi = int(d["hi"])
		if lo == hi: continue
		# skip outer edges
		var diff = abs(hi - lo)
		if diff <= 1 or diff >= N-1:
			continue
		var a: Vector2 = pts[lo % N]
		var b: Vector2 = pts[hi % N]
		var did = str(d["id"])
		var line = LineElement.new("diag-" + did, {"x1":a.x,"y1":a.y,"x2":b.x,"y2":b.y,"stroke":Color("#3b82f6"),"stroke_width":4.0})
		if _can_rotate_up(tree, did):
			line.drag_spec_callback = func() -> DragSpec:
				var rotated = _rotate_up(tree, did)
				return DragSpecBuilder.closest([
					DragSpecBuilder.fixed(p_state.duplicate(true)),
					DragSpecBuilder.fixed({"root": rotated}),
				])
		root.add_child(line)
		# small handle
		var mid = (a+b)/2.0
		root.add_child(CircleElement.new("diag-h-%s" % did, {"cx":mid.x,"cy":mid.y,"r":4.0,"fill":Color("#3b82f6")}))

	return root
