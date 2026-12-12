extends Control

var controller: ControlDragController = null

const CARD_SIZE = Vector2(72, 100)
const HAND_CENTER = Vector2(195, 230)
const HAND_SPAN_X = 140.0
const HAND_ARC_Y = 18.0
const HAND_ANGLE_DEG = 12.0
const PLAY_POS = Vector2(150, 40)
const PLAY_SIZE = Vector2(90, 120)

func _ready() -> void:
	controller = ControlDragController.new()
	controller.position = Vector2.ZERO
	controller.set_deferred("size", Vector2(420, 320))
	controller.initial_state = {
		"hand": ["A", "B", "C"],
		"played": [],
	}
	controller.draggable = _render_draggable
	add_child(controller)

func _hand_t(index: int, count: int) -> float:
	return 0.5 if count <= 1 else float(index) / float(count - 1)

func _hand_pos(index: int, count: int) -> Vector2:
	var t = _hand_t(index, count)
	var x = HAND_CENTER.x - HAND_SPAN_X / 2.0 + t * HAND_SPAN_X
	var y = HAND_CENTER.y + absf(t - 0.5) * HAND_ARC_Y * 2.0
	return Vector2(x, y) - CARD_SIZE / 2.0

func _hand_rot(index: int, count: int) -> float:
	var t = _hand_t(index, count)
	return deg_to_rad((t - 0.5) * 2.0 * HAND_ANGLE_DEG)

func _hand_transform(index: int, count: int) -> Transform2D:
	var pos = _hand_pos(index, count)
	var rot = _hand_rot(index, count)
	var pivot = CARD_SIZE / 2.0
	var basis = Transform2D(rot, Vector2.ZERO)
	return Transform2D(rot, pos + pivot - basis * pivot)

func _render_draggable(p_state: Dictionary, _dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")

	# play area
	var play = RectElement.new("play_area", {
		"x": PLAY_POS.x, "y": PLAY_POS.y, "width": PLAY_SIZE.x, "height": PLAY_SIZE.y,
		"fill": Color("#1f2937"), "stroke": Color("#f59e0b"), "stroke_width": 2.0,
	})
	root.add_child(play)

	# played cards (history stack)
	var played_cards: Array = p_state.get("played", [])
	for pi in range(played_cards.size()):
		var played_name = str(played_cards[pi])
		var ppos = PLAY_POS + Vector2(9, 10) + Vector2(pi * 14, pi * 10)
		var played = RectElement.new("card_%s" % played_name, {
			"x": 0, "y": 0, "width": CARD_SIZE.x, "height": CARD_SIZE.y,
			"fill": Color("#fde68a"), "stroke": Color("#111827"), "stroke_width": 2.0,
		})
		played.transform = Transform2D(0, ppos)
		var played_label = TextElement.new("label_%s" % played_name, {
			"x": CARD_SIZE.x / 2.0, "y": CARD_SIZE.y / 2.0,
			"text": played_name, "font_size": 24, "fill": Color.BLACK,
			"text_anchor": "middle", "dominant_baseline": "central",
		})
		played.add_child(played_label)
		root.add_child(played)

	var hand: Array = p_state.get("hand", [])
	for i in range(hand.size()):
		var card_name = str(hand[i])
		var card = RectElement.new("card_%s" % card_name, {
			"x": 0, "y": 0, "width": CARD_SIZE.x, "height": CARD_SIZE.y,
			"fill": Color("#e5e7eb"), "stroke": Color("#111827"), "stroke_width": 2.0,
		})
		card.transform = _hand_transform(i, hand.size())
		card.drag_spec_callback = func() -> DragSpec:
			var specs: Array = []
			# reorder to any slot
			for slot in range(hand.size()):
				var s = p_state.duplicate(true)
				var new_hand: Array = []
				for c in hand:
					if str(c) != card_name:
						new_hand.append(c)
				if slot > new_hand.size():
					slot = new_hand.size()
				new_hand.insert(slot, card_name)
				s["hand"] = new_hand
				specs.append(DragSpecBuilder.fixed(s))
			# play to play area
			var play_state = p_state.duplicate(true)
			var remaining: Array = []
			for c in hand:
				if str(c) != card_name:
					remaining.append(c)
			play_state["hand"] = remaining
			var played_arr: Array = p_state.get("played", []).duplicate()
			played_arr.append(card_name)
			play_state["played"] = played_arr
			specs.append(DragSpecBuilder.fixed(play_state))
			return DragSpecBuilder.closest(specs).with_floating()

		var label = TextElement.new("label_%s" % card_name, {
			"x": CARD_SIZE.x / 2.0, "y": CARD_SIZE.y / 2.0,
			"text": card_name, "font_size": 24, "fill": Color.BLACK,
			"text_anchor": "middle", "dominant_baseline": "central",
		})
		card.add_child(label)
		root.add_child(card)
	return root
