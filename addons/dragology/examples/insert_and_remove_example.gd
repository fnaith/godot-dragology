extends Node2D

## Ported from upstream Dragology demo: insert-and-remove.

var controller: DragController = null

const TILE_SIZE = 50.0
const STORE_LABELS = ["??", "??", "??"]
var _next_id = 100

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {
		"items": [
			{"id": "A", "label": "??"},
			{"id": "B", "label": "??"},
			{"id": "C", "label": "??"},
		]
	}
	controller.draggable = _render_draggable
	add_child(controller)

func _new_id() -> String:
	_next_id += 1
	return "n%d" % _next_id

func _insert_states(p_state: Dictionary, p_tile: Dictionary) -> Array:
	var out = []
	var items: Array = p_state.get("items", [])
	for i in range(items.size() + 1):
		var ns = p_state.duplicate(true)
		var arr = (ns.get("items", []) as Array).duplicate(true)
		arr.insert(i, p_tile.duplicate(true))
		ns["items"] = arr
		out.append(ns)
	return out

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

func _drop_into_list_and_trash(p_state: Dictionary, p_tile: Dictionary) -> DragSpec:
	var rearrange = []
	for s in _insert_states(p_state, p_tile):
		rearrange.append(DragSpecBuilder.fixed(s))
	return DragSpecBuilder.closest([
		DragSpecBuilder.closest(rearrange).with_floating(),
		DragSpecBuilder.drop_target("delete-bin", p_state),
	])

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var items: Array = p_state.get("items", [])
	var toolbar_w = STORE_LABELS.size() * TILE_SIZE + 20.0
	var toolbar_h = TILE_SIZE + 10.0

	root.add_child(RectElement.new("toolbar-bg", {
		"x": -5.0, "y": -5.0, "width": toolbar_w, "height": toolbar_h,
		"fill": Color("#f5f5f5"), "stroke": Color("#cccccc"), "stroke_width": 1.0, "rx": 4.0, "ry": 4.0,
	}))

	for i in range(STORE_LABELS.size()):
		var label = STORE_LABELS[i]
		var tile = _draw_tile("tile-store-%d" % i, label)
		tile.transform = Transform2D(0, Vector2(5 + i * TILE_SIZE, 0))
		tile.drag_spec_callback = func() -> DragSpec:
			var new_id = _new_id()
			var new_tile = {"id": new_id, "label": label}
			var new_items = items.duplicate(true)
			new_items.append(new_tile)
			var new_state = {"items": new_items}
			return DragSpecBuilder.switch_to_state_and_follow(
				new_state,
				"tile-" + new_id,
				_drop_into_list_and_trash(p_state, new_tile).when_far(DragSpecBuilder.fixed(p_state).with_floating())
			)
		root.add_child(tile)

	for idx in range(items.size()):
		var item: Dictionary = items[idx]
		var tile_id = "tile-" + str(item.get("id", idx))
		var tile = _draw_tile(tile_id, str(item.get("label", "?")))
		tile.transform = Transform2D(0, Vector2(idx * TILE_SIZE, toolbar_h + 10.0))
		tile.drag_spec_callback = func() -> DragSpec:
			var without = p_state.duplicate(true)
			var witems = (without.get("items", []) as Array).duplicate(true)
			witems.remove_at(idx)
			without["items"] = witems
			return _drop_into_list_and_trash(without, item).when_far(DragSpecBuilder.fixed(p_state).with_floating())
		root.add_child(tile)

	var bin = GroupElement.new("delete-bin")
	bin.transform = Transform2D(0, Vector2(230, 0))
	bin.add_child(RectElement.new("bin-bg", {
		"x": 0.0, "y": 0.0, "width": TILE_SIZE, "height": TILE_SIZE,
		"fill": Color("#ffeeee"), "stroke": Color("#999999"), "stroke_width": 2.0, "rx": 4.0, "ry": 4.0,
	}))
	bin.add_child(TextElement.new("bin-label", {
		"text": "X", "x": TILE_SIZE / 2.0, "y": TILE_SIZE / 2.0 + 8.0,
		"font_size": 24, "fill": Color("#aa3333"), "text_anchor": "middle",
	}))
	root.add_child(bin)
	return root
