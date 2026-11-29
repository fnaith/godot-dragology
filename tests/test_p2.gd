extends Node2D

var passed = 0
var total = 0

func check(cond: bool, name: String) -> void:
    total += 1
    if cond:
        passed += 1
        print("  PASS: " + name)
    else:
        print("  FAIL: " + name)

func make_draggable() -> Callable:
    return func(state: Dictionary, dragged_id: String) -> DragElement:
        var group = GroupElement.new("root")
        var circle = CircleElement.new("dot", {
            "cx": state.get("x", 0), "cy": state.get("y", 0), "r": 5,
            "fill": Color.RED
        })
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
    
    print("=== %d/%d P2 Tests Passed ===" % [passed, total])
