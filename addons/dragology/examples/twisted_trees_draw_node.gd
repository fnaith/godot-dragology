extends Node2D
## Batched draw node for twisted-trees (Tier 1 wrapper). Non-interactive visuals only.

var draw_props: Dictionary = {"circles": [], "polylines": []}

func set_draw_props(p: Dictionary) -> void:
	draw_props = p
	queue_redraw()

func _dragology_get_interpolatable_props() -> Dictionary:
	# Non-interpolated batched payload; updated via set_draw_props() from render.
	return {}

func _dragology_get_bounds() -> Rect2:
	var has_any := false
	var minp := Vector2.ZERO
	var maxp := Vector2.ZERO
	for c in draw_props.get("circles", []):
		var cx = float(c.get("cx",0)); var cy=float(c.get("cy",0)); var r=float(c.get("r",0))
		var a = Vector2(cx-r,cy-r); var b = Vector2(cx+r,cy+r)
		if not has_any: minp=a; maxp=b; has_any=true
		else:
			minp.x=minf(minp.x,a.x); minp.y=minf(minp.y,a.y); maxp.x=maxf(maxp.x,b.x); maxp.y=maxf(maxp.y,b.y)
	for pl in draw_props.get("polylines", []):
		for pt in pl.get("points", []):
			var p2: Vector2 = pt
			if not has_any: minp=p2; maxp=p2; has_any=true
			else:
				minp.x=minf(minp.x,p2.x); minp.y=minf(minp.y,p2.y); maxp.x=maxf(maxp.x,p2.x); maxp.y=maxf(maxp.y,p2.y)
	return Rect2(minp, maxp-minp) if has_any else Rect2()

func _dragology_apply_props(_p: Dictionary) -> void:
	# Driven by example _process() for frame-accurate sync with interpolated node positions.
	pass


func _dragology_interpolate_props(_start_props: Dictionary, end_props: Dictionary, _t: float) -> void:
	# No numeric interpolation; just redraw.
	queue_redraw()

func _draw() -> void:
	for c in draw_props.get("circles", []):
		var cx = float(c.get("cx",0)); var cy=float(c.get("cy",0)); var r=float(c.get("r",0))
		var fill: Color = c.get("fill", Color.LIGHT_GRAY)
		draw_circle(Vector2(cx,cy), r, fill)
	for pl in draw_props.get("polylines", []):
		var pts: Array = pl.get("points", [])
		if pts.size() < 2:
			continue
		var col: Color = pl.get("stroke", Color.BLACK)
		var w := float(pl.get("width", 2.0))
		for i in range(pts.size() - 1):
			draw_line(pts[i], pts[i+1], col, w, true)
