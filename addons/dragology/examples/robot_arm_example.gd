extends Node2D

## Ported/adapted from upstream Dragology demo: robot-arm.
## Adaptation: arm drag core ported (base slide + joint/segment vary). Balls/bin/grab UI omitted.

var controller: DragController = null

const WIDTH = 640.0
const HEIGHT = 400.0
const FLOOR_Y = 370.0
const RAIL_MIN = 70.0
const RAIL_MAX = 370.0
const SHOULDER_HEIGHT = 40.0
const SEGMENTS = [
	{"len":130.0,"width":26.0,"color":"#f59e0b"},
	{"len":110.0,"width":22.0,"color":"#fbbf24"},
	{"len":80.0,"width":18.0,"color":"#fcd34d"},
]
const CLAW_LEN = 36.0

func _initial() -> Dictionary:
	return {"baseX":200.0, "angles":[-70.0,80.0,60.0,20.0]}

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _initial()
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_R and controller != null:
		controller.state = _initial()

func _shoulder_pos(state: Dictionary) -> Vector2:
	return Vector2(float(state.get("baseX",200.0)), FLOOR_Y - SHOULDER_HEIGHT)

func _joint_positions(state: Dictionary) -> Array:
	var lens = []
	for s in SEGMENTS: lens.append(float(s["len"]))
	lens.append(CLAW_LEN)
	var points = [_shoulder_pos(state)]
	var abs_angle = 0.0
	var angles: Array = state.get("angles", [])
	for i in range(lens.size()):
		abs_angle += float(angles[i]) if i < angles.size() else 0.0
		points.append(points[i] + Vector2(lens[i], 0).rotated(deg_to_rad(abs_angle)))
	return points

func _arm_constraint(state: Dictionary) -> Array:
	var a: Array = state.get("angles", [0,0,0,0])
	var a0=float(a[0]); var a1=float(a[1]); var a2=float(a[2]); var a3=float(a[3])
	var pts = _joint_positions(state)
	var out = []
	out.append_array(DragSpecBuilder.in_order([-180.0, a0, 0.0]))
	out.append_array(DragSpecBuilder.in_order([-150.0, a1, 150.0]))
	out.append_array(DragSpecBuilder.in_order([-150.0, a2, 150.0]))
	out.append_array(DragSpecBuilder.in_order([-120.0, a3, 120.0]))
	for i in range(1,4):
		out.append(float((pts[i] as Vector2).y) - (FLOOR_Y - 12.0))
	out.append(float((pts[4] as Vector2).y) - (FLOOR_Y - 6.0))
	# keep base on rail
	out.append_array(DragSpecBuilder.in_order([RAIL_MIN, float(state.get("baseX",0.0)), RAIL_MAX]))
	return out

func _vary_arm(p_state: Dictionary, num_joints: int) -> DragSpec:
	var params = []
	for i in range(num_joints):
		params.append(["angles", i])
	return DragSpecBuilder.vary(p_state.duplicate(true), params, {"constraint": func(s): return _arm_constraint(s)})

func _slide_base(p_state: Dictionary) -> DragSpec:
	return DragSpecBuilder.vary(p_state.duplicate(true), [["baseX"]], {"constraint": func(s): return DragSpecBuilder.in_order([RAIL_MIN, float(s.get("baseX",0.0)), RAIL_MAX])})

func _finger(g: DragElement, side: float, open: bool) -> void:
	# simplified finger as two lines
	var a1 = 38.0 if open else 14.0
	var dir1 = deg_to_rad(side * a1)
	var p0 = Vector2(16.0, side * 7.0)
	var p1 = p0 + Vector2(20.0, 0).rotated(dir1)
	g.add_child(LineElement.new("finger-%s-1" % str(side), {"x1":p0.x,"y1":p0.y,"x2":p1.x,"y2":p1.y,"stroke":Color("#475569"),"stroke_width":5.0}))
	var dir2 = dir1 + deg_to_rad(-side * 55.0)
	var p2 = p1 + Vector2(9.0, 0).rotated(dir2)
	g.add_child(LineElement.new("finger-%s-2" % str(side), {"x1":p1.x,"y1":p1.y,"x2":p2.x,"y2":p2.y,"stroke":Color("#475569"),"stroke_width":5.0}))

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("hint", {"text":'drag joints/segments/base (simplified core)',"x":10.0,"y":16.0,"font_size":11,"fill":Color("#6b7280")}))
	# floor
	root.add_child(RectElement.new("floor", {"x":0.0,"y":FLOOR_Y,"width":WIDTH,"height":HEIGHT-FLOOR_Y,"fill":Color("#d6d3d1")}))
	# rail
	root.add_child(LineElement.new("rail", {"x1":RAIL_MIN,"y1":FLOOR_Y-6.0,"x2":RAIL_MAX,"y2":FLOOR_Y-6.0,"stroke":Color("#a8a29e"),"stroke_width":4.0}))

	var pts = _joint_positions(p_state)
	var angles: Array = p_state.get("angles", [0,0,0,0])
	var abs_angles = []
	var aa = 0.0
	for i in range(4):
		aa += float(angles[i])
		abs_angles.append(aa)

	# base/shoulder
	var base_x = float(p_state.get("baseX",200.0))
	var base = GroupElement.new("base")
	base.add_child(RectElement.new("base-rect", {"x":base_x-34.0,"y":FLOOR_Y-SHOULDER_HEIGHT,"width":68.0,"height":SHOULDER_HEIGHT,"rx":6.0,"ry":6.0,"fill":Color("#78716c")}))
	var shoulder = CircleElement.new("joint-0", {"cx":base_x,"cy":FLOOR_Y-SHOULDER_HEIGHT,"r":18.0,"fill":Color("#57534e")})
	shoulder.drag_spec_callback = func() -> DragSpec: return _slide_base(p_state)
	base.add_child(shoulder)
	root.add_child(base)

	# segments
	for i in range(SEGMENTS.size()):
		var seg = SEGMENTS[i]
		var p = pts[i]
		var g = GroupElement.new("seg-%d" % i)
		g.transform = Transform2D(deg_to_rad(float(abs_angles[i])), p)
		var rect = RectElement.new("seg-rect-%d" % i, {"x":-10.0,"y":-float(seg["width"])/2.0,"width":float(seg["len"])+20.0,"height":float(seg["width"]),"rx":float(seg["width"])/2.0,"ry":float(seg["width"])/2.0,"fill":Color(str(seg["color"])),"stroke":Color("#92400e"),"stroke_width":1.0})
		rect.drag_spec_callback = func() -> DragSpec: return _vary_arm(p_state, i+1)
		g.add_child(rect)
		# joint at end
		var j = GroupElement.new("joint-%d" % (i+1))
		j.transform = Transform2D(0, Vector2(float(seg["len"]), 0))
		var jc = CircleElement.new("jointc-%d" % (i+1), {"cx":0.0,"cy":0.0,"r":10.0,"fill":Color("#57534e")})
		jc.drag_spec_callback = func() -> DragSpec: return _vary_arm(p_state, i+1)
		j.add_child(jc)
		if i == SEGMENTS.size() - 1:
			# claw
			var claw = GroupElement.new("claw")
			claw.add_child(LineElement.new("claw-arm", {"x1":0.0,"y1":0.0,"x2":16.0,"y2":0.0,"stroke":Color("#475569"),"stroke_width":7.0}))
			_finger(claw, -1.0, true)
			_finger(claw, 1.0, true)
			j.add_child(claw)
		g.add_child(j)
		root.add_child(g)

	return root
