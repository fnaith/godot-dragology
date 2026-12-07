extends Node2D

## Ported/adapted from upstream Dragology demo: git-graph-surgery.
## Adaptation: simplified reparent drag core only (no rehash/gc/cherry-pick/reorder/amend/ghost UI).

var controller: DragController = null

const NODE_R = 10.0
const ROW_H = 44.0
const LANE_W = 34.0
const GRAPH_X = 30.0
const TOP = 30.0
const LANE_COLORS = ["#3b82f6","#22c55e","#f59e0b","#ef4444","#8b5cf6","#14b8a6"]

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _initial_state()
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_R and controller != null:
		controller.state = _initial_state()

func _commit(id:String, parent, message:String, seq:int) -> Dictionary:
	return {"id":id,"parent":parent,"message":message,"seq":seq,"hash":str(hash(id+message+str(seq)))}

func _initial_state() -> Dictionary:
	var commits = {}
	var arr = [
		_commit("c1", null, "init", 1),
		_commit("c2", "c1", "add readme", 2),
		_commit("c3", "c2", "feature", 3),
		_commit("c4", "c3", "tests", 4),
		_commit("c5", "c2", "hotfix", 5),
	]
	for c in arr: commits[c["id"]] = c
	return {"commits": commits, "refs": {"main":"c4","hotfix":"c5"}, "nextSeq": 6}

func _children_of(state: Dictionary) -> Dictionary:
	var kids = {}
	for id in (state.get("commits",{}) as Dictionary).keys():
		var c: Dictionary = state["commits"][id]
		var p = c.get("parent", null)
		var key = str(p) if p != null else "__root__"
		if not kids.has(key): kids[key] = []
		(kids[key] as Array).append(c)
	for k in kids.keys():
		(kids[k] as Array).sort_custom(func(a,b): return int(a["seq"]) < int(b["seq"]))
	return kids

func _descendants(state: Dictionary, x: String) -> Array:
	var kids = _children_of(state)
	var out = []
	var q = [x]
	while q.size() > 0:
		var id = str(q.pop_front())
		out.append(id)
		for k in kids.get(id, []):
			q.append(str((k as Dictionary)["id"]))
	return out

func _layout(state: Dictionary) -> Dictionary:
	var kids = _children_of(state)
	var pos = {}
	var roots = kids.get("__root__", [])
	var lane = 0
	for r0 in roots:
		# iterative DFS: stack of [node, lane]
		var stack = [[r0, lane]]
		while stack.size() > 0:
			var item = stack.pop_back()
			var node: Dictionary = item[0]
			var ln = int(item[1])
			var id = str(node["id"])
			if pos.has(id):
				continue
			pos[id] = {"row": int(node["seq"]) - 1, "lane": ln}
			var ch = kids.get(id, [])
			# push in reverse so first child is processed first
			for i in range(ch.size() - 1, -1, -1):
				stack.append([ch[i], ln + i])
		lane += 1
	return pos

func _node_x(lane: int) -> float: return GRAPH_X + float(lane) * LANE_W
func _row_y(row: int) -> float: return TOP + float(row) * ROW_H

func _reparent(state: Dictionary, x: String, new_parent: String) -> Dictionary:
	var ns = state.duplicate(true)
	var commits = (ns.get("commits", {}) as Dictionary).duplicate(true)
	for k in commits.keys(): commits[k] = (commits[k] as Dictionary).duplicate(true)
	if commits.has(x):
		(commits[x] as Dictionary)["parent"] = new_parent
	ns["commits"] = commits
	return ns

func _reparent_to_null(state: Dictionary, x: String) -> Dictionary:
	var ns = state.duplicate(true)
	var commits = (ns.get("commits", {}) as Dictionary).duplicate(true)
	for k in commits.keys(): commits[k] = (commits[k] as Dictionary).duplicate(true)
	if commits.has(x):
		(commits[x] as Dictionary)["parent"] = null
	ns["commits"] = commits
	return ns

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("hint", {"text":'drag commit to reparent (simplified core)',"x":10.0,"y":16.0,"font_size":11,"fill":Color("#6b7280")}))
	var pos = _layout(p_state)
	var commits: Dictionary = p_state.get("commits", {})
	var refs: Dictionary = p_state.get("refs", {})

	# edges
	for id in commits.keys():
		var c: Dictionary = commits[id]
		var p = c.get("parent", null)
		if p == null: continue
		if not pos.has(str(id)) or not pos.has(str(p)): continue
		var me: Dictionary = pos[str(id)]
		var pp: Dictionary = pos[str(p)]
		var cx = _node_x(int(me["lane"])); var cy = _row_y(int(me["row"]))
		var px = _node_x(int(pp["lane"])); var py = _row_y(int(pp["row"]))
		var color = Color(LANE_COLORS[int(me["lane"]) % LANE_COLORS.size()])
		root.add_child(LineElement.new("edge-%s" % str(id), {"x1":cx,"y1":cy,"x2":cx,"y2":py+ROW_H,"stroke":color,"stroke_width":2.0}))
		root.add_child(LineElement.new("edge2-%s" % str(id), {"x1":cx,"y1":py+ROW_H,"x2":px,"y2":py,"stroke":color,"stroke_width":2.0}))

	# commits
	for id in commits.keys():
		var c: Dictionary = commits[id]
		if not pos.has(str(id)): continue
		var p: Dictionary = pos[str(id)]
		var x = _node_x(int(p["lane"])); var y = _row_y(int(p["row"]))
		var color = Color(LANE_COLORS[int(p["lane"]) % LANE_COLORS.size()])
		var g = GroupElement.new("commit-" + str(id))
		g.transform = Transform2D(0, Vector2(x,y))
		g.props["dragologyZIndex"] = 2 if p_dragged_id == ("commit-" + str(id)) else 1
		g.add_child(CircleElement.new("dot-" + str(id), {"cx":0.0,"cy":0.0,"r":NODE_R,"fill":color,"stroke":color,"stroke_width":2.0}))
		g.add_child(TextElement.new("msg-" + str(id), {"text":str(c.get("message","")),"x":18.0,"y":4.0,"font_size":12,"fill":Color("#374151")}))
		# refs
		var rx = 120.0
		for rname in refs.keys():
			if str(refs[rname]) == str(id):
				g.add_child(RectElement.new("refbg-%s-%s" % [id,rname], {"x":rx,"y":-10.0,"width":maxf(30.0, float(str(rname).length())*7.0),"height":18.0,"rx":4.0,"ry":4.0,"fill":Color("#e5e7eb")}))
				g.add_child(TextElement.new("ref-%s-%s" % [id,rname], {"text":str(rname),"x":rx+4.0,"y":3.0,"font_size":10,"fill":Color("#111827")}))
				rx += maxf(36.0, float(str(rname).length())*7.0 + 8.0)
		var cid = str(id)
		g.drag_spec_callback = func() -> DragSpec:
			var base = p_state.duplicate(true)
			var subtree = _descendants(base, cid)
			var in_sub = {}
			for s in subtree: in_sub[str(s)] = true
			var specs = [DragSpecBuilder.fixed(base)]
			# allow reparent to any non-subtree commit
			for tid in (base.get("commits",{}) as Dictionary).keys():
				if in_sub.has(str(tid)) or str(tid) == str((base["commits"][cid] as Dictionary).get("parent", null)):
					continue
				specs.append(DragSpecBuilder.fixed(_reparent(base, cid, str(tid))))
			# allow making root (detach)
			if (base["commits"][cid] as Dictionary).get("parent", null) != null:
				specs.append(DragSpecBuilder.fixed(_reparent_to_null(base, cid)))
			return DragSpecBuilder.closest(specs, {"stickiness": 4.0}).with_floating({"ghost": {"opacity": 0.3}}).when_far(DragSpecBuilder.fixed(base))
		root.add_child(g)
	return root
