extends Node2D

## Ported/adapted from upstream Dragology demo: lists-in-lists.
## Stress type: nested reorder, hit-test, layout rebuild.
## Adaptation: amb/produceAmb replaced with deterministic loop enumeration.

var controller: DragController = null

const TILE_SIZE = 50.0
const TILE_GAP = 8.0
const ROW_PADDING = 8.0
const GRIP_WIDTH = 16.0
const GRIP_PADDING = 2.0

const COLORS = [
	Color("#c9e4f0"), Color("#f5d5d8"), Color("#d4edcf"), Color("#f5eac9"),
	Color("#e4d4e8"), Color("#f5dcc9"), Color("#c9f0ed"), Color("#e8d4f0"),
]

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _initial_state()
	controller.draggable = _render_draggable
	add_child(controller)

func _initial_state() -> Dictionary:
	return {
		"rows": [
			{
				"type": "row", "id": "row1", "x": 0.0, "y": 0.0, "color_idx": 0,
				"items": [
					{"type": "tile", "id": "A1", "label": "A1"},
					{"type": "tile", "id": "B1", "label": "B1"},
					{
						"type": "row", "id": "row1-1", "color_idx": 3,
						"items": [
							{"type": "tile", "id": "A1-1", "label": "A1-1"},
							{"type": "tile", "id": "B1-1", "label": "B1-1"},
						],
					},
				],
			},
			{
				"type": "row", "id": "row2", "x": 20.0, "y": 100.0, "color_idx": 1,
				"items": [
					{"type": "tile", "id": "A2", "label": "A2"},
					{"type": "tile", "id": "B2", "label": "B2"},
					{"type": "tile", "id": "C2", "label": "C2"},
				],
			},
		],
		"next_row": 3,
	}

func _clone_state(s: Dictionary) -> Dictionary:
	return s.duplicate(true)

func _get_items_at_path(state: Dictionary, path: Array) -> Array:
	# path points to items array, e.g. ["rows",0,"items"] or ["rows",0,"items",2,"items"]
	var cur: Variant = state
	for k in path:
		if cur is Dictionary:
			cur = cur.get(k, null)
		elif cur is Array and k is int and k >= 0 and k < cur.size():
			cur = cur[k]
		else:
			return []
	return cur if cur is Array else []

func _set_items_at_path(state: Dictionary, path: Array, items: Array) -> void:
	if path.is_empty():
		return
	var cur: Variant = state
	for i in range(path.size() - 1):
		var k = path[i]
		if cur is Dictionary:
			cur = cur.get(k, null)
		elif cur is Array and k is int and k >= 0 and k < cur.size():
			cur = cur[k]
		else:
			return
	var last = path[path.size() - 1]
	if cur is Dictionary:
		cur[last] = items
	elif cur is Array and last is int and last >= 0 and last < cur.size():
		cur[last] = items

func _all_row_item_paths(state: Dictionary) -> Array:
	# returns array of paths to items arrays of every row (including top-level rows' items)
	var out = []
	for i in range(state.get("rows", []).size()):
		var row = state["rows"][i]
		_collect_row_paths(state, ["rows", i], out)
	return out

func _collect_row_paths(_state: Dictionary, row_path: Array, out: Array) -> void:
	var row = _get_row_at_path(_state, row_path)
	if row == null:
		return
	var items_path = row_path.duplicate()
	items_path.append("items")
	out.append(items_path)
	var items = row.get("items", [])
	for i in range(items.size()):
		var it = items[i]
		if it is Dictionary and str(it.get("type","")) == "row":
			var child_row_path = items_path.duplicate()
			child_row_path.append(i)
			_collect_row_paths(_state, child_row_path, out)

func _get_row_at_path(state: Dictionary, row_path: Array) -> Variant:
	var cur: Variant = state
	for k in row_path:
		if cur is Dictionary:
			cur = cur.get(k, null)
		elif cur is Array and k is int and k >= 0 and k < cur.size():
			cur = cur[k]
		else:
			return null
	return cur

func _remove_item_at(state: Dictionary, items_path: Array, idx: int) -> Dictionary:
	var ns = _clone_state(state)
	var items = _get_items_at_path(ns, items_path)
	if idx >= 0 and idx < items.size():
		items.remove_at(idx)
		_set_items_at_path(ns, items_path, items)
	_prune_empty_rows(ns)
	return ns

func _prune_empty_rows(state: Dictionary) -> void:
	# Prune nested empty rows first, then top-level empty rows.
	for i in range(state.get("rows", []).size()):
		var row = state["rows"][i]
		if row is Dictionary:
			_prune_empty_rows_in_items(row)
	var new_rows = []
	for row in state.get("rows", []):
		if row is Dictionary and str(row.get("type","")) == "row" and (row.get("items", []) as Array).is_empty():
			continue
		new_rows.append(row)
	state["rows"] = new_rows

func _prune_empty_rows_in_items(row: Dictionary) -> void:
	var items = row.get("items", [])
	for it in items:
		if it is Dictionary and str(it.get("type","")) == "row":
			_prune_empty_rows_in_items(it)
	var new_items = []
	for it in items:
		if it is Dictionary and str(it.get("type","")) == "row" and (it.get("items", []) as Array).is_empty():
			continue
		new_items.append(it)
	row["items"] = new_items

func _insert_item_at(state: Dictionary, items_path: Array, idx: int, item: Dictionary) -> Dictionary:
	var ns = _clone_state(state)
	var items = _get_items_at_path(ns, items_path)
	var insert_idx = clampi(idx, 0, items.size())
	items.insert(insert_idx, item.duplicate(true))
	_set_items_at_path(ns, items_path, items)
	return ns

func _is_descendant_path(parent_items_path: Array, child_items_path: Array) -> bool:
	# prevent dropping row into itself/descendant
	if child_items_path.size() < parent_items_path.size():
		return false
	for i in range(parent_items_path.size()):
		if str(parent_items_path[i]) != str(child_items_path[i]):
			return false
	return true

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	for i in range(p_state.get("rows", []).size()):
		var row = p_state["rows"][i]
		var row_slot = GroupElement.new("row-slot-%d" % i)
		row_slot.transform = Transform2D(0, Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0))))
		var layout = _layout_item(row, ["rows"], i, p_state, p_dragged_id)
		row_slot.add_child(layout["element"])
		root.add_child(row_slot)
	return root

func _layout_item(item: Dictionary, items_path: Array, idx: int, p_state: Dictionary, p_dragged_id: String) -> Dictionary:
	var item_type = str(item.get("type", ""))
	if item_type == "tile":
		return _layout_tile(item, items_path, idx, p_state, p_dragged_id)
	return _layout_row(item, items_path, idx, p_state, p_dragged_id)

func _layout_tile(item: Dictionary, items_path: Array, idx: int, p_state: Dictionary, p_dragged_id: String) -> Dictionary:
	var g = GroupElement.new(str(item.get("id", "")))
	var is_dragged = p_dragged_id == str(item.get("id", ""))
	if is_dragged:
		g.props["dragologyZIndex"] = "/1"
	var bg = RectElement.new("bg-" + str(item.get("id","")), {
		"x": 0.0, "y": 0.0, "width": TILE_SIZE, "height": TILE_SIZE,
		"rx": 4.0, "ry": 4.0, "fill": Color.WHITE, "stroke": Color("#aaa"), "stroke_width": 1.5,
	})
	g.add_child(bg)
	var label = TextElement.new("label-" + str(item.get("id","")), {
		"text": str(item.get("label", "")), "x": TILE_SIZE / 2.0, "y": TILE_SIZE / 2.0,
		"font_size": 18, "fill": Color("#555"), "text_anchor": "middle", "dominant_baseline": "central",
	})
	g.add_child(label)
	g.drag_spec_callback = func() -> DragSpec:
		return _make_item_drag_spec(item, items_path, idx, p_state)
	return {"element": g, "width": TILE_SIZE, "height": TILE_SIZE}

func _layout_row(item: Dictionary, items_path: Array, idx: int, p_state: Dictionary, p_dragged_id: String) -> Dictionary:
	var row_items: Array = item.get("items", [])
	var children_layouts = []
	for child_idx in range(row_items.size()):
		var child = row_items[child_idx]
		var child_items_path = items_path.duplicate()
		child_items_path.append(idx)
		child_items_path.append("items")
		children_layouts.append(_layout_item(child, child_items_path, child_idx, p_state, p_dragged_id))

	var row_height = TILE_SIZE
	for cl in children_layouts:
		row_height = maxf(row_height, float(cl["height"]))
	row_height += ROW_PADDING * 2.0
	var items_width = 0.0
	for i in range(children_layouts.size()):
		items_width += float(children_layouts[i]["width"])
		if i < children_layouts.size() - 1:
			items_width += TILE_GAP
	var row_width = GRIP_WIDTH + GRIP_PADDING + items_width + ROW_PADDING * 2.0

	var g = GroupElement.new(str(item.get("id", "")))
	var is_dragged = p_dragged_id == str(item.get("id", ""))
	if is_dragged:
		g.props["dragologyZIndex"] = "/1"
	var bg = RectElement.new("bg-" + str(item.get("id","")), {
		"x": 0.0, "y": 0.0, "width": row_width, "height": row_height,
		"rx": 6.0, "ry": 6.0,
		"fill": COLORS[int(item.get("color_idx", 0)) % COLORS.size()],
		"stroke": Color("#aaa"), "stroke_width": 1.5,
	})
	g.add_child(bg)

	# grip dots
	for gi in range(3):
		for gj in range(2):
			var dot = CircleElement.new("", {
				"cx": GRIP_WIDTH / 2.0 + 8.0 * gj, "cy": row_height / 2.0 + (gi - 1) * 8.0,
				"r": 1.5, "fill": Color("#333333"), "opacity": 0.35,
			})
			g.add_child(dot)

	var x_offset = GRIP_WIDTH + GRIP_PADDING + ROW_PADDING
	for child_idx in range(children_layouts.size()):
		var cl = children_layouts[child_idx]
		var slot = GroupElement.new("%s-slot-%d" % [str(item.get("id","")), child_idx])
		slot.transform = Transform2D(0, Vector2(x_offset, ROW_PADDING))
		slot.add_child(cl["element"])
		g.add_child(slot)
		x_offset += float(cl["width"]) + TILE_GAP

	g.drag_spec_callback = func() -> DragSpec:
		return _make_item_drag_spec(item, items_path, idx, p_state)
	return {"element": g, "width": row_width, "height": row_height}

func _make_item_drag_spec(item: Dictionary, items_path: Array, idx: int, p_state: Dictionary) -> DragSpec:
	var state_without = _remove_item_at(p_state, items_path, idx)
	var snapped_states: Array = []
	var target_paths = _all_row_item_paths(state_without)
	for tpath in target_paths:
		# avoid inserting into own descendant row items
		var self_items_path = []
		if str(item.get("type","")) == "row":
			# row's own items path if it still existed in original structure; use id check by skipping paths under item id
			pass
		# simple guard: if item is row, skip targets that are inside this row's subtree in original state
		if str(item.get("type","")) == "row" and _target_is_inside_row(p_state, item, tpath):
			continue
		var items = _get_items_at_path(state_without, tpath)
		for insert_idx in range(items.size() + 1):
			snapped_states.append(_insert_item_at(state_without, tpath, insert_idx, item))

	var state_as_top_row = _clone_state(state_without)
	var top_item = item.duplicate(true)
	if str(top_item.get("type","")) == "tile":
		var nr = int(state_as_top_row.get("next_row", 3))
		state_as_top_row["next_row"] = nr + 1
		top_item = {
			"type": "row", "id": "row-" + str(nr), "x": 0.0, "y": 0.0,
			"color_idx": int(state_as_top_row.get("rows", []).size()) % COLORS.size(),
			"items": [item.duplicate(true)],
		}
	else:
		top_item["x"] = 0.0
		top_item["y"] = 0.0
	state_as_top_row["rows"].append(top_item)
	var top_index = state_as_top_row["rows"].size() - 1

	var closest = DragSpecBuilder.closest(snapped_states)
	closest = closest.with_floating()
	var far = DragSpecBuilder.vary(state_as_top_row, [["rows", top_index, "x"], ["rows", top_index, "y"]])
	return closest.when_far(far, {"gap": 60.0}).with_branch_transition(150)

func _target_is_inside_row(original_state: Dictionary, row_item: Dictionary, target_items_path: Array) -> bool:
	# Find if target_items_path goes through a row with same id
	var row_id = str(row_item.get("id", ""))
	for k in target_items_path:
		if k is Dictionary:
			pass
	# walk original state by path and check row ids encountered
	var cur: Variant = original_state
	for k in target_items_path:
		if cur is Dictionary:
			if str(cur.get("type","")) == "row" and str(cur.get("id","")) == row_id:
				return true
			cur = cur.get(k, null)
		elif cur is Array and k is int and k >= 0 and k < cur.size():
			var v = cur[k]
			if v is Dictionary and str(v.get("type","")) == "row" and str(v.get("id","")) == row_id:
				return true
			cur = v
		else:
			return false
	return false
