extends Node2D

## Ported from upstream Dragology demo: outline (nested/tree reorder).

var controller: DragController = null

const HEIGHT = 25.0
const GAP = 2.0
const WIDTH = 100.0
const INDENT = 20.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {
		"id": "root", "label": "root", "children": [
			{"id": "plus-1", "label": "+", "children": [
				{"id": "plus-2", "label": "+", "children": [
					{"id": "A", "label": "A", "children": []},
					{"id": "B", "label": "B", "children": []},
				]},
				{"id": "plus-3", "label": "+", "children": [
					{"id": "C", "label": "C", "children": []},
					{"id": "D", "label": "D", "children": []},
				]},
			]},
		]
	}
	controller.draggable = _render_draggable
	add_child(controller)

func _clone_tree(n: Dictionary) -> Dictionary:
	return n.duplicate(true)

func _walk_remove(node: Dictionary, id: String) -> Dictionary:
	var children: Array = node.get("children", [])
	for i in range(children.size()):
		var child: Dictionary = children[i]
		if str(child.get("id","")) == id:
			children.remove_at(i)
			node["children"] = children
			return child
		var found = _walk_remove(child, id)
		if not found.is_empty():
			return found
	return {}

func _remove_by_id(root: Dictionary, id: String) -> Dictionary:
	var cloned = _clone_tree(root)
	var found = _walk_remove(cloned, id)
	if found.is_empty():
		return {}
	return {"tree": cloned, "removed": found}

func _insert_at_all_positions(tree: Dictionary, child: Dictionary) -> Array:
	return _insert_helper(tree, child)

func _insert_helper(node: Dictionary, child: Dictionary) -> Array:
	var out = []
	var children: Array = node.get("children", [])
	for i in range(children.size() + 1):
		var new_children = children.duplicate(true)
		new_children.insert(i, _clone_tree(child))
		var nn = node.duplicate(true)
		nn["children"] = new_children
		out.append(nn)
	for i in range(children.size()):
		var original_child: Dictionary = children[i]
		for variant in _insert_helper(original_child, child):
			var new_children2 = children.duplicate(true)
			new_children2[i] = variant
			var nn2 = node.duplicate(true)
			nn2["children"] = new_children2
			out.append(nn2)
	return out

func _render_tree(tree: Dictionary, root_state: Dictionary, dragged_id: String, is_root: bool=false) -> Dictionary:
	var g = GroupElement.new(str(tree.get("id","node")))
	if not is_root:
		g.props["dragologyZIndex"] = 1 if str(tree.get("id","")) == dragged_id else 0
		g.add_child(RectElement.new("bg-" + str(tree.get("id","")), {"x":0.0,"y":0.0,"width":WIDTH,"height":HEIGHT,"rx":4.0,"ry":4.0,"fill":Color("#f0f1f3")}))
		g.add_child(TextElement.new("tx-" + str(tree.get("id","")), {"text":str(tree.get("label","")),"x":8.0,"y":HEIGHT/2.0+4.0,"font_size":13,"fill":Color("#374151")}))
		g.drag_spec_callback = func() -> DragSpec:
			var res = _remove_by_id(root_state, str(tree.get("id","")))
			if res.is_empty():
				return DragSpecBuilder.fixed(root_state)
			var states_with = _insert_at_all_positions(res["tree"], res["removed"])
			var specs = []
			for s in states_with:
				specs.append(DragSpecBuilder.fixed(s))
			return DragSpecBuilder.closest(specs).when_far(DragSpecBuilder.fixed(res["tree"])).with_floating()

	var child_indent = 0.0 if is_root else INDENT
	var y = 0.0 if is_root else HEIGHT
	var children: Array = tree.get("children", [])
	var child_positions = []
	for child in children:
		y += GAP
		var cr = _render_tree(child, root_state, dragged_id, false)
		var child_g: DragElement = cr["elem"]
		child_g.transform = Transform2D(0, Vector2(child_indent, y))
		g.add_child(child_g)
		# connector
		var child_y = y + HEIGHT / 2.0
		child_positions.append(child_y)
		g.add_child(LineElement.new("conn-h-%s-%s" % [str(tree.get("id","")), str(child.get("id",""))], {
			"x1": child_indent - 8.0, "y1": child_y, "x2": child_indent, "y2": child_y,
			"stroke": Color("#9ca3af"), "stroke_width": 1.0
		}))
		y += float(cr["h"])
	if child_positions.size() > 0:
		var top_y = HEIGHT if not is_root else child_positions[0] - HEIGHT/2.0
		var bot_y = child_positions[child_positions.size() - 1]
		g.add_child(LineElement.new("conn-v-%s" % str(tree.get("id","")), {
			"x1": child_indent - 8.0, "y1": top_y, "x2": child_indent - 8.0, "y2": bot_y,
			"stroke": Color("#9ca3af"), "stroke_width": 1.0
		}))
	return {"elem": g, "h": y}

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var rendered = _render_tree(p_state, p_state, p_dragged_id, true)
	var elem: DragElement = rendered["elem"]
	elem.transform = Transform2D(0, Vector2(10, 10))
	return elem
