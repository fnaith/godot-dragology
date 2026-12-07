extends Node2D

## Ported/adapted from upstream Dragology demo: gantt.
## Adaptation: simplified core (drag task bars to change lag; drag end handle to change duration; deps constrain start).
## Omitted: dependency editing, critical-path UI, lane reassignment, full styling.

var controller: DragController = null

const LABEL_W = 60.0
const DAY_W = 16.0
const LANE_H = 44.0
const BAR_H = 24.0
const HEADER_H = 24.0
const MIN_DUR = 1.0

const LANE_NAMES = ["Ana","Ben","Cam","Dee"]

func _initial_state() -> Dictionary:
	return {
		"tasks": {
			"plan": {"name":"Plan","lag":0,"duration":4,"lane":0},
			"design": {"name":"Design","lag":0,"duration":6,"lane":1},
			"infra": {"name":"Infra","lag":0,"duration":5,"lane":2},
			"build": {"name":"Build","lag":0,"duration":8,"lane":0},
			"docs": {"name":"Docs","lag":1,"duration":4,"lane":3},
			"test": {"name":"Test","lag":0,"duration":4,"lane":1},
			"ship": {"name":"Ship","lag":0,"duration":2,"lane":2},
		},
		"deps": [
			{"from":"plan","to":"design"},
			{"from":"plan","to":"infra"},
			{"from":"design","to":"build"},
			{"from":"infra","to":"build"},
			{"from":"design","to":"docs"},
			{"from":"build","to":"test"},
			{"from":"test","to":"ship"},
			{"from":"docs","to":"ship"},
		],
	}

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _initial_state()
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_R and controller != null:
		controller.state = _initial_state()

func _task_ids(state: Dictionary) -> Array:
	return (state.get("tasks", {}) as Dictionary).keys()

func _preds(state: Dictionary, id: String) -> Array:
	var out = []
	for d in (state.get("deps", []) as Array):
		if str((d as Dictionary).get("to","")) == id:
			out.append(str((d as Dictionary).get("from","")))
	return out

func _topo(state: Dictionary) -> Array:
	var ids = _task_ids(state)
	var indeg = {}
	var succ = {}
	for id in ids:
		indeg[str(id)] = 0
		succ[str(id)] = []
	for d in (state.get("deps", []) as Array):
		var f = str((d as Dictionary).get("from",""))
		var t = str((d as Dictionary).get("to",""))
		if indeg.has(t): indeg[t] = int(indeg[t]) + 1
		if not succ.has(f): succ[f] = []
		(succ[f] as Array).append(t)
	var q = []
	for id in ids:
		if int(indeg.get(str(id),0)) == 0: q.append(str(id))
	var order = []
	while q.size() > 0:
		var id = str(q.pop_front())
		order.append(id)
		for s in succ.get(id, []):
			indeg[str(s)] = int(indeg[str(s)]) - 1
			if int(indeg[str(s)]) == 0: q.append(str(s))
	# fallback for cycles/unexpected
	for id in ids:
		if not order.has(str(id)): order.append(str(id))
	return order

func _schedule(state: Dictionary) -> Dictionary:
	var out = {}
	var tasks: Dictionary = state.get("tasks", {})
	for id in _topo(state):
		var task: Dictionary = tasks.get(id, {})
		var earliest = 0.0
		for p in _preds(state, id):
			if out.has(p):
				earliest = maxf(earliest, float((out[p] as Dictionary).get("end",0.0)))
		var start = earliest + float(task.get("lag",0))
		var end = start + float(task.get("duration",1))
		out[id] = {"earliest":earliest,"start":start,"end":end}
	return out

func _day_x(day: float) -> float:
	return LABEL_W + day * DAY_W

func _lane_y(lane: int) -> float:
	return HEADER_H + float(lane) * LANE_H + LANE_H/2.0

func _critical_ids(state: Dictionary, sched: Dictionary) -> Dictionary:
	# simple: tasks with zero total float (backward pass from makespan)
	var tasks: Dictionary = state.get("tasks", {})
	var ids = _task_ids(state)
	var makespan = 0.0
	for id in ids:
		if sched.has(str(id)): makespan = maxf(makespan, float((sched[str(id)] as Dictionary).get("end",0.0)))
	# successors map
	var succ = {}
	for id in ids: succ[str(id)] = []
	for d in (state.get("deps", []) as Array):
		var f=str((d as Dictionary).get("from","")); var t=str((d as Dictionary).get("to",""))
		if not succ.has(f): succ[f]=[]
		(succ[f] as Array).append(t)
	var latest_end = {}
	var order = _topo(state).duplicate(); order.reverse()
	for id in order:
		var sid=str(id)
		var le = makespan
		var has_s=false
		for s2 in succ.get(sid, []):
			if sched.has(str(s2)):
				has_s=true
				var st = float((sched[str(s2)] as Dictionary).get("start",0.0))
				le = minf(le, st) if (le==makespan and not latest_end.has(sid+"_set")) else minf(le, st)
		# recompute properly
		if (succ.get(sid,[]) as Array).size() == 0:
			le = makespan
		else:
			le = 999999.0
			for s2 in succ.get(sid, []):
				if sched.has(str(s2)):
					le = minf(le, float((sched[str(s2)] as Dictionary).get("start",0.0)))
		latest_end[sid] = le
	var crit = {}
	for id in ids:
		var sid=str(id)
		if not sched.has(sid): continue
		var end = float((sched[sid] as Dictionary).get("end",0.0))
		if absf(float(latest_end.get(sid,end)) - end) < 0.01:
			crit[sid]=true
	return crit

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("title", {"text":"Gantt (simplified)  R=reset", "x":10.0,"y":16.0,"font_size":13,"fill":Color("#111827")}))
	var sched = _schedule(p_state)
	var tasks: Dictionary = p_state.get("tasks", {})
	var crit = _critical_ids(p_state, sched)

	# grid + lane labels
	for day in range(0, 31):
		var x = _day_x(float(day))
		root.add_child(LineElement.new("grid-%d" % day, {"x1":x,"y1":HEADER_H,"x2":x,"y2":HEADER_H+4.0*LANE_H,"stroke":Color("#e5e7eb"),"stroke_width":1.0}))
	for lane in range(4):
		var y = _lane_y(lane)
		root.add_child(TextElement.new("lane-name-%d" % lane, {"text":LANE_NAMES[lane], "x":4.0,"y":y+4.0,"font_size":10,"fill":Color("#6b7280")}))
		root.add_child(LineElement.new("lane-%d" % lane, {"x1":LABEL_W,"y1":y+LANE_H/2.0,"x2":LABEL_W+30.0*DAY_W,"y2":y+LANE_H/2.0,"stroke":Color("#f3f4f6"),"stroke_width":1.0}))

	# dep arrows
	for d in (p_state.get("deps", []) as Array):
		var dep: Dictionary = d
		var f = str(dep.get("from","")); var t = str(dep.get("to",""))
		if not sched.has(f) or not sched.has(t): continue
		var sf: Dictionary = sched[f]; var st: Dictionary = sched[t]
		var tf: Dictionary = tasks.get(f, {}); var tt: Dictionary = tasks.get(t, {})
		var x1 = _day_x(float(sf["end"])); var y1 = _lane_y(int(tf.get("lane",0)))
		var x2 = _day_x(float(st["start"])); var y2 = _lane_y(int(tt.get("lane",0)))
		root.add_child(LineElement.new("dep-%s-%s" % [f,t], {"x1":x1,"y1":y1,"x2":x2,"y2":y2,"stroke":Color("#9ca3af"),"stroke_width":1.5}))

	# bars
	for id in tasks.keys():
		var task: Dictionary = tasks[id]
		var sid = str(id)
		if not sched.has(sid): continue
		var srec: Dictionary = sched[sid]
		var start = float(srec.get("start",0.0))
		var dur = float(task.get("duration",1.0))
		var lane = int(task.get("lane",0))
		var x = _day_x(start)
		var y = _lane_y(lane) - BAR_H/2.0
		var w = dur * DAY_W
		var g = GroupElement.new("task-" + sid)
		var is_crit = crit.has(sid)
		var fill = Color("#ef4444") if is_crit else Color("#60a5fa")
		var stroke = Color("#b91c1c") if is_crit else Color("#2563eb")
		var bar = RectElement.new("bar-" + sid, {"x":x,"y":y,"width":w,"height":BAR_H,"rx":4.0,"ry":4.0,"fill":fill,"stroke":stroke,"stroke_width":1.0})
		bar.drag_spec_callback = func() -> DragSpec:
			return DragSpecBuilder.vary(p_state.duplicate(true), [["tasks", sid, "lag"]], {"constraint": func(st):
				var out = []
				out.append(float(((st.get("tasks",{}) as Dictionary).get(sid,{}) as Dictionary).get("lag",0.0))) # >=0
				return out
			})
		g.add_child(bar)
		# end handle for duration
		var handle = RectElement.new("end-" + sid, {"x":x+w-6.0,"y":y,"width":6.0,"height":BAR_H,"fill":Color("#1d4ed8")})
		handle.drag_spec_callback = func() -> DragSpec:
			return DragSpecBuilder.vary(p_state.duplicate(true), [["tasks", sid, "duration"]], {"constraint": func(st):
				var out = []
				out.append(float(((st.get("tasks",{}) as Dictionary).get(sid,{}) as Dictionary).get("duration",1.0)) - MIN_DUR)
				return out
			})
		g.add_child(handle)
		g.add_child(TextElement.new("label-" + sid, {"text":str(task.get("name",sid)), "x":x+6.0,"y":y+16.0,"font_size":11,"fill":Color.WHITE}))
		root.add_child(g)

	return root
