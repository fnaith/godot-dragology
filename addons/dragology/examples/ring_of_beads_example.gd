extends Node2D

## Ported from upstream Dragology demo: ring-of-beads.
## Stage selectable via keys 1-3.

var controller: DragController = null

const RADIUS = 100.0
const CIRCLE_R = 24.0
const COLORS = ["#e8b4b8", "#b4d4e8", "#b8e8b4", "#e8d4b4", "#d4b4e8"]
const STAGES = ["closest", "closest+floating", "whenFar+floating+onDrop"]

var _stage := 2

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"beads": ["A","B","C","D","E"]}
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := event as InputEventKey
	var changed = false
	if k.keycode == KEY_1: _stage = 0; changed = true
	elif k.keycode == KEY_2: _stage = 1; changed = true
	elif k.keycode == KEY_3: _stage = 2; changed = true
	if changed and controller != null:
		controller.state = controller.state.duplicate(true)

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.transform = Transform2D(0, Vector2(150,150))
	root.add_child(TextElement.new("hint", {"text":"stage=%s (1-4)" % STAGES[_stage], "x":-120.0,"y":-130.0,"font_size":10,"fill":Color("#374151")}))
	root.add_child(CircleElement.new("ring", {"cx":0.0,"cy":0.0,"r":RADIUS,"fill":Color.TRANSPARENT,"stroke":Color("#e0e0e0"),"stroke_width":1.5}))
	var beads: Array = p_state.get("beads", [])
	var n = beads.size()
	for idx in range(n):
		var bead = str(beads[idx])
		var angle = (float(idx) / float(n)) * TAU - PI / 2.0
		var p = Vector2.from_angle(angle) * RADIUS
		var g = GroupElement.new(bead)
		g.transform = Transform2D(0, p)
		var is_dragged = bead == p_dragged_id
		g.props["dragologyZIndex"] = 2 if is_dragged else 1
		var color_idx = clampi(bead.unicode_at(0) - 65, 0, COLORS.size()-1)
		g.add_child(CircleElement.new("c-" + bead, {"cx":0.0,"cy":0.0,"r":CIRCLE_R,"fill":Color(COLORS[color_idx]),"stroke":Color("#999999"),"stroke_width":1.5}))
		g.add_child(TextElement.new("t-" + bead, {"text":bead,"x":0.0,"y":5.0,"font_size":16,"fill":Color("#333333"),"text_anchor":"middle"}))
		g.drag_spec_callback = func() -> DragSpec:
			var new_states = []
			for target_idx in range(n):
				var ns = p_state.duplicate(true)
				var nb = (ns.get("beads", []) as Array).duplicate()
				nb.remove_at(idx)
				nb.insert(target_idx, bead)
				ns["beads"] = nb
				new_states.append(DragSpecBuilder.fixed(ns))
			var base = DragSpecBuilder.closest(new_states)
			if _stage == 0:
				return base
			if _stage == 1:
				return base.with_floating()
			if _stage == 2:
				var removed = p_state.duplicate(true)
				var rb = (removed.get("beads", []) as Array).duplicate()
				rb.remove_at(idx)
				removed["beads"] = rb
				return base.when_far(DragSpecBuilder.fixed(removed).on_drop(func(_s): return p_state.duplicate(true)), {"gap": 65.0}).with_floating()
			# stage 3: between
			return DragSpecBuilder.between(new_states)
		root.add_child(g)
	return root
