extends Node2D

var passed = 0
var total = 0
func check(c: bool, l: String) -> void:
    total += 1
    if c: passed += 1; print("  PASS: " + l)
    else: print("  FAIL: " + l)

func _knob_pos(ctrl) -> Vector2:
    var r = ctrl.session.current_result
    if r == null or r.preview == null: return Vector2(-1,-1)
    r.preview.update_global_transforms()
    var stack = [r.preview]
    while stack.size() > 0:
        var e = stack.pop_back()
        if e.id == "switch":
            return e.global_transform * Vector2(e.x, e.y)
        for ch in e.children: stack.append(ch)
    return Vector2(-1,-1)

func _ready() -> void:
    print("=== simple-triangle between tests ===")
    var sc = load("res://addons/dragology/examples/simple_triangle_example.tscn").instantiate()
    add_child(sc)
    await get_tree().process_frame
    var ctrl = sc.controller
    check(ctrl != null, "controller exists")

    # from vertex 0, smooth interpolation toward vertex 1
    ctrl._on_pointer_down(Vector2(30, 30))
    ctrl._on_pointer_move(Vector2(55, 30))
    var mid = _knob_pos(ctrl)
    check(mid.x > 10.0 and mid.x < 100.0, "smooth interpolation (pos=" + str(mid) + ")")

    # can transfer to vertex 1
    ctrl._on_pointer_move(Vector2(120, 30))
    ctrl._on_pointer_up(Vector2(120, 30))
    check(int(ctrl.state.get("posIndex", 0)) == 1, "can transfer to vertex 1")

    # can transfer to vertex 2 from vertex 1
    ctrl._on_pointer_down(Vector2(120, 30))
    ctrl._on_pointer_move(Vector2(75, 110))
    ctrl._on_pointer_up(Vector2(75, 110))
    check(int(ctrl.state.get("posIndex", 0)) == 2, "can transfer to vertex 2")

    # can transfer back to vertex 0
    ctrl._on_pointer_down(Vector2(75, 110))
    ctrl._on_pointer_move(Vector2(30, 30))
    ctrl._on_pointer_up(Vector2(30, 30))
    check(int(ctrl.state.get("posIndex", 0)) == 0, "can transfer to vertex 0")

    print("%d/%d SimpleTriangle Between Tests Passed" % [passed, total])
