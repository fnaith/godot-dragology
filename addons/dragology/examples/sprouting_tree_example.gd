extends Node2D

## Ported from upstream Dragology demo: sprouting-tree.
## Adaptation: simple layout only (compact layout toggle omitted).

var controller: DragController = null
var _next_id := 1

const NODE_R = 14.0
const LEVEL_H = 60.0
const LEAF_W = 50.0
const WIDTH = 500.0

func _fresh_id() -> String:
	var id = "n%d" % _next_id
	_next_id += 1
	return id

func _leaf_count(node: Dictionary) -> int:
	var children: Array = node.get("children", [])
	if children.is_empty():
		return 1
	var s = 0
	for c in children:
		s += _leaf_count(c)
	return s

func _layout(node: Dictionary, x: float, y: float) -> Dictionary:
	var positions = {}
	positions[str(node.get("id",""))] = Vector2(x, y)
	var children: Array = node.get("children", [])
	if children.is_empty():
		return positions
	var total_leaves = _leaf_count(node)
	var total_width = float(total_leaves) * LEAF_W
	var cx = x - total_width / 2.0
	for child in children:
		var child_leaves = _leaf_count(child)
		var child_width = float(child_leaves) * LEAF_W
		var child_x = cx + child_width / 2.0
		var child_positions = _layout(child, child_x, y + LEVEL_H)
		for k in child_positions.keys():
			positions[k] = child_positions[k]
		cx += child_width
	return positions

func _sprout(tree: Dictionary, target_id: String, keep_index: int) -> Dictionary:
	if str(tree.get("id","")) == target_id and (tree.get("children", []) as Array).is_empty():
		var new_parent_id = _fresh_id()
		var sibling_id = _fresh_id()
		var kept = {"id": target_id, "children": []}
		var sibling = {"id": sibling_id, "emergeFrom": target_id, "children": []}
		var children = [kept, sibling] if keep_index == 0 else [sibling, kept]
		return {"id": new_parent_id, "emergeFrom": target_id, "children": children}
	var out = tree.duplicate(true)
	out.erase("emergeFrom")
	var children: Array = out.get("children", [])
	var new_children = []
	for c in children:
		new_children.append(_sprout(c, target_id, keep_index))
	out["children"] = new_children
	return out

func _prune(tree: Dictionary, target_id: String) -> Dictionary:
	var children: Array = tree.get("children", [])
	for c in children:
		if str((c as Dictionary).get("id","")) == target_id:
			return {"id": target_id, "children": []}
	var out = tree.duplicate(true)
	out.erase("emergeFrom")
	var new_children = []
	for c in children:
		new_children.append(_prune(c, target_id))
	out["children"] = new_children
	return out

func _is_leaf(node: Dictionary) -> bool:
	return (node.get("children", []) as Array).is_empty()

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"root": {"id":"n0","children":[]}}
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if (event as InputEventKey).keycode == KEY_R and controller != null:
		controller.state = {"root": {"id":"n0","children":[]}}

func _render_node(node: Dictionary, positions: Dictionary, p_state: Dictionary, p_dragged_id: String, root_node: DragElement) -> void:
	var pos: Vector2 = positions.get(str(node.get("id","")), Vector2.ZERO)
	var children: Array = node.get("children", [])
	for i in range(children.size()):
		var child: Dictionary = children[i]
		var child_pos: Vector2 = positions.get(str(child.get("id","")), Vector2.ZERO)
		var line = LineElement.new("edge-%s-%d" % [str(node.get("id","")), i], {"x1":pos.x,"y1":pos.y,"x2":child_pos.x,"y2":child_pos.y,"stroke":Color("#cccccc"),"stroke_width":2.0})
		var ef = str(node.get("emergeFrom", ""))
		var cef = str(child.get("emergeFrom", ""))
		if ef != "": line.props["dragologyEmergeFrom"] = ef
		elif cef != "": line.props["dragologyEmergeFrom"] = cef
		root_node.add_child(line)
	for child in children:
		_render_node(child, positions, p_state, p_dragged_id, root_node)

	var g = GroupElement.new(str(node.get("id","")))
	g.transform = Transform2D(0, pos)
	g.props["dragologyZIndex"] = 3 if p_dragged_id == str(node.get("id","")) else 1
	var ef2 = str(node.get("emergeFrom",""))
	if ef2 != "":
		g.props["dragologyEmergeFrom"] = ef2
	var leaf = _is_leaf(node)
	g.add_child(CircleElement.new("circle-" + str(node.get("id","")), {"cx":0.0,"cy":0.0,"r":NODE_R,"fill":Color("#7cb3f0") if leaf else Color("#e8e8e8"),"stroke":Color("#4a90d9") if leaf else Color("#bbbbbb"),"stroke_width":2.0}))
	if leaf:
		var node_id = str(node.get("id",""))
		g.drag_spec_callback = func() -> DragSpec:
			var specs = []
			specs.append(DragSpecBuilder.between([DragSpecBuilder.fixed(p_state), DragSpecBuilder.fixed({"root": _sprout((p_state.get("root",{}) as Dictionary).duplicate(true), node_id, 0)})]))
			specs.append(DragSpecBuilder.between([DragSpecBuilder.fixed(p_state), DragSpecBuilder.fixed({"root": _sprout((p_state.get("root",{}) as Dictionary).duplicate(true), node_id, 1)})]))
			if str(((p_state.get("root",{}) as Dictionary).get("id",""))) != node_id:
				specs.append(DragSpecBuilder.between([DragSpecBuilder.fixed(p_state), DragSpecBuilder.fixed({"root": _prune((p_state.get("root",{}) as Dictionary).duplicate(true), node_id)})]))
			return DragSpecBuilder.closest(specs).with_snap_radius(5.0, {"chain": true})
	root_node.add_child(g)

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("hint", {"text":"drag leaf to sprout/prune, R=reset", "x":10.0,"y":16.0,"font_size":11,"fill":Color("#6b7280")}))
	var tree: Dictionary = p_state.get("root", {"id":"n0","children":[]})
	var positions = _layout(tree, WIDTH / 2.0, 40.0)
	_render_node(tree, positions, p_state, p_dragged_id, root)
	return root
