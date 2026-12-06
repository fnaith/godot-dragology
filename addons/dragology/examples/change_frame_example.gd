extends Node2D

## Ported from upstream Dragology demo: change-frame.

var controller: DragController = null

const CENTER = Vector2(150, 150)
const RADIUS = 100.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"angle": -45.0}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.transform = Transform2D(0, CENTER)
	root.add_child(CircleElement.new("ring", {"cx":0.0,"cy":0.0,"r":RADIUS,"fill":Color.TRANSPARENT,"stroke":Color("#cccccc"),"stroke_width":2.0}))
	root.add_child(LineElement.new("hline", {"x1":-RADIUS-20.0,"y1":0.0,"x2":RADIUS+20.0,"y2":0.0,"stroke":Color("#eeeeee"),"stroke_width":1.0}))

	var rot_g = GroupElement.new("rot")
	rot_g.transform = Transform2D(deg_to_rad(float(p_state.get("angle", 0.0))), Vector2.ZERO)
	var knob = CircleElement.new("point", {"cx":RADIUS,"cy":0.0,"r":12.0,"fill":Color.BLACK})
	knob.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.vary(p_state.duplicate(true), [["angle"]]).change_frame(func(frame: DragFrame):
			var f = DragFrame.new()
			f.pointer = Vector2(frame.pointer.x, 2.0 * CENTER.y - frame.pointer.y)
			f.time = frame.time
			f.delta = frame.delta
			f.button = frame.button
			f.modifiers = frame.modifiers.duplicate(true)
			f.pointer_id = frame.pointer_id
			f.device_type = frame.device_type
			return f
		)
	rot_g.add_child(knob)
	root.add_child(rot_g)
	return root
