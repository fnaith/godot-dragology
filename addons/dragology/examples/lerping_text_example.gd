extends Node2D

## Ported from upstream Dragology demo: lerping-text.

var controller: DragController = null

const CORNERS = {
	"A": Vector2(50, 50),
	"B": Vector2(250, 50),
	"C": Vector2(150, 220),
}
const LABEL_OFFSETS = {
	"A": Vector2(-30, -24),
	"B": Vector2(30, -24),
	"C": Vector2(0, 36),
}

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"corner": "A"}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var a = CORNERS["A"]; var b = CORNERS["B"]; var c = CORNERS["C"]
	root.add_child(LineElement.new("e1", {"x1":a.x,"y1":a.y,"x2":b.x,"y2":b.y,"stroke":Color("#cbd5e1"),"stroke_width":2.0}))
	root.add_child(LineElement.new("e2", {"x1":b.x,"y1":b.y,"x2":c.x,"y2":c.y,"stroke":Color("#cbd5e1"),"stroke_width":2.0}))
	root.add_child(LineElement.new("e3", {"x1":c.x,"y1":c.y,"x2":a.x,"y2":a.y,"stroke":Color("#cbd5e1"),"stroke_width":2.0}))
	for k in CORNERS.keys():
		var p: Vector2 = CORNERS[k]
		root.add_child(CircleElement.new("ring-" + k, {"cx":p.x,"cy":p.y,"r":22.0,"fill":Color.TRANSPARENT,"stroke":Color("#cbd5e1"),"stroke_width":1.0}))
		var o: Vector2 = LABEL_OFFSETS[k]
		root.add_child(TextElement.new("label-" + k, {"text":k,"x":p.x+o.x,"y":p.y+o.y,"font_size":16,"fill":Color("#64748b"),"text_anchor":"middle"}))

	var corner = str(p_state.get("corner", "A"))
	var pos = CORNERS.get(corner, CORNERS["A"])
	var mark = GroupElement.new("mark")
	mark.transform = Transform2D(0, pos)
	mark.add_child(CircleElement.new("mark-c", {"cx":0.0,"cy":0.0,"r":18.0,"fill":Color("#3b82f6")}))
	mark.add_child(TextElement.new("mark-t", {"text":corner,"x":0.0,"y":5.0,"font_size":18,"fill":Color.WHITE,"text_anchor":"middle"}))
	mark.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.between([{"corner":"A"},{"corner":"B"},{"corner":"C"}])
	root.add_child(mark)
	return root
