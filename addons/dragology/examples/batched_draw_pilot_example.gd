extends Node2D
## Tier 1 custom component pilot (ADR 0003).
## Batched visual is drawn by one custom Node2D via _draw(), wrapped by CustomElementWrapper.
## Draggable handles are normal built-ins; batched node renders the composed visual.

var controller: DragController = null
var _draw_node: Node2D = null
const R := 14.0

func _pt(state: Dictionary, key: String, fallback: Vector2) -> Vector2:
	var v = state.get(key, fallback)
	if v is Vector2:
		return v
	if v is Dictionary:
		return Vector2(float(v.get("x", fallback.x)), float(v.get("y", fallback.y)))
	return fallback

func _ready() -> void:
	_draw_node = load("res://addons/dragology/examples/batched_draw_node.gd").new()
	controller = DragController.new()
	controller.initial_state = {
		"p1": {"x": 80.0, "y": 140.0},
		"p2": {"x": 180.0, "y": 80.0},
		"p3": {"x": 280.0, "y": 160.0},
	}
	controller.draggable = _render_draggable
	add_child(controller)

func _process(_delta: float) -> void:
	# Keep batched visual in sync during drag (session.state is committed on end; live drag uses drop_state).
	if controller == null or _draw_node == null:
		return
	var s: Dictionary = controller.state
	if controller.status == DragController.Status.DRAGGING and controller.current_result != null and not controller.current_result.drop_state.is_empty():
		s = controller.current_result.drop_state
	_draw_node.set_draw_props({
		"points": [_pt(s, "p1", Vector2(80, 140)), _pt(s, "p2", Vector2(180, 80)), _pt(s, "p3", Vector2(280, 160))],
		"stroke": Color("#334155"),
		"width": 4.0,
		"radius": 6.0,
		"fill": Color("#93c5fd"),
	})

func _render_draggable(state: Dictionary, _dragged_id: String) -> DragElement:
	var root := GroupElement.new("root")
	var p1 := _pt(state, "p1", Vector2(80, 140))
	var p2 := _pt(state, "p2", Vector2(180, 80))
	var p3 := _pt(state, "p3", Vector2(280, 160))

	# Batched custom-draw visual (one wrapped Node2D draws all lines + dots).
	_draw_node.set_draw_props({
		"points": [p1, p2, p3],
		"stroke": Color("#334155"),
		"width": 4.0,
		"radius": 6.0,
		"fill": Color("#93c5fd"),
	})
	var batched := CustomElementWrapper.new("batched-graph", _draw_node)
	batched.props = _draw_node._dragology_get_interpolatable_props().duplicate(true)
	root.add_child(batched)

	# Draggable handles (built-ins) on top.
	for item in [["p1", p1, Color("#ef4444")], ["p2", p2, Color("#22c55e")], ["p3", p3, Color("#3b82f6")]]:
		var key: String = item[0]
		var pt: Vector2 = item[1]
		var color: Color = item[2]
		var handle := CircleElement.new("handle-%s" % key, {
			"cx": pt.x,
			"cy": pt.y,
			"r": R,
			"fill": color,
			"stroke": Color.WHITE,
			"stroke_width": 2.0,
		})
		handle.drag_spec_callback = func() -> DragSpec:
			# Dummy constraint disables VaryOp fast translation patch so render side effects stay in sync.
			return DragSpecBuilder.vary(state, [[key, "x"], [key, "y"]], {"constraint": func(_s): return []})
		root.add_child(handle)

	var label := TextElement.new("label", {
		"text": "Tier 1 batched draw pilot (CustomElementWrapper + Node2D._draw)",
		"x": 20.0,
		"y": 24.0,
		"font_size": 16,
		"fill": Color("#111827"),
	})
	root.add_child(label)
	return root
