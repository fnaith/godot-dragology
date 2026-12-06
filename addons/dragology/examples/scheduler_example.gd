extends Node2D

## Ported from upstream Dragology demo: scheduler.

var controller: DragController = null

const NUM_TRACKS = 4
const TRACK_H = 40.0
const GAP = 8.0
const DOT_R = 7.0
const BAR_H = 6.0
const END_TIME = 250.0
const MIN_LENGTH = 4.0 * DOT_R
const GRAPH_X = END_TIME + 40.0
const NODE_R = 10.0
const COLORS = ["#3b82f6","#06b6d4","#22c55e","#f59e0b","#8b5cf6"]

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"meetings": [
		{"start":20.0,"end":100.0,"room":0},
		{"start":60.0,"end":160.0,"room":1},
		{"start":10.0,"end":70.0,"room":2},
		{"start":120.0,"end":200.0,"room":0},
		{"start":80.0,"end":140.0,"room":2},
	]}
	controller.draggable = _render_draggable
	add_child(controller)

func _track_y(track: int) -> float:
	return track * (TRACK_H + GAP) + TRACK_H / 2.0

func _node_pos(iv: Dictionary) -> Vector2:
	return Vector2(GRAPH_X + (float(iv.get("start",0.0)) + float(iv.get("end",0.0))) / 2.0, _track_y(int(iv.get("room",0))))

func _overlaps(a: Dictionary, b: Dictionary) -> bool:
	return float(a.get("start",0.0)) < float(b.get("end",0.0)) and float(b.get("start",0.0)) < float(a.get("end",0.0))

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.transform = Transform2D(0, Vector2(10,10))
	var meetings: Array = p_state.get("meetings", [])

	for t in range(NUM_TRACKS):
		root.add_child(LineElement.new("track-%d"%t, {"x1":0.0,"y1":_track_y(t),"x2":END_TIME,"y2":_track_y(t),"stroke":Color("#d1d5db"),"stroke_width":1.5}))
		root.add_child(TextElement.new("track-label-%d"%t, {"text":"room %d"%t,"x":END_TIME,"y":_track_y(t)+9.0,"font_size":10,"fill":Color("#d1d5db"),"text_anchor":"end"}))

	# edges
	for i in range(meetings.size()):
		for j in range(i+1, meetings.size()):
			if not _overlaps(meetings[i], meetings[j]):
				continue
			var a = _node_pos(meetings[i]); var b = _node_pos(meetings[j])
			var same = int(meetings[i].get("room",0)) == int(meetings[j].get("room",0))
			root.add_child(LineElement.new("edge-bg-%d-%d"%[i,j], {"x1":a.x,"y1":a.y,"x2":b.x,"y2":b.y,"stroke":Color("#ef4444", 0.6 if same else 0.0),"stroke_width":6.0}))
			root.add_child(LineElement.new("edge-%d-%d"%[i,j], {"x1":a.x,"y1":a.y,"x2":b.x,"y2":b.y,"stroke":Color("#94a3b8"),"stroke_width":1.5}))

	for i in range(meetings.size()):
		var iv: Dictionary = meetings[i]
		var y = _track_y(int(iv.get("room",0)))
		var color = Color(COLORS[i % COLORS.size()])
		var is_bar = p_dragged_id == ("bar-%d" % i)
		var g = GroupElement.new("meeting-%d"%i)
		g.props["dragologyZIndex"] = 10 if is_bar else i

		var bar = RectElement.new("bar-%d"%i, {"x":0.0,"y":0.0,"width":float(iv.get("end",0.0))-float(iv.get("start",0.0)),"height":BAR_H,"rx":3.0,"ry":3.0,"fill":color})
		bar.transform = Transform2D(0, Vector2(float(iv.get("start",0.0)), y - BAR_H/2.0))
		bar.drag_spec_callback = func() -> DragSpec:
			var states = []
			for t in range(NUM_TRACKS):
				var ns = p_state.duplicate(true)
				var ms = (ns.get("meetings",[]) as Array).duplicate(true)
				var m: Dictionary = (ms[i] as Dictionary).duplicate(true)
				m["room"] = t
				ms[i] = m
				ns["meetings"] = ms
				states.append(ns)
			var specs=[]; for s in states: specs.append(DragSpecBuilder.fixed(s))
			return DragSpecBuilder.between(specs).with_snap_radius(10, {"transition": true})
		g.add_child(bar)

		for endpoint in ["start","end"]:
			var ex = float(iv.get("start",0.0)) + DOT_R if endpoint == "start" else float(iv.get("end",0.0)) - DOT_R
			var dot = CircleElement.new("%s-%d" % [endpoint,i], {"cx":0.0,"cy":0.0,"r":DOT_R,"fill":color})
			dot.transform = Transform2D(0, Vector2(ex, y))
			dot.drag_spec_callback = func() -> DragSpec:
				return DragSpecBuilder.vary(p_state.duplicate(true), [["meetings", i, endpoint]], {
					"constraint": func(s):
						var m = s["meetings"][i]
						return [0.0 - float(m.get("start",0.0)), float(m.get("start",0.0)) - (float(m.get("end",0.0)) - MIN_LENGTH), float(m.get("end",0.0)) - END_TIME],
				})
			g.add_child(dot)

		var node = CircleElement.new("node-%d"%i, {"cx":0.0,"cy":0.0,"r":NODE_R,"fill":color,"stroke":Color.WHITE,"stroke_width":2.0})
		var np = _node_pos(iv)
		node.transform = Transform2D(0, np)
		node.drag_spec_callback = func() -> DragSpec:
			var states = []
			for t in range(NUM_TRACKS):
				var ns = p_state.duplicate(true)
				var ms = (ns.get("meetings",[]) as Array).duplicate(true)
				var m: Dictionary = (ms[i] as Dictionary).duplicate(true)
				m["room"] = t
				ms[i] = m
				ns["meetings"] = ms
				states.append(ns)
			var specs=[]; for s in states: specs.append(DragSpecBuilder.fixed(s))
			return DragSpecBuilder.between(specs).with_snap_radius(10, {"transition": true})
		g.add_child(node)

		root.add_child(g)

	return root
