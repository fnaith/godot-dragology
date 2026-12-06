extends Node2D

## Ported from upstream Dragology demo: lerping-keys.

var controller: DragController = null

const DOT_GAP = 30.0
const NUM_NOTCHES = 8
const TRACK_W = DOT_GAP * (NUM_NOTCHES - 1)
const TRACK_H = 6.0
const KNOB_R = 12.0
const DOT_R = 7.0
const DOT_COLORS = ["#ef4444","#f97316","#eab308","#22c55e","#14b8a6","#3b82f6","#8b5cf6","#ec4899"]

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"value": DOT_GAP * 3.0}
	controller.draggable = _render_draggable
	add_child(controller)

func _dot_positions() -> Array:
	var out = []
	for i in range(NUM_NOTCHES): out.append(float(i) * DOT_GAP)
	return out

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.transform = Transform2D(0, Vector2(30, 40))
	root.add_child(RectElement.new("track", {"x":0.0,"y":-TRACK_H/2.0,"width":TRACK_W,"height":TRACK_H,"rx":TRACK_H/2.0,"ry":TRACK_H/2.0,"fill":Color("#e5e7eb")}))
	for i in range(NUM_NOTCHES):
		var x = float(i) * DOT_GAP
		root.add_child(CircleElement.new("notch-%d" % i, {"cx":x,"cy":0.0,"r":2.0,"fill":Color("#9ca3af")}))

	var knob = CircleElement.new("knob", {"cx":0.0,"cy":0.0,"r":KNOB_R,"fill":Color.WHITE,"stroke":Color("#d1d5db"),"stroke_width":1.5})
	knob.transform = Transform2D(0, Vector2(float(p_state.get("value",0.0)), 0))
	knob.drag_spec_callback = func() -> DragSpec:
		var specs = []
		for x in _dot_positions():
			specs.append(DragSpecBuilder.fixed({"value": x}))
		return DragSpecBuilder.between(specs)
	root.add_child(knob)

	root.add_child(TextElement.new("label-a", {"text":"no dragologyKey","x":-DOT_R,"y":44.0,"font_size":11,"fill":Color("#6b7280")} ))
	var row1 = GroupElement.new("row1")
	row1.transform = Transform2D(0, Vector2(0, 60))
	var visible = []
	for i in range(NUM_NOTCHES):
		var x = float(i) * DOT_GAP
		if x >= float(p_state.get("value",0.0)):
			visible.append({"x":x,"i":i})
	for j in range(visible.size()):
		var item = visible[j]
		# positional ids -> position-based matching
		row1.add_child(CircleElement.new("dot-pos-%d" % j, {"cx":float(item["x"]),"cy":DOT_R,"r":DOT_R,"fill":Color(DOT_COLORS[int(item["i"])] )}))
	root.add_child(row1)

	root.add_child(TextElement.new("label-b", {"text":"with dragologyKey","x":-DOT_R,"y":94.0,"font_size":11,"fill":Color("#6b7280")} ))
	var row2 = GroupElement.new("row2")
	row2.transform = Transform2D(0, Vector2(0, 110))
	for j in range(visible.size()):
		var item = visible[j]
		# stable key/id -> key-based matching
		var c = CircleElement.new("dot-key-%d" % int(item["i"]), {"cx":float(item["x"]),"cy":DOT_R,"r":DOT_R,"fill":Color(DOT_COLORS[int(item["i"])])})
		c.props["dragologyKey"] = "dot-%d" % int(item["i"])
		row2.add_child(c)
	root.add_child(row2)
	return root
