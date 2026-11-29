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

    # Switch: off -> on (centered at 516,294)
    var switch_scene = load("res://addons/dragology/examples/switch_example.tscn").instantiate()
    add_child(switch_scene)
    await get_tree().process_frame
    var sw_ctrl = switch_scene.controller
    check(sw_ctrl != null, "switch: controller exists")
    check(sw_ctrl.state.status == "off", "switch: initial off")
    sw_ctrl._on_pointer_down(Vector2(546, 324))
    sw_ctrl._on_pointer_move(Vector2(606, 324))
    sw_ctrl._on_pointer_up(Vector2(606, 324))
    check(sw_ctrl.state.status == "on", "switch: toggled to on")
    sw_ctrl._on_pointer_down(Vector2(606, 324))
    sw_ctrl._on_pointer_move(Vector2(546, 324))
    sw_ctrl._on_pointer_up(Vector2(546, 324))
    check(sw_ctrl.state.status == "off", "switch: toggled back to off")

    # Slider: drag right (centered at 456,324, value=100)
    var slider_scene = load("res://addons/dragology/examples/slider_example.tscn").instantiate()
    add_child(slider_scene)
    await get_tree().process_frame
    var sl_ctrl = slider_scene.controller
    check(sl_ctrl != null, "slider: controller exists")
    var init_val = sl_ctrl.state.value
    sl_ctrl._on_pointer_down(Vector2(556, 324))
    sl_ctrl._on_pointer_move(Vector2(606, 324))
    sl_ctrl._on_pointer_up(Vector2(606, 324))
    check(sl_ctrl.state.value > init_val, "slider: value increased")
    var val_after_right = sl_ctrl.state.value
    var thumb_x = 456 + val_after_right
    sl_ctrl._on_pointer_down(Vector2(thumb_x, 324))
    sl_ctrl._on_pointer_move(Vector2(thumb_x - 50, 324))
    sl_ctrl._on_pointer_up(Vector2(thumb_x - 50, 324))
    check(sl_ctrl.state.value < val_after_right, "slider: value decreased")

    # Three-way switch: r -> b (centered at 526,279)
    var tws_scene = load("res://addons/dragology/examples/three_way_switch_example.tscn").instantiate()
    add_child(tws_scene)
    await get_tree().process_frame
    var tws_ctrl = tws_scene.controller
    check(tws_ctrl.state.name == "r", "three-way: initial r")
    tws_ctrl._on_pointer_down(Vector2(576, 299))
    tws_ctrl._on_pointer_move(Vector2(610, 357))
    tws_ctrl._on_pointer_up(Vector2(610, 357))
    check(tws_ctrl.state.name == "b", "three-way: dragged to b")

    # Reorderable list: drag Apples down (centered at 496,232)
    var list_scene = load("res://addons/dragology/examples/reorderable_list_example.tscn").instantiate()
    add_child(list_scene)
    await get_tree().process_frame
    var list_ctrl = list_scene.controller
    var items0 = list_ctrl.state.items.duplicate()
    check(items0[0] == "Apples", "list: initial first is Apples")
    list_ctrl._on_pointer_down(Vector2(576, 252))
    list_ctrl._on_pointer_move(Vector2(576, 352))
    list_ctrl._on_pointer_up(Vector2(576, 352))
    check(list_ctrl.state.items[0] != "Apples", "list: Apples moved from top")

    # Rotary dial: drag to change angle (centered at 576,324)
    var dial_scene = load("res://addons/dragology/examples/rotary_dial_example.tscn").instantiate()
    add_child(dial_scene)
    await get_tree().process_frame
    var dial_ctrl = dial_scene.controller
    check(dial_ctrl.state.angle == 0.0, "dial: initial angle 0")
    dial_ctrl._on_pointer_down(Vector2(576, 278))
    dial_ctrl._on_pointer_move(Vector2(636, 324))
    dial_ctrl._on_pointer_up(Vector2(636, 324))
    check(absf(dial_ctrl.state.angle) > 1.0, "dial: angle changed")

    # Timeline: drag a block (centered at 406,243)
    var tl_scene = load("res://addons/dragology/examples/timeline_example.tscn").instantiate()
    add_child(tl_scene)
    await get_tree().process_frame
    var tl_ctrl = tl_scene.controller
    check(tl_ctrl.state.blocks.size() == 3, "timeline: 3 blocks")
    var cats_pos_before = tl_ctrl.state.blocks[0].pos
    tl_ctrl._on_pointer_down(Vector2(456, 261))
    tl_ctrl._on_pointer_move(Vector2(516, 261))
    tl_ctrl._on_pointer_up(Vector2(516, 261))
    check(tl_ctrl.state.blocks[0].pos != cats_pos_before, "timeline: Cats moved")

    print("=== %d/%d Smoke Drag Tests Passed ===" % [passed, total])
