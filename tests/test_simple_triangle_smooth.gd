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

    # closest: glide along one edge, no switch until reaching a vertex
    c.controller._on_pointer_down(Vector2(30,30))
    c.controller._on_pointer_move(Vector2(55,30))
    var cr = c.controller.session.current_result
    var cx = -1.0
    if cr and cr.preview:
        cr.preview.update_global_transforms()
        var st=[cr.preview]
        while st.size()>0:
            var e=st.pop_back()
            if e.id=="switch": cx=(e.global_transform*Vector2(e.x,e.y)).x; break
            for ch in e.children: st.append(ch)
    check(cx > 10.0 and cx < 100.0, "closest glides smoothly (x=" + str(cx) + ")")
    # continuous drag: from edge 0->1, move toward vertex 2 in the same gesture
    c.controller._on_pointer_move(Vector2(75, 110))
    var cr2 = c.controller.session.current_result
    var cp = Vector2(-1,-1)
    if cr2 and cr2.preview:
        cr2.preview.update_global_transforms()
        var st2=[cr2.preview]
        while st2.size()>0:
            var e2=st2.pop_back()
            if e2.id=="switch": cp=e2.global_transform*Vector2(e2.x,e2.y); break
            for ch in e2.children: st2.append(ch)
    check(cp.distance_to(Vector2(55,90)) < 20.0, "continuous drag reaches vertex 2 without release (pos=" + str(cp) + ")")
    # reach vertex 1, then transfer to vertex 2
    c.controller._on_pointer_move(Vector2(120, 30))
    c.controller._on_pointer_up(Vector2(120, 30))
    check(int(c.controller.state.get("posIndex",0)) == 1, "closest reaches vertex 1")
    _drag(c, Vector2(120,30), Vector2(75,110))
    check(int(c.controller.state.get("posIndex",0)) == 2, "closest transfers from vertex 1 to 2")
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
