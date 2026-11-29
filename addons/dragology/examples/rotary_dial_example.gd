extends Node2D

var controller: DragController = null

func _ready() -> void:
    controller = DragController.new()
    controller.initial_state = {"angle": 0.0}
    controller.draggable = _render_draggable
    add_child(controller)

const R = 60.0
const TICKS = 12

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
    var group = GroupElement.new("dial_root")
    group.transform = Transform2D(0, Vector2(200, 120))

    # Dial
    var dial = CircleElement.new("dial", {
        "cx": 0, "cy": 0, "r": R,
        "fill": Color("#f9fafb"), "stroke": Color("#d1d5db"), "stroke_width": 2.0,
    })
    group.add_child(dial)

    # Needle (line from center)
    var needle = LineElement.new("needle", {
        "x1": 0, "y1": 0, "x2": R - 14, "y2": 0,
        "stroke": Color("#374151"), "stroke_width": 3.0,
    })
    needle.transform = Transform2D(deg_to_rad(p_state.angle - 90), Vector2.ZERO)
    group.add_child(needle)

    # Handle at needle tip (draggable)
    var handle = CircleElement.new("handle", {
        "cx": R - 14, "cy": 0, "r": 8,
        "fill": Color("#3b82f6"), "stroke": Color.WHITE, "stroke_width": 2.0,
    })
    handle.transform = Transform2D(deg_to_rad(p_state.angle - 90), Vector2.ZERO)
    handle.drag_spec_callback = func() -> DragSpec:
        return DragSpecBuilder.vary(p_state, [["angle"]])
    group.add_child(handle)

    # Tick marks
    for i in range(TICKS):
        var tick = LineElement.new("tick_" + str(i), {
            "x1": R + 6, "y1": 0, "x2": R + 16, "y2": 0,
            "stroke": Color("#9ca3af"), "stroke_width": 2.0,
        })
        tick.transform = Transform2D(deg_to_rad(i * 360.0 / TICKS), Vector2.ZERO)
        group.add_child(tick)

    # Angle readout
    var readout = TextElement.new("readout", {
        "text": "%d°" % int(round(p_state.angle)), "x": 0, "y": R + 40,
        "font_size": 13, "fill": Color("#374151"),
    })
    group.add_child(readout)

    return group