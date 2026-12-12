extends Node2D

## Ported from upstream Dragology demo: drag-to-copy.

var controller: DragController = null

const DOT_RADIUS = 20.0
const COLORS = ["#3b82f6", "#ef4444", "#22c55e", "#eab308", "#a855f7", "#ec4899"]
var _next_id = 1

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"dots": {"d0": {"x": 150.0, "y": 100.0, "color": COLORS[0]}}}
	controller.draggable = _render_draggable
	add_child(controller)

func _new_id() -> String:
	_next_id += 1
	return "d%d" % _next_id

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if not mb.pressed or not mb.double_click or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if controller != null and controller.status == DragController.Status.DRAGGING:
		return
	var local = to_local(mb.position)
	var state: Dictionary = controller.state
	var dots: Dictionary = state.get("dots", {})
	for id in dots.keys():
		var dot: Dictionary = dots[id]
		var pos = Vector2(float(dot.get("x", 0.0)), float(dot.get("y", 0.0)))
		if local.distance_to(pos) <= DOT_RADIUS:
			var new_dots = dots.duplicate(true)
			new_dots.erase(id)
			controller.state = {"dots": new_dots}
			return

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var dots: Dictionary = p_state.get("dots", {})
	for id in dots.keys():
		var dot: Dictionary = dots[id]
		var c = CircleElement.new("dot-" + str(id), {
			"cx": 0.0, "cy": 0.0, "r": DOT_RADIUS, "fill": Color(str(dot.get("color", COLORS[0]))),
		})
		c.transform = Transform2D(0, Vector2(float(dot.get("x", 0.0)), float(dot.get("y", 0.0))))
		c.drag_spec_callback = func() -> DragSpec:
			var copy_id = _new_id()
			var new_dots = dots.duplicate(true)
			new_dots[copy_id] = {
				"x": float(dot.get("x", 0.0)),
				"y": float(dot.get("y", 0.0)),
				"color": COLORS[new_dots.size() % COLORS.size()],
			}
			var new_state = {"dots": new_dots}
			return DragSpecBuilder.switch_to_state_and_follow(
				new_state,
				"dot-" + copy_id,
				DragSpecBuilder.vary(new_state, [["dots", copy_id, "x"], ["dots", copy_id, "y"]])
			)
		root.add_child(c)
	return root
