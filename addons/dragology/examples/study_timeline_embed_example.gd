extends Node2D

## Ported from upstream Dragology demo: study-timeline-embed.
## Adaptation: no embed() API in addon; equivalent behavior via direct composition.

var controller: DragController = null

const NUM_TRACKS = 4
const TRACK_H = 36.0
const GAP = 6.0
const BLOCK_W = 80.0
const TRACK_W = 340.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {
		"blocks": [
			{"id": "Cats", "pos": 10.0, "track": 0, "color": "#3b82f6"},
			{"id": "Dogs", "pos": 100.0, "track": 1, "color": "#ef4444"},
			{"id": "Clouds", "pos": 50.0, "track": 3, "color": "#22c55e"},
		]
	}
	controller.draggable = _render_draggable
	add_child(controller)

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.transform = Transform2D(0, Vector2(10, 10))
	for t in range(NUM_TRACKS):
		root.add_child(RectElement.new("track-%d" % t, {
			"x": 0.0, "y": t * (TRACK_H + GAP), "width": TRACK_W, "height": TRACK_H,
			"rx": 4.0, "ry": 4.0, "fill": Color("#f3f4f6"), "stroke": Color("#e5e7eb"), "stroke_width": 1.0,
		}))
	var blocks: Array = p_state.get("blocks", [])
	for i in range(blocks.size()):
		root.add_child(_render_block(p_state, blocks[i], i, p_dragged_id))
	return root

func _render_block(p_state: Dictionary, p_block: Dictionary, p_index: int, p_dragged_id: String) -> DragElement:
	var is_dragged = str(p_block.get("id", "")) == p_dragged_id
	var g = GroupElement.new(str(p_block.get("id", "block-%d" % p_index)))
	g.transform = Transform2D(0, Vector2(float(p_block.get("pos", 0.0)), int(p_block.get("track", 0)) * (TRACK_H + GAP)))
	g.props["dragologyZIndex"] = 1 if is_dragged else 0
	g.add_child(RectElement.new("bg-" + str(p_block.get("id", p_index)), {
		"x": 0.0, "y": 0.0, "width": BLOCK_W, "height": TRACK_H, "rx": 6.0, "ry": 6.0,
		"fill": Color(str(p_block.get("color", "#888888"))),
	}))
	g.add_child(TextElement.new("label-" + str(p_block.get("id", p_index)), {
		"text": str(p_block.get("id", "")), "x": BLOCK_W / 2.0, "y": TRACK_H / 2.0 + 4.0,
		"font_size": 13, "fill": Color.WHITE, "text_anchor": "middle",
	}))
	g.drag_spec_callback = func() -> DragSpec:
		var specs = []
		for t in range(NUM_TRACKS):
			var next_state = p_state.duplicate(true)
			var next_blocks = (next_state.get("blocks", []) as Array).duplicate(true)
			var nb: Dictionary = (next_blocks[p_index] as Dictionary).duplicate(true)
			nb["track"] = t
			next_blocks[p_index] = nb
			next_state["blocks"] = next_blocks
			specs.append(DragSpecBuilder.vary(next_state, [["blocks", p_index, "pos"]], {
				"constraint": func(s):
					var pos = float(s["blocks"][p_index]["pos"])
					return [0.0 - pos, pos - (TRACK_W - BLOCK_W)],
			}))
		return DragSpecBuilder.closest(specs).with_branch_transition(100)
	return g
