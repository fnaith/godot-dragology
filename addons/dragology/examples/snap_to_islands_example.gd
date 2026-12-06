extends Node2D

## Ported from upstream Dragology demo: snap-to-islands.

var controller: DragController = null

const ISLANDS = {"A": Vector2(100, 150), "B": Vector2(300, 150)}
const R_SMALL = 10.0
const R_BIG = 20.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"type": "on-island", "island": "A"}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	for id in ISLANDS.keys():
		var pos: Vector2 = ISLANDS[id]
		var active = str(p_state.get("type","")) == "on-island" and str(p_state.get("island","")) == id
		var radius = R_BIG if active else R_SMALL
		var g = GroupElement.new("island-" + id)
		g.transform = Transform2D(0, pos)
		g.add_child(CircleElement.new("ring-" + id, {"cx": 0.0, "cy": 0.0, "r": radius, "fill": Color.TRANSPARENT, "stroke": Color("#cccccc"), "stroke_width": 2.0}))
		g.add_child(TextElement.new("label-" + id, {"text": id, "x": 0.0, "y": radius + 16.0, "font_size": 12, "fill": Color("#aaaaaa"), "text_anchor": "middle"}))
		root.add_child(g)

	var dot_pos = ISLANDS.get(str(p_state.get("island","A")), ISLANDS["A"]) if str(p_state.get("type","")) == "on-island" else Vector2(float(p_state.get("x",0)), float(p_state.get("y",0)))
	var dot = CircleElement.new("dot", {"cx": 0.0, "cy": 0.0, "r": 10.0, "fill": Color("#4488ff")})
	dot.transform = Transform2D(0, dot_pos)
	dot.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.closest([
			DragSpecBuilder.fixed({"type": "on-island", "island": "A"}),
			DragSpecBuilder.fixed({"type": "on-island", "island": "B"}),
		]).with_floating().when_far(DragSpecBuilder.vary({"type": "floating", "x": dot_pos.x, "y": dot_pos.y}, [["x"], ["y"]]))
	root.add_child(dot)
	return root
