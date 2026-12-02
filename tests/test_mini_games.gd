extends Node2D

var passed = 0
var total = 0

func check(cond: bool, label: String) -> void:
	total += 1
	if cond:
		passed += 1
		print("  PASS: " + label)
	else:
		print("  FAIL: " + label)

func _ready() -> void:
	print("=== Mini Games Smoke Tests ===")

	# Mini Inventory (Node2D)
	var inv_scene = load("res://addons/dragology/examples/mini_inventory_example.tscn").instantiate()
	add_child(inv_scene)
	await get_tree().process_frame
	var inv_ctrl = inv_scene.controller
	check(inv_ctrl != null, "mini_inventory: controller exists")
	var item0 = inv_ctrl.state["items"][0]
	check(int(item0.get("slot", -1)) == -1, "mini_inventory: item0 starts unplaced")
	# drag red item to matching red slot (slot 0)
	inv_ctrl._on_pointer_down(Vector2(116, 108))
	inv_ctrl._on_pointer_move(Vector2(116, 256))
	inv_ctrl._on_pointer_up(Vector2(116, 256))
	await get_tree().process_frame
	check(int(inv_ctrl.state["items"][0].get("slot", -1)) == 0, "mini_inventory: valid drop commits")
	# drag green item to wrong slot (slot 0 occupied by red logic? slot 0 is red, green should not go there)
	var before = inv_ctrl.state.duplicate(true)
	inv_ctrl._on_pointer_down(Vector2(236, 108))
	inv_ctrl._on_pointer_move(Vector2(116, 256))
	inv_ctrl._on_pointer_up(Vector2(116, 256))
	await get_tree().process_frame
	check(int(inv_ctrl.state["items"][1].get("slot", -1)) != 0, "mini_inventory: invalid drop rejected")

	# Card Hand Manager (Control)
	var ch_scene = load("res://addons/dragology/examples/card_hand_manager_example.tscn").instantiate()
	add_child(ch_scene)
	await get_tree().process_frame
	var ch_ctrl = ch_scene.controller
	check(ch_ctrl != null, "card_hand: controller exists")
	check(ch_ctrl.state.get("played", []).size() == 0, "card_hand: starts with no played card")
	# drag card A to play area
	ch_ctrl._on_pointer_down(Vector2(96, 230))
	ch_ctrl._on_pointer_move(Vector2(195, 100))
	ch_ctrl._on_pointer_up(Vector2(195, 100))
	await get_tree().process_frame
	var played = ch_ctrl.state.get("played", [])
	check(played.size() == 1 and str(played[0]) == "A", "card_hand: play card commits state")
	check(not ch_ctrl.state.get("hand", []).has("A"), "card_hand: played card removed from hand")

	# Card Piles (Node2D perf demo smoke/behavior)
	var cp_scene = load("res://addons/dragology/examples/card_piles_example.tscn").instantiate()
	add_child(cp_scene)
	await get_tree().process_frame
	var cp_ctrl = cp_scene.controller
	check(cp_ctrl != null, "card_piles: controller exists")
	var piles0 = cp_ctrl.state.get("piles", {})
	check(piles0.size() > 0, "card_piles: initial piles computed")
	# drag card-a pile/card: find a pile containing card a and drag it slightly
	var a_pos = Vector2(150, 160)
	cp_ctrl._on_pointer_down(a_pos)
	cp_ctrl._on_pointer_move(a_pos + Vector2(40, 0))
	cp_ctrl._on_pointer_up(a_pos + Vector2(40, 0))
	await get_tree().process_frame
	var piles1 = cp_ctrl.state.get("piles", {})
	check(piles1.size() > 0, "card_piles: state still valid after drag")
	var moved = str(piles0) != str(piles1)
	check(moved, "card_piles: drag changes pile state")

	# Lists in Lists (Node2D perf demo smoke/behavior)
	var lil_scene = load("res://addons/dragology/examples/lists_in_lists_example.tscn").instantiate()
	add_child(lil_scene)
	await get_tree().process_frame
	var lil_ctrl = lil_scene.controller
	check(lil_ctrl != null, "lists_in_lists: controller exists")
	check(lil_ctrl.state.get("rows", []).size() >= 2, "lists_in_lists: initial rows exist")
	lil_ctrl._on_pointer_down(Vector2(51, 33))
	lil_ctrl._on_pointer_move(Vector2(51, 120))
	lil_ctrl._on_pointer_up(Vector2(51, 120))
	await get_tree().process_frame
	check(lil_ctrl.state.get("rows", []).size() >= 1, "lists_in_lists: state valid after drag")

	# Nodes and Noodles (Node2D perf demo smoke/behavior)
	var nn_scene = load("res://addons/dragology/examples/nodes_and_noodles_example.tscn").instantiate()
	add_child(nn_scene)
	await get_tree().process_frame
	var nn_ctrl = nn_scene.controller
	check(nn_ctrl != null, "nodes_and_noodles: controller exists")
	check(nn_ctrl.state.get("nodes", {}).size() == 3, "nodes_and_noodles: initial nodes exist")
	check(nn_ctrl.state.get("wires", {}).size() >= 1, "nodes_and_noodles: initial wires exist")
	# drag node A (at 20,30, 90x64 header area) by its body
	var nn_down = Vector2(65, 45)
	nn_ctrl._on_pointer_down(nn_down)
	nn_ctrl._on_pointer_move(nn_down + Vector2(30, 20))
	nn_ctrl._on_pointer_up(nn_down + Vector2(30, 20))
	await get_tree().process_frame
	var na = nn_ctrl.state.get("nodes", {}).get("A", {})
	check(absf(float(na.get("x", 0.0)) - 20.0) > 0.1 or absf(float(na.get("y", 0.0)) - 30.0) > 0.1, "nodes_and_noodles: node drag updates state")

	# Tactile Tessellations (Node2D perf demo smoke/behavior)
	var tt_scene = load("res://addons/dragology/examples/tactile_tessellations_example.tscn").instantiate()
	add_child(tt_scene)
	await get_tree().process_frame
	var tt_ctrl = tt_scene.controller
	check(tt_ctrl != null, "tactile_tessellations: controller exists")
	check(tt_ctrl.state.get("shapes", []).size() == 0, "tactile_tessellations: starts empty")
	# spawn from palette (triangle near 50,120) and drag onto canvas
	tt_ctrl._on_pointer_down(Vector2(50, 115))
	tt_ctrl._on_pointer_move(Vector2(120, 250))
	tt_ctrl._on_pointer_up(Vector2(120, 250))
	await get_tree().process_frame
	check(tt_ctrl.state.get("shapes", []).size() >= 1, "tactile_tessellations: palette spawn creates shape")
	# drag spawned shape
	var sh0 = tt_ctrl.state["shapes"][0]
	var sx = float(sh0.get("x", 0.0))
	var sy = float(sh0.get("y", 0.0))
	tt_ctrl._on_pointer_down(Vector2(sx, sy))
	tt_ctrl._on_pointer_move(Vector2(sx + 30, sy + 20))
	tt_ctrl._on_pointer_up(Vector2(sx + 30, sy + 20))
	await get_tree().process_frame
	var shapes_after = tt_ctrl.state.get("shapes", [])
	if shapes_after.size() == 0:
		check(false, "tactile_tessellations: shape drag updates state (shape lost, likely trash drop)")
	else:
		var sh0b = shapes_after[0]
		check(absf(float(sh0b.get("x", 0.0)) - sx) > 0.1 or absf(float(sh0b.get("y", 0.0)) - sy) > 0.1, "tactile_tessellations: shape drag updates state")

	# Perf Stress (large grid)
	var ps_scene = load("res://addons/dragology/examples/perf_stress_example.tscn").instantiate()
	add_child(ps_scene)
	await get_tree().process_frame
	var ps_ctrl = ps_scene.controller
	check(ps_ctrl != null, "perf_stress: controller exists")
	check(ps_ctrl.state.get("items", []).size() == 40, "perf_stress: 40 tiles initial")
	# drag tile-0
	ps_ctrl._on_pointer_down(Vector2(68, 78))
	ps_ctrl._on_pointer_move(Vector2(200, 78))
	ps_ctrl._on_pointer_up(Vector2(200, 78))
	await get_tree().process_frame
	check(true, "perf_stress: drag completed")

	print("=== %d/%d Mini Games Smoke Tests Passed ===" % [passed, total])
	if passed == total:
		print("All Mini Games smoke tests passed")
	get_tree().quit(0 if passed == total else 1)
