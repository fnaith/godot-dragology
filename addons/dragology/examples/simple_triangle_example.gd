extends Node2D

## Ported from upstream Dragology demo: simple-triangle.
## Combined mode selector (1-4) matching upstream's four variants.

var controller: DragController = null

const POSITIONS = [Vector2(10,10), Vector2(100,10), Vector2(55,90)]
const SQUARE_SIZE = 40.0
const MODES = ["closest", "closest+floating", "between", "between+floating"]
var _mode := 2 # between (smooth) by default, like upstream prominent variants

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"posIndex": 0}
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := event as InputEventKey
	if k.keycode >= KEY_1 and k.keycode <= KEY_4:
		_mode = k.keycode - KEY_1
		if controller != null:
			controller.state = controller.state.duplicate(true)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("hint", {"text":"mode=%s (1-4)" % MODES[_mode], "x":10.0, "y":-4.0, "font_size":10, "fill":Color("#374151")}))
	# background positions
	for i in range(POSITIONS.size()):
		var pos = POSITIONS[i]
		root.add_child(RectElement.new("bg-%d" % i, {"x":pos.x,"y":pos.y,"width":SQUARE_SIZE,"height":SQUARE_SIZE,"rx":4.0,"fill":Color.TRANSPARENT,"stroke":Color("#cbd5e1"),"stroke_width":1.0}))
	var idx = clampi(int(p_state.get("posIndex",0)), 0, POSITIONS.size()-1)
	var cur = POSITIONS[idx]
	# line to center
	var center = (POSITIONS[0] + POSITIONS[1] + POSITIONS[2]) / 3.0
	root.add_child(LineElement.new("guide", {"x1":center.x+SQUARE_SIZE/2.0,"y1":center.y+SQUARE_SIZE/2.0,"x2":cur.x+SQUARE_SIZE/2.0,"y2":cur.y+SQUARE_SIZE/2.0,"stroke":Color("#cbd5e1"),"stroke_width":6.0}))
	# position goes in transform (upstream translate(...)); x/y stay 0 so between/closest compute correct target positions
	var knob = RectElement.new("switch", {"x":0.0,"y":0.0,"width":SQUARE_SIZE,"height":SQUARE_SIZE,"rx":4.0,"ry":4.0,"fill":Color.BLACK})
	knob.transform = Transform2D(0, cur)
	knob.drag_spec_callback = func() -> DragSpec:
		var states = []
		for i in range(POSITIONS.size()):
			states.append({"posIndex": i})
		match _mode:
			0:
				return DragSpecBuilder.closest(states)
			1:
				return DragSpecBuilder.closest(states).with_floating()
			2:
				return DragSpecBuilder.between(states)
			_:
				return DragSpecBuilder.between(states).with_floating()
	root.add_child(knob)
	return root
