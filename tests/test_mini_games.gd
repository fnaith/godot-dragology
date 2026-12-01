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

	print("=== %d/%d Mini Games Smoke Tests Passed ===" % [passed, total])
	if passed == total:
		print("All Mini Games smoke tests passed")
	get_tree().quit(0 if passed == total else 1)
