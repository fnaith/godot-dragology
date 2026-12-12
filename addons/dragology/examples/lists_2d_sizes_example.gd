extends Node2D

## Ported from upstream Dragology demo: lists-2d-sizes.
## Adaptation: manual enumeration replaces amb/produceAmb.

var controller: DragController = null

const TILE_GAP = 8.0
const ROW_PADDING = 8.0
const ROW_GAP = 10.0
const GRIP_WIDTH = 16.0
const GRIP_PADDING = 2.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"rows":[
		{"id":"row1","items":[{"id":"A1","label":"A1","w":108.0,"h":100.0},{"id":"B1","label":"B1","w":50.0,"h":50.0},{"id":"C1","label":"C1","w":50.0,"h":50.0}],"color":"#f0f4ff"},
		{"id":"row2","items":[{"id":"A2","label":"A2","w":50.0,"h":50.0},{"id":"B2","label":"B2","w":108.0,"h":50.0},{"id":"C2","label":"C2","w":50.0,"h":50.0}],"color":"#fff4f0"},
		{"id":"row3","items":[{"id":"A3","label":"A3","w":50.0,"h":50.0},{"id":"B3","label":"B3","w":50.0,"h":50.0},{"id":"C3","label":"C3","w":50.0,"h":108.0}],"color":"#f0fff4"},
	]}
	controller.draggable = _render_draggable
	add_child(controller)

func _max_h(items: Array) -> float:
	var m = 50.0
	for it in items:
		m = maxf(m, float((it as Dictionary).get("h",50.0)))
	return m

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var rows: Array = p_state.get("rows", [])
	var y = 0.0
	for row_idx in range(rows.size()):
		var row: Dictionary = rows[row_idx]
		var items: Array = row.get("items", [])
		var max_h = _max_h(items)
		var row_g = GroupElement.new("row-" + str(row.get("id","")))
		row_g.transform = Transform2D(0, Vector2(0, y))
		var items_w = 0.0
		for it in items: items_w += float((it as Dictionary).get("w",50.0))
		if items.size() > 1: items_w += (items.size()-1) * TILE_GAP
		var rw = GRIP_WIDTH + GRIP_PADDING + items_w + ROW_PADDING*2.0
		row_g.add_child(RectElement.new("bg-"+str(row.get("id","")), {"x":0.0,"y":0.0,"width":rw,"height":max_h+ROW_PADDING*2.0,"fill":Color(str(row.get("color","#eee"))),"stroke":Color("#aaaaaa"),"stroke_width":1.5,"rx":6.0,"ry":6.0}))
		for i in range(3):
			for j in range(2):
				row_g.add_child(CircleElement.new("dot-%s-%d-%d"%[row.get("id",""),i,j], {"cx":GRIP_WIDTH/2.0+8.0*j,"cy":(max_h+ROW_PADDING*2.0)/2.0 + (i-1)*8.0,"r":1.5,"fill":Color("#333333")}))
		row_g.drag_spec_callback = func() -> DragSpec:
			var state_without = p_state.duplicate(true)
			var wrows = (state_without.get("rows",[]) as Array).duplicate(true)
			wrows.remove_at(row_idx)
			state_without["rows"] = wrows
			var specs = []
			for new_idx in range(rows.size()):
				var ns = state_without.duplicate(true)
				var nrows = (ns.get("rows",[]) as Array).duplicate(true)
				nrows.insert(new_idx, row.duplicate(true))
				ns["rows"] = nrows
				specs.append(DragSpecBuilder.fixed(ns))
			return DragSpecBuilder.closest(specs).when_far(DragSpecBuilder.fixed(state_without)).with_floating()

		var x = 0.0
		for idx in range(items.size()):
			var item: Dictionary = items[idx]
			var iw = float(item.get("w",50.0)); var ih = float(item.get("h",50.0))
			var ig = GroupElement.new(str(item.get("id","item")))
			ig.transform = Transform2D(0, Vector2(GRIP_WIDTH + GRIP_PADDING + x + ROW_PADDING, ROW_PADDING))
			ig.props["dragologyZIndex"] = 1
			ig.add_child(RectElement.new("ibg-"+str(item.get("id","")), {"x":0.0,"y":0.0,"width":iw,"height":ih,"fill":Color.WHITE,"stroke":Color("#aaaaaa"),"stroke_width":1.5,"rx":4.0,"ry":4.0}))
			ig.add_child(TextElement.new("itx-"+str(item.get("id","")), {"text":str(item.get("label","")), "x":iw/2.0,"y":ih/2.0,"font_size":18,"fill":Color("#555555"),"text_anchor":"middle","dominant_baseline":"central"}))
			ig.drag_spec_callback = func() -> DragSpec:
				var state_without = p_state.duplicate(true)
				var wrows = (state_without.get("rows",[]) as Array).duplicate(true)
				var wrow: Dictionary = (wrows[row_idx] as Dictionary).duplicate(true)
				var witems = (wrow.get("items",[]) as Array).duplicate(true)
				witems.remove_at(idx)
				wrow["items"] = witems
				wrows[row_idx] = wrow
				state_without["rows"] = wrows
				var specs = []
				for r2 in range(wrows.size()):
					var row2: Dictionary = wrows[r2]
					var items2: Array = row2.get("items", [])
					for ins in range(items2.size()+1):
						var ns = state_without.duplicate(true)
						var nrows = (ns.get("rows",[]) as Array).duplicate(true)
						var nr: Dictionary = (nrows[r2] as Dictionary).duplicate(true)
						var narr = (nr.get("items",[]) as Array).duplicate(true)
						narr.insert(ins, item.duplicate(true))
						nr["items"] = narr
						nrows[r2] = nr
						ns["rows"] = nrows
						specs.append(DragSpecBuilder.fixed(ns))
				return DragSpecBuilder.closest(specs).when_far(DragSpecBuilder.fixed(state_without)).with_floating()
			row_g.add_child(ig)
			x += iw + TILE_GAP
		root.add_child(row_g)
		y += max_h + ROW_PADDING*2.0 + ROW_GAP
	return root
