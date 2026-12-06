extends Node2D

## Gallery scene: shows all Dragology example demos in one page-like layout.
## Controls: right mouse drag to pan, mouse wheel to zoom.

const COLS = 4
const CELL_W = 420.0
const CELL_H = 320.0
const MARGIN = 20.0
const LABEL_H = 24.0

var _cam: Camera2D
var _dragging := false
var _last_mouse := Vector2.ZERO

func _ready() -> void:
	_cam = Camera2D.new()
	_cam.position = Vector2(860, 700)
	add_child(_cam)
	_cam.make_current()
	var scenes = []
	for f in DirAccess.get_files_at("res://addons/dragology/examples"):
		if f.ends_with("_example.tscn"):
			scenes.append(f)
	scenes.sort()
	for i in range(scenes.size()):
		var scene_name = scenes[i]
		var col = i % COLS
		var row = int(floor(float(i) / float(COLS)))
		var origin = Vector2(MARGIN + col * CELL_W, MARGIN + row * (CELL_H + LABEL_H))

		var label = Label.new()
		label.text = scene_name.replace("_example.tscn", "")
		label.position = origin
		label.size = Vector2(CELL_W - 20.0, LABEL_H)
		label.add_theme_font_size_override("font_size", 14)
		add_child(label)

		var frame = ReferenceRect.new()
		frame.position = origin + Vector2(0, LABEL_H)
		frame.size = Vector2(CELL_W - 20.0, CELL_H - 20.0)
		frame.border_color = Color(0.8, 0.8, 0.8, 0.8)
		frame.editor_only = false
		add_child(frame)

		var container = Node2D.new()
		container.name = "Demo_" + scene_name.replace(".tscn", "")
		container.position = origin + Vector2(10, LABEL_H + 10)
		add_child(container)

		var packed = load("res://addons/dragology/examples/" + scene_name)
		if packed is PackedScene:
			var inst = packed.instantiate()
			var svc = SubViewportContainer.new()
			svc.position = Vector2.ZERO
			svc.size = Vector2(CELL_W - 40.0, CELL_H - 40.0)
			svc.stretch = false
			svc.clip_contents = true
			container.add_child(svc)
			var sv = SubViewport.new()
			sv.size = Vector2i(int(CELL_W - 40.0), int(CELL_H - 40.0))
			sv.transparent_bg = true
			sv.handle_input_locally = true
			svc.add_child(sv)
			if inst is Control:
				inst.anchor_left = 0
				inst.anchor_top = 0
				inst.anchor_right = 0
				inst.anchor_bottom = 0
				inst.position = Vector2.ZERO
				inst.set_deferred("size", Vector2(CELL_W - 40.0, CELL_H - 40.0))
			sv.add_child(inst)
		else:
			var err = Label.new()
			err.text = "LOAD ERROR"
			err.position = Vector2.ZERO
			container.add_child(err)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = mb.pressed
			_last_mouse = mb.position
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_cam.zoom *= 1.1
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_cam.zoom /= 1.1
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_cam.position -= (mm.position - _last_mouse) / _cam.zoom
		_last_mouse = mm.position
