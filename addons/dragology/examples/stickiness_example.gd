extends Node2D

## Ported from upstream Dragology demo: stickiness.
## Stickiness value selectable via keys 1-4.

var controller: DragController = null

const POSITIONS = [Vector2(30, 50), Vector2(130, 50), Vector2(230, 50)]
const SIZE = 40.0
const STICKINESS_VALUES = [0.0, 10.0, 30.0, 80.0]
var _stickiness_index := 2

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"pos": 0}
	controller.draggable = _render_draggable
	add_child(controller)

func _current_stickiness() -> float:
	return STICKINESS_VALUES[_stickiness_index]

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := event as InputEventKey
	var changed = false
	if k.keycode == KEY_1: _stickiness_index = 0; changed = true
	elif k.keycode == KEY_2: _stickiness_index = 1; changed = true
	elif k.keycode == KEY_3: _stickiness_index = 2; changed = true
	elif k.keycode == KEY_4: _stickiness_index = 3; changed = true
	elif k.keycode == KEY_LEFT: _stickiness_index = maxi(0, _stickiness_index - 1); changed = true
	elif k.keycode == KEY_RIGHT: _stickiness_index = mini(STICKINESS_VALUES.size() - 1, _stickiness_index + 1); changed = true
	if changed and controller != null:
		controller.state = controller.state.duplicate(true)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("hint", {"text":"stickiness=%s (1-4 / Left-Right)" % str(int(_current_stickiness())), "x":10.0,"y":20.0,"font_size":11,"fill":Color("#374151")}))
	for i in range(POSITIONS.size()):
		var pos = POSITIONS[i]
		root.add_child(RectElement.new("slot-%d" % i, {
			"x": pos.x, "y": pos.y, "width": SIZE, "height": SIZE,
			"rx": 6.0, "ry": 6.0, "fill": Color.TRANSPARENT, "stroke": Color("#cbd5e1"), "stroke_width": 1.0,
		}))
	var idx = int(p_state.get("pos", 0))
	var knob = RectElement.new("dot", {
		"x": 0.0, "y": 0.0, "width": SIZE, "height": SIZE,
		"rx": 6.0, "ry": 6.0, "fill": Color("#4a90d9"), "stroke": Color("#2f6aa8"), "stroke_width": 1.0,
	})
	knob.transform = Transform2D(0, POSITIONS[clampi(idx,0,2)])
	knob.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.closest([
			DragSpecBuilder.fixed({"pos": 0}),
			DragSpecBuilder.fixed({"pos": 1}),
			DragSpecBuilder.fixed({"pos": 2}),
		], {"stickiness": _current_stickiness()})
	root.add_child(knob)
	return root
