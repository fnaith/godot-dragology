# Spec: Built-in SVG-like Elements

**Status**: Active  
**Related**: `drag_element.md`, ADR-0001  
**Upstream**: SVG elements in `src/demos/` — rect, circle, line, polygon, path, text, g, image

---

## Purpose

Eight built-in element classes covering common SVG primitives. Each extends `DragElement` and implements the component protocol with geometry-specific bounds and interpolatable props.

---

## Element Classes

### 1. `RectElement` (extends `DragElement`)
```gdscript
class_name RectElement
# Props: x, y, width, height, rx, ry, fill, stroke, stroke_width, opacity
var x: float = 0
var y: float = 0
var width: float = 100
var height: float = 100
var rx: float = 0
var ry: float = 0
var fill: Color = Color.WHITE
var stroke: Color = Color.BLACK
var stroke_width: float = 1
var opacity: float = 1.0

func _dragology_get_interpolatable_props() -> Dictionary:
    return {
        "position": global_transform.origin,
        "rotation": global_transform.get_rotation(),
        "scale": global_transform.get_scale(),
        "x": x, "y": y, "width": width, "height": height,
        "rx": rx, "ry": ry,
        "fill": fill, "stroke": stroke, "stroke_width": stroke_width,
        "opacity": opacity,
    }

func _dragology_get_bounds() -> Rect2:
    return Rect2(x, y, width, height)

func _dragology_interpolate_props(start, end, t):
    x = lerp(start.x, end.x, t)
    y = lerp(start.y, end.y, t)
    width = lerp(start.width, end.width, t)
    height = lerp(start.height, end.height, t)
    rx = lerp(start.rx, end.rx, t)
    ry = lerp(start.ry, end.ry, t)
    fill = start.fill.lerp(end.fill, t)
    stroke = start.stroke.lerp(end.stroke, t)
    stroke_width = lerp(start.stroke_width, end.stroke_width, t)
    opacity = lerp(start.opacity, end.opacity, t)
    # Update transform for position/rotation/scale
    ._dragology_interpolate_props(start, end, t)  # Call parent for transform
```

### 2. `CircleElement`
```gdscript
# Props: cx, cy, r, fill, stroke, stroke_width, opacity
var cx: float = 0
var cy: float = 0
var r: float = 50
# ... same pattern
func _dragology_get_bounds() -> Rect2:
    return Rect2(cx - r, cy - r, 2 * r, 2 * r)
```

### 3. `LineElement`
```gdscript
# Props: x1, y1, x2, y2, stroke, stroke_width, opacity
var x1: float = 0; var y1: float = 0
var x2: float = 100; var y2: float = 100
func _dragology_get_bounds() -> Rect2:
    return Rect2(min(x1,x2), min(y1,y2), abs(x1-x2), abs(y1-y2))
```

### 4. `PolygonElement` / `PolylineElement`
```gdscript
# Props: points: PackedVector2Array, fill (polygon only), stroke, stroke_width, opacity
var points: PackedVector2Array = []
var is_polygon: bool = true
func _dragology_get_bounds() -> Rect2:
    if points.is_empty(): return Rect2(0,0,0,0)
    var min_x = INF; var min_y = INF; var max_x = -INF; var max_y = -INF
    for p in points:
        min_x = min(min_x, p.x); min_y = min(min_y, p.y)
        max_x = max(max_x, p.x); max_y = max(max_y, p.y)
    return Rect2(min_x, min_y, max_x - min_x, max_y - min_y)
```

### 5. `PathElement`
```gdscript
# Props: path_data: String (SVG path syntax), fill, stroke, stroke_width, opacity
var path_data: String = ""
func _dragology_get_interpolatable_props() -> Dictionary:
    # Path interpolation: parse to segments, interpolate segment-by-segment
    # Simplified: only linear segments (M, L, H, V, Z) in Phase 1
    return { ..., "path_data": path_data }

func _dragology_interpolate_props(start, end, t):
    if start.path_data == end.path_data:
        path_data = start.path_data
    else:
        path_data = _interpolate_simple_path(start.path_data, end.path_data, t)
    # ... other props

# Phase 1: only M L H V Z commands, same segment count
# Phase 5: full d3-interpolate-path port
```

### 6. `TextElement`
```gdscript
# Props: text, x, y, font_size, font (Resource), fill, opacity, horizontal_align
var text: String = ""
var x: float = 0; var y: float = 0
var font_size: int = 16
var font: Font = null
var fill: Color = Color.BLACK
func _dragology_get_bounds() -> Rect2:
    if not font: return Rect2(0,0,0,0)
    var size = font.get_string_size(text, font_size)
    return Rect2(x, y - size.y, size.x, size.y)  # Approximate
```

### 7. `GroupElement` (extends `DragElement`)
```gdscript
# Container element — no visual props of its own
# Children are other DragElements
# Transform applies to all children via global_transform
```

### 8. `ImageElement`
```gdscript
# Props: texture (Texture2D), x, y, width, height, opacity
var texture: Texture2D = null
func _dragology_get_bounds() -> Rect2:
    return Rect2(x, y, width, height)
```

---

## Factory Functions (Module-level)

```gdscript
# In builtin_elements.gd
func create_element(type: String, id: String, props: Dictionary) -> DragElement:
    match type:
        "rect": return _create_rect(id, props)
        "circle": return _create_circle(id, props)
        "line": return _create_line(id, props)
        "polygon": return _create_polygon(id, props)
        "path": return _create_path(id, props)
        "text": return _create_text(id, props)
        "group": return _create_group(id, props)
        "image": return _create_image(id, props)
        _: push_error("Unknown element type: " + type); return null
```

---

## Verification Criteria

- [ ] All 8 element classes instantiate and inherit `DragElement`
- [ ] Each implements `_dragology_get_interpolatable_props()` with correct keys
- [ ] Each implements `_dragology_get_bounds()` returning correct local AABB
- [ ] Each implements `_dragology_interpolate_props()` producing visual interpolation at t=0.5
- [ ] `PathElement` interpolates simple paths (M L H V Z) correctly in Phase 1
- [ ] `TextElement` bounds approximate text size via Font
- [ ] Factory creates correct type from string
- [ ] Elements work as children of `GroupElement` with inherited transform