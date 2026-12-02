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

func make_draggable() -> Callable:
	return func(state: Dictionary, _dragged_id: String) -> DragElement:
		var group = GroupElement.new("root")
		var circle = CircleElement.new("dot", {
			"cx": 0, "cy": 0, "r": 5,
			"fill": Color.RED
		})
		circle.transform = Transform2D(0, Vector2(state.get("x", 0), state.get("y", 0)))
		circle.drag_spec_callback = func() -> DragSpec:
			return DragSpecBuilder.fixed(state)
		group.add_child(circle)
		group.update_global_transforms()
		return group

func _ready() -> void:
	print("=== P2 Tests ===")

	# --- grabPos ---
	var draggable = make_draggable()
	var ctx = DragInitContext.new()
	ctx.draggable = draggable
	ctx.dragged_id = "dot"
	ctx.dragged_path = "dot"
	ctx.start_state = {"x": 0.0, "y": 0.0}
	ctx.pointer_start = Vector2.ZERO
	ctx.anchor_pos = Vector2.ZERO

	var fixed_spec = DragSpecBuilder.fixed({"x": 30.0, "y": 40.0})
	var op = DragSpecToBehavior.compile(fixed_spec, ctx)
	var frame = DragFrame.new(Vector2(30, 40))
	var result = op.frame(frame)
	check(result != null, "grabPos: fixed result exists")
	check(result.grab_pos != Vector2(INF, INF), "grabPos: fixed has grab_pos")
	check(absf(result.grab_pos.x - 30.0) < 1.0 and absf(result.grab_pos.y - 40.0) < 1.0, "grabPos: fixed position correct")

	# --- ClosestOp lockPast ---
	var start = {"x": 0.0, "y": 0.0}
	var right = {"x": 100.0, "y": 0.0}
	var down = {"x": 0.0, "y": 100.0}

	var spokes = [
		DragSpecBuilder.between([start, right]),
		DragSpecBuilder.between([start, down]),
	]

	var ctx2 = DragInitContext.new()
	ctx2.draggable = make_draggable()
	ctx2.dragged_id = "dot"
	ctx2.dragged_path = "dot"
	ctx2.start_state = start.duplicate(true)
	ctx2.pointer_start = Vector2.ZERO
	ctx2.anchor_pos = Vector2.ZERO

	# Without lockPast - jumps between spokes
	var spec_no_lock = DragSpecBuilder.closest(spokes.duplicate())
	var op_no_lock = DragSpecToBehavior.compile(spec_no_lock, ctx2)
	var r1 = op_no_lock.frame(DragFrame.new(Vector2(60, 5)))
	var r2 = op_no_lock.frame(DragFrame.new(Vector2(40, 60)))
	check("0" in r1.active_path, "lockPast off: first on spoke 0")
	check("1" in r2.active_path, "lockPast off: jumps to spoke 1")

	# With lockPast
	var ctx3 = DragInitContext.new()
	ctx3.draggable = make_draggable()
	ctx3.dragged_id = "dot"
	ctx3.dragged_path = "dot"
	ctx3.start_state = start.duplicate(true)
	ctx3.pointer_start = Vector2.ZERO
	ctx3.anchor_pos = Vector2.ZERO

	var spec_lock = DragSpecBuilder.closest(spokes.duplicate(), {"lockPast": 10.0})
	var op_lock = DragSpecToBehavior.compile(spec_lock, ctx3)
	var rl1 = op_lock.frame(DragFrame.new(Vector2(60, 5)))
	var rl2 = op_lock.frame(DragFrame.new(Vector2(40, 60)))
	var rl3 = op_lock.frame(DragFrame.new(Vector2(-10, 60)))
	check("0" in rl1.active_path, "lockPast on: starts on spoke 0")
	check("0" in rl2.active_path, "lockPast on: stays on spoke 0")
	check("1" in rl3.active_path, "lockPast on: unlocks at home, switches to spoke 1")

	# lockPast: free to switch while within lockPast of home
	var ctx3b = DragInitContext.new()
	ctx3b.draggable = make_draggable()
	ctx3b.dragged_id = "dot"
	ctx3b.dragged_path = "dot"
	ctx3b.start_state = start.duplicate(true)
	ctx3b.pointer_start = Vector2.ZERO
	ctx3b.anchor_pos = Vector2.ZERO
	var spec_lock2 = DragSpecBuilder.closest(spokes.duplicate(), {"lockPast": 10.0})
	var op_lock2 = DragSpecToBehavior.compile(spec_lock2, ctx3b)
	var rl4 = op_lock2.frame(DragFrame.new(Vector2(6, 1)))
	var rl5 = op_lock2.frame(DragFrame.new(Vector2(1, 6)))
	check("0" in rl4.active_path, "lockPast: free near home -> spoke 0")
	check("1" in rl5.active_path, "lockPast: free near home -> spoke 1")

	# VaryOp grab_pos
	var ctx4 = DragInitContext.new()
	ctx4.draggable = make_draggable()
	ctx4.dragged_id = "dot"
	ctx4.dragged_path = "dot"
	ctx4.start_state = {"x": 0.0, "y": 0.0}
	ctx4.pointer_start = Vector2.ZERO
	ctx4.anchor_pos = Vector2.ZERO

	var vary_spec = DragSpecBuilder.vary({"x": 0.0, "y": 0.0}, [["x"]])
	var op_vary = DragSpecToBehavior.compile(vary_spec, ctx4)
	var rv = op_vary.frame(DragFrame.new(Vector2(50, 0)))
	check(rv.grab_pos != Vector2(INF, INF), "vary grab_pos: set")
	check(absf(rv.grab_pos.x - 50.0) < 5.0, "vary grab_pos: x near target")

	# --- grabPos ported cases (feasible subset) ---
	var start_g = {"x": 0.0, "y": 0.0}
	var tri = [start_g, {"x": 100.0, "y": 0.0}, {"x": 0.0, "y": 100.0}]
	var gp_cases = [
		["fixed", DragSpecBuilder.fixed({"x": 30.0, "y": 40.0})],
		["between", DragSpecBuilder.between(tri)],
		["between (sharpness)", DragSpecBuilder.between(tri.duplicate(true), {"sharpness": 3.0})],
		["between (natural-neighbor)", DragSpecBuilder.between(tri.duplicate(true), {"interpolation": "natural-neighbor"})],
		["closest", DragSpecBuilder.closest(tri)],
		["withSnapRadius unsnapped", DragSpecBuilder.between(tri).with_snap_radius(5.0)],
		["withSnapRadius snapped", DragSpecBuilder.between(tri).with_snap_radius(200.0)],
	]
	for case in gp_cases:
		var gctx = DragInitContext.new()
		gctx.draggable = make_draggable()
		gctx.dragged_id = "dot"
		gctx.dragged_path = "dot"
		gctx.start_state = start_g.duplicate(true)
		gctx.pointer_start = Vector2.ZERO
		gctx.anchor_pos = Vector2.ZERO
		var gop = DragSpecToBehavior.compile(case[1], gctx)
		var gr = gop.frame(DragFrame.new(Vector2(30, 25)))
		var ok = false
		if gr != null and gr.preview != null and gr.grab_pos != Vector2(INF, INF):
			var dot = _find_dot(gr.preview)
			if dot:
				dot.update_global_transforms()
				var rendered = dot.global_transform * gctx.anchor_pos
				ok = gr.grab_pos.distance_to(rendered) < 0.5
		check(ok, "grabPos: " + case[0])

	# --- withOverlay (ported, adapted) ---
	var ov_ctx = DragInitContext.new()
	ov_ctx.draggable = make_draggable()
	ov_ctx.dragged_id = "dot"
	ov_ctx.dragged_path = "dot"
	ov_ctx.start_state = {"x": 0.0, "y": 0.0}
	ov_ctx.pointer_start = Vector2.ZERO
	ov_ctx.anchor_pos = Vector2.ZERO
	var overlay_el = CircleElement.new("dot", {"cx": 0, "cy": 0, "r": 2, "fill": Color.BLUE})
	var ov_spec = DragSpecBuilder.fixed({"x": 10.0, "y": 0.0}).with_overlay(overlay_el)
	var ov_op = DragSpecToBehavior.compile(ov_spec, ov_ctx)
	var ov_r = ov_op.frame(DragFrame.new(Vector2(10, 0)))
	check(ov_r != null and ov_r.preview != null, "withOverlay: result exists")
	var all_ids: Array = []
	_collect_ids(ov_r.preview, all_ids)
	check("dot" in all_ids, "withOverlay: original dot id present")
	var overlay_ids: Array = []
	for id in all_ids:
		if str(id).begins_with("overlay-"):
			overlay_ids.append(id)
	check(overlay_ids.size() > 0, "withOverlay: overlay ids present")
	# upstream: overlay draws on top of preview (adapted to Godot stacking path format)
	var ov_layered = SpeculativeRenderer.layer_elements(ov_r.preview)
	var dot_sp: Array = ov_layered.by_id.get("dot", {}).get("stacking_path", [])
	var overlay_on_top = true
	for oid in overlay_ids:
		var osp: Array = ov_layered.by_id.get(oid, {}).get("stacking_path", [])
		if not _stacking_greater(osp, dot_sp):
			overlay_on_top = false
	check(overlay_on_top, "withOverlay: overlay stacking on top of dot")
	check(ov_r.drop_state.get("x", -999) == 10.0, "withOverlay: drop state unaffected")

	# --- grabPos matches rendered preview (upstream grabPos.test.tsx, feasible cases) ---
	var g_start = {"x": 0.0, "y": 0.0}
	var g_anchor = Vector2(2, 3)
	var g_ctx = DragInitContext.new()
	g_ctx.draggable = make_draggable()
	g_ctx.dragged_id = "dot"
	g_ctx.dragged_path = "dot"
	g_ctx.start_state = g_start.duplicate(true)
	g_ctx.pointer_start = Vector2.ZERO
	g_ctx.anchor_pos = g_anchor

	var g_triangle = [g_start, {"x": 100.0, "y": 0.0}, {"x": 0.0, "y": 100.0}]
	var g_cases = [
		["fixed", DragSpecBuilder.fixed({"x": 30.0, "y": 40.0})],
		["between", DragSpecBuilder.between(g_triangle.duplicate(true))],
		["between (sharpness)", DragSpecBuilder.between(g_triangle.duplicate(true), {"sharpness": 3.0})],
		["between (natural-neighbor)", DragSpecBuilder.between(g_triangle.duplicate(true), {"interpolation": "natural-neighbor"})],
		["closest", DragSpecBuilder.closest([DragSpecBuilder.fixed(g_start), DragSpecBuilder.fixed({"x": 100.0, "y": 0.0}), DragSpecBuilder.fixed({"x": 0.0, "y": 100.0})])],
		["withSnapRadius (unsnapped)", DragSpecBuilder.between(g_triangle.duplicate(true)).with_snap_radius(5.0)],
		["withSnapRadius (snapped)", DragSpecBuilder.between(g_triangle.duplicate(true)).with_snap_radius(50.0)],
	]
	for g_case in g_cases:
		var g_name = g_case[0]
		var g_spec = g_case[1]
		var g_op = DragSpecToBehavior.compile(g_spec, g_ctx)
		var g_frame = DragFrame.new(Vector2(30, 25))
		var g_res = g_op.frame(g_frame)
		check(g_res != null, "grabPos match %s: result" % g_name)
		check(g_res.grab_pos != Vector2(INF, INF), "grabPos match %s: has grab_pos" % g_name)
		var g_preview = g_res.preview
		if g_preview:
			g_preview.update_global_transforms()
		var g_found = _find_dot(g_preview)
		if g_found != null:
			var g_rendered = g_found.global_transform * g_anchor
			check(g_res.grab_pos.distance_to(g_rendered) < 0.01, "grabPos match %s: matches rendered preview" % g_name)
		else:
			check(false, "grabPos match %s: found dot" % g_name)

	# --- changeResult: wrapper that replaces preview drops grabPos (upstream) ---
	var cr_ctx = DragInitContext.new()
	cr_ctx.draggable = make_draggable()
	cr_ctx.dragged_id = "dot"
	cr_ctx.dragged_path = "dot"
	cr_ctx.start_state = {"x": 0.0, "y": 0.0}
	cr_ctx.pointer_start = Vector2.ZERO
	cr_ctx.anchor_pos = Vector2(2, 3)
	var cr_spec = DragSpecBuilder.fixed({"x": 30.0, "y": 40.0}).change_result(func(r): return {"preview": r.preview})
	var cr_op = DragSpecToBehavior.compile(cr_spec, cr_ctx)
	var cr_r = cr_op.frame(DragFrame.new(Vector2(0, 0)))
	check(cr_r != null, "changeResult: result exists")
	check(cr_r.grab_pos == Vector2(INF, INF), "changeResult: preview replaced drops grabPos")

	# changeResult: explicit grabPos preserved
	var cr_spec2 = DragSpecBuilder.fixed({"x": 30.0, "y": 40.0}).change_result(func(r): return {"preview": r.preview, "grab_pos": r.grab_pos})
	var cr_op2 = DragSpecToBehavior.compile(cr_spec2, cr_ctx)
	var cr_r2 = cr_op2.frame(DragFrame.new(Vector2(0, 0)))
	check(cr_r2.grab_pos != Vector2(INF, INF), "changeResult: explicit grabPos preserved")

	# withInitContext: modifies ctx for inner compile
	var wic_ctx = DragInitContext.new()
	wic_ctx.draggable = draggable
	wic_ctx.dragged_id = "dot"
	wic_ctx.dragged_path = "dot"
	wic_ctx.start_state = {"x": 0.0, "y": 0.0}
	wic_ctx.pointer_start = Vector2.ZERO
	wic_ctx.anchor_pos = Vector2(5, 6)
	var captured = {"anchor": Vector2.INF}
	var wic_spec = DragSpecBuilder.fixed({"x": 0.0, "y": 0.0}).with_init_context({"anchor_pos": Vector2.ZERO})
	wic_spec = wic_spec.with_modifier(func(ctx, inner):
		captured["anchor"] = ctx.anchor_pos
		return inner
	)
	var wic_op = DragSpecToBehavior.compile(wic_spec, wic_ctx)
	check(wic_op != null, "withInitContext: compiles")
	check(captured["anchor"] == Vector2.ZERO, "withInitContext: anchor_pos patched for inner")

	print("=== %d/%d P2 Tests Passed ===" % [passed, total])

func _find_dot(p_element: DragElement) -> DragElement:
	if p_element == null:
		return null
	if p_element.id == "dot":
		return p_element
	for child in p_element.children:
		var found = _find_dot(child)
		if found:
			return found
	return null

func _collect_ids(p_element: DragElement, p_out: Array) -> void:
	if p_element == null:
		return
	if p_element.id != "":
		p_out.append(p_element.id)
	for child in p_element.children:
		_collect_ids(child, p_out)

func _stacking_greater(a: Array, b: Array) -> bool:
	var n = min(a.size(), b.size())
	for i in range(n):
		if int(a[i]) != int(b[i]):
			return int(a[i]) > int(b[i])
	if a.size() == b.size():
		return false
	# one is prefix of other: longer is greater if extra element >= 0
	if a.size() > b.size():
		return int(a[n]) >= 0
	return int(b[n]) < 0
