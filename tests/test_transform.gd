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
    print("=== Transform Tests ===")
    
    # parse_transform: translate
    var t1 = TransformUtils.parse_transform("translate(10, 20)")
    check(t1.origin.is_equal_approx(Vector2(10, 20)), "parse: translate")
    
    # parse: rotate
    var t2 = TransformUtils.parse_transform("rotate(45)")
    check(absf(t2.get_rotation() - deg_to_rad(45)) < 0.001, "parse: rotate")
    
    # parse: scale
    var t3 = TransformUtils.parse_transform("scale(2)")
    check(t3.get_scale().is_equal_approx(Vector2(2, 2)), "parse: scale")
    
    # parse: scale two values
    var t4 = TransformUtils.parse_transform("scale(2, 3)")
    check(t4.get_scale().is_equal_approx(Vector2(2, 3)), "parse: scale(2,3)")
    
    # parse: multiple transforms
    var t5 = TransformUtils.parse_transform("translate(10, 20) rotate(45) scale(2)")
    check(absf(t5.get_rotation() - deg_to_rad(45)) < 0.001, "parse: multi rotation")
    check(t5.get_scale().is_equal_approx(Vector2(2, 2)), "parse: multi scale")
    
    # parse: empty string
    var t6 = TransformUtils.parse_transform("")
    check(t6 == Transform2D.IDENTITY, "parse: empty string")
    
    # serialize: round-trip translate
    var s1 = TransformUtils.serialize_transform(Transform2D(0, Vector2(10, 20)))
    check("translate" in s1 and "10" in s1, "serialize: translate")
    
    # lerp_transform
    var la = Transform2D(0, Vector2(0, 0))
    var lb = Transform2D(0, Vector2(100, 100))
    var lerped = TransformUtils.lerp_transform(la, lb, 0.5)
    check(lerped.origin.is_equal_approx(Vector2(50, 50)), "lerp: translate midpoint")
    
    # lerp at t=0
    var l0 = TransformUtils.lerp_transform(la, lb, 0.0)
    check(l0.origin.is_equal_approx(Vector2(0, 0)), "lerp: t=0")
    
    # lerp at t=1
    var l1 = TransformUtils.lerp_transform(la, lb, 1.0)
    check(l1.origin.is_equal_approx(Vector2(100, 100)), "lerp: t=1")
    
    # local_to_global
    var pt = TransformUtils.local_to_global(Transform2D(0, Vector2(10, 20)), Vector2(5, 5))
    check(pt.is_equal_approx(Vector2(15, 25)), "local_to_global")
    
    # global_to_local
    var pt2 = TransformUtils.global_to_local(Transform2D(0, Vector2(10, 20)), Vector2(15, 25))
    check(pt2.is_equal_approx(Vector2(5, 5)), "global_to_local")
    
    print("=== %d/%d Transform Tests Passed ===" % [passed, total])