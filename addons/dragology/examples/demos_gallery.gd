extends Node2D

## Gallery scene: shows all Dragology example demos in one page-like layout.
## Sections: ?? (upstream demos, in upstream demos order) / Addon (addon-only examples).
## Controls: right mouse drag to pan, mouse wheel to zoom.

const COLS = 4
const CELL_W = 420.0
const CELL_H = 320.0
const MARGIN = 20.0
const LABEL_H = 24.0
const SECTION_H = 40.0

# tscn filename -> upstream demo filename
const UPSTREAM_MAP := {
	"alt_to_copy_example.tscn": "alt-to-copy.tsx",
	"angle_example.tscn": "angle.tsx",
	"angle_via_transform_example.tscn": "angle-via-transform.tsx",
	"aztec_diamond_example.tscn": "aztec-diamond.tsx",
	"between_with_vary_example.tscn": "between-with-vary.tsx",
	"bezier_example.tscn": "bezier.tsx",
	"braid_example.tscn": "braid.tsx",
	"canvas_of_lists_example.tscn": "canvas-of-lists.tsx",
	"card_piles_example.tscn": "card-piles.tsx",
	"carousel_example.tscn": "carousel.tsx",
	"catalan_explorer_example.tscn": "catalan-explorer.tsx",
	"chain_of_links_example.tscn": "chain-of-links.tsx",
	"change_frame_example.tscn": "change-frame.tsx",
	"click_and_drag_example.tscn": "click-and-drag.tsx",
	"simplest_clicker_example.tscn": "simplest-clicker.tsx",
	"clock_example.tscn": "clock.tsx",
	"constrained_slider_example.tscn": "constrained-slider.tsx",
	"drag_to_copy_example.tscn": "drag-to-copy.tsx",
	"dragon_example.tscn": "dragon.tsx",
	"emerge_from_example.tscn": "emerge-from.tsx",
	"face_creator_example.tscn": "face-creator.tsx",
	"fifteen_example.tscn": "fifteen.tsx",
	"floating_dynamic_switch_example.tscn": "floating-dynamic-switch.tsx",
	"frobenius_algebra_example.tscn": "frobenius-algebra.tsx",
	"frobenius_tangle_example.tscn": "frobenius-tangle.tsx",
	"gantt_example.tscn": "gantt.tsx",
	"gears_example.tscn": "gears.tsx",
	"git_graph_surgery_example.tscn": "git-graph-surgery.tsx",
	"graph_example.tscn": "graph.tsx",
	"graspable_math_example.tscn": "graspable-math.tsx",
	"grid_poly_example.tscn": "grid-poly.tsx",
	"grid_poly_vary_example.tscn": "grid-poly-vary.tsx",
	"hanoi_example.tscn": "hanoi.tsx",
	"insert_and_remove_example.tscn": "insert-and-remove.tsx",
	"insert_and_remove_original_example.tscn": "insert-and-remove-original.tsx",
	"kanban_example.tscn": "kanban.tsx",
	"layout_editor_example.tscn": "layout-editor.tsx",
	"lerping_keys_example.tscn": "lerping-keys.tsx",
	"lerping_text_example.tscn": "lerping-text.tsx",
	"linear_track_chained_example.tscn": "linear-track-chained.tsx",
	"linear_track_example.tscn": "linear-track.tsx",
	"linked_sliders_example.tscn": "linked-sliders.tsx",
	"lists_2d_example.tscn": "lists-2d.tsx",
	"lists_2d_sizes_example.tscn": "lists-2d-sizes.tsx",
	"lists_in_lists_example.tscn": "lists-in-lists.tsx",
	"lock_past_example.tscn": "lock-past.tsx",
	"magnetic_targets_example.tscn": "magnetic-targets.tsx",
	"multi_circle_points_example.tscn": "multi-circle-points.tsx",
	"nodes_and_noodles_example.tscn": "nodes-and-noodles.tsx",
	"orbiting_planet_example.tscn": "orbiting-planet.tsx",
	"orbiting_planet_with_background_example.tscn": "orbiting-planet-with-background.tsx",
	"outline_example.tscn": "outline.tsx",
	"perm_double_example.tscn": "perm-double.tsx",
	"perm_example.tscn": "perm.tsx",
	"perm_floating_example.tscn": "perm-floating.tsx",
	"permutation_lab_example.tscn": "permutation-lab.tsx",
	"pivot_table_example.tscn": "pivot-table.tsx",
	"plane_partition_example.tscn": "plane-partition.tsx",
	"point_in_circle_example.tscn": "point-in-circle.tsx",
	"point_in_polygon_example.tscn": "point-in-polygon.tsx",
	"point_on_circle_via_constraint_example.tscn": "point-on-circle-via-constraint.tsx",
	"point_on_curve_example.tscn": "point-on-curve.tsx",
	"rectangle_example.tscn": "rectangle.tsx",
	"reorderable_list_example.tscn": "study-reorderable-list.tsx",
	"ring_of_beads_example.tscn": "ring-of-beads.tsx",
	"robot_arm_example.tscn": "robot-arm.tsx",
	"rotary_dial_example.tscn": "study-rotary-dial.tsx",
	"rush_hour_example.tscn": "rush-hour.tsx",
	"scheduler_example.tscn": "scheduler.tsx",
	"simple_triangle_example.tscn": "simple-triangle.tsx",
	"simple_triangle_closest_example.tscn": "simple-triangle-closest.tsx",
	"simple_triangle_floating_example.tscn": "simple-triangle-closest-floating.tsx",
	"simple_triangle_between_example.tscn": "simple-triangle-between.tsx",
	"simple_triangle_between_floating_example.tscn": "simple-triangle-between-floating.tsx",
	"simple_triangle_custom_example.tscn": "simple-triangle-custom.tsx",
	"slider_example.tscn": "study-slider.tsx",
	"snap_to_islands_example.tscn": "snap-to-islands.tsx",
	"snap_to_islands_in_out_example.tscn": "snap-to-islands-in-out.tsx",
	"sokoban_example.tscn": "sokoban.tsx",
	"spinny_example.tscn": "spinny.tsx",
	"sprouting_tree_example.tscn": "sprouting-tree.tsx",
	"stickiness_example.tscn": "stickiness.tsx",
	"stretchy_rot_example.tscn": "stretchy-rot.tsx",
	"stretchy_xy_example.tscn": "stretchy-xy.tsx",
	"study_timeline_embed_example.tscn": "study-timeline-embed.tsx",
	"study_timeline_substate_example.tscn": "study-timeline-substate.tsx",
	"switch_example.tscn": "study-switch.tsx",
	"switch_with_sharpness_example.tscn": "switch-with-sharpness.tsx",
	"tableaux_example.tscn": "tableaux.tsx",
	"tactile_tessellations_example.tscn": "tactile-tessellations.tsx",
	"three_way_switch_example.tscn": "study-three-way-switch.tsx",
	"tiles_example.tscn": "tiles.tsx",
	"timeline_example.tscn": "study-timeline.tsx",
	"tromino_example.tscn": "tromino.tsx",
	"two_kinds_of_tree_example.tscn": "two-kinds-of-tree.tsx",
	"twisted_trees_3_example.tscn": "twisted-trees.tsx",
	"twisted_trees_7_example.tscn": "twisted-trees.tsx",
	"weird_floating_vs_fixed_example.tscn": "weird-floating-vs-fixed.tsx",
	"zx_string_diagram_example.tscn": "zx-string-diagram.tsx"
}

# Upstream demos order (source: ../dragology/src/demo/list.ts demoList, sections flattened)
const UPSTREAM_ORDER := [
	"linear-track",
	"linear-track-chained",
	"simple-triangle-closest",
	"simple-triangle-closest-floating",
	"simple-triangle-between",
	"simple-triangle-between-floating",
	"simplest-clicker",
	"click-and-drag",
	"drag-to-copy",
	"alt-to-copy",
	"twisted-trees",
	"perm",
	"perm-floating",
	"perm-double",
	"lists-2d",
	"lists-2d-sizes",
	"canvas-of-lists",
	"lists-in-lists",
	"lists-in-lists-vanilla",
	"two-kinds-of-tree",
	"kanban",
	"ring-of-beads",
	"insert-and-remove",
	"insert-and-remove-original",
	"tiles",
	"grid-poly",
	"grid-poly-vary",
	"animate-algebra-tree",
	"animate-algebra-stage-builder",
	"animate-algebra-tree-macro",
	"graspable-math",
	"outline",
	"braid-old",
	"todo",
	"text-box",
	"carousel",
	"rush-hour",
	"fifteen",
	"hanoi",
	"sokoban",
	"spinny",
	"scheduler",
	"graph",
	"tromino",
	"angle",
	"angle-via-transform",
	"bezier",
	"face-creator",
	"rectangle",
	"stretchy-xy",
	"stretchy-rot",
	"clock",
	"dragon",
	"scene-3d",
	"orbiting-planet",
	"orbiting-planet-with-background",
	"constrained-slider",
	"point-in-circle",
	"point-in-polygon",
	"point-on-circle-via-constraint",
	"point-on-curve",
	"multi-circle-points",
	"multi-circle-points-vanilla",
	"chain-of-links",
	"robot-arm",
	"nodes-and-noodles",
	"sprouting-tree",
	"weird-floating-vs-fixed",
	"snap-to-islands",
	"snap-to-islands-in-out",
	"magnetic-targets",
	"bluefish-static",
	"bluefish-perm",
	"bluefish-lists-2d-sizes",
	"emerge-from",
	"drag-spec-designer",
	"floating-dynamic-switch",
	"card-piles",
	"tactile-tessellations",
	"gears",
	"switch-with-sharpness",
	"study-switch",
	"study-switch-clickable",
	"study-three-way-switch",
	"study-reorderable-list",
	"study-slider",
	"study-rotary-dial",
	"study-timeline",
	"study-timeline-substate",
	"study-timeline-embed",
	"error-study-reorderable-list",
	"linked-sliders",
	"lerping-keys",
	"lerping-text",
	"between-with-vary",
	"stickiness",
	"lock-past",
	"controlled",
	"simple-triangle-custom",
	"with-pointer-delay",
	"change-frame",
	"component-elements",
	"component-elements-lerp",
	"proof-by-dragging",
	"regex-nfa-sync",
	"gantt",
	"tableaux",
	"layout-editor",
	"zx-string-diagram",
	"frobenius-algebra",
	"frobenius-tangle",
	"git-graph-surgery",
	"lambda-beta",
	"pivot-table",
	"catalan-explorer",
	"permutation-lab",
	"braid",
	"plane-partition",
	"aztec-diamond",
	"rotations-rebalancing",
	"knot",
	"stock-and-flow",
]

var _cam: Camera2D
var _dragging := false
var _last_mouse := Vector2.ZERO

func _upstream_index(tscn_name: String) -> int:
	var upstream_name = str(UPSTREAM_MAP.get(tscn_name, ""))
	if upstream_name == "":
		return 999999
	if upstream_name.ends_with(".tsx"):
		upstream_name = upstream_name.substr(0, upstream_name.length() - 4)
	var idx = UPSTREAM_ORDER.find(upstream_name)
	return idx if idx >= 0 else 999999

func _ready() -> void:
	_cam = Camera2D.new()
	_cam.position = Vector2(860, 700)
	add_child(_cam)
	_cam.make_current()

	var all_scenes = []
	for f in DirAccess.get_files_at("res://addons/dragology/examples"):
		if f.ends_with("_example.tscn"):
			all_scenes.append(f)

	var original = []
	var addon = []
	for scene_name in all_scenes:
		if UPSTREAM_MAP.has(scene_name):
			original.append(scene_name)
		else:
			addon.append(scene_name)

	original.sort_custom(func(a, b):
		var ia = _upstream_index(str(a))
		var ib = _upstream_index(str(b))
		if ia != ib:
			return ia < ib
		return str(a) < str(b)
	)
	addon.sort()

	var y = MARGIN
	y = _add_section("?? (Upstream demos)", original, y)
	y += MARGIN
	_add_section("Addon", addon, y)

func _add_section(title: String, scenes: Array, y_start: float) -> float:
	var header = Label.new()
	header.text = title
	header.position = Vector2(MARGIN, y_start)
	header.set_deferred("size", Vector2(1200.0, SECTION_H))
	header.add_theme_font_size_override("font_size", 24)
	add_child(header)

	var grid_y = y_start + SECTION_H
	for i in range(scenes.size()):
		var scene_name = str(scenes[i])
		var col = i % COLS
		var row = int(floor(float(i) / float(COLS)))
		var origin = Vector2(MARGIN + col * CELL_W, grid_y + row * (CELL_H + LABEL_H))

		var label = Label.new()
		label.text = scene_name.replace("_example.tscn", "")
		label.position = origin
		label.set_deferred("size", Vector2(CELL_W - 20.0, LABEL_H))
		label.add_theme_font_size_override("font_size", 14)
		var _verified = {
			"alt-to-copy.tsx": true,
			"click-and-drag.tsx": true,
			"drag-to-copy.tsx": true,
			"linear-track.tsx": true,
			"linear-track-chained.tsx": true,
			"perm.tsx": true,
			"perm-double.tsx": true,
			"perm-floating.tsx": true,
			"simple-triangle-closest.tsx": true,
			"simple-triangle-closest-floating.tsx": true,
			"simple-triangle-between.tsx": true,
			"simple-triangle-between-floating.tsx": true,
			"simplest-clicker.tsx": true,
		}
		var _verified_scenes = {
			"twisted_trees_3_example.tscn": true,
			"twisted_trees_7_example.tscn": true,
		}
		var _web = str(UPSTREAM_MAP.get(scene_name, ""))
		var _is_verified = _verified.has(_web) or _verified_scenes.has(scene_name)
		var _color = Color(0.0, 0.0, 0.0) if _is_verified else Color(1.0, 0.2, 0.2)
		label.add_theme_color_override("font_color", _color)
		add_child(label)

		var frame = ReferenceRect.new()
		frame.position = origin + Vector2(0, LABEL_H)
		frame.set_deferred("size", Vector2(CELL_W - 20.0, CELL_H - 20.0))
		frame.border_color = Color(0.8, 0.8, 0.8, 0.8)
		frame.editor_only = false
		add_child(frame)

		var container = Node2D.new()
		container.name = "Demo_" + scene_name.replace(".tscn", "")
		container.position = origin + Vector2(10, LABEL_H + 10)
		add_child(container)

		var packed = load("res://addons/dragology/examples/" + scene_name)
		if packed is PackedScene:
			var inst = packed.instantiate()
			var svc = SubViewportContainer.new()
			svc.position = Vector2.ZERO
			svc.set_deferred("size", Vector2(CELL_W - 40.0, CELL_H - 40.0))
			svc.stretch = false
			svc.clip_contents = true
			container.add_child(svc)
			var sv = SubViewport.new()
			sv.size = Vector2i(int(CELL_W - 40.0), int(CELL_H - 40.0))
			sv.transparent_bg = true
			sv.handle_input_locally = true
			svc.add_child(sv)
			if inst is Control:
				inst.anchor_left = 0
				inst.anchor_top = 0
				inst.anchor_right = 0
				inst.anchor_bottom = 0
				inst.position = Vector2.ZERO
				inst.set_deferred("size", Vector2(CELL_W - 40.0, CELL_H - 40.0))
			sv.add_child(inst)
		else:
			var err = Label.new()
			err.text = "LOAD ERROR"
			err.position = Vector2.ZERO
			container.add_child(err)

	var rows = int(ceil(float(scenes.size()) / float(COLS))) if scenes.size() > 0 else 0
	return grid_y + rows * (CELL_H + LABEL_H)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = mb.pressed
			_last_mouse = mb.position
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_cam.zoom *= 1.1
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_cam.zoom /= 1.1
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_cam.position -= (mm.position - _last_mouse) / _cam.zoom
		_last_mouse = mm.position
