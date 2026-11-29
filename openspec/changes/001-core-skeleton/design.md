# Design: Core Skeleton (P0+P1)

**Related**: ADR-0001, proposal.md, specs/

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                    Developer's Render Function                │
│              (state: Dictionary) -> DragElement              │
└─────────────────────────┬───────────────────────────────────┘
                          │
                          ▼
┌─────────────────────────────────────────────────────────────┐
│              SpeculativeRenderer                              │
│  - render_states(states) → Array[LayeredDragElements]        │
│  - layer_elements(element) → LayeredDragElements             │
│  - Object pool management                                    │
└─────────────────────────┬───────────────────────────────────┘
                          │
                          ▼
┌─────────────────────────────────────────────────────────────┐
│              InterpolationEngine                             │
│  - lerp_layered(a, b, t) → LayeredDragElements             │
│  - lerp_layered_weighted(items, weights)                    │
│  - fade_element(element, factor)                            │
│  - augment_with_emerging(target, source, origins)            │
└─────────────────────────┬───────────────────────────────────┘
                          │
                          ▼
┌─────────────────────────────────────────────────────────────┐
│              SyncLayer (Node in SceneTree)                   │
│  - sync(layered) → creates/updates/removes Nodes            │
│  - _reorder_nodes(layered) by stacking_path                 │
│  - Node pool for reuse                                      │
└─────────────────────────┬───────────────────────────────────┘
                          │
                          ▼
┌─────────────────────────────────────────────────────────────┐
│              Godot SceneTree (Display)                       │
│  - Node2D / Control / ColorRect / Line2D / Label / etc.    │
└─────────────────────────────────────────────────────────────┘
```

---

## File Structure

```
godot-dragology/
├── addons/dragology/
│   ├── plugin.cfg
│   ├── plugin.gd
│   ├── elements/
│   │   ├── drag_element.gd
│   │   ├── drag_element_protocol.gd
│   │   ├── custom_element_wrapper.gd
│   │   └── builtin/
│   │       ├── rect_element.gd
│   │       ├── circle_element.gd
│   │       ├── line_element.gd
│   │       ├── polygon_element.gd
│   │       ├── path_element.gd
│   │       ├── text_element.gd
│   │       ├── group_element.gd
│   │       └── image_element.gd
│   ├── specs/
│   │   ├── drag_spec.gd
│   │   ├── drag_spec_builder.gd
│   │   └── drag_spec_to_behavior.gd
│   ├── renderer/
│   │   ├── drag_behavior.gd
│   │   ├── drag_frame.gd
│   │   ├── drag_result.gd
│   │   ├── drag_init_context.gd
│   │   ├── speculative_renderer.gd
│   │   ├── interpolation_engine.gd
│   │   └── sync_layer.gd
│   ├── ops/
│   │   ├── operator.gd
│   │   ├── modifier.gd
│   │   └── primitive.gd
│   └── examples/ (placeholder - P3)
├── tests/
│   ├── unit/
│   ├── integration/
│   └── acceptance_runner.gd
└── openspec/
    ├── config.yaml
    ├── specs/ (9 spec files)
    └── changes/001-core-skeleton/
```

---

## Class Hierarchy

```
RefCounted
├── DragElement (base element class)
│   ├── RectElement
│   ├── CircleElement
│   ├── LineElement
│   ├── PolygonElement
│   ├── PathElement
│   ├── TextElement
│   ├── GroupElement
│   └── ImageElement
├── CustomElementWrapper (wraps Godot Node)
├── DragSpec (AST node)
├── DragInitContext
├── DragFrame
├── DragResult
├── Layer (element + stacking_path)
├── LayeredDragElements (by_id + descendents)
├── Operator (base operator)
│   ├── Primitive (leaf)
│   └── Modifier (wraps inner)
└── DragSpecBuilder (static d.* API)

Node
└── SyncLayer (display bridge)

RefCounted
└── SpeculativeRenderer (pool + layering)
```

---

## Implementation Order

1. `drag_element.gd` + protocol interface (base class)
2. `drag_frame.gd`, `drag_result.gd`, `drag_init_context.gd` (core types)
3. `operator.gd`, `modifier.gd`, `primitive.gd` (operator hierarchy)
4. `drag_spec.gd`, `drag_spec_builder.gd` (spec system)
5. `drag_spec_to_behavior.gd` (compiler stub - returns null for now)
6. `speculative_renderer.gd` (layer_elements, render_states, pool)
7. `interpolation_engine.gd` (lerp_element, lerp_layered, fade_element)
8. `sync_layer.gd` (sync, create/update/remove/reorder, node pool)
9. 8 built-in elements (`builtin/`)
10. `plugin.cfg` + `plugin.gd` (plugin entry)
11. `cobyla_optimizer.gd` (COBYLA port)
12. Unit tests (tests/unit/)

---

## Transform System Design

### Internal Representation
```gdscript
# Transform2D is Godot's native 3x2 affine matrix
# We use it directly for runtime computation
# Serialization to/from SVG string for debugging/interop
```

### Parse (SVG string → Transform2D)
```gdscript
static func parse_transform(str: String) -> Transform2D:
    # Parse "translate(x,y) rotate(deg,cx,cy) scale(sx,sy)"
    # Return composed Transform2D
```

### Serialize (Transform2D → SVG string)
```gdscript
static func serialize_transform(t: Transform2D) -> String:
    # Decompose to translate + rotate + scale
    # Return "translate(x,y) rotate(deg) scale(sx,sy)"
```

### Lerp (Transform2D → Transform2D)
```gdscript
static func lerp_transform(a: Transform2D, b: Transform2D, t: float) -> Transform2D:
    # Decompose both to (rotation, scale, origin)
    # Lerp each component (rotation via shortest path)
    # Recompose
```

---

## Object Pooling Strategy

```gdscript
# In SpeculativeRenderer
var _pool: Array[DragElement] = []
const MAX_POOL_SIZE = 10000

func _acquire(type: String, id: String, props: Dictionary) -> DragElement:
    if _pool.is_empty():
        return _create_new(type, id, props)
    var el = _pool.pop_back()
    el._reset_for_pool()
    el.id = id
    el.props = props.duplicate(true)
    return el

func _release(elements: Array[DragElement]) -> void:
    for el in elements:
        _release_recursive(el)
        if _pool.size() < MAX_POOL_SIZE:
            _pool.append(el)
        # else: let GC handle it
```

---

## Verification Plan

1. **Headless plugin load**: `godot --headless --path . --editor --quit`
2. **Unit tests**: `tests/unit/` covering each module
3. **Integration test**: Run all 8 built-in elements through render → layer → interpolate → sync pipeline
4. **COBYLA test**: Simple quadratic convergence
5. **Performance baseline**: Measure init/frame time for 100-element tree