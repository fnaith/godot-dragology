# Spec: Speculative Renderer

**Status**: Active  
**Related**: `drag_element.md`, `drag_spec.md`, ADR-0001  
**Upstream**: `DraggableRenderer.tsx` (rendering engine), `svgx/layers.ts` (layerSvg)

---

## Purpose

Runs the developer's render function on multiple model states (speculative rendering), builds detached `DragElement` trees for each, and layers them into `LayeredDragElements` keyed by ID. Never enters SceneTree.

---

## Core Types

### `LayeredDragElements` (extends `RefCounted`)

```gdscript
class_name LayeredDragElements

var by_id: Dictionary = {}          # { id: Layer }
var descendents: Dictionary = {}     # { parent_id: Set[child_id] } or null
```

### `Layer` (extends `RefCounted`)

```gdscript
class_name Layer
var element: DragElement = null
var stacking_path: Array[int] = []
```

---

## API

### `SpeculativeRenderer`

```gdscript
class_name SpeculativeRenderer

## Object Pool
var _element_pool: Array[DragElement] = []
var _max_pool_size: int = 10000

## Core Methods

func render_states(render_func: Callable, states: Array[Dictionary]) -> Array[LayeredDragElements]:
    """Run render_func on each state, layer each result, return array of LayeredDragElements."""
    var results: Array[LayeredDragElements] = []
    for state in states:
        var element_tree = render_func.call(state)
        var layered = layer_elements(element_tree)
        results.append(layered)
    return results

func layer_elements(element: DragElement) -> LayeredDragElements:
    """Partially flatten element tree by pulling ID'd nodes to top level.
    Accumulates transforms while walking, tracks descendents.
    Mirrors upstream layerSvg() in svgx/layers.ts."""
    var by_id: Dictionary = {}
    var descendents: Dictionary = {}
    var root_with_extracted = _extract_id_nodes(
        element, by_id, descendents, null, Transform2D.IDENTITY, 1.0, []
    )
    if root_with_extracted:
        by_id[""] = Layer.new()
        by_id[""].element = root_with_extracted
        by_id[""].stacking_path = []
    return LayeredDragElements.new(by_id, descendents)

func _extract_id_nodes(
    element: DragElement,
    by_id: Dictionary,
    descendents: Dictionary,
    ancestor_id: String,
    accumulated_transform: Transform2D,
    accumulated_opacity: float,
    stacking_path: Array[int]
) -> DragElement:
    """Recursive extraction. Returns element with extracted children removed,
    or null if element itself has ID and is extracted."""
    # If element has ID:
    #   - Track as descendent of ancestor
    #   - Compute new stacking path (append z-index or parse "/N")
    #   - Clone element with accumulated transform/opacity
    #   - Add to by_id, return null
    # Else:
    #   - Recurse into children
    #   - Return element with extracted children removed
    pass  # Implementation detail

## Pool Management

func _acquire_element(type: String, id: String, props: Dictionary) -> DragElement:
    if _element_pool.is_empty():
        return _create_new_element(type, id, props)
    var el = _element_pool.pop_back()
    el._reset_for_pool()
    el.id = id
    el.props = props.duplicate(true)
    el._in_pool = false
    return el

func _release_elements(elements: Array[DragElement]) -> void:
    for el in elements:
        _release_recursive(el)
        if _element_pool.size() < _max_pool_size:
            _element_pool.append(el)
        else:
            el = null  # GC

func _release_recursive(el: DragElement) -> void:
    for child in el.children:
        _release_recursive(child)
    el._reset_for_pool()
```

---

## Key Algorithms

### Transform Accumulation
```
accumulated_transform = parent_accumulated * element.transform
```
Mirrors upstream `combineTransforms()` and `extractIdNodes()` transform tracking.

### Stacking Path Computation
```
if element has id:
    if dragologyZIndex is string "/N":
        new_stacking_path = [parse_absolute_z(N)]
    else:
        new_stacking_path = stacking_path + [z_index or 0]
```

### Descendent Tracking
```
if ancestor_id exists:
    descendents[ancestor_id] = descendents[ancestor_id] ∪ {current_id}
    # Transitive: also add all of current_id's descendants
    if descendents has current_id:
        for desc in descendents[current_id]:
            descendents[ancestor_id].add(desc)
```

---

## Verification Criteria

- [ ] `render_states()` calls render_func on each state, returns correct count of LayeredDragElements
- [ ] `layer_elements()` extracts all ID'd elements to top-level by_id map
- [ ] Accumulated transform correctly tracks through nested groups
- [ ] Descendent map correctly tracks parent-child relationships transitively
- [ ] Stacking path computation matches upstream compareStackingPaths logic
- [ ] Object pool acquires/releases elements without leaks
- [ ] Pool size stays within `_max_pool_size`
- [ ] No SceneTree entry for speculative trees (verify with `get_tree()` checks)
- [ ] Root element without ID is stored under key `""`
- [ ] Duplicate IDs throw error with message listing available IDs