extends Node2D

## Large stress demo for showcasing Dragology performance.
## Grid of many draggable tiles (free drag) to stress render/sync.

const COLS := 12
const ROWS := 8
const TILE_W := 56.0
const TILE_H := 36.0
const GAP := 6.0
const ORIGIN := Vector2(40, 60)

var controller: DragController = null
var _hud_label: Label = null
var _fps_smooth := 0.0

func _ready() -> void:
	var items: Array = []
	for i in range(COLS * ROWS):
		var pos = _tile_pos(i)
		items.append({"id": "tile-%d" % i, "x": pos.x, "y": pos.y, "color_idx": i})
	controller = DragController.new()
	controller.initial_state = {"items": items}
	controller.draggable = _render_draggable
	add_child(controller)

	var layer = CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)
	_hud_label = Label.new()
	_hud_label.position = Vector2(12, 8)
	_hud_label.add_theme_font_size_override("font_size", 14)
	_hud_label.add_theme_color_override("font_color", Color("#1f2937"))
	layer.add_child(_hud_label)
	_update_hud(0.0)

func _process(delta: float) -> void:
	var fps = Engine.get_frames_per_second()
	_fps_smooth = lerpf(_fps_smooth, float(fps), clampf(delta * 5.0, 0.0, 1.0))
	_update_hud(delta * 1000.0)

func _update_hud(ms: float) -> void:
	if _hud_label == null:
		return
	var n = COLS * ROWS
	_hud_label.text = "Perf Stress: %dx%d=%d tiles | %.1f fps | %.2f ms/frame" % [COLS, ROWS, n, _fps_smooth, ms]

func _tile_pos(index: int) -> Vector2:
	var col = index % COLS
	var row = index / COLS
	return ORIGIN + Vector2(col * (TILE_W + GAP), row * (TILE_H + GAP))

func _tile_color(index: int) -> Color:
	var row = float(index / COLS) / float(max(ROWS - 1, 1))
	var col = float(index % COLS) / float(max(COLS - 1, 1))
	return Color.from_hsv(fmod(col * 0.75 + row * 0.1, 1.0), 0.45, 0.95)

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var items: Array = p_state.get("items", [])
	for i in range(items.size()):
		var it: Dictionary = items[i]
		var tid = str(it.get("id", "tile-%d" % i))
		var is_dragged = p_dragged_id == tid
		var g = GroupElement.new(tid)
		g.transform = Transform2D(0, Vector2(float(it.get("x", 0.0)), float(it.get("y", 0.0))))
		if is_dragged:
			g.props["dragologyZIndex"] = 10
		var ci = int(it.get("color_idx", i))
		var bg = RectElement.new("bg-" + tid, {
			"x": 0.0, "y": 0.0, "width": TILE_W, "height": TILE_H,
			"rx": 4.0, "ry": 4.0,
			"fill": _tile_color(ci) if not is_dragged else Color("#fde68a"),
			"stroke": Color("#6b7280") if not is_dragged else Color("#f59e0b"),
			"stroke_width": 1.0 if not is_dragged else 2.0,
		})
		g.add_child(bg)
		var label = TextElement.new("label-" + tid, {
			"text": str(ci),
			"x": TILE_W / 2.0, "y": TILE_H / 2.0 + 4.0,
			"font_size": 10, "fill": Color("#374151"),
			"horizontal_align": 1,
		})
		g.add_child(label)

		var idx = i
		g.drag_spec_callback = func() -> DragSpec:
			return DragSpecBuilder.vary(p_state.duplicate(true), [["items", idx, "x"], ["items", idx, "y"]])
		root.add_child(g)
	return root
