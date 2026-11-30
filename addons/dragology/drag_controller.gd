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

func _ready() -> void:
    state = initial_state.duplicate(true)
    sync_layer = SyncLayer.new()
    sync_layer.canvas = self
    add_child(sync_layer)
    _render_idle()

func _input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT:
            var pos = get_global_mouse_position()
            if event.pressed:
                _on_pointer_down(pos)
            else:
                _on_pointer_up(pos)
    elif event is InputEventMouseMotion:
        var pos = get_global_mouse_position()
        _on_pointer_move(pos)

func _process(_delta: float) -> void:
    if status == Status.DRAGGING:
        _run_frame()

func _render_idle() -> void:
    if not draggable.is_valid():
        return
    _idle_element = draggable.call(state, "")
    if _idle_element:
        _idle_element.update_global_transforms()
        var layered = SpeculativeRenderer.layer_elements(_idle_element)
        sync_layer.sync(layered)

func _find_hit_element(p_element: DragElement, p_pointer: Vector2) -> String:
    if p_element == null:
        return ""
    for child in p_element.children:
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

func _on_pointer_down(p_pos: Vector2) -> void:
    if _drop_tween and _drop_tween.is_valid():
        _drop_tween.kill()
        _drop_tween = null
        _render_idle()
    if status != Status.IDLE:
        return
    current_pointer = p_pos
    pointer_start = p_pos
    _idle_element = draggable.call(state, "")
    if _idle_element:
        _idle_element.update_global_transforms()
    var hit_id = _find_hit_element(_idle_element, p_pos)
    if hit_id == "":
        return
    var elem = _find_element_by_id(_idle_element, hit_id)
    if elem == null or not elem.drag_spec_callback.is_valid():
        return
    dragged_id = hit_id
    start_state = state.duplicate(true)
    current_spec = elem.drag_spec_callback.call() as DragSpec
    var ctx = DragInitContext.new()
    ctx.draggable = draggable
    ctx.dragged_id = dragged_id
    ctx.dragged_path = dragged_id
    ctx.start_state = start_state.duplicate(true)
    ctx.pointer_start = pointer_start
    ctx.anchor_pos = elem.global_transform.affine_inverse() * p_pos
    current_operator = DragSpecToBehavior.compile(current_spec, ctx)
    if current_operator == null:
        dragged_id = ""
        return
    status = Status.DRAGGING
    _run_frame()

func _on_pointer_move(p_pos: Vector2) -> void:
    current_pointer = p_pos
    if status == Status.DRAGGING:
        _run_frame()

func _on_pointer_up(p_pos: Vector2) -> void:
    current_pointer = p_pos
    if status == Status.DRAGGING:
        var from_preview = current_result.preview if current_result else null
        if current_result and not current_result.drop_state.is_empty():
            state = current_result.drop_state.duplicate(true)
        status = Status.IDLE
        dragged_id = ""
        current_operator = null
        current_spec = null
        current_result = null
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

func _run_frame() -> void:
    if current_operator == null:
        return
    var frame = DragFrame.new(current_pointer)
    current_result = current_operator.frame(frame)
    if current_result and current_result.preview:
        current_result.preview.update_global_transforms()
        var layered = SpeculativeRenderer.layer_elements(current_result.preview)
        sync_layer.sync(layered)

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
