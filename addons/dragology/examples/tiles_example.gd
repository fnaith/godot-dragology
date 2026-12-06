extends Node2D

## Ported from upstream Dragology demo: tiles (friendly state).

var controller: DragController = null

const TILE_SIZE = 50.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {
		"w": 5, "h": 5,
		"tiles": {"A": {"x": 2, "y": 2}, "B": {"x": 4, "y": 4}},
	}
	controller.draggable = _render_draggable
	add_child(controller)

func _occupied(tiles: Dictionary, x: int, y: int) -> bool:
	for k in tiles.keys():
		var t: Dictionary = tiles[k]
		if int(t.get("x",-999)) == x and int(t.get("y",-999)) == y:
			return true
	return false

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var w = int(p_state.get("w",5))
	var h = int(p_state.get("h",5))
	var tiles: Dictionary = p_state.get("tiles", {})
	for x in range(w):
		for y in range(h):
			root.add_child(RectElement.new("cell-%d-%d" % [x,y], {"x":x*TILE_SIZE,"y":y*TILE_SIZE,"width":TILE_SIZE,"height":TILE_SIZE,"fill":Color.TRANSPARENT,"stroke":Color.GRAY,"stroke_width":1.0}))
	for key in tiles.keys():
		var tile: Dictionary = tiles[key]
		var tx = int(tile.get("x",0))
		var ty = int(tile.get("y",0))
		var g = GroupElement.new("tile-" + str(key))
		g.transform = Transform2D(0, Vector2(tx*TILE_SIZE, ty*TILE_SIZE))
		g.add_child(RectElement.new("bg-" + str(key), {"x":0.0,"y":0.0,"width":TILE_SIZE,"height":TILE_SIZE,"fill":Color("#eeeeee"),"stroke":Color.BLACK,"stroke_width":2.0}))
		g.add_child(TextElement.new("tx-" + str(key), {"text":str(key),"x":TILE_SIZE/2.0,"y":TILE_SIZE/2.0+6.0,"font_size":20,"fill":Color.BLACK,"text_anchor":"middle"}))
		g.drag_spec_callback = func() -> DragSpec:
			var specs = []
			for dir in [Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1),Vector2i(0,1)]:
				var ax = tx + dir.x
				var ay = ty + dir.y
				if ax < 0 or ax >= w or ay < 0 or ay >= h:
					continue
				if _occupied(tiles, ax, ay):
					continue
				var ns = p_state.duplicate(true)
				var nt = (ns.get("tiles", {}) as Dictionary).duplicate(true)
				nt[str(key)] = {"x": ax, "y": ay}
				ns["tiles"] = nt
				specs.append(DragSpecBuilder.between([p_state.duplicate(true), ns]))
			return DragSpecBuilder.closest(specs).with_snap_radius(3, {"transition": true, "chain": true}).with_branch_transition(0)
		root.add_child(g)
	return root
