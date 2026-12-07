extends Node2D

## Ported from upstream Dragology demo: two-kinds-of-tree.
## Adaptation: manual enumeration replaces amb/produceAmb; layout simplified.

var controller: DragController = null

const BELOW_GAP = 24.0
const MIN_BOX_SIZE = 50.0
const BOX_GAP = 8.0
const BOX_PADDING = 8.0
const GRIP_WIDTH = 16.0
const GRIP_PADDING = 2.0
const LABEL_HEIGHT = 16.0

func _box(id:String,color:String,items:Array=[],items_below:Array=[]) -> Dictionary:
	return {"id":id,"items":items,"itemsBelow":items_below,"color":color}

func _initial() -> Dictionary:
	var colors = ["#c9e4f0","#f5d5d8","#d4edcf","#f5eac9","#e4d4e8","#f5dcc9","#c9f0ed","#e8d4f0"]
	return {"boxes":[
		{
			"id":"root","items":[_box("A",colors[4]),_box("B",colors[5])],
			"itemsBelow":[
				{"id":"left","items":[_box("C",colors[6]),_box("D",colors[7])],"itemsBelow":[],"color":colors[1]},
				{"id":"right","items":[_box("E",colors[4])],"itemsBelow":[
					{"id":"right-child","items":[_box("F",colors[5]),_box("G",colors[6])],"itemsBelow":[],"color":colors[3]}
				],"color":colors[2]},
			],
			"color":colors[0],"x":100.0,"y":20.0
		}
	]}

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _initial()
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if (event as InputEventKey).keycode == KEY_R and controller != null:
		controller.state = _initial()

func _all_boxes(box: Dictionary) -> Array:
	var out = [box]
	for c in box.get("items", []): out.append_array(_all_boxes(c))
	for c in box.get("itemsBelow", []): out.append_array(_all_boxes(c))
	return out

func _all_boxes_state(state: Dictionary) -> Array:
	var out = []
	for b in state.get("boxes", []): out.append_array(_all_boxes(b))
	return out

func _remove_box(node: Dictionary, id: String) -> Dictionary:
	# returns removed box or {} ; mutates node
	for key in ["items","itemsBelow"]:
		var arr: Array = node.get(key, [])
		for i in range(arr.size()):
			if str((arr[i] as Dictionary).get("id","")) == id:
				var removed = arr[i]
				arr.remove_at(i); node[key]=arr; return removed
			var found = _remove_box(arr[i], id)
			if not found.is_empty(): return found
	return {}

func _remove_by_id(state: Dictionary, id: String) -> Dictionary:
	var ns = state.duplicate(true)
	for b in ns.get("boxes", []):
		var found = _remove_box(b, id)
		if not found.is_empty():
			return {"state": ns, "removed": found}
	# top-level
	var boxes = (ns.get("boxes",[]) as Array).duplicate(true)
	for i in range(boxes.size()):
		if str((boxes[i] as Dictionary).get("id","")) == id:
			var removed = boxes[i]; boxes.remove_at(i); ns["boxes"]=boxes
			return {"state": ns, "removed": removed}
	return {}

func _insert_states(state_without: Dictionary, box: Dictionary) -> Array:
	var out = []
	# top-level insert
	var top = state_without.duplicate(true)
	var tboxes = (top.get("boxes",[]) as Array).duplicate(true)
	var btop = box.duplicate(true); btop["x"] = float(box.get("x",0.0)); btop["y"] = float(box.get("y",0.0))
	tboxes.append(btop); top["boxes"]=tboxes
	out.append(top)
	# into any list of any box
	for target in _all_boxes_state(state_without):
		for list_name in ["items","itemsBelow"]:
			var tlist: Array = target.get(list_name, [])
			for ins in range(tlist.size()+1):
				var ns = state_without.duplicate(true)
				# find target by id
				var tgt = _find_box(ns, str(target.get("id","")))
				if tgt.is_empty(): continue
				var arr = (tgt.get(list_name,[]) as Array).duplicate(true)
				var nb = box.duplicate(true)
				nb.erase("x"); nb.erase("y")
				arr.insert(ins, nb)
				tgt[list_name]=arr
				out.append(ns)
	return out

func _find_box(state: Dictionary, id: String) -> Dictionary:
	for b in state.get("boxes", []):
		var f = _find_in_box(b, id)
		if not f.is_empty(): return f
	return {}

func _find_in_box(node: Dictionary, id: String) -> Dictionary:
	if str(node.get("id","")) == id: return node
	for key in ["items","itemsBelow"]:
		for c in node.get(key, []):
			var f = _find_in_box(c, id)
			if not f.is_empty(): return f
	return {}

func _render_box(box: Dictionary, root_state: Dictionary, dragged_id: String) -> Dictionary:
	var children = []
	for child in box.get("items", []): children.append(_render_box(child, root_state, dragged_id))
	var below = []
	for child in box.get("itemsBelow", []): below.append(_render_box(child, root_state, dragged_id))
	var has_items = children.size() > 0
	var content_h = (maxf(MIN_BOX_SIZE, _max_h(children)) + BOX_PADDING*2.0 + LABEL_HEIGHT) if has_items else MIN_BOX_SIZE
	var items_w = 0.0
	for c in children: items_w += float(c["w"])
	if children.size() > 1: items_w += BOX_GAP * (children.size()-1)
	var box_w = (GRIP_WIDTH + GRIP_PADDING + items_w + BOX_PADDING*2.0) if has_items else MIN_BOX_SIZE
	var below_w = 0.0
	for c in below: below_w += float(c["w"])
	if below.size() > 1: below_w += BOX_GAP * (below.size()-1)
	var below_h = 0.0
	for c in below: below_h = maxf(below_h, float(c["h"]))
	var total_w = maxf(box_w, below_w)
	var total_h = content_h + (BELOW_GAP + below_h if below.size() > 0 else 0.0)
	var box_x = (total_w - box_w) / 2.0
	var below_x = (total_w - below_w) / 2.0

	var g = GroupElement.new(str(box.get("id","box")))
	var is_dragged = str(box.get("id","")) == dragged_id
	g.props["dragologyZIndex"] = 1 if is_dragged else 0
	var boxg = GroupElement.new("box-" + str(box.get("id","")))
	boxg.transform = Transform2D(0, Vector2(box_x,0))
	boxg.add_child(RectElement.new("bg-"+str(box.get("id","")), {"x":0.0,"y":0.0,"width":box_w,"height":content_h,"fill":Color(str(box.get("color","#ddd"))),"stroke":Color("#aaaaaa"),"stroke_width":1.5,"rx":6.0,"ry":6.0}))
	boxg.add_child(TextElement.new("lbl-"+str(box.get("id","")), {"text":str(box.get("id","")),"x":4.0,"y":LABEL_HEIGHT-3.0,"font_size":11,"fill":Color("#666666")}))
	if has_items:
		for i in range(3):
			for j in range(2):
				boxg.add_child(CircleElement.new("gr-%s-%d-%d"%[box.get("id",""),i,j],{"cx":GRIP_WIDTH/2.0+8.0*j,"cy":content_h/2.0+(i-1)*8.0,"r":1.5,"fill":Color("#333333")}))
	var xoff = GRIP_WIDTH + GRIP_PADDING + BOX_PADDING
	for c in children:
		var cg: DragElement = c["elem"]
		cg.transform = Transform2D(0, Vector2(xoff, LABEL_HEIGHT + BOX_PADDING))
		boxg.add_child(cg)
		xoff += float(c["w"]) + BOX_GAP
	g.add_child(boxg)

	var bx = 0.0
	for c in below:
		var child_center = below_x + bx + float(c["w"]) / 2.0
		g.add_child(LineElement.new("line-%s-%s"%[box.get("id",""),c["id"]], {"x1":total_w/2.0,"y1":content_h,"x2":child_center,"y2":content_h+BELOW_GAP,"stroke":Color("#aaaaaa"),"stroke_width":1.5}))
		var cg2: DragElement = c["elem"]
		cg2.transform = Transform2D(0, Vector2(below_x + bx, content_h + BELOW_GAP))
		g.add_child(cg2)
		bx += float(c["w"]) + BOX_GAP

	g.drag_spec_callback = func() -> DragSpec:
		var res = _remove_by_id(root_state, str(box.get("id","")))
		if res.is_empty():
			return DragSpecBuilder.fixed(root_state)
		var without: Dictionary = res["state"]
		var removed: Dictionary = res["removed"]
		var states_with = _insert_states(without, removed)
		if states_with.is_empty():
			return DragSpecBuilder.fixed(root_state)
		var specs = []
		for s in states_with:
			specs.append(DragSpecBuilder.fixed(s))
		# when far create top-level floating box at original pos? use vary for new top box state
		var new_top = without.duplicate(true)
		var tboxes = (new_top.get("boxes",[]) as Array).duplicate(true)
		var nb = removed.duplicate(true)
		nb["x"] = 0.0; nb["y"] = 0.0
		tboxes.append(nb); new_top["boxes"]=tboxes
		return DragSpecBuilder.closest(specs).with_floating().when_far(DragSpecBuilder.vary(new_top, [["boxes", tboxes.size()-1, "x"], ["boxes", tboxes.size()-1, "y"]]))
	return {"elem": g, "w": total_w, "h": total_h, "id": str(box.get("id",""))}

func _max_h(children: Array) -> float:
	var m = MIN_BOX_SIZE
	for c in children: m = maxf(m, float(c["h"]))
	return m

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("two-kinds-root")
	root.add_child(TextElement.new("hint", {"text":"drag boxes to reparent/reorder (R=reset)", "x":10.0,"y":12.0,"font_size":11,"fill":Color("#6b7280")}))
	for i in range((p_state.get("boxes",[]) as Array).size()):
		var box: Dictionary = p_state["boxes"][i]
		var r = _render_box(box, p_state, p_dragged_id)
		var g: DragElement = r["elem"]
		g.transform = Transform2D(0, Vector2(float(box.get("x",0.0)), float(box.get("y",0.0))))
		root.add_child(g)
	return root
