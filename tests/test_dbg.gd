extends Node2D
func _ready():
    var inst=load("res://addons/dragology/examples/simple_triangle_closest_example.tscn").instantiate()
    add_child(inst); await get_tree().process_frame
    var c=inst.controller
    c._on_pointer_down(Vector2(30,30))
    c._on_pointer_move(Vector2(75,110))
    print("after move status=", c.session.status, " state=", str(c.state.get("posIndex")), " result=", str(c.session.current_result))
    c._on_pointer_move(Vector2(120,30))
    print("after move2 status=", c.session.status, " state=", str(c.state.get("posIndex")), " result=", str(c.session.current_result))
    c._on_pointer_up(Vector2(120,30))
    print("after up state=", str(c.state.get("posIndex")))
