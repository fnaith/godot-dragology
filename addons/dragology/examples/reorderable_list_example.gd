extends Node2D

var controller: DragController = null
var use_floating: bool = false
var use_snap_radius: bool = false

func _ready() -> void:
    controller = DragController.new()
    controller.initial_state = {"items": ["Apples", "Bananas", "Cherries", "Dates"]}
    controller.draggable = _render_draggable
    add_child(controller)

const W = 160.0
const H = 40.0
const GAP = 8.0

func _move_item(arr: Array, from_idx: int, to_idx: int) -> Array:
    var new_arr = arr.duplicate()
    var item = new_arr[from_idx]
    new_arr.remove_at(from_idx)
    new_arr.insert(to_idx, item)
    return new_arr

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
    var group = GroupElement.new("list_root")
    group.transform = Transform2D(0, Vector2(496, 232))

    var items = p_state.items
    for i in range(items.size()):
        var item = items[i]
        var is_dragged = (p_dragged_id == item)
        var item_group = GroupElement.new(item)
        item_group.transform = Transform2D(0, Vector2(0, i * (H + GAP)))
        if is_dragged:
            item_group.props["dragologyZIndex"] = 1

        var bg = RectElement.new("bg_" + item, {
            "x": 0, "y": 0, "width": W, "height": H, "rx": 6, "ry": 6,
            "fill": Color.WHITE, "stroke": Color("#d1d5db"), "stroke_width": 1.5,
        })
        item_group.add_child(bg)

        var label = TextElement.new("label_" + item, {
            "text": item, "x": W / 2, "y": H / 2,
            "font_size": 16, "fill": Color("#374151"),
        })
        item_group.add_child(label)

        item_group.drag_spec_callback = func() -> DragSpec:
            var new_states: Array = []
            for j in range(items.size()):
                new_states.append({"items": _move_item(items, i, j)})
            var spec: DragSpec
            if use_floating:
                spec = DragSpecBuilder.closest(new_states)
                spec = spec.with_floating()
            else:
                spec = DragSpecBuilder.between(new_states)
            if use_snap_radius:
                spec = spec.with_snap_radius(10)
            return spec
        group.add_child(item_group)

    return group