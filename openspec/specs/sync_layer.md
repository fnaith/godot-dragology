# Spec: Sync Layer (Display Bridge)

**Status**: Active
**Related**: `speculative_renderer.md`, `interpolation_engine.md`, `drag_element.md`
**Upstream**: `DraggableRenderer.tsx` (React DOM rendering of interpolated views)

---

## Purpose

Bridges the interpolated `LayeredDragElements` (data) to the actual Godot SceneTree (Nodes). Pushes blended attributes to existing Node instances by ID, creates/removes Nodes as needed, and manages z-index/stacking. This is the **only** path from the addon's element system to real Godot display.

---

## Core API

### `SyncLayer`

```gdscript
class_name SyncLayer
extends Node  # Must be in SceneTree to manage display nodes

## Configuration
var canvas: Control = null           # Parent container for display nodes
var node_pool: Dictionary = {}      # { id: Node } for reuse
var _managed_ids: Array[String] = []  # IDs currently managed

## Core Methods

func sync(layered: LayeredDragElements) -> void:
    """Sync a LayeredDragElements to the SceneTree.
    - Creates new Nodes for IDs not yet managed
    - Updates props on existing Nodes
    - Removes Nodes for IDs no longer present
    - Reorders by stacking_path
    """
    var current_ids = layered.by_id.keys()

    # 1. Remove stale nodes
    for id in _managed_ids.duplicate():
        if id not in current_ids:
            _remove_node(id)

    # 2. Create/update nodes
    for id in current_ids:
        var layer = layered.by_id[id]
        if not node_pool.has(id):
            _create_node(id, layer)
        _update_node(id, layer)

    # 3. Reorder by stacking_path
    _reorder_nodes(layered)

func _create_node(id: String, layer: Layer) -> void:
    """Create a new Godot Node for this element ID.
    - If element is DragElement: create corresponding Node2D/Control
    - If element is CustomElementWrapper: use wrapped Node
    - Add to canvas, store in node_pool
    """
    var element = layer.element
    var node: Node = null

    if element is CustomElementWrapper:
        node = element.wrapped_node
    else:
        node = _create_builtin_node(element)

    node.name = id
    canvas.add_child(node)
    node_pool[id] = node
    _managed_ids.append(id)

func _update_node(id: String, layer: Layer) -> void:
    """Push blended props to existing Node."""
    var node = node_pool[id]
    var element = layer.element

    if element is CustomElementWrapper:
        _update_custom_node(node, element)
    else:
        _update_builtin_node(node, element)

    # Update z-index
    _apply_stacking_path(node, layer.stacking_path)

func _remove_node(id: String) -> void:
    """Remove node from SceneTree, return to pool or queue_free."""
    if node_pool.has(id):
        var node = node_pool[id]
        canvas.remove_child(node)
        node_pool.erase(id)
        _managed_ids.erase(id)
        # Don't queue_free immediately - pool for reuse
        _node_pool.append(node)

func _reorder_nodes(layered: LayeredDragElements) -> void:
    """Reorder children of canvas by stacking_path comparison."""
    var sorted_ids = layered.by_id.keys()
    sorted_ids.sort_custom(func(a, b):
        return _compare_stacking_paths(layered.by_id[a].stacking_path, layered.by_id[b].stacking_path)
    )
    for i in range(sorted_ids.size()):
        var node = node_pool[sorted_ids[i]]
        canvas.move_child(node, i)
```

---

## Built-in Node Mapping

| DragElement Type | Godot Node | Notes |
|---|---|---|
| `RectElement` | `ColorRect` or `Polygon2D` | Use `ColorRect` for simple, `Polygon2D` if rx/ry |
| `CircleElement` | `Polygon2D` (circle approximation) | 32 segments |
| `LineElement` | `Line2D` | |
| `PolygonElement` | `Polygon2D` | |
| `PathElement` | `Path2D` + `PathFollow2D` or `Polygon2D` | Simplified: convert path to polygon |
| `TextElement` | `Label` | Font sync required |
| `GroupElement` | `Node2D` | Container only |
| `ImageElement` | `Sprite2D` or `TextureRect` | |

---

## Stacking Path Comparison

```gdscript
func _compare_stacking_paths(a: Array[int], b: Array[int]) -> bool:
    """Lexicographic comparison. Missing entries treated as -epsilon.
    Mirrors upstream compareStackingPaths()."""
    var len = min(a.size(), b.size())
    for i in range(len):
        if a[i] != b[i]:
            return a[i] < b[i]
    if a.size() == b.size():
        return false
    # One is prefix of other
    if a.size() > b.size():
        return a[len] >= 0  # longer is greater if >= 0
    else:
        return b[len] < 0   # shorter is greater if next is negative
```

---

## Absolute Z-Index ("/N" syntax)

```gdscript
func _apply_stacking_path(node: Node, stacking_path: Array[int]) -> void:
    if stacking_path.size() == 1 and stacking_path[0] < 0:
        # Absolute path: /N
        node.z_index = stacking_path[0]  # Negative = below, positive = above
        # Move to CanvasLayer if needed
    else:
        # Relative path: flatten to integer z_index
        var flat = 0
        for z in stacking_path:
            flat = flat * 100 + z  # Simple flattening
        node.z_index = flat
```

---

## Custom Node Update

```gdscript
func _update_custom_node(node: Node, element: CustomElementWrapper) -> void:
    """Push protocol-derived props to custom Node.
    Only updates props that the element reports as interpolatable."""
    var props = element._dragology_get_interpolatable_props()
    for key in props:
        if node.has_method("_dragology_interpolate_props"):
            # Let the node handle its own interpolation
            pass
        else:
            # Direct property assignment (if property exists)
            if key in node:
                node.set(key, props[key])
```

---

## Lifecycle Management

### Node Pooling
- Removed nodes are pooled, not freed
- Pool keyed by element type for reuse
- Pool size limited to prevent memory bloat
- `queue_free()` only if pool exceeds max size

### SceneTree Safety
- `SyncLayer` must be a child of a `Control` or `CanvasLayer`
- All Node creation/removal happens on main thread
- No `_ready`/`_process` overhead for pooled nodes (they're not in tree)

---

## Verification Criteria

- [ ] `sync(layered)` creates Nodes for new IDs
- [ ] `sync(layered)` updates props on existing Nodes
- [ ] `sync(layered)` removes Nodes for stale IDs
- [ ] `sync(layered)` reorders Nodes by stacking_path
- [ ] Absolute z-index (`/N`) maps to correct z_index
- [ ] Custom ElementWrapper nodes receive protocol-driven prop updates
- [ ] Node pool reuses removed nodes (no orphan nodes)
- [ ] No `_ready` called on pooled nodes (verify via signal tracking)
- [ ] Sync handles empty LayeredDragElements (removes all managed nodes)

## Requirements

### Requirement: Sync layer supports host-specific canvas targets
The system SHALL support syncing speculative preview elements to the display target required by the active drag host while preserving existing Node2D sync behavior.

#### Scenario: Node2D host sync remains unchanged
- **WHEN** a Node2D drag host syncs a layered preview
- **THEN** existing Node2D display nodes are created, updated, removed, and reordered as before

#### Scenario: Control host can sync preview
- **WHEN** a Control drag host syncs a layered preview
- **THEN** the sync layer updates the Control host display target without requiring operator or spec changes

### Requirement: Sync layer preserves custom element write-back boundaries
The system SHALL keep host-specific property write-back within wrapper/host contracts when syncing custom or Control-backed elements.

#### Scenario: Control wrapper write-back uses contract
- **WHEN** a synced element represents a wrapped Control
- **THEN** visual updates are applied through the wrapper/host contract rather than by forking core operator behavior
