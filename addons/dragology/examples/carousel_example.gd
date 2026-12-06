extends Node2D

## Ported from upstream Dragology demo: carousel.
## Adaptation: arrow/dot click navigation omitted (no click input in addon runtime); drag navigation preserved.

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

	# dots (visual + drag handle)
	for i in range(SLIDES.size()):
		var is_active = i == idx
		root.add_child(CircleElement.new("dot-%d" % i, {
			"cx": WIDTH / 2.0 + (i - (SLIDES.size() - 1) / 2.0) * DOT_SPACING,
			"cy": HEIGHT - 30.0,
			"r": DOT_RADIUS if is_active else DOT_RADIUS - 2.0,
			"fill": Color("#3b82f6") if is_active else Color("#d1d5db"),
		}))

	var drag_dot = CircleElement.new("drag-dot", {
		"cx": WIDTH / 2.0 + (idx - (SLIDES.size() - 1) / 2.0) * DOT_SPACING,
		"cy": HEIGHT - 30.0,
		"r": DOT_RADIUS, "fill": Color.TRANSPARENT,
	})
	drag_dot.drag_spec_callback = func() -> DragSpec:
		var states = []
		for i in range(SLIDES.size()):
			states.append({"slideIdx": i})
		return DragSpecBuilder.between(states)
	root.add_child(drag_dot)

	return root
