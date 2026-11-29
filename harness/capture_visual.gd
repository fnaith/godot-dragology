extends SceneTree

const OUT = "res://harness/visual/current"
var results: Array = []

func _init():
    # Ensure output dir
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    await process_frame
    await RenderingServer.frame_post_draw

    var examples = [
        {"name": "switch", "scene": "res://addons/dragology/examples/switch_example.tscn", "down": Vector2(526, 299), "drag": Vector2(80, 0)},
        {"name": "three_way_switch", "scene": "res://addons/dragology/examples/three_way_switch_example.tscn", "down": Vector2(576, 299), "drag": Vector2(34, 58)},
        {"name": "reorderable_list", "scene": "res://addons/dragology/examples/reorderable_list_example.tscn", "down": Vector2(580, 280), "drag": Vector2(0, 60)},
        {"name": "slider", "scene": "res://addons/dragology/examples/slider_example.tscn", "down": Vector2(576, 320), "drag": Vector2(100, 0)},
        {"name": "rotary_dial", "scene": "res://addons/dragology/examples/rotary_dial_example.tscn", "down": Vector2(576, 280), "drag": Vector2(60, 40)},
        {"name": "timeline", "scene": "res://addons/dragology/examples/timeline_example.tscn", "down": Vector2(456, 261), "drag": Vector2(120, 40)},
    ]

    for ex in examples:
        await _capture_example(ex)

    print("=== Capture complete: %d screenshots ===" % results.size())
    for r in results:
        print(r)
    quit()

func _capture_example(ex: Dictionary) -> void:
    var scene = load(ex.scene)
    if scene == null:
        print("FAIL load: " + ex.scene)
        return
    var inst = scene.instantiate()
    root.add_child(inst)
    await process_frame
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw

    # Idle capture
    _save("%s_idle" % ex.name)

    # Find controller
    var ctrl = inst.controller if inst.get("controller") != null else null
    if ctrl == null:
        print("WARN no controller: " + ex.name)
        inst.queue_free()
        await process_frame
        return

    # Try to start drag at suggested point, else scan
    var down = ex.down
    ctrl._on_pointer_down(down)
    if ctrl.status != DragController.Status.DRAGGING:
        down = _scan_for_drag(ctrl, down)
    if ctrl.status == DragController.Status.DRAGGING:
        # Mid-drag capture
        var mid = down + ex.drag * 0.5
        ctrl._on_pointer_move(mid)
        await process_frame
        await RenderingServer.frame_post_draw
        _save("%s_drag_mid" % ex.name)

        # End-drag capture
        var end = down + ex.drag
        ctrl._on_pointer_move(end)
        await process_frame
        await RenderingServer.frame_post_draw
        _save("%s_drag_end" % ex.name)

        ctrl._on_pointer_up(end)
        await process_frame
        await RenderingServer.frame_post_draw
    else:
        print("WARN could not drag: " + ex.name)

    inst.queue_free()
    await process_frame
    await RenderingServer.frame_post_draw

func _scan_for_drag(ctrl: DragController, around: Vector2) -> Vector2:
    for r in [0, 20, 40, 60, 80, 120]:
        for dx in [-1,0,1,2,-2]:
            for dy in [-1,0,1,2,-2]:
                var p = around + Vector2(dx*r, dy*r)
                ctrl._on_pointer_down(p)
                if ctrl.status == DragController.Status.DRAGGING:
                    return p
                # reset if not dragging (controller stays idle)
    return around

func _save(name: String) -> void:
    var img = get_root().get_texture().get_image()
    var path = OUT + "/" + name + ".png"
    var abs_path = ProjectSettings.globalize_path(path)
    var err = img.save_png(abs_path)
    if err == OK:
        results.append("OK " + name)
        print("OK " + name)
    else:
        results.append("FAIL " + name + " err=" + str(err))
        print("FAIL " + name)
