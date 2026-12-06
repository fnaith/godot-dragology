extends Node2D

## Ported from upstream Dragology demo: linked-sliders.

var controller: DragController = null

const N = 5
const W = 240.0
const H = 6.0
const R = 10.0
const SPACING = 36.0
const X0 = 40.0
const Y0 = 30.0

func _ready() -> void:
	var vals = []
	for i in range(N):
		vals.append(((i + 1.0) / (N + 1.0)) * W)
	controller = DragController.new()
	controller.initial_state = {"values": vals}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var values: Array = p_state.get("values", [])
	for i in range(values.size()):
		var value = float(values[i])
		var g = GroupElement.new("slider-%d" % i)
		g.transform = Transform2D(0, Vector2(X0, Y0 + i * SPACING))
		g.add_child(RectElement.new("track-bg-%d" % i, {"x":0.0,"y":-H/2.0,"width":W,"height":H,"rx":H/2.0,"ry":H/2.0,"fill":Color("#e5e7eb")}))
		g.add_child(RectElement.new("track-fill-%d" % i, {"x":0.0,"y":-H/2.0,"width":value,"height":H,"rx":H/2.0,"ry":H/2.0,"fill":Color("#3b82f6")}))
		var thumb = CircleElement.new("thumb-%d" % i, {"cx":0.0,"cy":0.0,"r":R,"fill":Color.WHITE,"stroke":Color("#d1d5db"),"stroke_width":1.5})
		thumb.transform = Transform2D(0, Vector2(value, 0))
		thumb.drag_spec_callback = func() -> DragSpec:
			return DragSpecBuilder.vary_func([0.0], func(params: Array) -> Dictionary:
				var delta = float(params[0]) if params.size() > 0 else 0.0
				var ns = p_state.duplicate(true)
				var nv = (ns.get("values", []) as Array).duplicate(true)
				for j in range(i, nv.size()):
					nv[j] = float(nv[j]) + delta
				ns["values"] = nv
				return ns
			, {
				"constraint": func(s: Dictionary):
					var out = []
					var vs: Array = s.get("values", [])
					for v in vs:
						out.append_array(DragSpecBuilder.in_order([0.0, float(v), W]))
					return out
			})
		g.add_child(thumb)
		g.add_child(TextElement.new("label-%d" % i, {"text":str(i+1),"x":-10.0,"y":4.0,"font_size":11,"fill":Color("#9ca3af"),"text_anchor":"end"}))
		g.add_child(TextElement.new("value-%d" % i, {"text":str(int(round(value))),"x":W+12.0,"y":4.0,"font_size":11,"fill":Color("#374151")}))
		root.add_child(g)
	return root
