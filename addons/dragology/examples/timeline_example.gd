extends Node2D

var controller: DragController = null

func _ready() -> void:
    controller = DragController.new()
    controller.initial_state = {
        "blocks": [
            {"id": "Cats", "pos": 10.0, "track": 0, "color": Color("#3b82f6")},
            {"id": "Dogs", "pos": 100.0, "track": 1, "color": Color("#ef4444")},
            {"id": "Clouds", "pos": 50.0, "track": 3, "color": Color("#22c55e")},
        ]
    }
    controller.draggable = _render_draggable
    add_child(controller)

const NUM_TRACKS = 4
const TRACK_H = 36.0
const GAP = 6.0
const BLOCK_W = 80.0
const TRACK_W = 340.0

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
    var group = GroupElement.new("timeline_root")
    group.transform = Transform2D(0, Vector2(406, 243))

    # Track backgrounds
    for t in range(NUM_TRACKS):
        var track = RectElement.new("track_" + str(t), {
            "x": 0, "y": t * (TRACK_H + GAP),
            "width": TRACK_W, "height": TRACK_H, "rx": 4, "ry": 4,
            "fill": Color("#f3f4f6"), "stroke": Color("#e5e7eb"), "stroke_width": 1.0,
        })
        group.add_child(track)

    # Blocks
    var blocks = p_state.blocks
    for i in range(blocks.size()):
        var block = blocks[i]
        var is_dragged = (p_dragged_id == block.id)
        var block_group = GroupElement.new(block.id)
        block_group.transform = Transform2D(0, Vector2(block.pos, block.track * (TRACK_H + GAP)))
        if is_dragged:
            block_group.props["dragologyZIndex"] = 1

        var bg = RectElement.new("bg_" + block.id, {
            "x": 0, "y": 0, "width": BLOCK_W, "height": TRACK_H, "rx": 6, "ry": 6,
            "fill": block.color,
        })
        block_group.add_child(bg)

        var label = TextElement.new("label_" + block.id, {
            "text": block.id, "x": BLOCK_W / 2, "y": TRACK_H / 2,
            "font_size": 13, "fill": Color.WHITE,
        })
        block_group.add_child(label)

        block_group.drag_spec_callback = func() -> DragSpec:
            var vary_specs: Array = []
            for t in range(NUM_TRACKS):
                var trial_state = p_state.duplicate(true)
                trial_state.blocks[i].track = t
                vary_specs.append(DragSpecBuilder.vary(trial_state, [["blocks", i, "pos"]], {
                    "constraint": func(s: Dictionary):
                        var v = s.blocks[i].pos
                        return [0.0 - v, v - (TRACK_W - BLOCK_W)],
                }))
            var spec = DragSpecBuilder.closest(vary_specs)
            spec = spec.with_branch_transition(100)
            return spec
        group.add_child(block_group)

    return group