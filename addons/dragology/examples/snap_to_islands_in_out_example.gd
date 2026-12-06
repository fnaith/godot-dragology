extends Node2D

## Ported from upstream Dragology demo: snap-to-islands-in-out.

var controller: DragController = null

const ISLAND = Vector2(100, 100)
const R_SMALL = 10.0
const R_BIG = 20.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"type": "on-island"}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var on_island = str(p_state.get("type","")) == "on-island"
	root.add_child(CircleElement.new("island", {
		"cx": ISLAND.x, "cy": ISLAND.y, "r": R_BIG if on_island else R_SMALL,
		"fill": Color.TRANSPARENT, "stroke": Color("#cccccc"), "stroke_width": 2.0,
	}))
	var dot_pos = ISLAND if on_island else Vector2(float(p_state.get("x",0)), float(p_state.get("y",0)))
	var dot = CircleElement.new("dot", {"cx": 0.0, "cy": 0.0, "r": 10.0, "fill": Color("#4488ff")})
	dot.transform = Transform2D(0, dot_pos)
	dot.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.fixed({"type": "on-island"}).when_far(
			DragSpecBuilder.vary({"type": "floating", "x": dot_pos.x, "y": dot_pos.y}, [["x"], ["y"]]),
			{"gapIn": 40.0, "gapOut": 80.0}
		)
	root.add_child(dot)
	return root
