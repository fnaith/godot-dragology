extends Node2D

## Tier 1 custom component pilot (ADR 0003): batched draw via Node2D._draw().
## Props schema:
## - points: Array[Vector2] (or Array of Vector2)
## - stroke: Color
## - width: float
## - radius: float
## - fill: Color

var draw_props: Dictionary = {
	"points": [],
	"stroke": Color(0.2, 0.2, 0.2, 1.0),
	"width": 3.0,
	"radius": 8.0,
	"fill": Color(0.2, 0.6, 1.0, 1.0),
}

func set_draw_props(p: Dictionary) -> void:
	draw_props = p.duplicate(true)
	queue_redraw()

func _dragology_get_interpolatable_props() -> Dictionary:
	# Flatten points into numeric props for generic interpolation.
	var out := {
		"stroke": draw_props.get("stroke", Color.BLACK),
		"width": float(draw_props.get("width", 3.0)),
		"radius": float(draw_props.get("radius", 8.0)),
		"fill": draw_props.get("fill", Color.WHITE),
		"count": float((draw_props.get("points", []) as Array).size()),
	}
	var pts: Array = draw_props.get("points", [])
	for i in range(pts.size()):
		var pt: Vector2 = pts[i]
		out["p%dx" % i] = pt.x
		out["p%dy" % i] = pt.y
	return out

func _dragology_get_bounds() -> Rect2:
	var pts: Array = draw_props.get("points", [])
	if pts.is_empty():
		return Rect2(0, 0, 0, 0)
	var r := float(draw_props.get("radius", 8.0))
	var minp: Vector2 = pts[0]
	var maxp: Vector2 = pts[0]
	for i in range(1, pts.size()):
		var pt: Vector2 = pts[i]
		minp.x = minf(minp.x, pt.x)
		minp.y = minf(minp.y, pt.y)
		maxp.x = maxf(maxp.x, pt.x)
		maxp.y = maxf(maxp.y, pt.y)
	return Rect2(minp - Vector2(r, r), (maxp - minp) + Vector2(r * 2.0, r * 2.0))

func _dragology_apply_props(p: Dictionary) -> void:
	# SyncLayer hook: apply already-computed props.
	var count := int(round(float(p.get("count", 0.0))))
	var pts: Array = []
	for i in range(count):
		pts.append(Vector2(float(p.get("p%dx" % i, 0.0)), float(p.get("p%dy" % i, 0.0))))
	draw_props = {
		"points": pts,
		"stroke": p.get("stroke", Color.BLACK),
		"width": float(p.get("width", 3.0)),
		"radius": float(p.get("radius", 8.0)),
		"fill": p.get("fill", Color.WHITE),
	}
	queue_redraw()

func _dragology_interpolate_props(start_props: Dictionary, end_props: Dictionary, t: float) -> void:
	var count := int(round(lerpf(float(start_props.get("count", 0.0)), float(end_props.get("count", 0.0)), t)))
	var interp := {
		"count": float(count),
		"stroke": (start_props.get("stroke", Color.BLACK) as Color).lerp(end_props.get("stroke", Color.BLACK) as Color, t),
		"width": lerpf(float(start_props.get("width", 3.0)), float(end_props.get("width", 3.0)), t),
		"radius": lerpf(float(start_props.get("radius", 8.0)), float(end_props.get("radius", 8.0)), t),
		"fill": (start_props.get("fill", Color.WHITE) as Color).lerp(end_props.get("fill", Color.WHITE) as Color, t),
	}
	for i in range(count):
		var sx := float(start_props.get("p%dx" % i, 0.0))
		var sy := float(start_props.get("p%dy" % i, 0.0))
		var ex := float(end_props.get("p%dx" % i, sx))
		var ey := float(end_props.get("p%dy" % i, sy))
		interp["p%dx" % i] = lerpf(sx, ex, t)
		interp["p%dy" % i] = lerpf(sy, ey, t)
	_dragology_apply_props(interp)

func _draw() -> void:
	var pts: Array = draw_props.get("points", [])
	if pts.size() >= 2:
		var stroke: Color = draw_props.get("stroke", Color.BLACK)
		var width := float(draw_props.get("width", 3.0))
		for i in range(pts.size() - 1):
			draw_line(pts[i], pts[i + 1], stroke, width, true)
	var radius := float(draw_props.get("radius", 8.0))
	var fill: Color = draw_props.get("fill", Color.WHITE)
	for i in range(pts.size()):
		draw_circle(pts[i], radius, fill)
		draw_arc(pts[i], radius, 0.0, TAU, 24, Color(0,0,0,0.25), 1.0, true)
