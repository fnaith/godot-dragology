extends Node2D

## Ported from upstream Dragology demo: rectangle.

var controller: DragController = null

const W = 400.0
const H = 300.0
const HANDLE_HIT = 14.0
const CORNER_SIZE = 18.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"x": 80.0, "y": 60.0, "w": 200.0, "h": 140.0}
	controller.draggable = _render_draggable
	add_child(controller)

func _L(s: Dictionary) -> float: return float(s.get("x",0.0))
func _R(s: Dictionary) -> float: return float(s.get("x",0.0)) + float(s.get("w",0.0))
func _T(s: Dictionary) -> float: return float(s.get("y",0.0))
func _B(s: Dictionary) -> float: return float(s.get("y",0.0)) + float(s.get("h",0.0))

func _constraint(s: Dictionary) -> Array:
	return [
		float(s.get("w",0.0)) - 40.0,
		float(s.get("h",0.0)) - 30.0,
		_L(s) - 0.0,
		_T(s) - 0.0,
		W - _R(s),
		H - _B(s),
	]

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var x = float(p_state.get("x",0.0)); var y = float(p_state.get("y",0.0))
	var w = float(p_state.get("w",0.0)); var h = float(p_state.get("h",0.0))
	var params = [["x"],["y"],["w"],["h"]]

	var body = RectElement.new("body", {"x":0.0,"y":0.0,"width":w,"height":h,"fill":Color("#5b9bf5"),"stroke":Color("#3b82f6"),"stroke_width":2.0,"rx":6.0,"ry":6.0})
	body.transform = Transform2D(0, Vector2(x,y))
	body.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.vary(p_state.duplicate(true), [["x"],["y"]], {"constraint": func(s): return _constraint(s)})
	root.add_child(body)

	# edges
	var edges = [
		{"id":"handle-top","x":x+CORNER_SIZE,"y":y-HANDLE_HIT/2.0,"w":maxf(0.0,w-2*CORNER_SIZE),"h":HANDLE_HIT,"pin":[func(s): return _B(s), func(s): return _L(s), func(s): return _R(s)]},
		{"id":"handle-bottom","x":x+CORNER_SIZE,"y":y+h-HANDLE_HIT/2.0,"w":maxf(0.0,w-2*CORNER_SIZE),"h":HANDLE_HIT,"pin":[func(s): return _T(s), func(s): return _L(s), func(s): return _R(s)]},
		{"id":"handle-left","x":x-HANDLE_HIT/2.0,"y":y+CORNER_SIZE,"w":HANDLE_HIT,"h":maxf(0.0,h-2*CORNER_SIZE),"pin":[func(s): return _T(s), func(s): return _R(s), func(s): return _B(s)]},
		{"id":"handle-right","x":x+w-HANDLE_HIT/2.0,"y":y+CORNER_SIZE,"w":HANDLE_HIT,"h":maxf(0.0,h-2*CORNER_SIZE),"pin":[func(s): return _T(s), func(s): return _L(s), func(s): return _B(s)]},
	]
	for e in edges:
		var handle = RectElement.new(e["id"], {"x":e["x"],"y":e["y"],"width":e["w"],"height":e["h"],"fill":Color(0,0,0,0)})
		var pin_funcs = e["pin"]
		handle.drag_spec_callback = func() -> DragSpec:
			return DragSpecBuilder.vary(p_state.duplicate(true), params, {"pin": pin_funcs, "constraint": func(s): return _constraint(s)})
		root.add_child(handle)

	# corners (visible affordances)
	var corners = [
		{"id":"handle-tl","x":x-CORNER_SIZE/2.0,"y":y-CORNER_SIZE/2.0,"pin":[func(s): return _R(s), func(s): return _B(s)]},
		{"id":"handle-tr","x":x+w-CORNER_SIZE/2.0,"y":y-CORNER_SIZE/2.0,"pin":[func(s): return _L(s), func(s): return _B(s)]},
		{"id":"handle-bl","x":x-CORNER_SIZE/2.0,"y":y+h-CORNER_SIZE/2.0,"pin":[func(s): return _R(s), func(s): return _T(s)]},
		{"id":"handle-br","x":x+w-CORNER_SIZE/2.0,"y":y+h-CORNER_SIZE/2.0,"pin":[func(s): return _L(s), func(s): return _T(s)]},
	]
	for c in corners:
		root.add_child(RectElement.new(c["id"]+"-vis", {"x":c["x"]+4.0,"y":c["y"]+4.0,"width":CORNER_SIZE-8.0,"height":CORNER_SIZE-8.0,"fill":Color.WHITE,"stroke":Color("#3b82f6"),"stroke_width":1.0,"rx":2.0,"ry":2.0}))
		var handle = RectElement.new(c["id"], {"x":c["x"],"y":c["y"],"width":CORNER_SIZE,"height":CORNER_SIZE,"fill":Color(0,0,0,0)})
		var pin_funcs = c["pin"]
		handle.drag_spec_callback = func() -> DragSpec:
			return DragSpecBuilder.vary(p_state.duplicate(true), params, {"pin": pin_funcs, "constraint": func(s): return _constraint(s)})
		root.add_child(handle)
	return root
