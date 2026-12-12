extends Node2D

## Ported from upstream Dragology demo: perm-double.

var controller: DragController = null

const TILE_SIZE = 50.0
const ROW_PADDING = 5.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"rows": [["A1","B1","C1"], ["A2","B2","C2"], ["A3","B3","C3"]]}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var rows: Array = p_state.get("rows", [])
	var dragged_row_idx = -1
	if p_dragged_id != "":
		for ri in range(rows.size()):
			if (rows[ri] as Array).has(p_dragged_id):
				dragged_row_idx = ri
				break
	for row_idx in range(rows.size()):
		var row: Array = rows[row_idx]
		var rowg = GroupElement.new("row-%d" % row_idx)
		rowg.transform = Transform2D(0, Vector2(0, row_idx * (TILE_SIZE + ROW_PADDING * 2.0)))
		for col_idx in range(row.size()):
			var p = str(row[col_idx])
			var g = GroupElement.new(p)
			g.transform = Transform2D(0, Vector2(col_idx * TILE_SIZE + ROW_PADDING, ROW_PADDING))
			var same_row = dragged_row_idx == row_idx
			var z = 2 if p == p_dragged_id else (1 if same_row and p_dragged_id != "" else 0)
			g.props["dragologyZIndex"] = z
			g.add_child(RectElement.new("bg-" + p, {"x":0.0,"y":0.0,"width":TILE_SIZE,"height":TILE_SIZE,"fill":Color.WHITE,"stroke":Color.BLACK,"stroke_width":2.0}))
			g.add_child(TextElement.new("tx-" + p, {"text":p,"x":TILE_SIZE/2.0,"y":TILE_SIZE/2.0,"font_size":20,"fill":Color.BLACK,"text_anchor":"middle","dominant_baseline":"central"}))
			g.drag_spec_callback = func() -> DragSpec:
				var states = []
				var from_row_idx = 0
				for ri in range(rows.size()):
					if (rows[ri] as Array).has(p):
						from_row_idx = ri
						break
				var from_row: Array = rows[from_row_idx]
				var from_col_idx = from_row.find(p)
				for r_idx in range(rows.size()):
					for c_idx in range(from_row.size()):
						var ns = p_state.duplicate(true)
						var nrows = []
						for rr in rows:
							nrows.append((rr as Array).duplicate())
						var rowcopy: Array = nrows[from_row_idx]
						rowcopy.remove_at(from_col_idx)
						rowcopy.insert(c_idx, p)
						nrows.remove_at(from_row_idx)
						nrows.insert(r_idx, rowcopy)
						ns["rows"] = nrows
						states.append(ns)
				return DragSpecBuilder.between(states).with_snap_radius(10)
			rowg.add_child(g)
		root.add_child(rowg)
	return root
