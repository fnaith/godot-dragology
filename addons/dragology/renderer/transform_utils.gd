class_name TransformUtils
extends RefCounted

## Parse SVG transform string into Transform2D
static func parse_transform(p_str: String) -> Transform2D:
    if p_str.strip_edges() == "":
        return Transform2D.IDENTITY

    var result = Transform2D.IDENTITY
    # Match transform functions: translate(x,y), rotate(deg), scale(sx,sy)
    var regex = RegEx.new()
    regex.compile("(\\w+)\\s*\\(([^)]+)\\)")
    var matches = regex.search_all(p_str)

    for m in matches:
        var type_name = m.get_string(1)
        var args_str = m.get_string(2)
        var args = args_str.replace(",", " ").split(" ")
        var nums: Array[float] = []
        for a in args:
            if a.strip_edges() != "":
                nums.append(float(a.strip_edges()))

        match type_name:
            "translate":
                var x = nums[0] if nums.size() > 0 else 0.0
                var y = nums[1] if nums.size() > 1 else 0.0
                result = result.translated(Vector2(x, y))
            "rotate":
                var deg = nums[0] if nums.size() > 0 else 0.0
                var cx = nums[1] if nums.size() > 1 else 0.0
                var cy = nums[2] if nums.size() > 2 else 0.0
                if cx != 0 or cy != 0:
                    result = result.translated(Vector2(-cx, -cy))
                    result = result.rotated(deg_to_rad(deg))
                    result = result.translated(Vector2(cx, cy))
                else:
                    result = result.rotated(deg_to_rad(deg))
            "scale":
                var sx = nums[0] if nums.size() > 0 else 1.0
                var sy = nums[1] if nums.size() > 1 else sx
                result = result.scaled(Vector2(sx, sy))

    return result

## Serialize Transform2D to SVG transform string
## Emits scale, rotate, translate order so that SVG-semantics parse
## (pre-multiply in attribute order) reconstructs T(origin)*R(rotation)*S(scale).
static func serialize_transform(p_transform: Transform2D) -> String:
    var parts: Array[String] = []
    var origin = p_transform.origin
    var rotation = p_transform.get_rotation()
    var scale = p_transform.get_scale()

    if not scale.is_equal_approx(Vector2.ONE):
        if is_equal_approx(scale.x, scale.y):
            parts.append("scale(%s)" % scale.x)
        else:
            parts.append("scale(%s, %s)" % [scale.x, scale.y])
    if absf(rotation) > 0.0001:
        parts.append("rotate(%s)" % rad_to_deg(rotation))
    if not origin.is_equal_approx(Vector2.ZERO):
        parts.append("translate(%s, %s)" % [origin.x, origin.y])

    return " ".join(parts)

## Combine two transform strings (SVG order: t1 then t2)
static func combine_transforms(p_t1: String, p_t2: String) -> String:
    if p_t1.strip_edges() == "":
        return p_t2
    if p_t2.strip_edges() == "":
        return p_t1
    return p_t1 + " " + p_t2

## Lerp between two Transform2D values
static func lerp_transform(p_a: Transform2D, p_b: Transform2D, p_t: float) -> Transform2D:
    var a_rot = p_a.get_rotation()
    var b_rot = p_b.get_rotation()
    var a_scale = p_a.get_scale()
    var b_scale = p_b.get_scale()
    var a_pos = p_a.origin
    var b_pos = p_b.origin

    # Shortest path rotation
    var delta = fmod(b_rot - a_rot, TAU)
    if delta > PI:
        delta -= TAU
    if delta < -PI:
        delta += TAU
    var interp_rot = a_rot + delta * p_t

    var interp_scale = a_scale.lerp(b_scale, p_t)
    var interp_pos = a_pos.lerp(b_pos, p_t)

    return Transform2D(interp_rot, interp_pos).scaled(interp_scale)

## Local to global point transformation
static func local_to_global(p_transforms: Transform2D, p_point: Vector2) -> Vector2:
    return p_transforms * p_point

## Global to local point transformation
static func global_to_local(p_transforms: Transform2D, p_point: Vector2) -> Vector2:
    if absf(p_transforms.determinant()) < 0.000001:
        return p_point
    return p_transforms.affine_inverse() * p_point
