extends Node2D

var controller: DragController = null
var use_floating: bool = false
var clockwise_only: bool = false

func _ready() -> void:
    controller = DragController.new()
    controller.initial_state = {"name": "r"}
    controller.draggable = _render_draggable
    add_child(controller)

const POS = {
    "r": Vector2(50, 20),
    "g": Vector2(16, 78),
    "b": Vector2(84, 78),
}
const COLOR = {
    "r": Color("#ef4444"),
    "g": Color("#22c55e"),
    "b": Color("#3b82f6"),
}

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
    var group = GroupElement.new("tws_root")
    group.transform = Transform2D(0, Vector2(526, 279))

    var states = [{"name": "r"}, {"name": "g"}, {"name": "b"}]

    # Target dots
    for name in ["r", "g", "b"]:
        var dot = CircleElement.new("dot_" + name, {
            "cx": POS[name].x, "cy": POS[name].y, "r": 16,
            "fill": COLOR[name], "opacity": 0.25,
        })
        group.add_child(dot)

    # Knob
    var pos = POS[p_state.name]
    var knob = CircleElement.new("knob", {
        "cx": pos.x, "cy": pos.y, "r": 16,
        "fill": COLOR[p_state.name], "stroke": Color.WHITE, "stroke_width": 3.0,
    })
    knob.drag_spec_callback = func() -> DragSpec:
        var spec: DragSpec
        if clockwise_only:
            if p_state.name == "r":
                spec = DragSpecBuilder.between([p_state, {"name": "b"}])
            elif p_state.name == "b":
                spec = DragSpecBuilder.between([p_state, {"name": "g"}])
            else:
                spec = DragSpecBuilder.between([p_state, {"name": "r"}])
            spec = spec.with_snap_radius(15, {"chain": true})
        else:
            spec = DragSpecBuilder.between(states)
        if use_floating:
            spec = spec.with_floating()
        return spec
    group.add_child(knob)

    return group