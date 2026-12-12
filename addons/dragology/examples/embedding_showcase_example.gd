extends Control

## Phase 2 embedding showcase: Camera2D, CanvasLayer, scaled Control, SubViewportContainer.

func _ready() -> void:
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_right = 0
	offset_bottom = 0
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var title = Label.new()
	title.text = "Dragology Embedding Showcase (Phase 2)"
	title.position = Vector2(20, 12)
	title.add_theme_font_size_override("font_size", 20)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)

	_add_panel("Camera2D zoom/offset", Rect2(20, 50, 540, 260), _build_camera2d_panel)
	_add_panel("CanvasLayer", Rect2(580, 50, 540, 260), _build_canvaslayer_panel)
	_add_panel("Scaled Control (1.25x)", Rect2(20, 330, 540, 280), _build_scaled_control_panel)
	_add_panel("SubViewportContainer", Rect2(580, 330, 540, 280), _build_subviewport_panel)

func _add_panel(p_title: String, p_rect: Rect2, p_builder: Callable) -> void:
	var panel = PanelContainer.new()
	panel.position = p_rect.position
	panel.size = p_rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)

	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 10)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(margin)

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(vbox)

	var label = Label.new()
	label.text = p_title
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(label)

	var content = Control.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.custom_minimum_size = Vector2(0, 180)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(content)

	p_builder.call(content)

func _make_simple_draggable(p_id: String, p_pos: Vector2, p_color: Color, p_bounds: Rect2 = Rect2(0, 0, 440, 160)) -> Callable:
	return func(state: Dictionary, _dragged_id: String) -> DragElement:
		var root = GroupElement.new("root")
		var rect = RectElement.new(p_id, {
			"x": 0, "y": 0, "width": 72, "height": 40,
			"fill": p_color, "stroke": Color.WHITE, "stroke_width": 2.0,
		})
		var px = float(state.get("x", p_pos.x))
		var py = float(state.get("y", p_pos.y))
		rect.transform = Transform2D(0, Vector2(px, py))
		rect.drag_spec_callback = func() -> DragSpec:
			var s = state.duplicate(true)
			s["x"] = px
			s["y"] = py
			return DragSpecBuilder.vary(s, [["x"], ["y"]], {
				"constraint": func(st: Dictionary) -> Array:
					var x = float(st.get("x", px))
					var y = float(st.get("y", py))
					var min_x = p_bounds.position.x
					var min_y = p_bounds.position.y
					var max_x = p_bounds.position.x + p_bounds.size.x - 72.0
					var max_y = p_bounds.position.y + p_bounds.size.y - 40.0
					return [min_x - x, x - max_x, min_y - y, y - max_y]
			}).with_floating()
		root.add_child(rect)
		root.update_global_transforms()
		return root

func _build_camera2d_panel(parent: Control) -> void:
	var svc = SubViewportContainer.new()
	svc.anchor_right = 1.0
	svc.anchor_bottom = 1.0
	svc.offset_bottom = -34
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_STOP
	svc.focus_mode = Control.FOCUS_ALL
	parent.add_child(svc)

	var sv = SubViewport.new()
	sv.size = Vector2i(520, 170)
	sv.transparent_bg = false
	svc.add_child(sv)

	var world = Node2D.new()
	sv.add_child(world)

	var cam = Camera2D.new()
	cam.position = Vector2(90, 70)
	cam.zoom = Vector2(1.5, 1.5)
	world.add_child(cam)
	cam.make_current()

	var ctrl = DragController.new()
	ctrl.initial_state = {"x": 40.0, "y": 50.0}
	ctrl.draggable = _make_simple_draggable("cam_box", Vector2(40, 50), Color("#3b82f6"), Rect2(-20, 0, 260, 150))
	world.add_child(ctrl)

	var hint = Label.new()
	hint.text = "Drag blue box while changing camera"
	hint.position = Vector2(10, 8)
	world.add_child(hint)

	var controls = HBoxContainer.new()
	controls.anchor_top = 1.0
	controls.anchor_right = 1.0
	controls.anchor_bottom = 1.0
	controls.offset_top = -30
	controls.offset_bottom = 0
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(controls)

	var z_out = Button.new(); z_out.text = "Zoom -"
	z_out.pressed.connect(func(): cam.zoom = (cam.zoom - Vector2(0.25, 0.25)).clamp(Vector2(0.5, 0.5), Vector2(3, 3)))
	controls.add_child(z_out)
	var z_in = Button.new(); z_in.text = "Zoom +"
	z_in.pressed.connect(func(): cam.zoom = (cam.zoom + Vector2(0.25, 0.25)).clamp(Vector2(0.5, 0.5), Vector2(3, 3)))
	controls.add_child(z_in)
	var pan_l = Button.new(); pan_l.text = "Pan L"
	pan_l.pressed.connect(func(): cam.position.x -= 30)
	controls.add_child(pan_l)
	var pan_r = Button.new(); pan_r.text = "Pan R"
	pan_r.pressed.connect(func(): cam.position.x += 30)
	controls.add_child(pan_r)

func _build_canvaslayer_panel(parent: Control) -> void:
	var svc = SubViewportContainer.new()
	svc.anchor_right = 1.0
	svc.anchor_bottom = 1.0
	svc.offset_bottom = -34
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_STOP
	svc.focus_mode = Control.FOCUS_ALL
	parent.add_child(svc)

	var sv = SubViewport.new()
	sv.size = Vector2i(520, 170)
	svc.add_child(sv)

	var layer = CanvasLayer.new()
	layer.offset = Vector2(40, 20)
	sv.add_child(layer)

	var ctrl = DragController.new()
	ctrl.initial_state = {"x": 20.0, "y": 50.0}
	ctrl.draggable = _make_simple_draggable("layer_box", Vector2(20, 50), Color("#22c55e"), Rect2(0, 0, 420, 120))
	layer.add_child(ctrl)

	var hint = Label.new()
	hint.text = "Drag green box while moving layer offset"
	hint.position = Vector2(10, 8)
	layer.add_child(hint)

	var controls = HBoxContainer.new()
	controls.anchor_top = 1.0
	controls.anchor_right = 1.0
	controls.anchor_bottom = 1.0
	controls.offset_top = -30
	controls.offset_bottom = 0
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(controls)
	for pair in [["Left", Vector2(-30, 0)], ["Right", Vector2(30, 0)], ["Up", Vector2(0, -20)], ["Down", Vector2(0, 20)]]:
		var b = Button.new()
		b.text = pair[0]
		var delta = pair[1]
		b.pressed.connect(func(): layer.offset += delta)
		controls.add_child(b)

func _build_scaled_control_panel(parent: Control) -> void:
	var hint = Label.new()
	hint.text = "Drag orange box while changing container scale"
	hint.position = Vector2(0, 0)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(hint)

	var scaled = Control.new()
	scaled.scale = Vector2(1.25, 1.25)
	scaled.position = Vector2(10, 28)
	scaled.set_deferred("size", Vector2(380, 120))
	scaled.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(scaled)

	var host = ControlDragController.new()
	host.position = Vector2(0, 0)
	host.set_deferred("size", Vector2(380, 120))
	host.initial_state = {"x": 20.0, "y": 20.0}
	host.draggable = _make_simple_draggable("scaled_box", Vector2(20, 20), Color("#f59e0b"), Rect2(0, 0, 380, 120))
	scaled.add_child(host)

	var controls = HBoxContainer.new()
	controls.anchor_top = 1.0
	controls.anchor_right = 1.0
	controls.anchor_bottom = 1.0
	controls.offset_top = -30
	controls.offset_bottom = 0
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(controls)
	var scale_label = Label.new()
	scale_label.text = "scale=1.25"
	scale_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls.add_child(scale_label)
	var s_down = Button.new(); s_down.text = "Scale -"
	s_down.pressed.connect(func():
		scaled.scale = (scaled.scale - Vector2(0.25, 0.25)).clamp(Vector2(0.5, 0.5), Vector2(2.0, 2.0))
		scale_label.text = "scale=%.2f" % scaled.scale.x)
	controls.add_child(s_down)
	var s_up = Button.new(); s_up.text = "Scale +"
	s_up.pressed.connect(func():
		scaled.scale = (scaled.scale + Vector2(0.25, 0.25)).clamp(Vector2(0.5, 0.5), Vector2(2.0, 2.0))
		scale_label.text = "scale=%.2f" % scaled.scale.x)
	controls.add_child(s_up)

func _build_subviewport_panel(parent: Control) -> void:
	var hint = Label.new()
	hint.text = "Drag red box while changing SubViewportContainer"
	hint.position = Vector2(0, 0)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(hint)

	var svc = SubViewportContainer.new()
	svc.position = Vector2(0, 28)
	svc.set_deferred("size", Vector2(500, 140))
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_STOP
	svc.focus_mode = Control.FOCUS_ALL
	parent.add_child(svc)

	var sv = SubViewport.new()
	sv.size = Vector2i(500, 140)
	svc.add_child(sv)

	var host = ControlDragController.new()
	host.position = Vector2.ZERO
	host.set_deferred("size", Vector2(500, 140))
	host.initial_state = {"x": 20.0, "y": 20.0}
	host.draggable = _make_simple_draggable("svp_box", Vector2(20, 20), Color("#ef4444"), Rect2(0, 0, 500, 140))
	sv.add_child(host)

	var controls = HBoxContainer.new()
	controls.anchor_top = 1.0
	controls.anchor_right = 1.0
	controls.anchor_bottom = 1.0
	controls.offset_top = -30
	controls.offset_bottom = 0
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(controls)
	var info = Label.new(); info.text = "size=500x140"; info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls.add_child(info)
	var smaller = Button.new(); smaller.text = "Smaller"
	smaller.pressed.connect(func():
		svc.set_deferred("size", Vector2(maxf(280, svc.size.x - 40), maxf(100, svc.size.y - 20)))
		info.text = "size=%dx%d" % [int(svc.size.x), int(svc.size.y)])
	controls.add_child(smaller)
	var larger = Button.new(); larger.text = "Larger"
	larger.pressed.connect(func():
		svc.set_deferred("size", Vector2(minf(520, svc.size.x + 40), minf(180, svc.size.y + 20)))
		info.text = "size=%dx%d" % [int(svc.size.x), int(svc.size.y)])
	controls.add_child(larger)
