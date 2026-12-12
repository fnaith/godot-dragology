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

func _nearest_edge_point(p: Vector2) -> Vector2:
    var pts = [Vector2(10,10), Vector2(100,10), Vector2(55,90)]
    var off = Vector2(20,20)
    var best = p; var best_d = INF
    for i in range(3):
        var a = pts[i]+off; var b = pts[(i+1)%3]+off
        var raw = p
        var ab = b - a; var t = clampf((raw-a).dot(ab)/ab.length_squared(), 0.0, 1.0)
        var proj = a + ab*t - off; var d = raw.distance_squared_to(proj+off)
        if d < best_d: best_d = d; best = proj
    return best

func _ready() -> void:
    print("=== simple-triangle edge tests ===")
    var sc = load("res://addons/dragology/examples/simple_triangle_example.tscn").instantiate()
    add_child(sc)
    await get_tree().process_frame
    var ctrl = sc.controller
    check(ctrl != null, "controller exists")

    # top edge drag: knob stays on y=10, interpolates x
    ctrl._on_pointer_down(Vector2(30, 30))
    ctrl._on_pointer_move(Vector2(55, 30))
    var mid = _knob_pos(ctrl)
    check(mid.y <= 10.1 and mid.x > 10.0 and mid.x < 100.0, "top edge smooth (pos=" + str(mid) + ")")

    # centroid pointer: must project to nearest edge, not sit in interior
    ctrl._on_pointer_move(Vector2(55, 37))
    var cp = _knob_pos(ctrl)
    var ep = _nearest_edge_point(Vector2(55,37))
    check(cp.distance_to(ep) < 3.0, "centroid clamps to edge (pos=" + str(cp) + " expected=" + str(ep) + ")")

    # edge locked: after selecting edge 0->1, a big move toward vertex 2 must stay on edge 0->1 (y stays 10)
    ctrl._on_pointer_move(Vector2(75, 110))
    var lp = _knob_pos(ctrl)
    check(lp.y <= 10.1, "edge locked, no switch to another edge (pos=" + str(lp) + ")")

    ctrl._on_pointer_move(Vector2(120, 30))
    ctrl._on_pointer_up(Vector2(120, 30))
    check(int(ctrl.state.get("posIndex", 0)) == 1, "drops at posIndex 1")
    print("%d/%d SimpleTriangle Edge Tests Passed" % [passed, total])
