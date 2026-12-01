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
	print("=== Embedding Scaled Control Tests ===")
	await get_tree().process_frame

	var container = Control.new()
	container.position = Vector2(100, 50)
	container.scale = Vector2(2, 2)
	container.size = Vector2(400, 300)
	add_child(container)

	var host = ControlDragController.new()
	host.position = Vector2.ZERO
	host.size = Vector2(400, 300)
	host.initial_state = {"pos": Vector2(20, 20)}
	host.draggable = EmbeddingTestUtils.make_simple_draggable("box", Vector2(20, 20), Vector2(80, 40))
	container.add_child(host)
	await get_tree().process_frame
	await get_tree().process_frame

	# Local point inside box
	var local_point = Vector2(30, 30)
	var screen_point = host.get_global_transform_with_canvas() * local_point

	var down = InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = screen_point
	down.global_position = screen_point
	host._gui_input(down)
	await get_tree().process_frame

	check(host.status == ControlDragController.Status.DRAGGING, "scaled: drag starts with local mapping")

	var local_move = Vector2(70, 70)
	var screen_move = host.get_global_transform_with_canvas() * local_move
	var motion = InputEventMouseMotion.new()
	motion.position = screen_move
	motion.global_position = screen_move
	host._gui_input(motion)
	await get_tree().process_frame

	var up = InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = screen_move
	up.global_position = screen_move
	host._gui_input(up)
	await get_tree().process_frame
	await get_tree().process_frame

	check(host.status == ControlDragController.Status.IDLE, "scaled: drag ends")
	check(host.state.get("dragged", false) == true, "scaled: drop committed")

	print("=== %d/%d Embedding Scaled Control Tests Passed ===" % [passed, total])
	if passed == total:
		print("All Embedding Scaled Control tests passed")
	get_tree().quit(0 if passed == total else 1)
