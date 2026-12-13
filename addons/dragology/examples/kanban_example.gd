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
var _drag_source_col_id := ""
var _drag_source_card_idx := -1
var _drag_card_id := ""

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

func _process(_delta: float) -> void:
	if controller == null:
		return
	if controller.status != DragController.Status.DRAGGING:
		_drag_source_col_id = ""
		_drag_source_card_idx = -1
		_drag_card_id = ""

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var columns: Array = p_state.get("columns", [])
	for col_idx in range(columns.size()):
		var column: Dictionary = columns[col_idx]
		var col_x = col_idx * (COLUMN_WIDTH + COLUMN_GAP)
		var cards: Array = column.get("cards", [])
		var col_id = str(column.get("id",""))
		var display_count = cards.size()
		# Keep source column height when dragging its card out (ghost placeholder).
		var show_ghost = false
		var ghost_idx = -1
		if p_dragged_id.begins_with("card-") and _drag_source_col_id == col_id:
			var _drag_id_short = p_dragged_id.substr(5)
			var in_col = false
			for c in cards:
				if str((c as Dictionary).get("id","")) == _drag_id_short:
					in_col = true
					break
			if not in_col and _drag_card_id == _drag_id_short and _drag_source_card_idx >= 0:
				show_ghost = true
				ghost_idx = mini(_drag_source_card_idx, cards.size())
				display_count = cards.size() + 1
		var col_h = HEADER_HEIGHT + COLUMN_PADDING * 2.0 + display_count * (CARD_HEIGHT + CARD_GAP)
		var col_g = GroupElement.new("column-" + str(column.get("id","")))
		col_g.transform = Transform2D(0, Vector2(col_x, 0))
		col_g.props["dragologyZIndex"] = 5 if str("column-" + str(column.get("id",""))) == p_dragged_id else 0
		col_g.add_child(RectElement.new("bg-" + str(column.get("id","")), {"x":0.0,"y":0.0,"width":COLUMN_WIDTH,"height":col_h,"fill":Color("#f0f0f0"),"stroke":Color("#cccccc"),"stroke_width":1.0,"rx":4.0,"ry":4.0}))
		col_g.add_child(TextElement.new("title-" + str(column.get("id","")), {"text":str(column.get("title","")), "x":COLUMN_WIDTH/2.0,"y":16.0,"font_size":12,"fill":Color("#333333"),"text_anchor":"middle"}))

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
			var is_dragged = p_dragged_id == ("card-" + str(card.get("id","")))
			var card_g = GroupElement.new("card-" + str(card.get("id","")))
			var visual_idx = card_idx
			if show_ghost and ghost_idx >= 0 and card_idx >= ghost_idx:
				visual_idx = card_idx + 1
			card_g.transform = Transform2D(0, Vector2(COLUMN_PADDING, HEADER_HEIGHT + COLUMN_PADDING + visual_idx * (CARD_HEIGHT + CARD_GAP)))
			card_g.props["dragologyZIndex"] = 10 if is_dragged else (6 if str("column-" + str(column.get("id",""))) == p_dragged_id else 1)
			card_g.add_child(RectElement.new("card-bg-" + str(card.get("id","")), {"x":0.0,"y":0.0,"width":COLUMN_WIDTH - COLUMN_PADDING*2.0,"height":CARD_HEIGHT,"fill":Color("#e3f2fd") if is_dragged else Color.WHITE,"stroke":Color("#2196f3") if is_dragged else Color("#dddddd"),"stroke_width":1.0,"rx":3.0,"ry":3.0}))
			card_g.add_child(TextElement.new("card-tx-" + str(card.get("id","")), {"text":str(card.get("title","")), "x":(COLUMN_WIDTH - COLUMN_PADDING*2.0)/2.0,"y":CARD_HEIGHT/2.0 + 4.0,"font_size":11,"fill":Color("#333333"),"text_anchor":"middle"}))
			card_g.drag_spec_callback = func() -> DragSpec:
				_drag_source_col_id = str(column.get("id",""))
				_drag_source_card_idx = card_idx
				_drag_card_id = str(card.get("id",""))
				# All possible card positions (closest+floating like original)
				var states = []
				var state_without = p_state.duplicate(true)
				var cols_wo = (state_without.get("columns", []) as Array).duplicate(true)
				var src_wo: Dictionary = (cols_wo[col_idx] as Dictionary).duplicate(true)
				var src_arr_wo = (src_wo.get("cards", []) as Array).duplicate(true)
				var removed_card = src_arr_wo.pop_at(card_idx)
				src_wo["cards"] = src_arr_wo
				cols_wo[col_idx] = src_wo
				state_without["columns"] = cols_wo
				for target_col_idx in range(cols_wo.size()):
					var target_cards: Array = (cols_wo[target_col_idx] as Dictionary).get("cards", [])
					for target_pos in range(target_cards.size() + 1):
						var ns = state_without.duplicate(true)
						var cols2 = (ns.get("columns", []) as Array).duplicate(true)
						var dst: Dictionary = (cols2[target_col_idx] as Dictionary).duplicate(true)
						var dst_arr = (dst.get("cards", []) as Array).duplicate(true)
						dst_arr.insert(target_pos, removed_card.duplicate(true))
						dst["cards"] = dst_arr
						cols2[target_col_idx] = dst
						ns["columns"] = cols2
						states.append(ns)
				var specs = []
				for s in states: specs.append(DragSpecBuilder.fixed(s))
				return DragSpecBuilder.closest(specs).with_floating()
			col_g.add_child(card_g)

		# Ghost placeholder in source column at original slot
		if show_ghost and ghost_idx >= 0:
			var ghost = RectElement.new("ghost-" + _drag_card_id, {
				"x": COLUMN_PADDING,
				"y": HEADER_HEIGHT + COLUMN_PADDING + ghost_idx * (CARD_HEIGHT + CARD_GAP),
				"width": COLUMN_WIDTH - COLUMN_PADDING*2.0,
				"height": CARD_HEIGHT,
				"fill": Color(1,1,1,0.35),
				"stroke": Color("#cccccc"),
				"stroke_width": 1.0,
				"rx": 3.0,
				"ry": 3.0,
				"opacity": 0.35,
			})
			col_g.add_child(ghost)
		root.add_child(col_g)
	return root
