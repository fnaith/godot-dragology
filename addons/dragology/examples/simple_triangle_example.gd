extends Node2D

## Ported from upstream Dragology demo: simple-triangle.
## Single black square that slides smoothly along the three triangle edges.

var controller: DragController = null

const POSITIONS = [Vector2(10,10), Vector2(100,10), Vector2(55,90)]
const SQUARE_SIZE = 40.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"posIndex": 0}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("hint", {"text":"drag along the triangle edges", "x":10.0, "y":-4.0, "font_size":10, "fill":Color("#374151")}))
	# background positions
	for i in range(POSITIONS.size()):
		var pos = POSITIONS[i]
		root.add_child(RectElement.new("bg-%d" % i, {"x":pos.x,"y":pos.y,"width":SQUARE_SIZE,"height":SQUARE_SIZE,"rx":4.0,"fill":Color.TRANSPARENT,"stroke":Color("#cbd5e1"),"stroke_width":1.0}))
	var idx = clampi(int(p_state.get("posIndex",0)), 0, POSITIONS.size()-1)
	var cur = POSITIONS[idx]
	var center = (POSITIONS[0] + POSITIONS[1] + POSITIONS[2]) / 3.0
	root.add_child(LineElement.new("guide", {"x1":center.x+SQUARE_SIZE/2.0,"y1":center.y+SQUARE_SIZE/2.0,"x2":cur.x+SQUARE_SIZE/2.0,"y2":cur.y+SQUARE_SIZE/2.0,"stroke":Color("#cbd5e1"),"stroke_width":6.0}))
	# position in transform (upstream translate(...)); x/y stay 0
	var knob = RectElement.new("switch", {"x":0.0,"y":0.0,"width":SQUARE_SIZE,"height":SQUARE_SIZE,"rx":4.0,"ry":4.0,"fill":Color.BLACK})
	knob.transform = Transform2D(0, cur)
	knob.drag_spec_callback = func() -> DragSpec:
		var states = []
		for i in range(POSITIONS.size()):
			states.append({"posIndex": i})
		var start_idx = clampi(int(p_state.get("posIndex", 0)), 0, POSITIONS.size() - 1)
		var off = Vector2(SQUARE_SIZE / 2.0, SQUARE_SIZE / 2.0)
		var a: Vector2 = POSITIONS[start_idx] + off
		# lock the target vertex on the first significant move, then clamp pointer to that single edge
		var cache = {"target": -1}
		return DragSpecBuilder.between(states).change_frame(func(frame):
			var ptr = frame.pointer
			if cache["target"] < 0 and ptr.distance_to(a) > 5.0:
				var best = INF
				for i in range(POSITIONS.size()):
					if i == start_idx:
						continue
					var d = ptr.distance_squared_to(POSITIONS[i] + off)
					if d < best:
						best = d
						cache["target"] = i
			if cache["target"] < 0:
				cache["target"] = (start_idx + 1) % POSITIONS.size()
			var b: Vector2 = POSITIONS[int(cache["target"])] + off
			var ab = b - a
			var t = clampf((ptr - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			return {"pointer": a + ab * t}
		)
	root.add_child(knob)
	return root
