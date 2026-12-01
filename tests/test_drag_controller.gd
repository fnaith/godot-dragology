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

func make_controller() -> DragController:
	var ctrl = DragController.new()
	ctrl.draggable = func(state: Dictionary, _dragged_id: String) -> DragElement:
		var group = GroupElement.new("root")
		var rect = RectElement.new("box", {
			"x": 0, "y": 0, "width": 100, "height": 40,
			"fill": Color.WHITE
		})
		rect.transform = Transform2D(0, Vector2(state.get("x", 0), state.get("y", 0)))
		rect.drag_spec_callback = func() -> DragSpec:
			return DragSpecBuilder.vary(
				state.duplicate(true),
				[["x"]],
				{"constraint": func(s: Dictionary) -> Array:
					var v = float(s.get("x", 0))
					return [0.0 - v, v - 200.0]}
			)
		group.add_child(rect)
		group.update_global_transforms()
		return group
	ctrl.initial_state = {"x": 0.0}
	add_child(ctrl)
	return ctrl

func _ready() -> void:
	print("=== DragController Characterization Tests ===")
	await get_tree().process_frame

	# Lifecycle: down/move/up commits state
	var ctrl = make_controller()
	await get_tree().process_frame
	check(ctrl.status == DragController.Status.IDLE, "lifecycle: starts idle")
	check(absf(float(ctrl.state.get("x", -1))) < 0.001, "lifecycle: initial state x=0")

	ctrl._on_pointer_down(Vector2(10, 10))
	check(ctrl.status == DragController.Status.DRAGGING, "lifecycle: down on hit enters dragging")
	check(ctrl.dragged_id == "box", "lifecycle: dragged_id set")

	ctrl._on_pointer_move(Vector2(60, 10))
	await get_tree().process_frame
	check(ctrl.status == DragController.Status.DRAGGING, "lifecycle: move keeps dragging")
	check(float(ctrl.state.get("x", 0)) == 0.0, "lifecycle: state not committed during drag")

	ctrl._on_pointer_up(Vector2(60, 10))
	check(ctrl.status == DragController.Status.IDLE, "lifecycle: up returns to idle")
	check(ctrl.dragged_id == "", "lifecycle: dragged_id cleared")
	check(float(ctrl.state.get("x", 0)) > 0.0, "lifecycle: drop commits state")

	# Hit-test miss
	var ctrl2 = make_controller()
	await get_tree().process_frame
	ctrl2._on_pointer_down(Vector2(500, 500))
	check(ctrl2.status == DragController.Status.IDLE, "miss: stays idle")
	check(ctrl2.dragged_id == "", "miss: no dragged id")
	check(absf(float(ctrl2.state.get("x", -1))) < 0.001, "miss: state unchanged")

	# Drop transition completes to committed state
	var ctrl3 = make_controller()
	await get_tree().process_frame
	ctrl3._on_pointer_down(Vector2(10, 10))
	ctrl3._on_pointer_move(Vector2(80, 10))
	ctrl3._on_pointer_up(Vector2(80, 10))
	var committed = float(ctrl3.state.get("x", 0))
	check(committed > 0.0, "drop: committed state after up")
	await get_tree().create_timer(0.2).timeout
	await get_tree().process_frame
	check(ctrl3.status == DragController.Status.IDLE, "drop: idle after transition")
	check(absf(float(ctrl3.state.get("x", 0)) - committed) < 0.001, "drop: state stable after transition")

	# Pointer context additive compatibility (2.2)
	var f = DragFrame.new(Vector2(10, 20), {"screen_pointer": Vector2(1, 2), "input_device": 3, "host_space": "node2d"})
	check(f.pointer == Vector2(10, 20), "frame: pointer preserved")
	check(f.screen_pointer == Vector2(1, 2), "frame: screen_pointer metadata")
	check(f.input_device == 3, "frame: input_device metadata")
	check(f.host_space == "node2d", "frame: host_space metadata")
	var ctx = DragInitContext.new()
	ctx.pointer_start = Vector2(5, 6)
	ctx.anchor_pos = Vector2(7, 8)
	ctx.screen_pointer_start = Vector2(9, 10)
	check(ctx.pointer_start == Vector2(5, 6), "init_ctx: pointer_start preserved")
	check(ctx.anchor_pos == Vector2(7, 8), "init_ctx: anchor_pos preserved")
	check(ctx.screen_pointer_start == Vector2(9, 10), "init_ctx: screen_pointer_start metadata")

	print("=== %d/%d DragController Characterization Tests Passed ===" % [passed, total])
	if passed == total:
		print("All DragController characterization tests passed")
	else:
		print("Some DragController characterization tests failed")
	get_tree().quit(0 if passed == total else 1)
