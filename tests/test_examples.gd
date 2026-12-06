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
		"res://addons/dragology/examples/linear_track_example.tscn",
		"res://addons/dragology/examples/angle_example.tscn",
		"res://addons/dragology/examples/stretchy_xy_example.tscn",
		"res://addons/dragology/examples/stretchy_rot_example.tscn",
		"res://addons/dragology/examples/between_with_vary_example.tscn",
		"res://addons/dragology/examples/point_in_circle_example.tscn",
		"res://addons/dragology/examples/point_in_polygon_example.tscn",
		"res://addons/dragology/examples/point_on_circle_via_constraint_example.tscn",
		"res://addons/dragology/examples/orbiting_planet_example.tscn",
		"res://addons/dragology/examples/spinny_example.tscn",
		"res://addons/dragology/examples/snap_to_islands_example.tscn",
		"res://addons/dragology/examples/snap_to_islands_in_out_example.tscn",
		"res://addons/dragology/examples/linear_track_chained_example.tscn",
		"res://addons/dragology/examples/orbiting_planet_with_background_example.tscn",
		"res://addons/dragology/examples/lock_past_example.tscn",
		"res://addons/dragology/examples/floating_dynamic_switch_example.tscn",
		"res://addons/dragology/examples/angle_via_transform_example.tscn",
		"res://addons/dragology/examples/clock_example.tscn",
		"res://addons/dragology/examples/constrained_slider_example.tscn",
		"res://addons/dragology/examples/switch_with_sharpness_example.tscn",
		"res://addons/dragology/examples/weird_floating_vs_fixed_example.tscn",
		"res://addons/dragology/examples/study_timeline_substate_example.tscn",
		"res://addons/dragology/examples/study_timeline_embed_example.tscn",
		"res://addons/dragology/examples/grid_poly_vary_example.tscn",
		"res://addons/dragology/examples/fifteen_example.tscn",
		"res://addons/dragology/examples/sokoban_example.tscn",
		"res://addons/dragology/examples/drag_to_copy_example.tscn",
		"res://addons/dragology/examples/carousel_example.tscn",
		"res://addons/dragology/examples/click_and_drag_example.tscn",
		"res://addons/dragology/examples/insert_and_remove_example.tscn",
		"res://addons/dragology/examples/insert_and_remove_original_example.tscn",
		"res://addons/dragology/examples/hanoi_example.tscn",
		"res://addons/dragology/examples/perm_example.tscn",
		"res://addons/dragology/examples/perm_double_example.tscn",
		"res://addons/dragology/examples/perm_floating_example.tscn",
		"res://addons/dragology/examples/stickiness_example.tscn",
		"res://addons/dragology/examples/lerping_text_example.tscn",
		"res://addons/dragology/examples/multi_circle_points_example.tscn",
		"res://addons/dragology/examples/grid_poly_example.tscn",
		"res://addons/dragology/examples/tiles_example.tscn",
		"res://addons/dragology/examples/rush_hour_example.tscn",
		"res://addons/dragology/examples/ring_of_beads_example.tscn",
		"res://addons/dragology/examples/outline_example.tscn",
		"res://addons/dragology/examples/kanban_example.tscn",
		"res://addons/dragology/examples/canvas_of_lists_example.tscn",
		"res://addons/dragology/examples/scheduler_example.tscn",
		"res://addons/dragology/examples/lists_2d_example.tscn",
		"res://addons/dragology/examples/lists_2d_sizes_example.tscn",
		"res://addons/dragology/examples/simple_triangle_closest_example.tscn",
		"res://addons/dragology/examples/simple_triangle_floating_example.tscn",
		"res://addons/dragology/examples/simple_triangle_between_example.tscn",
		"res://addons/dragology/examples/simple_triangle_between_floating_example.tscn",
		"res://addons/dragology/examples/chain_of_links_example.tscn",
		"res://addons/dragology/examples/two_kinds_of_tree_example.tscn",
		"res://addons/dragology/examples/magnetic_targets_example.tscn",
		"res://addons/dragology/examples/change_frame_example.tscn",
		"res://addons/dragology/examples/linked_sliders_example.tscn",
		"res://addons/dragology/examples/simple_triangle_custom_example.tscn",
		"res://addons/dragology/examples/point_on_curve_example.tscn",
		"res://addons/dragology/examples/gears_example.tscn",
		"res://addons/dragology/examples/rectangle_example.tscn",
		"res://addons/dragology/examples/bezier_example.tscn",
		"res://addons/dragology/examples/lerping_keys_example.tscn",
		"res://addons/dragology/examples/alt_to_copy_example.tscn",
		"res://addons/dragology/examples/emerge_from_example.tscn",
		"res://addons/dragology/examples/aztec_diamond_example.tscn",
		"res://addons/dragology/examples/sprouting_tree_example.tscn",
		"res://addons/dragology/examples/dragon_example.tscn",
		"res://addons/dragology/examples/plane_partition_example.tscn",
		"res://addons/dragology/examples/robot_arm_example.tscn",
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
