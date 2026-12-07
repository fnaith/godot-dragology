extends Node2D

## Ported/adapted from upstream Dragology demo: face-creator.
## Adaptation: simplified core (draggable eye/mouth controls via vary+constraints on a fixed face).
## Omitted: full bezier face-outline editor, bulge handles, and all config knobs.

var controller: DragController = null

const CENTER = Vector2(220, 190)
const FACE_R = 120.0
const EYE_R = 12.0

func _initial() -> Dictionary:
	return {
		"eyeY": CENTER.y - 25.0,
		"eyeDx": 40.0,
		"mouthDx": 50.0,
		"mouthY": CENTER.y + 45.0,
		"mouthCurve": 25.0,
	}

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _initial()
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_R and controller != null:
		controller.state = _initial()

func _clamp_inside(p: Vector2, margin: float) -> bool:
	return p.distance_to(CENTER) <= (FACE_R - margin)

func _constrain(s: Dictionary) -> Array:
	var out = []
	var eyeY = float(s.get("eyeY", CENTER.y-25))
	var eyeDx = float(s.get("eyeDx", 40))
	var mouthDx = float(s.get("mouthDx", 50))
	var mouthY = float(s.get("mouthY", CENTER.y+45))
	var mouthCurve = float(s.get("mouthCurve", 25))
	# keep eyes inside face and separated
	out.append_array(DragSpecBuilder.in_order([CENTER.x - FACE_R + 30.0, CENTER.x - eyeDx, CENTER.x - 10.0]))
	out.append_array(DragSpecBuilder.in_order([CENTER.x + 10.0, CENTER.x + eyeDx, CENTER.x + FACE_R - 30.0]))
	out.append_array(DragSpecBuilder.in_order([CENTER.y - FACE_R + 30.0, eyeY, CENTER.y + 10.0]))
	# mouth inside
	out.append_array(DragSpecBuilder.in_order([20.0, mouthDx, FACE_R - 20.0]))
	out.append_array(DragSpecBuilder.in_order([CENTER.y + 10.0, mouthY, CENTER.y + FACE_R - 25.0]))
	out.append_array(DragSpecBuilder.in_order([-60.0, mouthCurve, 60.0]))
	# simple containment checks
	out.append((Vector2(CENTER.x-eyeDx, eyeY).distance_to(CENTER)) - (FACE_R - 20.0))
	out.append((Vector2(CENTER.x+eyeDx, eyeY).distance_to(CENTER)) - (FACE_R - 20.0))
	out.append((Vector2(CENTER.x-mouthDx, mouthY).distance_to(CENTER)) - (FACE_R - 15.0))
	out.append((Vector2(CENTER.x+mouthDx, mouthY).distance_to(CENTER)) - (FACE_R - 15.0))
	return out

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("title", {"text":"Face creator (simplified)", "x":20.0,"y":24.0,"font_size":16,"fill":Color("#111827")}))
	root.add_child(CircleElement.new("face", {"cx":CENTER.x,"cy":CENTER.y,"r":FACE_R,"fill":Color("#fde68a"),"stroke":Color("#92400e"),"stroke_width":3.0}))

	var eyeY = float(p_state.get("eyeY", CENTER.y-25.0))
	var eyeDx = float(p_state.get("eyeDx", 40.0))
	var mouthDx = float(p_state.get("mouthDx", 50.0))
	var mouthY = float(p_state.get("mouthY", CENTER.y+45.0))
	var mouthCurve = float(p_state.get("mouthCurve", 25.0))

	# eyes
	for side in [-1, 1]:
		var ex = CENTER.x + float(side) * eyeDx
		var g = GroupElement.new("eye-%d" % side)
		g.add_child(CircleElement.new("eye-white-%d" % side, {"cx":ex,"cy":eyeY,"r":EYE_R,"fill":Color.WHITE,"stroke":Color("#111827"),"stroke_width":1.5}))
		var pupil = CircleElement.new("eye-pupil-%d" % side, {"cx":ex,"cy":eyeY,"r":5.0,"fill":Color("#111827")})
		pupil.drag_spec_callback = func() -> DragSpec:
			return DragSpecBuilder.vary(p_state.duplicate(true), [["eyeDx"], ["eyeY"]], {"constraint": func(s): return _constrain(s)})
		g.add_child(pupil)
		root.add_child(g)

	# mouth
	var p0 = Vector2(CENTER.x - mouthDx, mouthY)
	var p1 = Vector2(CENTER.x + mouthDx, mouthY)
	var c1 = Vector2(CENTER.x - mouthDx*0.4, mouthY + mouthCurve)
	var c2 = Vector2(CENTER.x + mouthDx*0.4, mouthY + mouthCurve)
	var mouth = PathElement.new("mouth", {"d": "M %.1f %.1f C %.1f %.1f, %.1f %.1f, %.1f %.1f" % [p0.x,p0.y,c1.x,c1.y,c2.x,c2.y,p1.x,p1.y], "fill": Color.TRANSPARENT, "stroke": Color("#9f1239"), "stroke_width": 4.0})
	mouth.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.vary(p_state.duplicate(true), [["mouthDx"], ["mouthY"], ["mouthCurve"]], {"constraint": func(s): return _constrain(s)})
	root.add_child(mouth)

	# control handles
	var h1 = CircleElement.new("mouth-h1", {"cx":p0.x,"cy":p0.y,"r":6.0,"fill":Color("#f43f5e")})
	h1.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.vary(p_state.duplicate(true), [["mouthDx"], ["mouthY"]], {"constraint": func(s): return _constrain(s)})
	root.add_child(h1)
	var h2 = CircleElement.new("mouth-h2", {"cx":p1.x,"cy":p1.y,"r":6.0,"fill":Color("#f43f5e")})
	h2.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.vary(p_state.duplicate(true), [["mouthDx"], ["mouthY"]], {"constraint": func(s): return _constrain(s)})
	root.add_child(h2)
	var hc = CircleElement.new("mouth-curve", {"cx":CENTER.x,"cy":mouthY+mouthCurve,"r":6.0,"fill":Color("#fb7185")})
	hc.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.vary(p_state.duplicate(true), [["mouthCurve"]], {"constraint": func(s): return _constrain(s)})
	root.add_child(hc)

	return root
