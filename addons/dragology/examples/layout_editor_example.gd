extends Node2D

## Ported/adapted from upstream Dragology demo: layout-editor.
## Adaptation: simplified core (drag leaves to resize; drag leaves to reorder/move between boxes via closest states).
## Omitted: DOM measurement, grid handles, full editor chrome, gap/padding live editing.

var controller: DragController = null

const MIN_LEAF = 30.0
const MAX_LEAF = 180.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _initial_state()
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_R and controller != null:
		controller.state = _initial_state()

func _leaf(id:String,w:float,h:float,color:String) -> Dictionary:
	return {"type":"leaf","id":id,"w":w,"h":h,"color":color}

func _box(id:String,dir:String,children:Array) -> Dictionary:
	return {"type":"box","id":id,"dir":dir,"gap":8.0,"padding":8.0,"children":children}

func _initial_state() -> Dictionary:
	return {"root": _box("root","row",[
		_leaf("a",80,120,"#93c5fd"),
		_box("col1","column",[_leaf("b",120,50,"#86efac"), _leaf("c",120,50,"#fca5a5")]),
		_box("col2","column",[_leaf("d",90,40,"#fcd34d"), _leaf("e",90,40,"#c4b5fd"), _leaf("f",90,40,"#fdba74")]),
	])}

func _clone_node(n):
	if n is Dictionary:
		var d: Dictionary = n
		var out = {}
		for k in d.keys():
			out[k] = _clone_node(d[k])
		return out
	if n is Array:
		var a = []
		for x in n: a.append(_clone_node(x))
		return a
	return n

func _layout(node: Dictionary) -> Dictionary:
	if str(node.get("type","")) == "leaf":
		return {"w":float(node.get("w",40)),"h":float(node.get("h",40)),"slots":[]}
	var dir = str(node.get("dir","row"))
	var gap = float(node.get("gap",8))
	var pad = float(node.get("padding",8))
	var kids: Array = node.get("children", [])
	var child_layouts = []
	for k in kids: child_layouts.append(_layout(k))
	var slots = []
	if dir == "row":
		var x = pad
		var maxh = 0.0
		for cl in child_layouts: maxh = maxf(maxh, float(cl["h"]))
		for i in range(child_layouts.size()):
			slots.append({"x":x,"y":pad,"layout":child_layouts[i]})
			x += float((child_layouts[i] as Dictionary)["w"]) + gap
		var w = maxf(40.0, (x - gap + pad) if kids.size() > 0 else pad*2.0)
		var h = maxf(40.0, maxh + pad*2.0)
		return {"w":w,"h":h,"slots":slots}
	else:
		var y = pad
		var maxw = 0.0
		for cl in child_layouts: maxw = maxf(maxw, float(cl["w"]))
		for i in range(child_layouts.size()):
			slots.append({"x":pad,"y":y,"layout":child_layouts[i]})
			y += float((child_layouts[i] as Dictionary)["h"]) + gap
		var h = maxf(40.0, (y - gap + pad) if kids.size() > 0 else pad*2.0)
		var w = maxf(40.0, maxw + pad*2.0)
		return {"w":w,"h":h,"slots":slots}

func _walk_boxes(node: Dictionary, path: Array, out: Array) -> void:
	if str(node.get("type","")) != "box": return
	out.append({"path":path.duplicate(), "node":node})
	var kids: Array = node.get("children", [])
	for i in range(kids.size()):
		var child = kids[i]
		if child is Dictionary and str((child as Dictionary).get("type","")) == "box":
			var p = path.duplicate(); p.append("children"); p.append(i)
			_walk_boxes(child, p, out)

func _get_at_path(state: Dictionary, path: Array):
	var cur = state
	for p in path:
		if cur is Dictionary:
			cur = (cur as Dictionary).get(p, null)
		elif cur is Array:
			cur = (cur as Array)[int(p)]
		else:
			return null
	return cur

func _set_in(root, path: Array, value):
	if path.size() == 0: return value
	var key = path[0]
	if root is Dictionary:
		var out = (root as Dictionary).duplicate(true)
		out[key] = _set_in(out.get(key, null), path.slice(1), value)
		return out
	if root is Array:
		var out = (root as Array).duplicate(true)
		var idx = int(key)
		out[idx] = _set_in(out[idx], path.slice(1), value)
		return out
	return root

func _remove_at_path(state: Dictionary, parent_path: Array, idx: int) -> Dictionary:
	var parent = _get_at_path(state, parent_path)
	if not (parent is Array): return state
	var arr = (parent as Array).duplicate(true)
	arr.remove_at(idx)
	return _set_in(state, parent_path, arr)

func _insert_at_path(state: Dictionary, box_children_path: Array, idx: int, node: Dictionary) -> Dictionary:
	var parent = _get_at_path(state, box_children_path)
	if not (parent is Array): return state
	var arr = (parent as Array).duplicate(true)
	arr.insert(clampi(idx,0,arr.size()), _clone_node(node))
	return _set_in(state, box_children_path, arr)

func _all_move_states(state: Dictionary, node_path: Array) -> Array:
	# node_path points to leaf in tree, e.g. ["root","children",0]
	var idx = int(node_path[node_path.size()-1])
	var parent_path = node_path.slice(0, node_path.size()-1)
	var node = _get_at_path(state, node_path)
	if node == null: return [state]
	var without = _remove_at_path(state.duplicate(true), parent_path, idx)
	var outs = [state.duplicate(true)]
	var boxes = []
	_walk_boxes(without.get("root", {}), ["root"], boxes)
	for b in boxes:
		var box_path: Array = b["path"]
		var children_path = box_path.duplicate(); children_path.append("children")
		var kids = _get_at_path(without, children_path)
		if not (kids is Array): continue
		for i in range((kids as Array).size()+1):
			outs.append(_insert_at_path(without.duplicate(true), children_path, i, node))
	return outs

func _render_node(root: DragElement, node: Dictionary, path: Array, lay: Dictionary, origin: Vector2, p_state: Dictionary) -> void:
	var is_leaf = str(node.get("type","")) == "leaf"
	var g = GroupElement.new("n-" + str(node.get("id","")))
	g.transform = Transform2D(0, origin)
	if is_leaf:
		var w = float(node.get("w",40)); var h = float(node.get("h",40))
		var rect = RectElement.new("r-" + str(node.get("id","")), {"x":0.0,"y":0.0,"width":w,"height":h,"rx":4.0,"ry":4.0,"fill":Color(str(node.get("color","#93c5fd"))),"stroke":Color("#334155"),"stroke_width":1.0})
		rect.drag_spec_callback = func() -> DragSpec:
			# closest among move states + resize via vary
			var move_specs = []
			for ns in _all_move_states(p_state, path):
				move_specs.append(DragSpecBuilder.fixed(ns))
			return DragSpecBuilder.closest(move_specs)
		g.add_child(rect)
		# resize handle
		var handle = RectElement.new("rh-" + str(node.get("id","")), {"x":w-10.0,"y":h-10.0,"width":10.0,"height":10.0,"fill":Color("#111827")})
		handle.drag_spec_callback = func() -> DragSpec:
			var wpath = path.duplicate(); wpath.append("w")
			var hpath = path.duplicate(); hpath.append("h")
			return DragSpecBuilder.vary(p_state.duplicate(true), [wpath, hpath], {"constraint": func(s):
				var cur = _get_at_path(s, path)
				if cur == null: return []
				var cw = float((cur as Dictionary).get("w",40))
				var ch = float((cur as Dictionary).get("h",40))
				return [cw-MIN_LEAF, MAX_LEAF-cw, ch-MIN_LEAF, MAX_LEAF-ch]
			})
		g.add_child(handle)
		root.add_child(g)
	else:
		var w = float(lay.get("w",40)); var h = float(lay.get("h",40))
		g.add_child(RectElement.new("b-" + str(node.get("id","")), {"x":0.0,"y":0.0,"width":w,"height":h,"rx":6.0,"ry":6.0,"fill":Color("#ffffff"),"stroke":Color("#94a3b8"),"stroke_width":1.5}))
		root.add_child(g)
		var kids: Array = node.get("children", [])
		var slots: Array = lay.get("slots", [])
		for i in range(kids.size()):
			var child: Dictionary = kids[i]
			var slot: Dictionary = slots[i] if i < slots.size() else {"x":8,"y":8,"layout":_layout(child)}
			var child_path = path.duplicate(); child_path.append("children"); child_path.append(i)
			_render_node(root, child, child_path, slot.get("layout", _layout(child)), origin + Vector2(float(slot.get("x",0)), float(slot.get("y",0))), p_state)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("title", {"text":"Layout editor (simplified)", "x":20.0,"y":24.0,"font_size":16,"fill":Color("#111827")}))
	root.add_child(TextElement.new("hint", {"text":"drag leaf to move, drag black corner to resize", "x":20.0,"y":42.0,"font_size":11,"fill":Color("#6b7280")}))
	var tree: Dictionary = p_state.get("root", {})
	var lay = _layout(tree)
	_render_node(root, tree, ["root"], lay, Vector2(40, 70), p_state)
	return root
