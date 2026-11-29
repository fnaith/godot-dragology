# Spec: DragElement & Component Protocol

**Status**: Active  
**Related ADR**: 0001 (rendering model: single custom node element model with component protocol)  
**Upstream**: `svgx/index.ts` (Svgx, Layer), `svgx/layers.ts` (Layer, LayeredSvgx), `svgx/bounds.ts` (Bounds), `svgx/transform.ts` (Transform)

---

## Purpose

Base element class for the Dragology Godot addon. All visual elements (built-in and custom) inherit from `DragElement`. Defines the component protocol that custom Godot Nodes/Scenes must implement to participate in interpolation and measurement.

---

## Public API

### Class: `DragElement` (extends `RefCounted`)

```gdscript
class_name DragElement

## Identity & Hierarchy
var id: String = ""                    # Globally unique, hyphen-separated (no slashes)
var parent: DragElement = null         # Parent in element tree
var children: Array[DragElement] = []  # Child elements

## Transform Stack (local space)
var transform: Transform2D = Transform2D.IDENTITY
var global_transform: Transform2D = Transform2D.IDENTITY  # Computed via _compute_global_transform()

## Stacking / Z-Index
var stacking_path: Array[int] = []     # e.g., [0, 0, 1] or [/5] for absolute
var z_index_override: int = 0          # For "/N" absolute paths

## Visual Properties (interpolatable subset)
var props: Dictionary = {}             # Key-value props for interpolation

## Drag Spec Callback
var drag_spec_callback: Callable = null  # Set by render function via dragologyOnDrag

## Pool Management (internal)
var _in_pool: bool = false
```

### Methods

```gdscript
func _init(id: String = "") -> void:
    self.id = id

func add_child(child: DragElement) -> void:
    child.parent = self
    children.append(child)

func remove_child(child: DragElement) -> void:
    children.erase(child)
    child.parent = null

func _compute_global_transform() -> Transform2D:
    if parent:
        return parent.global_transform * transform
    return transform

func update_global_transforms() -> void:
    global_transform = _compute_global_transform()
    for child in children:
        child.update_global_transforms()

# --- Component Protocol (duck-typed, override in custom elements) ---

func _dragology_get_interpolatable_props() -> Dictionary:
    """Return dict of props that can be interpolated.
    Default: {"position": global_transform.origin, "rotation": global_transform.get_rotation(), "scale": global_transform.get_scale()}
    Override to add: color, opacity, path_data, points, etc."""
    return {
        "position": global_transform.origin,
        "rotation": global_transform.get_rotation(),
        "scale": global_transform.get_scale(),
    }

func _dragology_get_bounds() -> Rect2:
    """Return local AABB (untransformed). Used for hit-testing and drop zone distance.
    Must be implemented by all elements."""
    return Rect2(0, 0, 0, 0)  # Abstract - built-in elements override

func _dragology_interpolate_props(start_props: Dictionary, end_props: Dictionary, t: float) -> void:
    """Mutate self to interpolated state. Default lerps position/rotation/scale via transform."""
    var start_pos = start_props.get("position", Vector2.ZERO)
    var end_pos = end_props.get("position", Vector2.ZERO)
    var start_rot = start_props.get("rotation", 0.0)
    var end_rot = end_props.get("rotation", 0.0)
    var start_scale = start_props.get("scale", Vector2.ONE)
    var end_scale = end_props.get("scale", Vector2.ONE)
    
    var interp_pos = start_pos.lerp(end_pos, t)
    var interp_rot = lerp_angle(start_rot, end_rot, t)
    var interp_scale = start_scale.lerp(end_scale, t)
    
    transform = Transform2D(interp_rot, interp_pos).scaled(interp_scale)

# --- Pool Support ---

func _reset_for_pool() -> void:
    id = ""
    parent = null
    children.clear()
    transform = Transform2D.IDENTITY
    global_transform = Transform2D.IDENTITY
    stacking_path.clear()
    z_index_override = 0
    props.clear()
    drag_spec_callback = null
    _in_pool = false
```

---

## Component Protocol (for Custom Godot Nodes/Scenes)

Custom elements **do not inherit `DragElement`**. Instead, they implement this duck-typed interface on their root Node:

```gdscript
# On your custom Node/Scene (e.g., CustomButton.gd)
func _dragology_get_interpolatable_props() -> Dictionary:
    return {
        "position": global_position,
        "rotation": rotation,
        "scale": scale,
        "color": modulate,
        "opacity": modulate.a,
        # Add your custom interpolatable props
    }

func _dragology_get_bounds() -> Rect2:
    # Return local AABB in node's coordinate space
    return get_rect()  # For Control nodes

func _dragology_interpolate_props(start_props: Dictionary, end_props: Dictionary, t: float) -> void:
    # Mutate self to interpolated state
    global_position = start_props["position"].lerp(end_props["position"], t)
    rotation = lerp_angle(start_props["rotation"], end_props["rotation"], t)
    scale = start_props["scale"].lerp(end_props["scale"], t)
    modulate = Color(
        start_props["color"].r, start_props["color"].g, start_props["color"].b,
        lerp(start_props["opacity"], end_props["opacity"], t)
    )
    # Interpolate your custom props
```

**Wrapper**: `CustomElementWrapper` (extends `DragElement`) holds a reference to the custom Node and delegates protocol calls.

---

## Verification Criteria

- [ ] `DragElement` instantiates, tracks id/parent/children correctly
- [ ] `update_global_transforms()` computes correct global transforms for nested hierarchy
- [ ] `_dragology_get_interpolatable_props()` returns expected keys for built-in elements
- [ ] `_dragology_get_bounds()` returns correct local AABB for each built-in element type
- [ ] `_dragology_interpolate_props()` smoothly interpolates transform at t=0.5
- [ ] `CustomElementWrapper` delegates protocol calls to wrapped Node correctly
- [ ] Pool `_reset_for_pool()` clears all state for reuse