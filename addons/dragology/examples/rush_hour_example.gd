extends Node2D

## Ported from upstream Dragology demo: rush-hour.

var controller: DragController = null

const TILE_SIZE = 50.0
const BORDER_WIDTH = 10.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {
		"w": 6, "h": 6,
		"cars": {
			"A": {"x":0,"y":0,"w":2,"h":1,"dir":"h","color":"#90ee90"},
			"B": {"x":0,"y":1,"w":1,"h":3,"dir":"v","color":"#800080"},
			"C": {"x":1,"y":2,"w":2,"h":1,"dir":"h","color":"#ff0000"},
			"D": {"x":0,"y":4,"w":1,"h":2,"dir":"v","color":"#ffa500"},
			"E": {"x":3,"y":1,"w":1,"h":3,"dir":"v","color":"#0000ff"},
			"F": {"x":5,"y":0,"w":1,"h":3,"dir":"v","color":"#ffff00"},
			"G": {"x":4,"y":4,"w":2,"h":1,"dir":"h","color":"#add8e6"},
			"H": {"x":2,"y":5,"w":3,"h":1,"dir":"h","color":"#008000"},
		}
	}
	controller.draggable = _render_draggable
	add_child(controller)

func _can_place(cars: Dictionary, key: String, car: Dictionary, nx: int, ny: int, board_w: int, board_h: int) -> bool:
	var right_boundary = board_w + 2 if str(car.get("color","")) == "#ff0000" else board_w
	var cw = int(car.get("w",1)); var ch = int(car.get("h",1))
	if nx < 0 or nx + cw > right_boundary or ny < 0 or ny + ch > board_h:
		return false
	for k in cars.keys():
		if str(k) == key:
			continue
		var o: Dictionary = cars[k]
		var ox = int(o.get("x",0)); var oy = int(o.get("y",0)); var ow = int(o.get("w",1)); var oh = int(o.get("h",1))
		if not (nx + cw <= ox or nx >= ox + ow or ny + ch <= oy or ny >= oy + oh):
			return false
	return true

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.transform = Transform2D(0, Vector2(BORDER_WIDTH, BORDER_WIDTH))
	var w = int(p_state.get("w",6))
	var h = int(p_state.get("h",6))
	var cars: Dictionary = p_state.get("cars", {})
	for x in range(w):
		for y in range(h):
			root.add_child(RectElement.new("grid-%d-%d" % [x,y], {"x":x*TILE_SIZE,"y":y*TILE_SIZE,"width":TILE_SIZE,"height":TILE_SIZE,"fill":Color.TRANSPARENT,"stroke":Color.GRAY,"stroke_width":1.0}))
	for key in cars.keys():
		var car: Dictionary = cars[key]
		var rect = RectElement.new("car-" + str(key), {
			"x":0.0,"y":0.0,"width":int(car.get("w",1))*TILE_SIZE,"height":int(car.get("h",1))*TILE_SIZE,
			"fill": Color(str(car.get("color","#888888"))), "stroke": Color.BLACK, "stroke_width": 2.0,
		})
		rect.transform = Transform2D(0, Vector2(int(car.get("x",0))*TILE_SIZE, int(car.get("y",0))*TILE_SIZE))
		rect.props["dragologyZIndex"] = 5
		rect.drag_spec_callback = func() -> DragSpec:
			var next_states = [p_state.duplicate(true)]
			var dirs = [Vector2i(-1,0), Vector2i(1,0)] if str(car.get("dir","h")) == "h" else [Vector2i(0,-1), Vector2i(0,1)]
			for d in dirs:
				var nx = int(car.get("x",0)) + d.x
				var ny = int(car.get("y",0)) + d.y
				while true:
					if not _can_place(cars, str(key), car, nx, ny, w, h):
						break
					var ns = p_state.duplicate(true)
					var ncars = (ns.get("cars", {}) as Dictionary).duplicate(true)
					var ncar = (ncars[str(key)] as Dictionary).duplicate(true)
					ncar["x"] = nx; ncar["y"] = ny
					ncars[str(key)] = ncar
					ns["cars"] = ncars
					next_states.append(ns)
					nx += d.x; ny += d.y
			var specs = []
			for s in next_states:
				specs.append(DragSpecBuilder.fixed(s))
			return DragSpecBuilder.between(specs)
		root.add_child(rect)
	return root
