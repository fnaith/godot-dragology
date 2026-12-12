class_name DragSession
extends RefCounted

## Host-agnostic drag lifecycle core (ADR-0002).
## Hosts own input/coordinate mapping and rendering; DragSession owns
## start/move/frame/end, spec compilation, and drop-state commit.

enum Status { IDLE, DRAGGING }

var status: int = Status.IDLE
var start_state: Dictionary = {}
var dragged_id: String = ""
var pointer_start: Vector2 = Vector2.ZERO
var current_pointer: Vector2 = Vector2.ZERO

var current_operator: Operator = null
var current_spec: DragSpec = null
var current_result: DragResult = null

var draggable: Callable = Callable()
var state: Dictionary = {}
var modifiers: Dictionary = {}

func begin(p_pos: Vector2, p_draggable: Callable, p_state: Dictionary, p_idle_element: DragElement) -> bool:
	if status != Status.IDLE:
		return false
	draggable = p_draggable
	state = p_state
	current_pointer = p_pos
	pointer_start = p_pos
	if p_idle_element == null:
		return false
	p_idle_element.update_global_transforms()
	var hit_id = _find_hit_element(p_idle_element, p_pos)
	if hit_id == "":
		return false
	var elem = _find_element_by_id(p_idle_element, hit_id)
	if elem == null or not elem.drag_spec_callback.is_valid():
		return false
	dragged_id = hit_id
	start_state = state.duplicate(true)
	current_spec = elem.drag_spec_callback.call() as DragSpec
	var ctx = DragInitContext.new()
	ctx.draggable = draggable
	ctx.dragged_id = dragged_id
	ctx.dragged_path = dragged_id
	ctx.start_state = start_state.duplicate(true)
	ctx.pointer_start = pointer_start
	var local_off = elem._dragology_get_local_offset() if elem.has_method("_dragology_get_local_offset") else Vector2.ZERO
	ctx.anchor_pos = elem.global_transform.affine_inverse() * p_pos - local_off
	current_operator = DragSpecToBehavior.compile(current_spec, ctx)
	if current_operator == null:
		dragged_id = ""
		return false
	status = Status.DRAGGING
	return true

func move(p_pos: Vector2) -> void:
	current_pointer = p_pos

func frame() -> DragResult:
	if current_operator == null or status != Status.DRAGGING:
		return null
	var f = DragFrame.new(current_pointer, {"modifiers": modifiers.duplicate(true)})
	current_result = current_operator.frame(f)
	if current_result != null and not current_result.chain_now.is_empty() and current_result.drop_state != start_state:
		_rechain(current_result.drop_state, f)
	return current_result

## Reinitialize the active drag from a snapped drop state (upstream chainNow).
## Keeps the original anchor/pointer so the pointer stays grabbed on the element.
func _rechain(p_new_state: Dictionary, p_frame: DragFrame) -> void:
	if not draggable.is_valid():
		return
	var anchor_pos = current_operator.ctx.anchor_pos if current_operator and current_operator.ctx else Vector2.ZERO
	var preview = draggable.call(p_new_state, "")
	if preview == null:
		return
	preview.update_global_transforms()
	var elem = _find_element_by_id(preview, dragged_id)
	if elem == null or not elem.drag_spec_callback.is_valid():
		return
	var spec = elem.drag_spec_callback.call() as DragSpec
	if spec == null:
		return
	var ctx = DragInitContext.new()
	ctx.draggable = draggable
	ctx.dragged_id = dragged_id
	ctx.dragged_path = dragged_id
	ctx.start_state = p_new_state.duplicate(true)
	# new chained drag starts at the current pointer (reached vertex), not the original start
	ctx.pointer_start = current_pointer
	ctx.anchor_pos = anchor_pos
	start_state = p_new_state.duplicate(true)
	current_spec = spec
	current_operator = DragSpecToBehavior.compile(spec, ctx)
	if current_operator:
		current_result = current_operator.frame(p_frame)

func end(p_pos: Vector2) -> Dictionary:
	current_pointer = p_pos
	if status != Status.DRAGGING:
		return {"was_dragging": false}
	var from_preview = current_result.preview if current_result else null
	var committed = false
	if current_result and not current_result.drop_state.is_empty():
		state = current_result.drop_state.duplicate(true)
		committed = true
	status = Status.IDLE
	var ended_id = dragged_id
	dragged_id = ""
	current_operator = null
	current_spec = null
	var result = current_result
	current_result = null
	return {
		"was_dragging": true,
		"committed": committed,
		"state": state,
		"from_preview": from_preview,
		"dragged_id": ended_id,
		"result": result,
	}

func cancel() -> void:
	status = Status.IDLE
	dragged_id = ""
	current_operator = null
	current_spec = null
	current_result = null

func _find_hit_element(p_element: DragElement, p_pointer: Vector2) -> String:
	if p_element == null:
		return ""
	for i in range(p_element.children.size() - 1, -1, -1):
		var child = p_element.children[i]
		var found = _find_hit_element(child, p_pointer)
		if found != "":
			return found
	if p_element.id != "":
		var bounds = p_element._dragology_get_bounds()
		var global_bounds = _transform_bounds(bounds, p_element.global_transform)
		if global_bounds.has_point(p_pointer):
			if p_element.drag_spec_callback.is_valid():
				return p_element.id
	return ""

func _transform_bounds(p_bounds: Rect2, p_transform: Transform2D) -> Rect2:
	if p_bounds.size == Vector2.ZERO:
		return p_bounds
	var corners = [
		p_transform * p_bounds.position,
		p_transform * (p_bounds.position + Vector2(p_bounds.size.x, 0)),
		p_transform * (p_bounds.position + p_bounds.size),
		p_transform * (p_bounds.position + Vector2(0, p_bounds.size.y)),
	]
	var min_x = corners[0].x; var min_y = corners[0].y
	var max_x = corners[0].x; var max_y = corners[0].y
	for c in corners:
		min_x = minf(min_x, c.x); min_y = minf(min_y, c.y)
		max_x = maxf(max_x, c.x); max_y = maxf(max_y, c.y)
	return Rect2(min_x, min_y, max_x - min_x, max_y - min_y)

func _find_element_by_id(p_element: DragElement, p_id: String) -> DragElement:
	if p_element == null:
		return null
	if p_element.id == p_id:
		return p_element
	for child in p_element.children:
		var found = _find_element_by_id(child, p_id)
		if found:
			return found
	return null
