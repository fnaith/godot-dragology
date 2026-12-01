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
	print("=== Embedding Camera2D Tests ===")
	await get_tree().process_frame

	var cam = Camera2D.new()
	cam.position = Vector2(200, 100)
	cam.zoom = Vector2(2, 2)
	add_child(cam)
	cam.make_current()
	await get_tree().process_frame
	await get_tree().process_frame

	var ctrl = DragController.new()
	ctrl.initial_state = {"pos": Vector2(200, 100)}
	ctrl.draggable = EmbeddingTestUtils.make_simple_draggable("box", Vector2(200, 100), Vector2(80, 40))
	add_child(ctrl)
	await get_tree().process_frame

	# World point (210,110) is inside box at (200,100,80x40).
	var world_point = Vector2(210, 110)
	var screen_point = get_canvas_transform() * world_point

	var down = InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = screen_point
	down.global_position = screen_point

	var mapped = ctrl._event_world_pos(down)
	check(mapped.distance_to(world_point) < 0.5, "camera2d: screen->world mapping")

	ctrl._input(down)
	await get_tree().process_frame
	check(ctrl.status == DragController.Status.DRAGGING, "camera2d: drag starts at world-mapped point")

	var world_move = Vector2(260, 140)
	var screen_move = get_canvas_transform() * world_move
	var motion = InputEventMouseMotion.new()
	motion.position = screen_move
	motion.global_position = screen_move
	ctrl._input(motion)
	await get_tree().process_frame

	var up = InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = screen_move
	up.global_position = screen_move
	ctrl._input(up)
	await get_tree().process_frame
	await get_tree().process_frame

	check(ctrl.status == DragController.Status.IDLE, "camera2d: drag ends")
	check(ctrl.state.get("dragged", false) == true, "camera2d: drop committed")

	print("=== %d/%d Embedding Camera2D Tests Passed ===" % [passed, total])
	if passed == total:
		print("All Embedding Camera2D tests passed")
	get_tree().quit(0 if passed == total else 1)
