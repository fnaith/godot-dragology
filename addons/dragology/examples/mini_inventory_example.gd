extends Node2D

var controller: DragController = null

const SLOT_POS = [Vector2(80, 220), Vector2(200, 220), Vector2(320, 220)]
const SLOT_SIZE = Vector2(72, 72)
const ITEM_SIZE = Vector2(56, 56)
const COLORS = [Color("#ef4444"), Color("#22c55e"), Color("#3b82f6")]

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {
		"items": [
			{"id": "i0", "home": Vector2(88, 80), "slot": -1, "color": 0},
			{"id": "i1", "home": Vector2(208, 80), "slot": -1, "color": 1},
			{"id": "i2", "home": Vector2(328, 80), "slot": -1, "color": 2},
		],
		"slots": [-1, -1, -1],
	}
	controller.draggable = _render_draggable
	add_child(controller)

func _item_pos(item: Dictionary) -> Vector2:
	var slot = int(item.get("slot", -1))
	if slot >= 0:
		return SLOT_POS[slot] + (SLOT_SIZE - ITEM_SIZE) / 2.0
	return item.get("home", Vector2.ZERO)

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	# Determine dragged item for slot hints
	var dragged_item: Dictionary = {}
	for it in p_state.get("items", []):
		if str(it.get("id", "")) == str(p_dragged_id):
			dragged_item = it
			break
	var dragging = not dragged_item.is_empty()
	var dragged_color = int(dragged_item.get("color", -1))
	var dragged_index = -1
	for i in range(p_state.get("items", []).size()):
		if str(p_state["items"][i].get("id", "")) == str(p_dragged_id):
			dragged_index = i
			break

	# slots
	for i in range(SLOT_POS.size()):
		var fill = Color("#111827")
		var stroke = Color("#9ca3af")
		var sw = 2.0
		if dragging:
			var slot_owner = int(p_state["slots"][i])
			var occupied_by_other = slot_owner != -1 and slot_owner != dragged_index
			var is_match = i == dragged_color and not occupied_by_other
			if is_match:
				fill = Color("#064e3b")
				stroke = Color("#22c55e")
				sw = 3.0
			else:
				fill = Color("#3f1d1d")
				stroke = Color("#ef4444")
				sw = 3.0
		var slot = RectElement.new("slot_%d" % i, {
			"x": SLOT_POS[i].x, "y": SLOT_POS[i].y,
			"width": SLOT_SIZE.x, "height": SLOT_SIZE.y,
			"fill": fill, "stroke": stroke, "stroke_width": sw,
		})
		root.add_child(slot)
	# items
	for i in range(p_state["items"].size()):
		var item = p_state["items"][i]
		var pos = _item_pos(item)
		var color_idx = int(item.get("color", i))
		var rect = RectElement.new(str(item["id"]), {
			"x": 0, "y": 0, "width": ITEM_SIZE.x, "height": ITEM_SIZE.y,
			"fill": COLORS[color_idx], "stroke": Color.WHITE, "stroke_width": 2.0,
		})
		rect.transform = Transform2D(0, pos)
		var item_id = str(item["id"])
		rect.drag_spec_callback = func() -> DragSpec:
			var base = p_state.duplicate(true)
			var candidates: Array = []

			var home_state = base.duplicate(true)
			home_state["items"] = base["items"].duplicate(true)
			home_state["slots"] = base["slots"].duplicate()
			for j in range(home_state["items"].size()):
				home_state["items"][j] = base["items"][j].duplicate(true)
				if str(home_state["items"][j]["id"]) == item_id:
					var prev_slot = int(home_state["items"][j].get("slot", -1))
					if prev_slot >= 0:
						home_state["slots"][prev_slot] = -1
					home_state["items"][j]["slot"] = -1

			# Home/original position candidate
			candidates.append(DragSpecBuilder.fixed(home_state.duplicate(true)))

			# Slot candidates: valid -> commit slot, invalid -> preview slot but drop back home
			for si in range(SLOT_POS.size()):
				var s = base.duplicate(true)
				s["items"] = base["items"].duplicate(true)
				s["slots"] = base["slots"].duplicate()
				for j in range(s["items"].size()):
					s["items"][j] = base["items"][j].duplicate(true)
					if j != i and int(s["items"][j].get("slot", -1)) == si:
						s["items"][j]["slot"] = -1
				var prev = int(s["items"][i].get("slot", -1))
				if prev >= 0:
					s["slots"][prev] = -1
				s["items"][i]["slot"] = si
				s["slots"][si] = i

				var slot_owner = int(base["slots"][si])
				var occupied_by_other = slot_owner != -1 and slot_owner != i
				var is_valid = (si == color_idx and not occupied_by_other)
				var spec = DragSpecBuilder.fixed(s)
				if not is_valid:
					var hs = home_state.duplicate(true)
					spec = spec.on_drop(func(_st): return hs)
				candidates.append(spec)

			return DragSpecBuilder.closest(candidates).with_floating()
		root.add_child(rect)
	return root
