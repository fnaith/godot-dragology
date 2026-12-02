class_name PerfScenarios
extends RefCounted

static func get_scenarios() -> Array:
	return [
		{
			"name": "reorderable_list_example",
			"scene_path": "res://addons/dragology/examples/reorderable_list_example.tscn",
			"warmup_frames": 30,
			"measure_frames": 60,
			"seed": 12345,
		},
		{
			"name": "timeline_example",
			"scene_path": "res://addons/dragology/examples/timeline_example.tscn",
			"warmup_frames": 30,
			"measure_frames": 60,
			"seed": 12345,
		},
		{
			"name": "embedding_showcase_example",
			"scene_path": "res://addons/dragology/examples/embedding_showcase_example.tscn",
			"warmup_frames": 30,
			"measure_frames": 60,
			"seed": 12345,
		},
		{
			"name": "card_hand_manager_example",
			"scene_path": "res://addons/dragology/examples/card_hand_manager_example.tscn",
			"warmup_frames": 30,
			"measure_frames": 60,
			"seed": 12345,
		},
		{
			"name": "card_piles_example",
			"scene_path": "res://addons/dragology/examples/card_piles_example.tscn",
			"warmup_frames": 30,
			"measure_frames": 60,
			"seed": 12345,
		},
		{
			"name": "lists_in_lists_example",
			"scene_path": "res://addons/dragology/examples/lists_in_lists_example.tscn",
			"warmup_frames": 30,
			"measure_frames": 60,
			"seed": 12345,
		},
		{
			"name": "nodes_and_noodles_example",
			"scene_path": "res://addons/dragology/examples/nodes_and_noodles_example.tscn",
			"warmup_frames": 30,
			"measure_frames": 60,
			"seed": 12345,
		},
		{
			"name": "tactile_tessellations_example",
			"scene_path": "res://addons/dragology/examples/tactile_tessellations_example.tscn",
			"warmup_frames": 30,
			"measure_frames": 60,
			"seed": 12345,
		},
		{
			"name": "perf_stress_example",
			"scene_path": "res://addons/dragology/examples/perf_stress_example.tscn",
			"warmup_frames": 30,
			"measure_frames": 60,
			"seed": 12345,
		},
	]
