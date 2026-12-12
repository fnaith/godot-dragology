extends Node2D

## Ported from upstream Dragology demo: carousel.
## Drag navigation preserved; click navigation (arrows/dots) supported.

var controller: DragController = null

const WIDTH = 400.0
const HEIGHT = 250.0
const DOT_RADIUS = 6.0
const DOT_SPACING = 20.0
const SLIDES = [
	{"title": "Slide 0", "color": "#f0f9ff", "textColor": "#0369a1"},
	{"title": "Slide 1", "color": "#fef3c7", "textColor": "#92400e"},
	{"title": "Slide 2", "color": "#f0fdf4", "textColor": "#166534"},
	{"title": "Slide 3", "color": "#fce7f3", "textColor": "#9f1239"},
]

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"slideIdx": 0}
	controller.draggable = _render_draggable
	add_child(controller)

func _dot_center(i: int) -> Vector2:
	return Vector2(WIDTH / 2.0 + (i - (SLIDES.size() - 1) / 2.0) * DOT_SPACING, HEIGHT - 30.0)

func _set_slide(i: int) -> void:
	var idx = clampi(i, 0, SLIDES.size() - 1)
	controller.state = {"slideIdx": idx}

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if not mb.pressed or mb.double_click or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if controller != null and controller.status == DragController.Status.DRAGGING:
		return
	var local = to_local(mb.position)
	# dots
	for i in range(SLIDES.size()):
		if local.distance_to(_dot_center(i)) <= DOT_RADIUS + 4.0:
			_set_slide(i)
			return
	# arrows / side zones
	if local.y >= 10.0 and local.y <= HEIGHT - 50.0:
		if local.x >= 10.0 and local.x <= 60.0:
			_set_slide(int(controller.state.get("slideIdx", 0)) - 1)
			return
		if local.x >= WIDTH - 60.0 and local.x <= WIDTH - 10.0:
			_set_slide(int(controller.state.get("slideIdx", 0)) + 1)
			return

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var idx = int(p_state.get("slideIdx", 0))

	root.add_child(RectElement.new("bg", {
		"x": 0.0, "y": 0.0, "width": WIDTH, "height": HEIGHT,
		"fill": Color.WHITE, "stroke": Color("#e5e7eb"), "stroke_width": 2.0, "rx": 12.0, "ry": 12.0,
	}))

	for i in range(SLIDES.size()):
		var slide = SLIDES[i]
		var x_offset = (i - idx) * WIDTH
		var g = GroupElement.new("slide-%d" % i)
		g.transform = Transform2D(0, Vector2(x_offset, 0))
		g.props["opacity"] = 1.0 if i == idx else 0.0
		g.add_child(RectElement.new("slide-bg-%d" % i, {
			"x": 10.0, "y": 10.0, "width": WIDTH - 20.0, "height": HEIGHT - 60.0,
			"fill": Color(slide["color"]), "rx": 8.0, "ry": 8.0,
		}))
		g.add_child(TextElement.new("slide-title-%d" % i, {
			"text": str(slide["title"]), "x": WIDTH / 2.0, "y": HEIGHT / 2.0 - 10.0,
			"font_size": 32, "fill": Color(slide["textColor"]), "text_anchor": "middle",
		}))
		g.drag_spec_callback = func() -> DragSpec:
			var specs = []
			if idx > 0:
				specs.append(DragSpecBuilder.between([{"slideIdx": idx}, {"slideIdx": idx - 1}]))
			if idx < SLIDES.size() - 1:
				specs.append(DragSpecBuilder.between([{"slideIdx": idx}, {"slideIdx": idx + 1}]))
			return DragSpecBuilder.closest(specs)
		root.add_child(g)

	# arrow hints
	root.add_child(TextElement.new("arrow-left", {"text":"<", "x":28.0, "y":HEIGHT/2.0, "font_size":28, "fill":Color("#94a3b8"), "text_anchor":"middle"}))
	root.add_child(TextElement.new("arrow-right", {"text":">", "x":WIDTH-28.0, "y":HEIGHT/2.0, "font_size":28, "fill":Color("#94a3b8"), "text_anchor":"middle"}))

	# dots (visual)
	for i in range(SLIDES.size()):
		var is_active = i == idx
		var dc = _dot_center(i)
		root.add_child(CircleElement.new("dot-%d" % i, {
			"cx": dc.x, "cy": dc.y,
			"r": DOT_RADIUS if is_active else DOT_RADIUS - 2.0,
			"fill": Color("#3b82f6") if is_active else Color("#d1d5db"),
		}))

	var drag_dot = CircleElement.new("drag-dot", {
		"cx": _dot_center(idx).x,
		"cy": _dot_center(idx).y,
		"r": DOT_RADIUS, "fill": Color.TRANSPARENT,
	})
	drag_dot.drag_spec_callback = func() -> DragSpec:
		var states = []
		for i in range(SLIDES.size()):
			states.append({"slideIdx": i})
		return DragSpecBuilder.between(states)
	root.add_child(drag_dot)

	return root
