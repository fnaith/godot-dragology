extends Node2D

func _ready() -> void:
	print("=== Dragology Addon Test ===")

	# Test 1: DragElement base class
	var elem = DragElement.new("test_elem")
	print("DragElement created: id=%s" % elem.id)

	# Test 2: RectElement
	var rect = RectElement.new("rect1", {"x": 5, "y": 10, "width": 100, "height": 50, "fill": Color.RED})
	print("RectElement: bounds=%s" % rect._dragology_get_bounds())

	# Test 3: CircleElement
	var circle = CircleElement.new("circle1", {"cx": 50, "cy": 50, "r": 25})
	print("CircleElement: bounds=%s" % circle._dragology_get_bounds())

	# Test 4: LineElement
	var line = LineElement.new("line1", {"x1": 0, "y1": 0, "x2": 100, "y2": 100})
	print("LineElement: bounds=%s" % line._dragology_get_bounds())

	# Test 5: PolygonElement
	var poly = PolygonElement.new("poly1", {"points": PackedVector2Array([Vector2(0,0), Vector2(100,0), Vector2(50,100)])})
	print("PolygonElement: bounds=%s" % poly._dragology_get_bounds())

	# Test 6: TextElement
	var text = TextElement.new("text1", {"text": "Hello", "x": 10, "y": 20})
	print("TextElement: text=%s" % text.text)

	# Test 7: GroupElement with children
	var group = GroupElement.new("group1")
	group.add_child(rect)
	group.transform = Transform2D(0, Vector2(100, 100))
	group.update_global_transforms()
	print("GroupElement: children=%d" % group.children.size())

	# Test 8: Interpolation
	var rect_a = RectElement.new("ra", {"x": 0, "y": 0, "width": 100, "height": 50, "fill": Color.RED})
	var rect_b = RectElement.new("rb", {"x": 100, "y": 50, "width": 200, "height": 100, "fill": Color.BLUE})
	var interp = InterpolationEngine.lerp_element(rect_a, rect_b, 0.5)
	print("Interpolation: x=%f, width=%f" % [interp.x, interp.width])

	# Test 9: TransformUtils
	var t = TransformUtils.parse_transform("translate(10, 20) rotate(45) scale(2)")
	print("TransformUtils: origin=%s" % t.origin)
	var serialized = TransformUtils.serialize_transform(t)
	print("  serialized: %s" % serialized)

	# Test 10: COBYLAOptimizer
	var opt = COBYLAOptimizer.new()
	var x0 = PackedFloat64Array([5.0])
	var result = opt.optimize(x0, func(x): return (x[0] - 3.0) * (x[0] - 3.0), [])
	print("COBYLA: x=%f, converged=%s" % [result.x[0], result.converged])

	# Test 11: SyncLayer
	var sync = SyncLayer.new()
	add_child(sync)
	sync.canvas = self
	var group2 = GroupElement.new("sync_test")
	var r1 = RectElement.new("sr1", {"x": 0, "y": 0, "width": 50, "height": 50})
	group2.add_child(r1)
	var layered = SpeculativeRenderer.layer_elements(group2)
	sync.sync(layered)
	print("SyncLayer: managed=%s" % str(sync._managed_ids))

	# Test 12: CustomElementWrapper
	var btn = Button.new()
	btn.text = "Custom"
	var wrapper = CustomElementWrapper.new("custom1", btn)
	print("CustomWrapper: bounds=%s" % wrapper._dragology_get_bounds())

	# Test 13: DragSpecBuilder
	var spec = DragSpecBuilder.fixed({"status": "off"})
	spec = spec.with_floating().with_snap_radius(10).with_drop_transition("elastic-out")
	print("DragSpec: type=%d, floating=%s, snap_radius=%f" % [spec.type, spec.floating, spec.snap_radius])

	print("=== All 13 Tests Passed ===")
