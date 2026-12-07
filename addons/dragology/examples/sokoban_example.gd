extends Node2D

## Ported from upstream Dragology demo: sokoban.

var controller: DragController = null

const TILE_SIZE = 50.0

func _make_state(board: String) -> Dictionary:
	var lines = board.split("\n")
	var state = {"w": 0, "h": lines.size(), "player": Vector2i(0, 0), "objects": {}}
	var maxw = 0
	for line in lines:
		maxw = maxi(maxw, line.length())
	state["w"] = maxw
	for y in range(lines.size()):
		var line = lines[y]
		for x in range(line.length()):
			var ch = line.substr(x, 1)
			var pos = Vector2i(x, y)
			if ch == "#":
				state["objects"]["wall-%d-%d" % [x,y]] = {"type": "wall", "pos": pos}
			elif ch == "g":
				state["objects"]["goal-%d-%d" % [x,y]] = {"type": "goal", "pos": pos}
			elif ch == "p":
				state["player"] = pos
			elif ch == "b":
				state["objects"]["box-%d-%d" % [x,y]] = {"type": "box", "pos": pos}
			elif ch == "B":
				state["objects"]["box-%d-%d" % [x,y]] = {"type": "box", "pos": pos}
				state["objects"]["goal-%d-%d" % [x,y]] = {"type": "goal", "pos": pos}
	return state

const LEVEL = "  #####\n###   #\n#gpb  #\n### bg#\n#g##b #\n# # g ##\n#b Bbbg#\n#   g  #\n########"
var _history: Array = []
var _was_dragging := false
var _pre_drag_state: Dictionary = {}

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _make_state(LEVEL)
	controller.draggable = _render_draggable
	add_child(controller)

func _process(_delta: float) -> void:
	if controller == null:
		return
	var dragging = controller.status == DragController.Status.DRAGGING
	if dragging and not _was_dragging:
		_pre_drag_state = controller.state.duplicate(true)
	if (not dragging) and _was_dragging:
		if str(controller.state) != str(_pre_drag_state):
			_history.append(_pre_drag_state.duplicate(true))
			if _history.size() > 200:
				_history.pop_front()
	_was_dragging = dragging

func _push_history(state: Dictionary) -> void:
	_history.append(state.duplicate(true))
	if _history.size() > 200:
		_history.pop_front()

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := event as InputEventKey
	if k.keycode == KEY_R and controller != null:
		_push_history(controller.state)
		controller.state = _make_state(LEVEL)
	elif k.keycode == KEY_Z and controller != null and _history.size() > 0:
		controller.state = _history.pop_back()

func _in_bounds(state: Dictionary, pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.y >= 0 and pos.x < int(state.get("w",0)) and pos.y < int(state.get("h",0))

func _is_floor(state: Dictionary, pos: Vector2i) -> bool:
	if not _in_bounds(state, pos):
		return false
	var objects: Dictionary = state.get("objects", {})
	for k in objects.keys():
		var o: Dictionary = objects[k]
		if str(o.get("type","")) == "wall" and o.get("pos", Vector2i(-999,-999)) == pos:
			return false
	return true

func _id_of_box_at(state: Dictionary, pos: Vector2i) -> String:
	var objects: Dictionary = state.get("objects", {})
	for k in objects.keys():
		var o: Dictionary = objects[k]
		if str(o.get("type","")) == "box" and o.get("pos", Vector2i(-999,-999)) == pos:
			return str(k)
	return ""

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("hint", {"text":"drag player (R=reset, Z=undo)", "x":10.0,"y":16.0,"font_size":11,"fill":Color("#6b7280")}))
	var w = int(p_state.get("w", 0))
	var h = int(p_state.get("h", 0))
	for x in range(w):
		for y in range(h):
			root.add_child(RectElement.new("grid-%d-%d" % [x,y], {
				"x": x * TILE_SIZE, "y": y * TILE_SIZE, "width": TILE_SIZE, "height": TILE_SIZE,
				"fill": Color.TRANSPARENT, "stroke": Color.GRAY, "stroke_width": 1.0,
			}))

	var objects: Dictionary = p_state.get("objects", {})
	for id in objects.keys():
		var obj: Dictionary = objects[id]
		var pos: Vector2i = obj.get("pos", Vector2i.ZERO)
		var g = GroupElement.new("object-" + str(id))
		g.transform = Transform2D(0, Vector2(pos.x * TILE_SIZE, pos.y * TILE_SIZE))
		g.props["dragologyZIndex"] = 1 if str(obj.get("type","")) == "goal" else 0
		var t = str(obj.get("type",""))
		if t == "wall":
			g.add_child(RectElement.new("w-" + str(id), {"x":0.0,"y":0.0,"width":TILE_SIZE,"height":TILE_SIZE,"fill":Color.BLACK}))
		elif t == "box":
			g.add_child(RectElement.new("b-" + str(id), {"x":0.0,"y":0.0,"width":TILE_SIZE,"height":TILE_SIZE,"fill":Color("#8b4513"),"stroke":Color.BLACK,"stroke_width":2.0}))
		else:
			g.add_child(RectElement.new("g-" + str(id), {"x":TILE_SIZE/4.0,"y":TILE_SIZE/4.0,"width":TILE_SIZE/2.0,"height":TILE_SIZE/2.0,"fill":Color.ORANGE}))
		root.add_child(g)

	var player: Vector2i = p_state.get("player", Vector2i.ZERO)
	var pg = GroupElement.new("player")
	pg.transform = Transform2D(0, Vector2(player.x * TILE_SIZE, player.y * TILE_SIZE))
	pg.props["dragologyZIndex"] = 2
	pg.add_child(RectElement.new("player-hit", {"x":0.0,"y":0.0,"width":TILE_SIZE,"height":TILE_SIZE,"fill":Color.TRANSPARENT}))
	pg.add_child(TextElement.new("player-icon", {"text":"@", "x":TILE_SIZE/2.0, "y":TILE_SIZE/2.0 + 10.0, "font_size": 28, "fill": Color("#333333"), "text_anchor":"middle"}))
	pg.drag_spec_callback = func() -> DragSpec:
		var specs = []
		for dir in [Vector2i(-1,0), Vector2i(1,0), Vector2i(0,-1), Vector2i(0,1)]:
			var cur = player
			var new_loc = cur + dir
			if not _is_floor(p_state, new_loc):
				continue
			var box_id = _id_of_box_at(p_state, new_loc)
			if box_id == "":
				var ns = p_state.duplicate(true)
				ns["player"] = new_loc
				specs.append(DragSpecBuilder.between([p_state.duplicate(true), ns]))
			else:
				var box_new = new_loc + dir
				if not _is_floor(p_state, box_new):
					continue
				if _id_of_box_at(p_state, box_new) != "":
					continue
				var ns2 = p_state.duplicate(true)
				ns2["player"] = new_loc
				var objs = (ns2.get("objects", {}) as Dictionary).duplicate(true)
				var box: Dictionary = (objs[box_id] as Dictionary).duplicate(true)
				box["pos"] = box_new
				objs[box_id] = box
				ns2["objects"] = objs
				specs.append(DragSpecBuilder.between([p_state.duplicate(true), ns2]))
		return DragSpecBuilder.closest(specs, {"lockPast": 20.0}).with_snap_radius(3, {"transition": true, "chain": true})
	root.add_child(pg)
	return root
