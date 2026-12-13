extends Node2D

## Ported from upstream Dragology demo: canvas-of-lists.
## Adaptation: manual enumeration replaces amb/produceAmb.

var controller: DragController = null

const TILE_SIZE = 50.0
const TILE_GAP = 8.0
const ROW_PADDING = 8.0
const GRIP_WIDTH = 16.0
const GRIP_PADDING = 2.0
const COLORS = ["#c9e4f0","#f5d5d8","#d4edcf","#f5eac9","#e4d4e8","#f5dcc9","#c9f0ed","#e8d4f0"]

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {
		"rows": {
			"row1": {"items":[{"id":"A1","label":"A1"},{"id":"B1","label":"B1"},{"id":"C1","label":"C1"}], "color":COLORS[0], "x":0.0, "y":0.0},
			"row2": {"items":[{"id":"A2","label":"A2"},{"id":"B2","label":"B2"},{"id":"C2","label":"C2"}], "color":COLORS[1], "x":20.0, "y":100.0},
			"row3": {"items":[{"id":"A3","label":"A3"},{"id":"B3","label":"B3"},{"id":"C3","label":"C3"}], "color":COLORS[2], "x":100.0, "y":200.0},
		}
	}
	controller.draggable = _render_draggable
	add_child(controller)

func _new_row_id(rows: Dictionary) -> String:
	for i in range(100):
		var id = "row%d" % (i + 1)
		if not rows.has(id):
			return id
	return "rowX"

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var rows: Dictionary = p_state.get("rows", {})
	var _ordered = []
	var _drag = []
	for row_id in rows.keys():
		var row: Dictionary = rows[row_id]
		var _has = str(row_id) == p_dragged_id
		if not _has:
			for _it in row.get("items", []):
				if str((_it as Dictionary).get("id","")) == p_dragged_id:
					_has = true
					break
		if _has:
			_drag.append(row_id)
		else:
			_ordered.append(row_id)
	_ordered.append_array(_drag)
	for row_id in _ordered:
		var row: Dictionary = rows[row_id]
		var items: Array = row.get("items", [])
		var is_dragged = str(row_id) == p_dragged_id
		var contains_dragged = is_dragged
		for _it in items:
			if str((_it as Dictionary).get("id","")) == p_dragged_id:
				contains_dragged = true
				break
		var g = GroupElement.new(str(row_id))
		g.transform = Transform2D(0, Vector2(float(row.get("x",0.0)), float(row.get("y",0.0))))
		g.props["dragologyZIndex"] = 100 if (is_dragged or contains_dragged) else 0
		var w = GRIP_WIDTH + GRIP_PADDING + items.size() * (TILE_SIZE + TILE_GAP) - TILE_GAP + ROW_PADDING * 2.0
		var h = TILE_SIZE + ROW_PADDING * 2.0
		g.add_child(RectElement.new("bg-" + str(row_id), {"x":0.0,"y":0.0,"width":w,"height":h,"fill":Color(str(row.get("color", COLORS[0]))),"stroke":Color("#aaaaaa"),"stroke_width":1.5,"rx":6.0,"ry":6.0}))
		for i in range(3):
			for j in range(2):
				g.add_child(CircleElement.new("dot-%s-%d-%d" % [row_id,i,j], {"cx":GRIP_WIDTH/2.0 + 8.0*j, "cy":h/2.0 + (i-1)*8.0, "r":1.5, "fill":Color("#333333")}))

		g.drag_spec_callback = func() -> DragSpec:
			return DragSpecBuilder.vary(p_state.duplicate(true), [["rows", str(row_id), "x"], ["rows", str(row_id), "y"]])

		for idx in range(items.size()):
			var item: Dictionary = items[idx]
			var item_g = GroupElement.new(str(item.get("id","item")))
			item_g.transform = Transform2D(0, Vector2(GRIP_WIDTH + GRIP_PADDING + idx * (TILE_SIZE + TILE_GAP) + ROW_PADDING, ROW_PADDING))
			var is_item_dragged = str(item.get("id","")) == p_dragged_id
			item_g.props["dragologyZIndex"] = 100 if is_item_dragged else (11 if is_dragged else 1)
			item_g.add_child(RectElement.new("ibg-" + str(item.get("id","")), {"x":0.0,"y":0.0,"width":TILE_SIZE,"height":TILE_SIZE,"fill":Color.WHITE,"stroke":Color("#aaaaaa"),"stroke_width":1.5,"rx":4.0,"ry":4.0}))
			item_g.add_child(TextElement.new("itx-" + str(item.get("id","")), {"text":str(item.get("label","")), "x":TILE_SIZE/2.0,"y":TILE_SIZE/2.0,"font_size":18,"fill":Color("#555555"),"text_anchor":"middle","dominant_baseline":"central"}))
			item_g.drag_spec_callback = func() -> DragSpec:
				var state_without = p_state.duplicate(true)
				var rows_wo = (state_without.get("rows", {}) as Dictionary).duplicate(true)
				var row_wo: Dictionary = (rows_wo.get(str(row_id), {}) as Dictionary).duplicate(true)
				var items_wo = (row_wo.get("items", []) as Array).duplicate(true)
				items_wo.remove_at(idx)
				row_wo["items"] = items_wo
				if items_wo.is_empty():
					rows_wo.erase(str(row_id))
				else:
					rows_wo[str(row_id)] = row_wo
				state_without["rows"] = rows_wo

				var specs = []
				for target_row_id in rows_wo.keys():
					var target_row: Dictionary = rows_wo[target_row_id]
					var titems: Array = target_row.get("items", [])
					for ins in range(titems.size() + 1):
						var ns = state_without.duplicate(true)
						var nrows = (ns.get("rows", {}) as Dictionary).duplicate(true)
						var nrow: Dictionary = (nrows.get(str(target_row_id), {}) as Dictionary).duplicate(true)
						var narr = (nrow.get("items", []) as Array).duplicate(true)
						narr.insert(ins, item.duplicate(true))
						nrow["items"] = narr
						nrows[str(target_row_id)] = nrow
						ns["rows"] = nrows
						specs.append(DragSpecBuilder.fixed(ns))

				var new_row_id = _new_row_id(rows_wo)
				var new_row_color = COLORS[rows_wo.size() % COLORS.size()]
				var state_new_row = state_without.duplicate(true)
				var rows_nr = (state_new_row.get("rows", {}) as Dictionary).duplicate(true)
				rows_nr[new_row_id] = {"items":[item.duplicate(true)], "color": new_row_color, "x": 0.0, "y": 0.0}
				state_new_row["rows"] = rows_nr
				return DragSpecBuilder.closest(specs).with_floating().when_far(
					DragSpecBuilder.vary(state_new_row, [["rows", new_row_id, "x"], ["rows", new_row_id, "y"]]),
					{"gap": 90.0}
				).with_branch_transition(400, {"wrap_when_far": true})
			g.add_child(item_g)
		root.add_child(g)
	return root
