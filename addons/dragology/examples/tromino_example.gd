extends Node2D

## Ported/adapted from upstream Dragology demo: tromino.
## Adaptation: board level adjustable (Up/Down), default between(all) mode; config toggles omitted.

var controller: DragController = null

var _board_level := 3
var _mode := "all" # all | single-rotation
const DEFAULT_CELL_SIZE = 40.0
const PADDING_RATIO = 6.0 / 40.0
const MAX_DIAGRAM_SIZE = 370.0
const COLORS = ["lightblue","lightgreen","lightpink","lightyellow","lightgray","lightcyan"]

func _cell_size() -> float:
	return minf(DEFAULT_CELL_SIZE, MAX_DIAGRAM_SIZE / pow(2.0, _board_level))

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"missingX": 0, "missingY": 0}
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := event as InputEventKey
	var changed = false
	if k.keycode == KEY_UP:
		_board_level = mini(_board_level + 1, 6); changed = true
	elif k.keycode == KEY_DOWN:
		_board_level = maxi(_board_level - 1, 1); changed = true
	elif k.keycode == KEY_M:
		_mode = "single-rotation" if _mode == "all" else "all"; changed = true
	if changed:
		var n = int(pow(2, _board_level))
		var s: Dictionary = controller.state.duplicate(true)
		s["missingX"] = clampi(int(s.get("missingX",0)), 0, n-1)
		s["missingY"] = clampi(int(s.get("missingY",0)), 0, n-1)
		controller.state = s

func _all_states() -> Array:
	var out = []
	var n = int(pow(2, _board_level))
	for x in range(n):
		for y in range(n):
			out.append({"missingX": x, "missingY": y})
	return out

func _single_rotation_states(state: Dictionary) -> Array:
	var out = []
	var missing = Vector2i(int(state.get("missingX",0)), int(state.get("missingY",0)))
	for level in range(1, _board_level + 1):
		var full_count = int(pow(2, level))
		var half_count = int(pow(2, level - 1))
		var is_center_l = (missing.x % full_count) == (half_count - 1)
		var is_center_r = (missing.x % full_count) == half_count
		var is_center_t = (missing.y % full_count) == (half_count - 1)
		var is_center_b = (missing.y % full_count) == half_count
		if (is_center_l or is_center_r) and (is_center_t or is_center_b):
			out.append({"missingX": missing.x + (1 if is_center_l else -1), "missingY": missing.y})
			out.append({"missingX": missing.x, "missingY": missing.y + (1 if is_center_t else -1)})
	return out

func _draw_state(root: DragElement, missing: Vector2i, board_level: int, cell_size: float, prefix: String, origin: Vector2) -> void:
	var padding = cell_size * PADDING_RATIO
	if board_level == 0:
		root.add_child(RectElement.new(prefix+"-bg", {"x":origin.x,"y":origin.y,"width":cell_size,"height":cell_size,"fill":Color.WHITE,"stroke":Color.BLACK,"stroke_width":1.0}))
		return
	var half_count = int(pow(2, board_level - 1))
	var missing_left = missing.x < half_count
	var missing_top = missing.y < half_count

	var tl = missing if (missing_left and missing_top) else Vector2i(half_count - 1, half_count - 1)
	_draw_state(root, tl, board_level - 1, cell_size, prefix+"-tl", origin + Vector2(0,0))

	var tr = (missing - Vector2i(half_count, 0)) if ((not missing_left) and missing_top) else Vector2i(0, half_count - 1)
	_draw_state(root, tr, board_level - 1, cell_size, prefix+"-tr", origin + Vector2(half_count * cell_size, 0))

	var bl = (missing - Vector2i(0, half_count)) if (missing_left and (not missing_top)) else Vector2i(half_count - 1, 0)
	_draw_state(root, bl, board_level - 1, cell_size, prefix+"-bl", origin + Vector2(0, half_count * cell_size))

	var br = (missing - Vector2i(half_count, half_count)) if ((not missing_left) and (not missing_top)) else Vector2i(0, 0)
	_draw_state(root, br, board_level - 1, cell_size, prefix+"-br", origin + Vector2(half_count * cell_size, half_count * cell_size))

	# tromino at center of this level
	var rot_deg = 0.0
	if missing_left and missing_top:
		rot_deg = 0.0
	elif (not missing_left) and missing_top:
		rot_deg = 90.0
	elif missing_left and (not missing_top):
		rot_deg = 270.0
	else:
		rot_deg = 180.0
	var pts = PackedVector2Array([
		Vector2(padding, padding),
		Vector2(padding - cell_size, padding),
		Vector2(padding - cell_size, cell_size - padding),
		Vector2(cell_size - padding, cell_size - padding),
		Vector2(cell_size - padding, padding - cell_size),
		Vector2(padding, padding - cell_size),
	])
	# rotate around (0,0) then translate to center
	var center = origin + Vector2(half_count * cell_size, half_count * cell_size)
	var xform = Transform2D(deg_to_rad(rot_deg), Vector2.ZERO)
	var out = PackedVector2Array()
	for pt in pts:
		out.append(center + xform * pt)
	var poly = PolygonElement.new(prefix+"-tromino", {"points": out, "fill": Color(COLORS[board_level-1]), "stroke": Color.BLACK, "stroke_width": 1.0})
	root.add_child(poly)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("hint", {"text":"level=%d (Up/Down) mode=%s (M)" % [_board_level, _mode], "x":10.0,"y":-8.0,"font_size":11,"fill":Color("#374151")}))
	var cs = _cell_size()
	var padding = cs * PADDING_RATIO
	var missing = Vector2i(int(p_state.get("missingX",0)), int(p_state.get("missingY",0)))
	_draw_state(root, missing, _board_level, cs, "d", Vector2.ZERO)

	var knob = RectElement.new("missing-square", {
		"x": float(missing.x) * cs + padding,
		"y": float(missing.y) * cs + padding,
		"width": cs - 2.0*padding,
		"height": cs - 2.0*padding,
		"fill": Color.BLACK,
	})
	knob.props["dragologyZIndex"] = 1
	knob.drag_spec_callback = func() -> DragSpec:
		var specs = []
		var states = _single_rotation_states(p_state) if _mode == "single-rotation" else _all_states()
		if _mode == "single-rotation":
			states.append(p_state.duplicate(true))
		for s in states:
			specs.append(DragSpecBuilder.fixed(s))
		if _mode == "single-rotation":
			return DragSpecBuilder.closest(specs)
		return DragSpecBuilder.between(specs)
	root.add_child(knob)
	return root
