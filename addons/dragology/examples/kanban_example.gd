extends Node2D

## Ported from upstream Dragology demo: kanban.
## Adaptation: manual enumeration replaces amb/produceAmb.

var controller: DragController = null

const COLUMN_WIDTH = 120.0
const COLUMN_GAP = 10.0
const CARD_HEIGHT = 30.0
const CARD_GAP = 5.0
const HEADER_HEIGHT = 25.0
const COLUMN_PADDING = 5.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {
		"columns": [
			{"id":"todo", "title":"To Do", "cards":[{"id":"card-1","title":"Task A"},{"id":"card-2","title":"Task B"}]},
			{"id":"doing", "title":"Doing", "cards":[{"id":"card-3","title":"Task C"}]},
			{"id":"done", "title":"Done", "cards":[{"id":"card-4","title":"Task D"}]},
		]
	}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var columns: Array = p_state.get("columns", [])
	for col_idx in range(columns.size()):
		var column: Dictionary = columns[col_idx]
		var col_x = col_idx * (COLUMN_WIDTH + COLUMN_GAP)
		var cards: Array = column.get("cards", [])
		var col_h = HEADER_HEIGHT + COLUMN_PADDING * 2.0 + cards.size() * (CARD_HEIGHT + CARD_GAP)
		var col_g = GroupElement.new("column-" + str(column.get("id","")))
		col_g.transform = Transform2D(0, Vector2(col_x, 0))
		col_g.props["dragologyZIndex"] = 5 if str("column-" + str(column.get("id",""))) == p_dragged_id else 0
		col_g.add_child(RectElement.new("bg-" + str(column.get("id","")), {"x":0.0,"y":0.0,"width":COLUMN_WIDTH,"height":col_h,"fill":Color("#f0f0f0"),"stroke":Color("#cccccc"),"stroke_width":1.0,"rx":4.0,"ry":4.0}))
		col_g.add_child(TextElement.new("title-" + str(column.get("id","")), {"text":str(column.get("title","")), "x":8.0,"y":16.0,"font_size":13,"fill":Color("#333333")}))

		col_g.drag_spec_callback = func() -> DragSpec:
			var states = [p_state.duplicate(true)]
			for target in range(columns.size()):
				if target == col_idx:
					continue
				var ns = p_state.duplicate(true)
				var cols = (ns.get("columns", []) as Array).duplicate(true)
				var removed = cols.pop_at(col_idx)
				cols.insert(target, removed)
				ns["columns"] = cols
				states.append(ns)
			var specs = []
			for s in states: specs.append(DragSpecBuilder.fixed(s))
			return DragSpecBuilder.between(specs).with_snap_radius(20, {"transition": true})

		for card_idx in range(cards.size()):
			var card: Dictionary = cards[card_idx]
			var card_g = GroupElement.new("card-" + str(card.get("id","")))
			card_g.transform = Transform2D(0, Vector2(COLUMN_PADDING, HEADER_HEIGHT + COLUMN_PADDING + card_idx * (CARD_HEIGHT + CARD_GAP)))
			card_g.add_child(RectElement.new("card-bg-" + str(card.get("id","")), {"x":0.0,"y":0.0,"width":COLUMN_WIDTH - COLUMN_PADDING*2.0,"height":CARD_HEIGHT,"fill":Color.WHITE,"stroke":Color("#dddddd"),"stroke_width":1.0,"rx":3.0,"ry":3.0}))
			card_g.add_child(TextElement.new("card-tx-" + str(card.get("id","")), {"text":str(card.get("title","")), "x":8.0,"y":20.0,"font_size":12,"fill":Color("#333333")}))
			card_g.drag_spec_callback = func() -> DragSpec:
				var states = [p_state.duplicate(true)]
				# move within same column
				for target in range(cards.size() + 1):
					if target == card_idx or target == card_idx + 1:
						continue
					var ns = p_state.duplicate(true)
					var cols = (ns.get("columns", []) as Array).duplicate(true)
					var colcopy: Dictionary = (cols[col_idx] as Dictionary).duplicate(true)
					var arr = (colcopy.get("cards", []) as Array).duplicate(true)
					var item = arr.pop_at(card_idx)
					var ins = target
					if ins > card_idx:
						ins -= 1
					arr.insert(ins, item)
					colcopy["cards"] = arr
					cols[col_idx] = colcopy
					ns["columns"] = cols
					states.append(ns)
				# move to other columns
				for other_col_idx in range(columns.size()):
					if other_col_idx == col_idx:
						continue
					var other_cards: Array = (columns[other_col_idx] as Dictionary).get("cards", [])
					for target in range(other_cards.size() + 1):
						var ns2 = p_state.duplicate(true)
						var cols2 = (ns2.get("columns", []) as Array).duplicate(true)
						var src: Dictionary = (cols2[col_idx] as Dictionary).duplicate(true)
						var dst: Dictionary = (cols2[other_col_idx] as Dictionary).duplicate(true)
						var src_arr = (src.get("cards", []) as Array).duplicate(true)
						var dst_arr = (dst.get("cards", []) as Array).duplicate(true)
						var item2 = src_arr.pop_at(card_idx)
						dst_arr.insert(target, item2)
						src["cards"] = src_arr
						dst["cards"] = dst_arr
						cols2[col_idx] = src
						cols2[other_col_idx] = dst
						ns2["columns"] = cols2
						states.append(ns2)
				var specs = []
				for s in states: specs.append(DragSpecBuilder.fixed(s))
				return DragSpecBuilder.between(specs).with_snap_radius(20, {"transition": true})
			col_g.add_child(card_g)
		root.add_child(col_g)
	return root
