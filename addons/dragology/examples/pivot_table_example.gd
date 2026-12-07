extends Node2D

## Ported/adapted from upstream Dragology demo: pivot-table.
## Adaptation: simplified core (drag field chips between Rows/Cols/Values/Unused zones; tiny aggregated table).
## Omitted: full config panel/options, rich styling, many measures/formatting.

var controller: DragController = null

const DIMS = {
	"region": ["North","South","West"],
	"quarter": ["Q1","Q2","Q3","Q4"],
}
const MEASURES = ["sales"]
const ZONES = ["unused","rows","cols","values"]
const ZONE_LABELS = {"unused":"Fields","rows":"Rows","cols":"Columns","values":"Values"}

func _initial() -> Dictionary:
	return {
		"zones": {
			"unused": [],
			"rows": ["region"],
			"cols": ["quarter"],
			"values": ["sales"],
		}
	}

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _initial()
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_R and controller != null:
		controller.state = _initial()

func _is_dim(field: String) -> bool:
	return DIMS.has(field)

func _allowed_zones(field: String) -> Array:
	if _is_dim(field):
		return ["unused","rows","cols"]
	return ["unused","values"]

func _all_zone_states(state: Dictionary, field: String) -> Array:
	var zones: Dictionary = state.get("zones", {})
	# remove field from wherever it is
	var base = {}
	for z in ZONES:
		var arr = []
		for f in (zones.get(z, []) as Array):
			if str(f) != field:
				arr.append(str(f))
		base[z] = arr
	var out = []
	for z in _allowed_zones(field):
		var arr0: Array = base[z]
		for i in range(arr0.size() + 1):
			var ns = {"zones": {}}
			for zz in ZONES:
				ns["zones"][zz] = (base[zz] as Array).duplicate()
			(ns["zones"][z] as Array).insert(i, field)
			out.append(ns)
	return out

func _records() -> Array:
	# deterministic small data
	var out = []
	var seed = 12345
	for region in DIMS["region"]:
		for quarter in DIMS["quarter"]:
			seed = int((seed * 1103515245 + 12345) % 2147483648)
			var units = 5 + int(float(seed) / 2147483648.0 * 60.0)
			out.append({"region":region,"quarter":quarter,"sales":units*10})
	return out

func _aggregate(row_field, col_field, row_val, col_val) -> int:
	var total = 0
	for rec in _records():
		var ok = true
		if row_field != null and str(rec.get(str(row_field),"")) != str(row_val): ok = false
		if col_field != null and str(rec.get(str(col_field),"")) != str(col_val): ok = false
		if ok: total += int(rec.get("sales",0))
	return total

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("hint", {"text":"drag field chips (R=reset)", "x":10.0,"y":16.0,"font_size":11,"fill":Color("#6b7280")}))
	root.add_child(TextElement.new("title", {"text":"Pivot table (drag fields between zones)", "x":30.0,"y":30.0,"font_size":16,"fill":Color("#111827")}))
	var zones: Dictionary = p_state.get("zones", {})

	# zone chips
	var zx = 30.0
	for z in ZONES:
		var zy = 60.0 + float(ZONES.find(z)) * 44.0
		root.add_child(TextElement.new("zl-%s" % z, {"text":ZONE_LABELS[z]+":", "x":zx,"y":zy+16.0,"font_size":12,"fill":Color("#374151")}))
		var x = zx + 80.0
		for field in (zones.get(z, []) as Array):
			var f = str(field)
			var g = GroupElement.new("field-%s" % f)
			g.transform = Transform2D(0, Vector2(x, zy))
			g.props["dragologyZIndex"] = 10 if p_dragged_id == ("field-%s" % f) else 1
			var w = maxf(54.0, float(f.length()) * 8.0 + 16.0)
			var rect = RectElement.new("field-rect-%s" % f, {"x":0.0,"y":0.0,"width":w,"height":26.0,"rx":13.0,"ry":13.0,"fill":Color("#dbeafe") if _is_dim(f) else Color("#fde68a"),"stroke":Color("#60a5fa"),"stroke_width":1.0})
			rect.drag_spec_callback = func() -> DragSpec:
				var specs = []
				for ns in _all_zone_states(p_state, f):
					specs.append(DragSpecBuilder.fixed(ns))
				return DragSpecBuilder.closest(specs)
			g.add_child(rect)
			g.add_child(TextElement.new("field-t-%s" % f, {"text":f, "x":8.0,"y":17.0,"font_size":11,"fill":Color("#1f2937")}))
			root.add_child(g)
			x += w + 8.0
		# drop target area marker
		root.add_child(RectElement.new("zone-%s" % z, {"x":zx+75.0,"y":zy-2.0,"width":420.0,"height":30.0,"rx":4.0,"ry":4.0,"fill":Color.TRANSPARENT,"stroke":Color("#e5e7eb"),"stroke_width":1.0}))

	# tiny table
	var row_dims = []
	var col_dims = []
	for f in (zones.get("rows", []) as Array):
		if _is_dim(str(f)): row_dims.append(str(f))
	for f in (zones.get("cols", []) as Array):
		if _is_dim(str(f)): col_dims.append(str(f))
	var row_field = row_dims[0] if row_dims.size() > 0 else null
	var col_field = col_dims[0] if col_dims.size() > 0 else null
	var row_vals = DIMS[row_field] if row_field != null else ["(all)"]
	var col_vals = DIMS[col_field] if col_field != null else ["(all)"]
	var tx = 30.0
	var ty = 260.0
	root.add_child(TextElement.new("th-corner", {"text":(str(row_field) if row_field!=null else "") + "\\" + (str(col_field) if col_field!=null else ""), "x":tx,"y":ty,"font_size":11,"fill":Color("#6b7280")}))
	for ci in range(col_vals.size()):
		root.add_child(TextElement.new("th-%d" % ci, {"text":str(col_vals[ci]), "x":tx+100.0+float(ci)*70.0,"y":ty,"font_size":11,"fill":Color("#111827")}))
	for ri in range(row_vals.size()):
		root.add_child(TextElement.new("rh-%d" % ri, {"text":str(row_vals[ri]), "x":tx,"y":ty+24.0+float(ri)*22.0,"font_size":11,"fill":Color("#111827")}))
		for ci in range(col_vals.size()):
			var rv = row_vals[ri] if row_field != null else null
			var cv = col_vals[ci] if col_field != null else null
			var v = _aggregate(row_field, col_field, rv, cv)
			root.add_child(TextElement.new("cell-%d-%d" % [ri,ci], {"text":str(v), "x":tx+100.0+float(ci)*70.0,"y":ty+24.0+float(ri)*22.0,"font_size":11,"fill":Color("#374151")}))

	return root
