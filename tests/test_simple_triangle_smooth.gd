extends Node2D

var passed = 0
var total = 0
func check(c: bool, l: String) -> void:
    total += 1
    if c: passed += 1; print("  PASS: " + l)
    else: print("  FAIL: " + l)

func _knob_x(ctrl) -> float:
    # find the dragged preview knob "switch" position via result preview
    var r = ctrl.session.current_result
    if r == null or r.preview == null: return -1.0
    r.preview.update_global_transforms()
    var stack = [r.preview]
    while stack.size() > 0:
        var e = stack.pop_back()
        if e.id == "switch":
            return (e.global_transform * Vector2(e.x, e.y)).x
        for ch in e.children: stack.append(ch)
    return -1.0

func _ready() -> void:
    print("=== simple-triangle smooth tests ===")
    var sc = load("res://addons/dragology/examples/simple_triangle_example.tscn").instantiate()
    add_child(sc)
    await get_tree().process_frame
    var ctrl = sc.controller
    check(ctrl != null, "controller exists")
    check(sc._mode == 2, "default mode between")
    # knob at POSITIONS[0]=(10,10), size40 -> center (30,30)
    ctrl._on_pointer_down(Vector2(30, 30))
    ctrl._on_pointer_move(Vector2(55, 30))
    # between: preview should be at intermediate x, not snapped
    var mid = _knob_x(ctrl)
    check(mid > 10.0 and mid < 100.0, "preview interpolates (x=" + str(mid) + ")")
    ctrl._on_pointer_move(Vector2(120, 30))
    ctrl._on_pointer_up(Vector2(120, 30))
    var final = int(ctrl.state.get("posIndex", 0))
    check(final == 1, "drops at posIndex 1")
    print("%d/%d SimpleTriangle Smooth Tests Passed" % [passed, total])
