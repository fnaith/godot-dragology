extends Node2D

## Ported from upstream Dragology demo: insert-and-remove-original.

var controller: DragController = null

const TILE_SIZE = 50.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {
		"store": [
			{"key": "D", "label": "??"},
			{"key": "E", "label": "??"},
			{"key": "F", "label": "??"},
		],
		"items": [
			{"key": "A", "label": "??"},
			{"key": "B", "label": "??"},
			{"key": "C", "label": "??"},
		],
	}
	controller.draggable = _render_draggable
	add_child(controller)

func _draw_tile(p_id: String, p_label: String) -> DragElement:
	var g = GroupElement.new(p_id)
	g.add_child(RectElement.new("bg-" + p_id, {
		"x": 0.0, "y": 0.0, "width": TILE_SIZE, "height": TILE_SIZE,
		"fill": Color.WHITE, "stroke": Color.BLACK, "stroke_width": 2.0,
	}))
	g.add_child(TextElement.new("tx-" + p_id, {
		"text": p_label, "x": TILE_SIZE / 2.0, "y": TILE_SIZE / 2.0 + 6.0,
		"font_size": 20, "fill": Color.BLACK, "text_anchor": "middle",
	}))
	return g

func _rearrange_specs(p_state_without: Dictionary, p_item: Dictionary) -> Array:
	var out = []
	var items: Array = p_state_without.get("items", [])
	for i in range(items.size() + 1):
		var ns = p_state_without.duplicate(true)
		var arr = (ns.get("items", []) as Array).duplicate(true)
		arr.insert(i, p_item.duplicate(true))
		ns["items"] = arr
		out.append(DragSpecBuilder.fixed(ns))
	return out

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var store: Array = p_state.get("store", [])
	var items: Array = p_state.get("items", [])
	var toolbar_w = store.size() * TILE_SIZE + 20.0
	var toolbar_h = TILE_SIZE + 10.0

	root.add_child(RectElement.new("toolbar-bg", {
		"x": -5.0, "y": -5.0, "width": toolbar_w, "height": toolbar_h,
		"fill": Color("#f5f5f5"), "stroke": Color("#cccccc"), "stroke_width": 1.0, "rx": 4.0, "ry": 4.0,
	}))

	for idx in range(store.size()):
		var tile: Dictionary = store[idx]
		var g = _draw_tile("tile-" + str(tile.get("key","s"+str(idx))), str(tile.get("label","?")))
		g.transform = Transform2D(0, Vector2(5 + idx * TILE_SIZE, 0))
		g.drag_spec_callback = func() -> DragSpec:
			var state_without = p_state.duplicate(true)
			var sstore = (state_without.get("store", []) as Array).duplicate(true)
			var st: Dictionary = (sstore[idx] as Dictionary).duplicate(true)
			st["key"] = str(st.get("key", "")) + "-1"
			sstore[idx] = st
			state_without["store"] = sstore
			return DragSpecBuilder.closest(_rearrange_specs(state_without, tile)).when_far(DragSpecBuilder.fixed(state_without)).with_floating()
		root.add_child(g)

	for idx in range(items.size()):
		var tile: Dictionary = items[idx]
		var g = _draw_tile("tile-" + str(tile.get("key","i"+str(idx))), str(tile.get("label","?")))
		g.transform = Transform2D(0, Vector2(idx * TILE_SIZE, toolbar_h + 10.0))
		g.drag_spec_callback = func() -> DragSpec:
			var state_without = p_state.duplicate(true)
			var witems = (state_without.get("items", []) as Array).duplicate(true)
			witems.remove_at(idx)
			state_without["items"] = witems

			var delete_state = state_without.duplicate(true)
			delete_state["deleted"] = tile.duplicate(true)
			var post_delete = delete_state.duplicate(true)
			post_delete.erase("deleted")

			var specs = [DragSpecBuilder.closest(_rearrange_specs(state_without, tile))]
			specs.append(DragSpecBuilder.fixed(delete_state).on_drop(func(_s): return post_delete))
			return DragSpecBuilder.closest(specs).when_far(DragSpecBuilder.fixed(state_without)).with_floating()
		root.add_child(g)

	# Deleted bin visual (state.deleted not rendered specially except absence)
	var bin = GroupElement.new("delete-bin")
	bin.transform = Transform2D(0, Vector2(230, 0))
	bin.add_child(RectElement.new("bin-bg", {
		"x": 0.0, "y": 0.0, "width": TILE_SIZE, "height": TILE_SIZE,
		"fill": Color("#fee"), "stroke": Color("#999999"), "stroke_width": 2.0, "rx": 4.0, "ry": 4.0,
	}))
	bin.add_child(TextElement.new("bin-label", {
		"text": "X", "x": TILE_SIZE / 2.0, "y": TILE_SIZE / 2.0 + 8.0,
		"font_size": 24, "fill": Color("#aa3333"), "text_anchor": "middle",
	}))
	root.add_child(bin)
	return root
