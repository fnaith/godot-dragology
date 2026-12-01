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
	print("=== Embedding Smoke Tests ===")
	await get_tree().process_frame

	var draggable = EmbeddingTestUtils.make_simple_draggable("box", Vector2(20, 20), Vector2(80, 40))
	var ctrl = DragController.new()
	ctrl.initial_state = {"pos": Vector2(20, 20)}
	ctrl.draggable = draggable
	add_child(ctrl)
	await get_tree().process_frame

	check(ctrl.status == DragController.Status.IDLE, "smoke: controller idle")
	ctrl._on_pointer_down(Vector2(30, 30))
	check(ctrl.status == DragController.Status.DRAGGING, "smoke: drag starts")
	ctrl._on_pointer_move(Vector2(60, 60))
	ctrl._on_pointer_up(Vector2(60, 60))
	await get_tree().process_frame
	check(ctrl.status == DragController.Status.IDLE, "smoke: drag ends")
	check(ctrl.state.get("dragged", false) == true, "smoke: state committed")

	print("=== %d/%d Embedding Smoke Tests Passed ===" % [passed, total])
	if passed == total:
		print("All Embedding smoke tests passed")
	get_tree().quit(0 if passed == total else 1)
