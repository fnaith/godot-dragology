extends Node2D

## Ported from upstream Dragology demo: alt-to-copy.
## Hold Alt to duplicate while dragging. Double-click to delete.

var controller: DragController = null
var _next_id := 1
const DOT_RADIUS = 20.0
const COLORS = ["#3b82f6","#ef4444","#22c55e","#eab308","#a855f7","#ec4899"]

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"dots": {"dot-0": {"x": 150.0, "y": 100.0, "color": COLORS[0]}}}
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if not mb.pressed or not mb.double_click or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if controller != null and controller.status == DragController.Status.DRAGGING:
		return
	var local = to_local(mb.position)
	var dots: Dictionary = controller.state.get("dots", {})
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
		var c = CircleElement.new("dot-" + str(id), {"cx":0.0,"cy":0.0,"r":DOT_RADIUS,"fill":Color(str(dot.get("color", COLORS[0])))})
		c.transform = Transform2D(0, Vector2(float(dot.get("x",0.0)), float(dot.get("y",0.0))))
		var dot_id = str(id)
		c.drag_spec_callback = func() -> DragSpec:
			var move_dot = func(s: Dictionary, target_id: String) -> DragSpec:
				return DragSpecBuilder.vary(s, [["dots", target_id, "x"], ["dots", target_id, "y"]])
			return DragSpecBuilder.react_to(func():
				return Input.is_key_pressed(KEY_ALT)
			, func(alt_down):
				if bool(alt_down):
					var copy_id = "dot-copy-%d" % _next_id
					_next_id += 1
					var new_dots = (p_state.get("dots", {}) as Dictionary).duplicate(true)
					var src: Dictionary = (new_dots.get(dot_id, {}) as Dictionary).duplicate(true)
					var color_idx = new_dots.size() % COLORS.size()
					src["color"] = COLORS[color_idx]
					new_dots[copy_id] = src
					var new_state = {"dots": new_dots}
					return DragSpecBuilder.switch_to_state_and_follow(new_state, "dot-" + copy_id, move_dot.call(new_state, copy_id))
				else:
					return move_dot.call(p_state, dot_id)
			)
		root.add_child(c)
	return root
