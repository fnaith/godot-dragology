extends Node2D

## Ported from upstream Dragology demo: click-and-drag.
## Drag/transition preserved; click cycles color.

var controller: DragController = null

const SQUARE_SIZE = 40.0
const TRACK_LENGTH = 60.0
const ORIGIN = Vector2(20, 20)

var _shake_time_left := 0.0
var _last_value = null

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"value": false, "colorIdx": 0}
	controller.draggable = _render_draggable
	add_child(controller)
	_last_value = bool(controller.state.get("value", false))

func _process(delta: float) -> void:
	if controller == null:
		return
	var value = bool(controller.state.get("value", false))
	# Shake briefly when the block arrives at left/right side (block only).
	if _last_value != null and value != _last_value:
		_shake_time_left = 0.18
	_last_value = value
	if _shake_time_left > 0.0 and controller.status == DragController.Status.IDLE:
		_shake_time_left = maxf(_shake_time_left - delta, 0.0)
		controller._render_idle()
	else:
		if controller.status != DragController.Status.IDLE:
			_shake_time_left = 0.0

func _knob_rect(state: Dictionary) -> Rect2:
	var x = TRACK_LENGTH if bool(state.get("value", false)) else 0.0
	return Rect2(ORIGIN + Vector2(x, 0.0), Vector2(SQUARE_SIZE, SQUARE_SIZE))

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if mb.pressed or mb.double_click or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	# click (release) when not dragging
	if controller != null and controller.status == DragController.Status.DRAGGING:
		return
	var local = to_local(mb.position)
	if _knob_rect(controller.state).has_point(local):
		var ns = controller.state.duplicate(true)
		ns["colorIdx"] = (int(ns.get("colorIdx", 0)) + 1) % 4
		controller.state = ns
		controller._render_idle()

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.transform = Transform2D(0, ORIGIN)
	var colors = [Color("#ef4444"), Color("#22c55e"), Color("#3b82f6"), Color("#eab308")]
	var idx = int(p_state.get("colorIdx", 0)) % colors.size()
	root.add_child(LineElement.new("track", {
		"x1": SQUARE_SIZE / 2.0, "y1": SQUARE_SIZE / 2.0,
		"x2": TRACK_LENGTH + SQUARE_SIZE / 2.0, "y2": SQUARE_SIZE / 2.0,
		"stroke": Color("#cbd5e1"), "stroke_width": 6.0,
	}))
	var knob = RectElement.new("switch", {
		"x": 0.0, "y": 0.0, "width": SQUARE_SIZE, "height": SQUARE_SIZE, "rx": 4.0, "ry": 4.0,
		"fill": colors[idx],
	})
	var base_x = TRACK_LENGTH if bool(p_state.get("value", false)) else 0.0
	var shake_x = 0.0
	if _shake_time_left > 0.0 and (controller == null or controller.status == DragController.Status.IDLE):
		var t = 0.18 - _shake_time_left
		shake_x = sin(t * 70.0) * 2.0 * (_shake_time_left / 0.18)
	knob.transform = Transform2D(0, Vector2(base_x + shake_x, 0.0))
	knob.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.between([
			{"value": true, "colorIdx": idx},
			{"value": false, "colorIdx": idx},
		]).with_drop_transition("elastic-out")
	root.add_child(knob)
	return root
