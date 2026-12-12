extends Node2D

## Ported from upstream Dragology demo: simplest-clicker.
## Click the square to cycle its color.

var controller: DragController = null

const SQUARE_SIZE = 100.0
const STEP = 40.0
const ORIGIN = Vector2(20, 20)

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"colorIdx": 0}
	controller.draggable = _render_draggable
	add_child(controller)

func _knob_rect(state: Dictionary) -> Rect2:
	var idx = int(state.get("colorIdx", 0)) % 4
	return Rect2(ORIGIN + Vector2(STEP * idx, 0.0), Vector2(SQUARE_SIZE, SQUARE_SIZE))

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if mb.pressed or mb.double_click or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if controller != null and controller.status == DragController.Status.DRAGGING:
		return
	var ns = controller.state.duplicate(true)
	ns["colorIdx"] = (int(ns.get("colorIdx", 0)) + 1) % 4
	controller.state = ns
	controller._render_idle()

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.transform = Transform2D(0, ORIGIN)
	var colors = [Color("red"), Color("green"), Color("blue"), Color("yellow")]
	var idx = int(p_state.get("colorIdx", 0)) % colors.size()
	root.add_child(RectElement.new("switch", {
		"x": STEP * idx,
		"y": 0.0,
		"width": SQUARE_SIZE,
		"height": SQUARE_SIZE,
		"fill": colors[idx],
	}))
	return root
