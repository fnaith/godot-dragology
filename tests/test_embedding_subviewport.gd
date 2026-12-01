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
	print("=== Embedding SubViewport Tests ===")
	await get_tree().process_frame

	# SubViewportContainer + SubViewport with Control host
	var svc = SubViewportContainer.new()
	svc.position = Vector2(50, 40)
	svc.size = Vector2(400, 300)
	svc.stretch = true
	add_child(svc)

	var sv = SubViewport.new()
	sv.size = Vector2i(400, 300)
	sv.transparent_bg = true
	svc.add_child(sv)

	var host = ControlDragController.new()
	host.position = Vector2.ZERO
	host.size = Vector2(400, 300)
	host.initial_state = {"pos": Vector2(20, 20)}
	host.draggable = EmbeddingTestUtils.make_simple_draggable("box", Vector2(20, 20), Vector2(80, 40))
	sv.add_child(host)
	await get_tree().process_frame
	await get_tree().process_frame

	var local_point = Vector2(30, 30)
	var screen_point = host.get_global_transform_with_canvas() * local_point

	var down = InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = screen_point
	down.global_position = screen_point
	host._gui_input(down)
	await get_tree().process_frame

	check(host.status == ControlDragController.Status.DRAGGING, "subviewport: control drag starts")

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

	check(host.status == ControlDragController.Status.IDLE, "subviewport: drag ends")
	check(host.state.get("dragged", false) == true, "subviewport: drop committed")

	print("=== %d/%d Embedding SubViewport Tests Passed ===" % [passed, total])
	if passed == total:
		print("All Embedding SubViewport tests passed")
	get_tree().quit(0 if passed == total else 1)
