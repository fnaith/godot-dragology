extends Node2D

## Ported from upstream Dragology demo: fifteen.

var controller: DragController = null

const TILE_SIZE = 50.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {
		"w": 4, "h": 4,
		"tiles": {
			"12": {"x": 0, "y": 0}, "1": {"x": 1, "y": 0}, "2": {"x": 2, "y": 0}, "15": {"x": 3, "y": 0},
			"11": {"x": 0, "y": 1}, "6": {"x": 1, "y": 1}, "5": {"x": 2, "y": 1}, "8": {"x": 3, "y": 1},
			"7": {"x": 0, "y": 2}, "10": {"x": 1, "y": 2}, "9": {"x": 2, "y": 2}, "4": {"x": 3, "y": 2},
			"13": {"x": 1, "y": 3}, "14": {"x": 2, "y": 3}, "3": {"x": 3, "y": 3}, " ": {"x": 0, "y": 3},
		},
	}
	controller.draggable = _render_draggable
	add_child(controller)

func _find_key_at(tiles: Dictionary, x: int, y: int) -> String:
	for k in tiles.keys():
		var t = tiles[k]
		if int(t.get("x", -999)) == x and int(t.get("y", -999)) == y:
			return str(k)
	return ""

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var w = int(p_state.get("w", 4))
	var h = int(p_state.get("h", 4))
	var tiles: Dictionary = p_state.get("tiles", {})

	for x in range(w):
		for y in range(h):
			root.add_child(RectElement.new("grid-%d-%d" % [x,y], {
				"x": x * TILE_SIZE, "y": y * TILE_SIZE, "width": TILE_SIZE, "height": TILE_SIZE,
				"fill": Color.TRANSPARENT, "stroke": Color.GRAY, "stroke_width": 1.0,
			}))

	for key in tiles.keys():
		var tile: Dictionary = tiles[key]
		var tx = int(tile.get("x", 0))
		var ty = int(tile.get("y", 0))
		var g = GroupElement.new("tile-" + str(key))
		g.transform = Transform2D(0, Vector2(tx * TILE_SIZE, ty * TILE_SIZE))
		var is_blank = str(key) == " "
		g.add_child(RectElement.new("bg-" + str(key), {
			"x": 0.0, "y": 0.0, "width": TILE_SIZE, "height": TILE_SIZE,
			"fill": Color.TRANSPARENT if is_blank else Color("#eeeeee"),
			"stroke": Color.TRANSPARENT if is_blank else Color.BLACK, "stroke_width": 2.0,
		}))
		if not is_blank:
			g.add_child(TextElement.new("t-" + str(key), {
				"text": str(key), "x": TILE_SIZE / 2.0, "y": TILE_SIZE / 2.0 + 6.0,
				"font_size": 20, "fill": Color.BLACK, "text_anchor": "middle",
			}))
		g.drag_spec_callback = func() -> DragSpec:
			var betweens = []
			for d in [Vector2i(-1,0), Vector2i(1,0), Vector2i(0,-1), Vector2i(0,1)]:
				var ax = tx + d.x
				var ay = ty + d.y
				if ax < 0 or ax >= w or ay < 0 or ay >= h:
					continue
				var adj_key = _find_key_at(tiles, ax, ay)
				if adj_key == "":
					continue
				if not (str(key) == " " or adj_key == " "):
					continue
				var ns = p_state.duplicate(true)
				var nt = (ns.get("tiles", {}) as Dictionary).duplicate(true)
				nt[str(key)] = {"x": ax, "y": ay}
				nt[adj_key] = {"x": tx, "y": ty}
				ns["tiles"] = nt
				betweens.append(DragSpecBuilder.between([p_state.duplicate(true), ns]))
			return DragSpecBuilder.closest(betweens).with_snap_radius(10, {"chain": true})
		root.add_child(g)

	return root
