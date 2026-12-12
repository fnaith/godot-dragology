extends Node2D

var passed = 0
var total = 0
func check(c: bool, l: String) -> void:
    total += 1
    if c: passed += 1; print("  PASS: " + l)
    else: print("  FAIL: " + l)

func _load(scene: String):
    var inst = load("res://addons/dragology/examples/" + scene).instantiate()
    add_child(inst); return inst

func _drag(inst, from: Vector2, to: Vector2) -> void:
    var ctrl = inst.controller
    ctrl._on_pointer_down(from)
    ctrl._on_pointer_move(to)
    ctrl._on_pointer_up(to)

func _ready() -> void:
    print("=== simple-triangle four modes tests ===")
    var c = _load("simple_triangle_closest_example.tscn")
    var b = _load("simple_triangle_between_example.tscn")
    var cf = _load("simple_triangle_floating_example.tscn")
    var bf = _load("simple_triangle_between_floating_example.tscn")
    var c2 = _load("simple_triangle_closest_example.tscn")
    await get_tree().process_frame

    # closest: only vertex renderings are reachable; smooth movement is animation between them
    var vertex_positions = [Vector2(10,10), Vector2(100,10), Vector2(55,90)]
    var grab_points = [Vector2(30,30), Vector2(120,30), Vector2(75,110)]
    c.controller._on_pointer_down(grab_points[0])
    var test_pointers = [
        grab_points[0].lerp(grab_points[1], 0.25),
        grab_points[0].lerp(grab_points[1], 0.5),
        grab_points[0].lerp(grab_points[1], 0.75),
        grab_points[1].lerp(grab_points[2], 0.5),
        grab_points[2].lerp(grab_points[0], 0.5),
        (grab_points[0] + grab_points[1] + grab_points[2]) / 3.0,
        Vector2(60,45),
    ]
    for test_pointer in test_pointers:
        c.controller._on_pointer_move(test_pointer)
        var cr = c.controller.session.current_result
        var drop_state = cr.drop_state if cr else {}
        var chosen_idx = int(drop_state.get("posIndex", -1))
        check(drop_state == {"posIndex": chosen_idx} and chosen_idx in [0, 1, 2],
            "drop_state is a vertex at pointer " + str(test_pointer) + ": " + str(drop_state))
        var rendered_pos = Vector2.INF
        if cr and cr.preview:
            var rendered_switch = c.controller._find_element_by_id(cr.preview, "switch")
            if rendered_switch:
                rendered_pos = rendered_switch.transform.origin
        check(chosen_idx in [0, 1, 2] and rendered_pos == vertex_positions[chosen_idx],
            "rendered switch is at chosen vertex for pointer " + str(test_pointer) + " (pos=" + str(rendered_pos) + ")")
    var release_pointer = grab_points[0].lerp(grab_points[1], 0.5)
    c.controller._on_pointer_move(release_pointer)
    c.controller._on_pointer_up(release_pointer)
    var final_idx = int(c.controller.state.get("posIndex", -1))
    check(final_idx in [0, 1, 2], "release on an edge chooses a vertex (state=" + str(c.controller.state) + ")")
    check(c.controller._drop_tween != null and c.controller._drop_tween.is_valid(),
        "vertex transitions use smooth drop animation")
    # direction-aware: from vertex 0, dragging toward vertex 2 reaches 2 (not forced to 1)
    _drag(c2, Vector2(30,30), Vector2(75,110))
    check(int(c2.controller.state.get("posIndex",0)) == 2, "closest follows drag direction to vertex 2")

    # between: smooth + transfer to any vertex
    b.controller._on_pointer_down(Vector2(30,30))
    b.controller._on_pointer_move(Vector2(55,30))
    var r = b.controller.session.current_result
    var mid_x = -1.0
    if r and r.preview:
        r.preview.update_global_transforms()
        var stack=[r.preview]
        while stack.size()>0:
            var e=stack.pop_back()
            if e.id=="switch": mid_x=(e.global_transform*Vector2(e.x,e.y)).x; break
            for ch in e.children: stack.append(ch)
    check(mid_x > 10.0 and mid_x < 100.0, "between smooth interpolation (x=" + str(mid_x) + ")")
    b.controller._on_pointer_move(Vector2(120,30))
    b.controller._on_pointer_up(Vector2(120,30))
    check(int(b.controller.state.get("posIndex",0)) == 1, "between transfers to vertex 1")
    _drag(b, Vector2(120,30), Vector2(75,110))
    check(int(b.controller.state.get("posIndex",0)) == 2, "between transfers to vertex 2")

    # floating variants
    _drag(cf, Vector2(30,30), Vector2(120,30))
    check(int(cf.controller.state.get("posIndex",0)) == 1, "closest+floating transfers")
    _drag(bf, Vector2(30,30), Vector2(120,30))
    check(int(bf.controller.state.get("posIndex",0)) == 1, "between+floating transfers")

    print("%d/%d SimpleTriangle Four Modes Tests Passed" % [passed, total])
