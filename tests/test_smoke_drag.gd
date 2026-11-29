extends Node2D

var passed = 0
var total = 0

func check(cond: bool, label: String) -> void:
    total += 1
    if cond:
        passed += 1
        print("  PASS: " + label)
    else:
        print("  FAIL: " + label)

func _ready() -> void:
    print("=== Smoke Drag Tests ===")

    # Switch: off -> on
    var switch_scene = load("res://addons/dragology/examples/switch_example.tscn").instantiate()
    add_child(switch_scene)
    await get_tree().process_frame
    var sw_ctrl = switch_scene.controller
    check(sw_ctrl != null, "switch: controller exists")
    check(sw_ctrl.state.status == "off", "switch: initial off")
    # Knob at (50+30, 50+30) = (80,80) when off
    sw_ctrl._on_pointer_down(Vector2(80, 80))
    sw_ctrl._on_pointer_move(Vector2(140, 80))
    sw_ctrl._on_pointer_up(Vector2(140, 80))
    check(sw_ctrl.state.status == "on", "switch: toggled to on")

    # Switch: on -> off
    sw_ctrl._on_pointer_down(Vector2(140, 80))
    sw_ctrl._on_pointer_move(Vector2(80, 80))
    sw_ctrl._on_pointer_up(Vector2(80, 80))
    check(sw_ctrl.state.status == "off", "switch: toggled back to off")

    # Slider: drag right
    var slider_scene = load("res://addons/dragology/examples/slider_example.tscn").instantiate()
    add_child(slider_scene)
    await get_tree().process_frame
    var sl_ctrl = slider_scene.controller
    check(sl_ctrl != null, "slider: controller exists")
    var init_val = sl_ctrl.state.value
    # Thumb at (30+100, 60) = (130,60)
    sl_ctrl._on_pointer_down(Vector2(130, 60))
    sl_ctrl._on_pointer_move(Vector2(180, 60))
    sl_ctrl._on_pointer_up(Vector2(180, 60))
    check(sl_ctrl.state.value > init_val, "slider: value increased")

    # Slider: drag left
    var val_after_right = sl_ctrl.state.value
    var thumb_x = 30 + val_after_right
    sl_ctrl._on_pointer_down(Vector2(thumb_x, 60))
    sl_ctrl._on_pointer_move(Vector2(thumb_x - 50, 60))
    sl_ctrl._on_pointer_up(Vector2(thumb_x - 50, 60))
    check(sl_ctrl.state.value < val_after_right, "slider: value decreased")

    # Three-way switch: r -> b (drag down-right)
    var tws_scene = load("res://addons/dragology/examples/three_way_switch_example.tscn").instantiate()
    add_child(tws_scene)
    await get_tree().process_frame
    var tws_ctrl = tws_scene.controller
    check(tws_ctrl.state.name == "r", "three-way: initial r")
    # knob at (60+50, 30+20) = (110,50)
    tws_ctrl._on_pointer_down(Vector2(110, 50))
    tws_ctrl._on_pointer_move(Vector2(144, 108))
    tws_ctrl._on_pointer_up(Vector2(144, 108))
    check(tws_ctrl.state.name == "b", "three-way: dragged to b")

    # Reorderable list: drag Apples down
    var list_scene = load("res://addons/dragology/examples/reorderable_list_example.tscn").instantiate()
    add_child(list_scene)
    await get_tree().process_frame
    var list_ctrl = list_scene.controller
    var items0 = list_ctrl.state.items.duplicate()
    check(items0[0] == "Apples", "list: initial first is Apples")
    # Apples at (20,20), size 160x40, center ~(100,40)
    list_ctrl._on_pointer_down(Vector2(100, 40))
    list_ctrl._on_pointer_move(Vector2(100, 140))
    list_ctrl._on_pointer_up(Vector2(100, 140))
    check(list_ctrl.state.items[0] != "Apples", "list: Apples moved from top")

    # Rotary dial: drag to change angle
    var dial_scene = load("res://addons/dragology/examples/rotary_dial_example.tscn").instantiate()
    add_child(dial_scene)
    await get_tree().process_frame
    var dial_ctrl = dial_scene.controller
    check(dial_ctrl.state.angle == 0.0, "dial: initial angle 0")
    # Handle at angle=0 points up: (200, 120-46) = (200, 74)
    dial_ctrl._on_pointer_down(Vector2(200, 74))
    dial_ctrl._on_pointer_move(Vector2(260, 120))
    dial_ctrl._on_pointer_up(Vector2(260, 120))
    check(absf(dial_ctrl.state.angle) > 1.0, "dial: angle changed")

    # Timeline: drag a block
    var tl_scene = load("res://addons/dragology/examples/timeline_example.tscn").instantiate()
    add_child(tl_scene)
    await get_tree().process_frame
    var tl_ctrl = tl_scene.controller
    check(tl_ctrl.state.blocks.size() == 3, "timeline: 3 blocks")
    # First block "Cats" at (10+10, 10+0) with size 80x36, center ~(60,28)
    var cats_pos_before = tl_ctrl.state.blocks[0].pos
    tl_ctrl._on_pointer_down(Vector2(60, 28))
    tl_ctrl._on_pointer_move(Vector2(120, 28))
    tl_ctrl._on_pointer_up(Vector2(120, 28))
    check(tl_ctrl.state.blocks[0].pos != cats_pos_before, "timeline: Cats moved")

    print("=== %d/%d Smoke Drag Tests Passed ===" % [passed, total])
