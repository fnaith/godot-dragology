extends Node2D

## Ported from upstream Dragology demo: simple-triangle-custom.

var controller: DragController = null

const POSITIONS = [Vector2(10,10), Vector2(100,10), Vector2(55,90)]
const SQUARE_SIZE = 40.0
const HALF = Vector2(20,20)

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"posIndex": 0}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	for i in range(POSITIONS.size()):
		var pos = POSITIONS[i]
		root.add_child(RectElement.new("bg-%d" % i, {"x":pos.x,"y":pos.y,"width":SQUARE_SIZE,"height":SQUARE_SIZE,"rx":4.0,"ry":4.0,"fill":Color.TRANSPARENT,"stroke":Color("#cbd5e1"),"stroke_width":1.0}))
	var cur = POSITIONS[int(p_state.get("posIndex",0))]
	var sq = RectElement.new("switch", {"x":0.0,"y":0.0,"width":SQUARE_SIZE,"height":SQUARE_SIZE,"rx":4.0,"ry":4.0,"fill":Color("#4a90d9"),"stroke":Color("#2f6aa8"),"stroke_width":1.0})
	sq.transform = Transform2D(0, cur)
	sq.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.custom(func(ctx: DragInitContext) -> Operator:
			var op = _TriangleCustomOp.new(ctx, POSITIONS)
			return op
		)
	root.add_child(sq)
	var center = (POSITIONS[0] + POSITIONS[1] + POSITIONS[2]) / 3.0
	root.add_child(LineElement.new("line", {"x1":center.x+HALF.x,"y1":center.y+HALF.y,"x2":cur.x+HALF.x,"y2":cur.y+HALF.y,"stroke":Color("#cbd5e1"),"stroke_width":6.0}))
	return root

class _TriangleCustomOp extends Operator:
	var _positions: Array
	func _init(p_ctx: DragInitContext, p_positions: Array) -> void:
		super._init(p_ctx)
		_positions = p_positions
		name = "customTriangle"
	func frame(p_frame: DragFrame) -> DragResult:
		var dragged_pos = p_frame.pointer - ctx.anchor_pos
		var best_i = 0
		var best_d = INF
		for i in range(_positions.size()):
			var d = dragged_pos.distance_to(_positions[i])
			if d < best_d:
				best_d = d
				best_i = i
		var best_state = {"posIndex": best_i}
		var preview = ctx.draggable.call(best_state, ctx.dragged_id) if ctx and ctx.draggable.is_valid() else null
		if preview:
			preview.update_global_transforms()
		var result = DragResult.new()
		result.preview = preview
		result.drop_state = best_state
		result.gap = best_d
		result.active_path = str(best_i)
		var elem = _find_element_by_id(preview, ctx.dragged_id)
		if elem:
			var local_off = elem._dragology_get_local_offset() if elem.has_method("_dragology_get_local_offset") else Vector2.ZERO
			result.grab_pos = elem.global_transform * (local_off + ctx.anchor_pos)
		return result
