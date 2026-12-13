extends Node2D

## Ported from upstream Dragology demo: click-and-drag.
## Drag/transition preserved; click cycles color.

var controller: DragController = null

const SQUARE_SIZE = 40.0
const TRACK_LENGTH = 60.0
const ORIGIN = Vector2(20, 20)

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"value": false, "colorIdx": 0}
	controller.draggable = _render_draggable
	add_child(controller)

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
	knob.transform = Transform2D(0, Vector2(TRACK_LENGTH if bool(p_state.get("value", false)) else 0.0, 0.0))
	knob.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.between([
			{"value": true, "colorIdx": idx},
			{"value": false, "colorIdx": idx},
		]).with_drop_transition("elastic-out")
	root.add_child(knob)
	return root
