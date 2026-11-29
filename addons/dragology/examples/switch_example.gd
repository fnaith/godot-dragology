extends Node2D

var controller: DragController = null

func _ready() -> void:
    controller = DragController.new()
    controller.initial_state = {"status": "off"}
    controller.draggable = _render_draggable
    add_child(controller)

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
    var group = GroupElement.new("switch_root")
    group.transform = Transform2D(0, Vector2(50, 50))

    # Track
    var track = RectElement.new("track", {
        "x": 0, "y": 0, "width": 120, "height": 60, "rx": 30, "ry": 30,
        "fill": Color("#22c55e") if p_state.status == "on" else Color("#d1d5db"),
    })
    group.add_child(track)

    # Knob
    var knob_x = 90.0 if p_state.status == "on" else 30.0
    var knob = CircleElement.new("knob", {
        "cx": knob_x, "cy": 30, "r": 26,
        "fill": Color.WHITE, "stroke": Color("#e5e7eb"), "stroke_width": 1.0,
    })
    knob.drag_spec_callback = func() -> DragSpec:
        return DragSpecBuilder.between([
            {"status": "off"},
            {"status": "on"},
        ])
    group.add_child(knob)

    return group