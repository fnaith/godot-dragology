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

func _project_to_nearest_edge(p: Vector2) -> Vector2:
	# between projects onto convex hull of grab points (= origin + center offset),
	# so project the pointer onto that triangle, not the raw POSITIONS triangle
	var off = Vector2(SQUARE_SIZE / 2.0, SQUARE_SIZE / 2.0)
	var best = p
	var best_d = INF
	for i in range(POSITIONS.size()):
		var a: Vector2 = POSITIONS[i] + off
		var b: Vector2 = POSITIONS[(i + 1) % POSITIONS.size()] + off
		var ab = b - a
		var len2 = ab.length_squared()
		if len2 < 0.0001:
			continue
		var t = clampf((p - a).dot(ab) / len2, 0.0, 1.0)
		var proj = a + ab * t
		var d = p.distance_squared_to(proj)
		if d < best_d:
			best_d = d
			best = proj
	return best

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
		# project pointer onto nearest triangle edge so the square slides along edges only
		return DragSpecBuilder.between(states).change_frame(func(frame):
			return {"pointer": _project_to_nearest_edge(frame.pointer)}
		)
	root.add_child(knob)
	return root
