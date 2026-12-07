extends Node2D

## Ported from upstream Dragology demo: lock-past.
## Close->more equivalent: selectable lockPast (keys 1-4 / Left-Right), like upstream config.

var controller: DragController = null

const HUB = Vector2(150, 130)
const SPOKE_LENGTH = 110.0
const ANGLES = [0.0, 30.0, 60.0, 150.0, 240.0]
const LOCK_PAST_VALUES = [null, 10.0, 20.0, 30.0] # null = undefined

var _lock_past_index := 2 # default 20
var _leaves: Array[Vector2] = []

func _ready() -> void:
	for deg in ANGLES:
		_leaves.append(HUB + Vector2(SPOKE_LENGTH, 0).rotated(deg_to_rad(deg)))
	controller = DragController.new()
	controller.initial_state = {"at": null}
	controller.draggable = _render_draggable
	add_child(controller)

func _current_lock_past():
	return LOCK_PAST_VALUES[_lock_past_index]

func _lock_past_label() -> String:
	var v = _current_lock_past()
	return "undefined" if v == null else str(int(v))

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := event as InputEventKey
	var changed = false
	if k.keycode == KEY_1:
		_lock_past_index = 0; changed = true
	elif k.keycode == KEY_2:
		_lock_past_index = 1; changed = true
	elif k.keycode == KEY_3:
		_lock_past_index = 2; changed = true
	elif k.keycode == KEY_4:
		_lock_past_index = 3; changed = true
	elif k.keycode == KEY_RIGHT:
		_lock_past_index = mini(_lock_past_index + 1, LOCK_PAST_VALUES.size() - 1); changed = true
	elif k.keycode == KEY_LEFT:
		_lock_past_index = maxi(_lock_past_index - 1, 0); changed = true
	if changed and controller != null:
		# force re-render with same state
		controller.state = controller.state.duplicate(true)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("hint", {
		"text": "lockPast=%s (keys 1-4 / Left-Right: undefined,10,20,30)" % _lock_past_label(),
		"x": 10.0, "y": 18.0, "font_size": 11, "fill": Color("#374151"),
	}))

	for leaf in _leaves:
		root.add_child(LineElement.new("spoke-%s" % str(leaf), {
			"x1": HUB.x, "y1": HUB.y, "x2": leaf.x, "y2": leaf.y,
			"stroke": Color("#cbd5e1"), "stroke_width": 2.0,
		}))
		root.add_child(CircleElement.new("ring-%s" % str(leaf), {
			"cx": leaf.x, "cy": leaf.y, "r": 14.0, "fill": Color.TRANSPARENT, "stroke": Color("#cbd5e1"), "stroke_width": 1.0,
		}))

	root.add_child(CircleElement.new("hub", {"cx": HUB.x, "cy": HUB.y, "r": 14.0, "fill": Color.TRANSPARENT, "stroke": Color("#cbd5e1"), "stroke_width": 1.0}))

	var at = p_state.get("at", null)
	var dot_pos = HUB if at == null else _leaves[int(at)]
	var dot = CircleElement.new("dot", {"cx": dot_pos.x, "cy": dot_pos.y, "r": 12.0, "fill": Color("#3b82f6")})
	dot.drag_spec_callback = func() -> DragSpec:
		if at == null:
			var options = []
			for i in range(_leaves.size()):
				options.append(DragSpecBuilder.between([p_state, {"at": i}]))
			var lp = _current_lock_past()
			var closest = DragSpecBuilder.closest(options, {"lockPast": lp}) if lp != null else DragSpecBuilder.closest(options)
			return closest.with_chaining()
		return DragSpecBuilder.between([p_state, {"at": null}]).with_chaining()
	root.add_child(dot)
	return root
