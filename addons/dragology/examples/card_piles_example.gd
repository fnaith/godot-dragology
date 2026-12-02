extends Node2D

## Ported from upstream Dragology demo: card-piles.
## Stress type: overlap recompute, z-index, multi-drag.

var controller: DragController = null

const CARD_W = 70.0
const CARD_H = 100.0
const CARD_RX = 6.0
const PILE_PAD = 12.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _make_initial_state({
		"a": Vector2(120, 120),
		"b": Vector2(165, 150),
		"c": Vector2(320, 110),
		"d": Vector2(360, 140),
		"e": Vector2(220, 300),
		"f": Vector2(400, 300),
	})
	controller.draggable = _render_draggable
	add_child(controller)

func _make_initial_state(cards: Dictionary) -> Dictionary:
	var piles = {}
	for id in cards.keys():
		var pos: Vector2 = cards[id]
		piles[id] = {"x": pos.x, "y": pos.y, "cards": {id: {"dx": 0.0, "dy": 0.0}}}
	return _recompute_piles({"piles": piles})

func _card_pos(pile: Dictionary, card: Dictionary) -> Vector2:
	return Vector2(float(pile.get("x", 0.0)) + float(card.get("dx", 0.0)), float(pile.get("y", 0.0)) + float(card.get("dy", 0.0)))

func _all_cards(state: Dictionary) -> Array:
	var out = []
	var piles: Dictionary = state.get("piles", {})
	for pile_id in piles.keys():
		var pile: Dictionary = piles[pile_id]
		var cards: Dictionary = pile.get("cards", {})
		for card_id in cards.keys():
			out.append({"id": str(card_id), "pile_id": str(pile_id), "pos": _card_pos(pile, cards[card_id])})
	return out

func _cards_overlap(a: Vector2, b: Vector2) -> bool:
	return absf(a.x - b.x) < CARD_W and absf(a.y - b.y) < CARD_H

func _recompute_piles(state: Dictionary) -> Dictionary:
	var cards = _all_cards(state)
	var positions = {}
	var ids = []
	for c in cards:
		var id = str(c["id"])
		ids.append(id)
		positions[id] = c["pos"]

	var parent = {}
	for id in ids:
		parent[id] = id

	var find = func(x: String) -> String:
		while str(parent[x]) != x:
			parent[x] = parent[str(parent[x])]
			x = str(parent[x])
		return x
	var union = func(a: String, b: String) -> void:
		var ra = find.call(a)
		var rb = find.call(b)
		parent[ra] = rb

	for i in range(ids.size()):
		for j in range(i + 1, ids.size()):
			if _cards_overlap(positions[ids[i]], positions[ids[j]]):
				union.call(ids[i], ids[j])

	var groups = {}
	for id in ids:
		var root = find.call(id)
		if not groups.has(root):
			groups[root] = []
		groups[root].append(id)

	var new_piles = {}
	for root in groups.keys():
		var members: Array = groups[root]
		members.sort()
		var pile_id = "-".join(members)
		var cx = 0.0
		var cy = 0.0
		for id in members:
			cx += positions[id].x
			cy += positions[id].y
		cx /= float(members.size())
		cy /= float(members.size())
		var pile_cards = {}
		for id in members:
			pile_cards[id] = {"dx": positions[id].x - cx, "dy": positions[id].y - cy}
		new_piles[pile_id] = {"x": cx, "y": cy, "cards": pile_cards}
	return {"piles": new_piles}

func _pile_bounds(pile: Dictionary) -> Dictionary:
	var positions = []
	var cards: Dictionary = pile.get("cards", {})
	for cid in cards.keys():
		positions.append(_card_pos(pile, cards[cid]))
	var min_x = INF
	var min_y = INF
	var max_x = -INF
	var max_y = -INF
	for p in positions:
		min_x = minf(min_x, p.x)
		min_y = minf(min_y, p.y)
		max_x = maxf(max_x, p.x + CARD_W)
		max_y = maxf(max_y, p.y + CARD_H)
	min_x -= PILE_PAD
	min_y -= PILE_PAD
	max_x += PILE_PAD
	max_y += PILE_PAD
	return {"x": min_x, "y": min_y, "w": max_x - min_x, "h": max_y - min_y}

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var piles: Dictionary = p_state.get("piles", {})

	# Pile backgrounds (only for piles with 2+ cards)
	for pile_id in piles.keys():
		var pile: Dictionary = piles[pile_id]
		var cards: Dictionary = pile.get("cards", {})
		if cards.size() < 2:
			continue
		var bounds = _pile_bounds(pile)
		var is_dragged = p_dragged_id == ("pile-" + str(pile_id))
		var bg = RectElement.new("pile-" + str(pile_id), {
			"x": bounds["x"], "y": bounds["y"], "width": bounds["w"], "height": bounds["h"],
			"rx": 12.0, "ry": 12.0,
			"fill": Color("#d1d5db"), "opacity": 0.7 if is_dragged else 0.4,
		})
		bg.props["dragologyZIndex"] = 0
		bg.drag_spec_callback = func() -> DragSpec:
			var spec = DragSpecBuilder.vary(p_state.duplicate(true), [["piles", str(pile_id), "x"], ["piles", str(pile_id), "y"]])
			spec = spec.during(func(s: Dictionary): return _recompute_piles(s))
			return spec
		root.add_child(bg)

	# Cards
	for pile_id in piles.keys():
		var pile: Dictionary = piles[pile_id]
		var cards: Dictionary = pile.get("cards", {})
		for card_id in cards.keys():
			var card: Dictionary = cards[card_id]
			var pos = _card_pos(pile, card)
			var cid = str(card_id)
			var is_dragged = p_dragged_id == ("card-" + cid)
			var rect = RectElement.new("card-" + cid, {
				"x": pos.x, "y": pos.y, "width": CARD_W, "height": CARD_H,
				"rx": CARD_RX, "ry": CARD_RX,
				"fill": Color.WHITE, "stroke": Color("#9ca3af"), "stroke_width": 1.5,
			})
			rect.props["dragologyZIndex"] = 2 if is_dragged else 1
			rect.drag_spec_callback = func() -> DragSpec:
				var spec = DragSpecBuilder.vary(p_state.duplicate(true), [["piles", str(pile_id), "cards", cid, "dx"], ["piles", str(pile_id), "cards", cid, "dy"]])
				spec = spec.during(func(s: Dictionary): return _recompute_piles(s))
				return spec
			root.add_child(rect)

	return root
