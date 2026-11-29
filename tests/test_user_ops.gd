extends Node2D

# Adapted from upstream src/userOps.test.tsx
# Demonstrates user-defined Operator/Modifier extension via GDScript classes,
# DragSpecBuilder.custom(), and DragSpec.with_modifier().

var passed = 0
var total = 0

func check(cond: bool, label: String) -> void:
	total += 1
	if cond:
		passed += 1
		print("  PASS: " + label)
	else:
		print("  FAIL: " + label)

func make_draggable() -> Callable:
	return func(state: Dictionary, _dragged_id: String) -> DragElement:
		var group = GroupElement.new("root")
		var circle = CircleElement.new("dot", {
			"cx": 0, "cy": 0, "r": 5,
			"fill": Color.RED
		})
		circle.transform = Transform2D(0, Vector2(float(state.get("x", 0)), 0))
		group.add_child(circle)
		group.update_global_transforms()
		return group

# --- User-defined operator (upstream NearestOp) ---
class NearestOp extends Operator:
	var states: Array = []
	var positions: Array[Vector2] = []

	func _init(p_ctx: DragInitContext = null, p_states: Array = []) -> void:
		super._init(p_ctx)
		name = "nearest"
		states = p_states.duplicate(true)
		positions = []
		for s in states:
			positions.append(_pos_for_state(s))

	func _pos_for_state(p_state: Dictionary) -> Vector2:
		# Cheap position: render state and read dragged element global position
		if ctx == null or not ctx.draggable.is_valid():
			return Vector2(INF, INF)
		var preview = ctx.draggable.call(p_state, ctx.dragged_id)
		if preview == null:
			return Vector2(INF, INF)
		preview.update_global_transforms()
		var elem = _find_element_by_id(preview, ctx.dragged_id)
		if elem:
			return elem.global_transform * ctx.anchor_pos
		return Vector2(INF, INF)

	func frame(p_frame: DragFrame) -> DragResult:
		var best_i = 0
		var best_dist = INF
		for i in range(positions.size()):
			var d = positions[i].distance_to(p_frame.pointer)
			if d < best_dist:
				best_dist = d
				best_i = i
		var s = states[best_i]
		var result = DragResult.new()
		result.preview = ctx.draggable.call(s, ctx.dragged_id)
		result.drop_state = s.duplicate(true)
		result.gap = best_dist
		# Return child path only; FrameworkComposedOp prefixes operator name.
		result.active_path = str(best_i)
		return result

# --- User-defined modifier (upstream ShiftPointer) ---
class ShiftPointerMod extends Modifier:
	var dx: float = 0.0

	func _init(p_ctx: DragInitContext = null, p_inner: Operator = null, p_dx: float = 0.0) -> void:
		super._init(p_ctx, p_inner)
		name = "shiftPointer"
		dx = p_dx

	func frame(p_frame: DragFrame) -> DragResult:
		if inner == null:
			return null
		return inner.frame(DragFrame.new(p_frame.pointer + Vector2(dx, 0)))

func _ready() -> void:
	print("=== UserOps Tests ===")

	var ctx = DragInitContext.new()
	ctx.draggable = make_draggable()
	ctx.dragged_id = "dot"
	ctx.dragged_path = "dot"
	ctx.anchor_pos = Vector2.ZERO
	ctx.start_state = {"x": 0.0}
	ctx.pointer_start = Vector2.ZERO

	# --- runs a user-defined operator ---
	var spec = DragSpecBuilder.custom(func(p_ctx): return NearestOp.new(p_ctx, [{"x": 0}, {"x": 100}]))
	var behavior = DragSpecToBehavior.compile(spec, ctx)
	var result = behavior.frame(DragFrame.new(Vector2(70, 0)))
	check(result != null, "user op: result exists")
	check(int(result.drop_state.get("x", -1)) == 100, "user op: drop state nearest")
	check(result.active_path == "nearest/1", "user op: active path composed")

	# --- runs a user-defined modifier around it ---
	var spec2 = DragSpecBuilder.custom(func(p_ctx): return NearestOp.new(p_ctx, [{"x": 0}, {"x": 100}]))
	spec2.with_modifier(func(p_ctx, p_inner): return ShiftPointerMod.new(p_ctx, p_inner, 30.0))
	var behavior2 = DragSpecToBehavior.compile(spec2, ctx)
	# 30 is nearer 0, but shifted to 60 it's nearer 100
	var result2 = behavior2.frame(DragFrame.new(Vector2(30, 0)))
	check(result2 != null, "user mod: result exists")
	check(int(result2.drop_state.get("x", -1)) == 100, "user mod: drop state shifted")
	check(result2.active_path == "shiftPointer/nearest/1", "user mod: active path composed")

	print("=== %d/%d UserOps Tests Passed ===" % [passed, total])
