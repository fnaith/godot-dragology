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
    print("=== chainNow tests ===")
    var scene = load("res://addons/dragology/examples/linear_track_chained_example.tscn").instantiate()
    add_child(scene)
    await get_tree().process_frame
    var ctrl = scene.controller
    check(ctrl != null, "controller exists")
    check(int(ctrl.state.get("value", 0)) == 0, "initial value 0")

    # knob at value 0: _pos(0)=Vector2(0,40), rect 40x40 -> center (20,60)
    ctrl._on_pointer_down(Vector2(20, 60))
    # drag right through all positions; _pos(1)=(100,0) center(120,20)
    # _pos(2)=(200,40) center(220,60)
    # _pos(3)=(300,0) center(320,20)
    ctrl._on_pointer_move(Vector2(120, 20))
    ctrl._on_pointer_move(Vector2(220, 60))
    ctrl._on_pointer_move(Vector2(320, 20))
    ctrl._on_pointer_up(Vector2(320, 20))
    var final = int(ctrl.state.get("value", 0))
    check(final == 3, "single drag advances to value 3 (got " + str(final) + ")")

    # backward chain 3 -> 0 in one drag
    ctrl._on_pointer_down(Vector2(320, 20))
    ctrl._on_pointer_move(Vector2(220, 60))
    ctrl._on_pointer_move(Vector2(120, 20))
    ctrl._on_pointer_move(Vector2(20, 60))
    ctrl._on_pointer_up(Vector2(20, 60))
    var back = int(ctrl.state.get("value", 0))
    check(back == 0, "single backward drag returns to value 0 (got " + str(back) + ")")

    print("%d/%d ChainNow Tests Passed" % [passed, total])
