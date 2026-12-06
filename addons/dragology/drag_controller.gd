class_name DragController
extends Node2D

## Configuration
var sync_layer: SyncLayer = null
var draggable: Callable = Callable()
var initial_state: Dictionary = {}
var state: Dictionary = {}

## Drag state machine
enum Status { IDLE, DRAGGING }
var status: int = Status.IDLE
var start_state: Dictionary = {}
var dragged_id: String = ""
var pointer_start: Vector2 = Vector2.ZERO
var current_pointer: Vector2 = Vector2.ZERO

## Current drag operator
var current_operator: Operator = null
var current_spec: DragSpec = null
var current_result: DragResult = null

## Idle element tree
var _idle_element: DragElement = null

## Drop transition
var _drop_tween: Tween = null

## Frame dedupe (pointer-driven operators)
var _last_frame_pointer := Vector2(INF, INF)
var _last_frame_dragged_id := ""
var _last_needs_frame := false

## Shared session core (ADR-0002). Node2D host facade; lifecycle delegated to DragSession.
var session: DragSession = DragSession.new()

func _ready() -> void:
	state = initial_state.duplicate(true)
	sync_layer = SyncLayer.new()
	sync_layer.canvas = self
	add_child(sync_layer)
	_render_idle()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_update_modifiers(event)
			var pos = _event_world_pos(event)
			if event.pressed:
				_on_pointer_down(pos)
			else:
				_on_pointer_up(pos)
	elif event is InputEventMouseMotion:
		_update_modifiers(event)
		var pos = _event_world_pos(event)
		_on_pointer_move(pos)
	elif event is InputEventKey:
		_update_modifiers(event)

func _update_modifiers(event: InputEvent) -> void:
	if event is InputEventWithModifiers:
		var m = {
			"shift": event.shift_pressed,
			"alt": event.alt_pressed,
			"ctrl": event.ctrl_pressed,
			"meta": event.meta_pressed,
		}
		session.modifiers = m

func _event_world_pos(event: InputEvent) -> Vector2:
	if event is InputEventMouse:
		return get_canvas_transform().affine_inverse() * event.position
	return get_global_mouse_position()

func _process(_delta: float) -> void:
	if status == Status.DRAGGING:
		_run_frame()

func _sync_from_session() -> void:
	status = session.status
	start_state = session.start_state
	dragged_id = session.dragged_id
	pointer_start = session.pointer_start
	current_pointer = session.current_pointer
	current_operator = session.current_operator
	current_spec = session.current_spec
	current_result = session.current_result
	state = session.state

func _render_idle() -> void:
	if not draggable.is_valid():
		return
	_idle_element = draggable.call(state, "")
	if _idle_element:
		_idle_element.update_global_transforms()
		var layered = SpeculativeRenderer.layer_elements(_idle_element)
		sync_layer.sync(layered)

func _find_hit_element(p_element: DragElement, p_pointer: Vector2) -> String:
	return session._find_hit_element(p_element, p_pointer)

func _transform_bounds(p_bounds: Rect2, p_transform: Transform2D) -> Rect2:
	return session._transform_bounds(p_bounds, p_transform)

func _on_pointer_down(p_pos: Vector2) -> void:
	if _drop_tween and _drop_tween.is_valid():
		_drop_tween.kill()
		_drop_tween = null
		_render_idle()
	if status != Status.IDLE:
		return
	_idle_element = draggable.call(state, "") if draggable.is_valid() else null
	session.state = state
	_last_frame_pointer = Vector2(INF, INF)
	_last_frame_dragged_id = ""
	_last_needs_frame = false
	var started = session.begin(p_pos, draggable, state, _idle_element)
	_sync_from_session()
	if started:
		_run_frame(true)

func _on_pointer_move(p_pos: Vector2) -> void:
	current_pointer = p_pos
	session.move(p_pos)
	if status == Status.DRAGGING:
		_run_frame()

func _on_pointer_up(p_pos: Vector2) -> void:
	current_pointer = p_pos
	if status == Status.DRAGGING:
		var ended = session.end(p_pos)
		_sync_from_session()
		_last_frame_pointer = Vector2(INF, INF)
		_last_frame_dragged_id = ""
		_last_needs_frame = false
		var from_preview = ended.get("from_preview", null)
		var to_preview = draggable.call(state, "") if draggable.is_valid() else null
		if to_preview:
			to_preview.update_global_transforms()
		if from_preview and to_preview and from_preview.get_class() == to_preview.get_class():
			_start_drop_transition(from_preview, to_preview)
		else:
			_render_idle()

func _start_drop_transition(p_from: DragElement, p_to: DragElement) -> void:
	if _drop_tween and _drop_tween.is_valid():
		_drop_tween.kill()
	_drop_tween = create_tween()
	_drop_tween.tween_method(func(t: float):
		var blended = InterpolationEngine.lerp_element(p_from, p_to, t)
		blended.update_global_transforms()
		var layered = SpeculativeRenderer.layer_elements(blended)
		sync_layer.sync(layered)
	, 0.0, 1.0, 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_drop_tween.finished.connect(func():
		_drop_tween = null
		_render_idle()
	)

func _run_frame(p_force: bool = false) -> void:
	if status != Status.DRAGGING:
		return
	if not p_force and dragged_id == _last_frame_dragged_id and current_pointer == _last_frame_pointer and not _last_needs_frame:
		return
	session.current_pointer = current_pointer
	session.state = state
	var result = session.frame()
	_sync_from_session()
	if result and result.preview:
		result.preview.update_global_transforms()
		var layered = SpeculativeRenderer.layer_elements_fast(result.preview)
		sync_layer.sync(layered)
	_last_frame_pointer = current_pointer
	_last_frame_dragged_id = dragged_id
	_last_needs_frame = result.needs_frame if result else false

func _exit_tree() -> void:
	if _drop_tween and _drop_tween.is_valid():
		_drop_tween.kill()
	_drop_tween = null
	draggable = Callable()
	current_operator = null
	current_spec = null
	current_result = null
	_idle_element = null
	if session:
		session.draggable = Callable()
		session.current_operator = null
		session.current_spec = null
		session.current_result = null
		session.state = {}
		session.start_state = {}
	sync_layer = null

func _find_element_by_id(p_element: DragElement, p_id: String) -> DragElement:
	return session._find_element_by_id(p_element, p_id)
