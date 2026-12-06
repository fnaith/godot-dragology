extends Node2D

## Ported from upstream Dragology demo: hanoi (3-disk default).

var controller: DragController = null

const PEG_WIDTH = 10.0
const BASE_HEIGHT = 10.0
const DISK_HEIGHT = 20.0
const MIN_DISK_WIDTH = 40.0
const DISK_WIDTH_INCREMENT = 25.0
const X_OFFSET = 80.0
const PEG_SPACING = 140.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"pegs": [[1, 2, 3], [], []], "numDisks": 3}
	controller.draggable = _render_draggable
	add_child(controller)

func _disk_width(disk_id: int) -> float:
	return MIN_DISK_WIDTH + (disk_id - 1) * DISK_WIDTH_INCREMENT

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var pegs: Array = p_state.get("pegs", [[],[],[]])
	var num = int(p_state.get("numDisks", 3))
	var peg_h = (num + 1) * DISK_HEIGHT
	var base_w = _disk_width(num + 1)

	for peg_idx in range(3):
		var x = X_OFFSET + peg_idx * PEG_SPACING
		var g = GroupElement.new("peg-%d" % peg_idx)
		g.transform = Transform2D(0, Vector2(x, 0))
		g.add_child(RectElement.new("base-%d" % peg_idx, {"x": -base_w/2.0, "y": peg_h, "width": base_w, "height": BASE_HEIGHT, "fill": Color("#8B4513"), "stroke": Color.BLACK, "stroke_width": 2.0}))
		g.add_child(RectElement.new("pole-%d" % peg_idx, {"x": -PEG_WIDTH/2.0, "y": 0.0, "width": PEG_WIDTH, "height": peg_h, "fill": Color("#654321"), "stroke": Color.BLACK, "stroke_width": 2.0}))
		root.add_child(g)

	var colors = [Color("#FF6B6B"), Color("#4ECDC4"), Color("#45B7D1"), Color("#FFA07A"), Color("#98D8C8")]
	for peg_idx in range(pegs.size()):
		var peg: Array = pegs[peg_idx]
		for pos_on_peg in range(peg.size()):
			var disk_id = int(peg[pos_on_peg])
			var is_top = pos_on_peg == 0
			var w = _disk_width(disk_id)
			var x = X_OFFSET + peg_idx * PEG_SPACING - w / 2.0
			var y = peg_h - (peg.size() - pos_on_peg) * DISK_HEIGHT
			var disk = GroupElement.new("disk-%d" % disk_id)
			disk.transform = Transform2D(0, Vector2(x, y))
			disk.add_child(RectElement.new("disk-rect-%d" % disk_id, {
				"x": 0.0, "y": 0.0, "width": w, "height": DISK_HEIGHT,
				"fill": colors[(disk_id - 1) % colors.size()], "stroke": Color.BLACK, "stroke_width": 2.0, "rx": 4.0, "ry": 4.0,
			}))
			if is_top:
				disk.drag_spec_callback = func() -> DragSpec:
					var specs = []
					for target in range(3):
						if target == peg_idx:
							continue
						var target_peg: Array = pegs[target]
						if target_peg.size() > 0 and int(target_peg[0]) < disk_id:
							continue
						var ns = p_state.duplicate(true)
						var npegs = []
						for p in pegs:
							npegs.append((p as Array).duplicate())
						npegs[peg_idx].remove_at(0)
						npegs[target].insert(0, disk_id)
						ns["pegs"] = npegs
						specs.append(DragSpecBuilder.between([p_state.duplicate(true), ns]))
					if specs.is_empty():
						return DragSpecBuilder.fixed(p_state)
					return DragSpecBuilder.closest(specs)
			root.add_child(disk)
	return root
