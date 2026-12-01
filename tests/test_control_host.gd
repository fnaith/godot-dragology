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

func _make_host() -> ControlDragController:
	var host = ControlDragController.new()
	host.size = Vector2(400, 300)
	host.initial_state = {"x": 0.0}
	host.draggable = func(state: Dictionary, _dragged_id: String) -> DragElement:
		var group = GroupElement.new("root")
		var rect = RectElement.new("box", {
			"x": 0, "y": 0, "width": 100, "height": 40,
			"fill": Color.WHITE
		})
		rect.transform = Transform2D(0, Vector2(state.get("x", 0), 0))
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
	add_child(host)
	return host

func _ready() -> void:
	print("=== Control Host Tests ===")
	await get_tree().process_frame

	var host = _make_host()
	await get_tree().process_frame
	check(host.status == ControlDragController.Status.IDLE, "host: starts idle")

	host._on_pointer_down(Vector2(10, 10))
	check(host.status == ControlDragController.Status.DRAGGING, "host: down on hit drags")
	check(host.dragged_id == "box", "host: dragged id")

	host._on_pointer_move(Vector2(60, 10))
	await get_tree().process_frame
	check(host.status == ControlDragController.Status.DRAGGING, "host: move keeps dragging")

	host._on_pointer_up(Vector2(60, 10))
	check(host.status == ControlDragController.Status.IDLE, "host: up returns idle")
	check(float(host.state.get("x", 0)) > 0.0, "host: drop commits state")

	var host2 = _make_host()
	await get_tree().process_frame
	host2._on_pointer_down(Vector2(350, 250))
	check(host2.status == ControlDragController.Status.IDLE, "miss: stays idle")
	check(host2.dragged_id == "", "miss: no dragged id")
	check(absf(float(host2.state.get("x", -1))) < 0.001, "miss: state unchanged")

	# Control sync path with external wrapped control (4.1)
	var panel = Panel.new()
	panel.position = Vector2(20, 30)
	panel.size = Vector2(80, 40)
	add_child(panel)
	var host3 = ControlDragController.new()
	host3.size = Vector2(400, 300)
	host3.initial_state = {"x": 20.0}
	host3.draggable = func(state: Dictionary, _dragged_id: String) -> DragElement:
		var root = GroupElement.new("root")
		var w = ControlElementWrapper.new("panel", panel)
		w.drag_spec_callback = func() -> DragSpec:
			return DragSpecBuilder.vary(
				state.duplicate(true),
				[["x"]],
				{"constraint": func(s: Dictionary) -> Array:
					var v = float(s.get("x", 0))
					return [0.0 - v, v - 200.0]}
			)
		# keep wrapper transform in sync for hit-test
		w.transform = Transform2D(0, Vector2(state.get("x", 0), 30))
		w.global_transform = w.transform
		root.add_child(w)
		root.update_global_transforms()
		return root
	add_child(host3)
	await get_tree().process_frame
	host3._on_pointer_down(Vector2(25, 35))
	check(host3.status == ControlDragController.Status.DRAGGING, "wrapped: dragging external control")
	check(panel.get_parent() != host3.sync_layer.canvas, "wrapped: external control not reparented to sync canvas")
	host3._on_pointer_up(Vector2(25, 35))

	print("=== %d/%d Control Host Tests Passed ===" % [passed, total])
	if passed == total:
		print("All Control Host tests passed")
	get_tree().quit(0 if passed == total else 1)
