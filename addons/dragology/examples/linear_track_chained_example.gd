extends Node2D

## Ported from upstream Dragology demo: linear-track-chained.

var controller: DragController = null

const SIZE = 40.0

func _pos(v: int) -> Vector2:
	return Vector2(v * 100.0, 20.0 * ((-1) ** v) + 20.0)

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"value": 0}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var points = PackedVector2Array()
	for v in range(4):
		var p = _pos(v) + Vector2(SIZE/2.0, SIZE/2.0)
		points.append(p)
	# draw as segments
	for i in range(points.size() - 1):
		root.add_child(LineElement.new("seg-%d" % i, {
			"x1": points[i].x, "y1": points[i].y, "x2": points[i+1].x, "y2": points[i+1].y,
			"stroke": Color("#cbd5e1"), "stroke_width": 6.0,
		}))

	var val = int(p_state.get("value", 0))
	var knob = RectElement.new("switch", {
		"x": 0.0, "y": 0.0, "width": SIZE, "height": SIZE, "rx": 4.0, "ry": 4.0,
		"fill": Color("#333333"),
	})
	knob.transform = Transform2D(0, _pos(val))
	knob.drag_spec_callback = func() -> DragSpec:
		var specs = []
		if val > 0:
			specs.append(DragSpecBuilder.between([{"value": val}, {"value": val - 1}]))
		if val < 3:
			specs.append(DragSpecBuilder.between([{"value": val}, {"value": val + 1}]))
		return DragSpecBuilder.closest(specs).with_snap_radius(10, {"chain": true})
	root.add_child(knob)
	return root
