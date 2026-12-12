extends Node2D

## Ported from upstream Dragology demo: perm-floating.

var controller: DragController = null

const TILE_SIZE = 50.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"perm": ["A", "B", "C", "D", "E"]}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var perm: Array = p_state.get("perm", [])
	for idx in range(perm.size()):
		var p = str(perm[idx])
		var g = GroupElement.new(p)
		g.transform = Transform2D(0, Vector2(idx * TILE_SIZE, 0))
		g.add_child(RectElement.new("bg-" + p, {"x":0.0,"y":0.0,"width":TILE_SIZE,"height":TILE_SIZE,"fill":Color.WHITE,"stroke":Color.BLACK,"stroke_width":2.0}))
		g.add_child(TextElement.new("tx-" + p, {"text":p,"x":TILE_SIZE/2.0,"y":TILE_SIZE/2.0,"font_size":20,"fill":Color.BLACK,"text_anchor":"middle","dominant_baseline":"central"}))
		g.drag_spec_callback = func() -> DragSpec:
			var state_without = p_state.duplicate(true)
			var wp = (state_without.get("perm", []) as Array).duplicate()
			wp.remove_at(idx)
			state_without["perm"] = wp
			var states_with = []
			for i in range(wp.size() + 1):
				var np = wp.duplicate()
				np.insert(i, p)
				states_with.append({"perm": np})
			var fixed_specs = []
			for s in states_with:
				fixed_specs.append(DragSpecBuilder.fixed(s))
			return DragSpecBuilder.closest(fixed_specs).when_far(DragSpecBuilder.fixed(p_state)).with_floating()
		root.add_child(g)
	return root
