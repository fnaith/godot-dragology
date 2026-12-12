extends Node2D

## Ported from upstream Dragology demo: perm.

var controller: DragController = null

const TILE_SIZE = 50.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"perm": ["A", "B", "C", "D", "E"]}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var perm: Array = p_state.get("perm", [])
	for idx in range(perm.size()):
		var p = str(perm[idx])
		var is_dragged = p == p_dragged_id
		var g = GroupElement.new(p)
		g.transform = Transform2D(0, Vector2(idx * TILE_SIZE, -10.0 if is_dragged else 0.0))
		g.props["dragologyZIndex"] = 1 if is_dragged else 0
		g.add_child(RectElement.new("bg-" + p, {"x":0.0,"y":0.0,"width":TILE_SIZE,"height":TILE_SIZE,"fill":Color.WHITE,"stroke":Color.BLACK,"stroke_width":2.0}))
		g.add_child(TextElement.new("tx-" + p, {"text":p,"x":TILE_SIZE/2.0,"y":TILE_SIZE/2.0,"font_size":20,"fill":Color.BLACK,"text_anchor":"middle","dominant_baseline":"central"}))
		g.drag_spec_callback = func() -> DragSpec:
			var states = []
			var dragged_idx = perm.find(p)
			for i in range(perm.size()):
				var np = perm.duplicate()
				np.remove_at(dragged_idx)
				np.insert(i, p)
				states.append({"perm": np})
			return DragSpecBuilder.between(states)
		root.add_child(g)
	return root
