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
	print("=== Embedding CanvasLayer Tests ===")
	await get_tree().process_frame

	var layer = CanvasLayer.new()
	layer.offset = Vector2(100, 50)
	add_child(layer)
	await get_tree().process_frame

	var ctrl = DragController.new()
	ctrl.initial_state = {"pos": Vector2(20, 20)}
	ctrl.draggable = EmbeddingTestUtils.make_simple_draggable("box", Vector2(20, 20), Vector2(80, 40))
	layer.add_child(ctrl)
	await get_tree().process_frame
	await get_tree().process_frame

	# Point inside box in layer-local/world space
	var world_point = Vector2(30, 30)
	var screen_point = ctrl.get_canvas_transform() * world_point

	var down = InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = screen_point
	down.global_position = screen_point

	var mapped = ctrl._event_world_pos(down)
	check(mapped.distance_to(world_point) < 0.5, "canvaslayer: screen->local mapping")

	ctrl._input(down)
	await get_tree().process_frame
	check(ctrl.status == DragController.Status.DRAGGING, "canvaslayer: drag starts")

	var world_move = Vector2(60, 60)
	var screen_move = ctrl.get_canvas_transform() * world_move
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

	check(ctrl.status == DragController.Status.IDLE, "canvaslayer: drag ends")
	check(ctrl.state.get("dragged", false) == true, "canvaslayer: drop committed")

	print("=== %d/%d Embedding CanvasLayer Tests Passed ===" % [passed, total])
	if passed == total:
		print("All Embedding CanvasLayer tests passed")
	get_tree().quit(0 if passed == total else 1)
