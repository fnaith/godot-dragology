extends Node2D

func _ready() -> void:
	print("=== Dragology Examples Test ===")
	var scenes = [
		"res://addons/dragology/examples/switch_example.tscn",
		"res://addons/dragology/examples/three_way_switch_example.tscn",
		"res://addons/dragology/examples/reorderable_list_example.tscn",
		"res://addons/dragology/examples/slider_example.tscn",
		"res://addons/dragology/examples/rotary_dial_example.tscn",
		"res://addons/dragology/examples/timeline_example.tscn",
		"res://addons/dragology/examples/mini_inventory_example.tscn",
		"res://addons/dragology/examples/card_hand_manager_example.tscn",
		"res://addons/dragology/examples/embedding_showcase_example.tscn",
		"res://addons/dragology/examples/card_piles_example.tscn",
		"res://addons/dragology/examples/lists_in_lists_example.tscn",
		"res://addons/dragology/examples/nodes_and_noodles_example.tscn",
		"res://addons/dragology/examples/tactile_tessellations_example.tscn",
		"res://addons/dragology/examples/perf_stress_example.tscn",
	]
	var passed = 0
	for scene_path in scenes:
		var res = load(scene_path)
		if res:
			var instance = res.instantiate()
			if instance:
				print("  OK: %s" % scene_path.get_file())
				instance.queue_free()
				passed += 1
			else:
				print("  FAIL: could not instantiate %s" % scene_path)
		else:
			print("  FAIL: could not load %s" % scene_path)
	print("=== %d/%d Examples Loaded ===" % [passed, scenes.size()])
