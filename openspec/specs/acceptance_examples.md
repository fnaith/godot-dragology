# Spec: Acceptance Examples (6 Study Examples)

**Status**: Active  
**Related**: ADR-0001, `primitives.md`, `builtin_elements.md`  
**Upstream**: Paper Appendix D (study examples), Figure 7, Figure 8

---

## Purpose

Six acceptance test examples from the upstream paper's study (Appendix D). Each must reproduce the core drag behavior using the addon. These serve as the Phase 1 verification gate.

---

## 1. Switch

**Operators**: `between`  
**LOC (upstream)**: 44  
**Description**: Two-state toggle. Knob slides between two positions, background transitions from grey to green.

### State
```gdscript
{ "status": "off" }  # or "on"
```

### Render Function
```gdscript
func render(state: Dictionary) -> DragElement:
    var g = GroupElement.new("root")
    var track = RectElement.new("track", {"x": 0, "y": 0, "width": 120, "height": 60, "rx": 30, "fill": Color("#22c55e") if state.status == "on" else Color("#d1d5db")})
    g.add_child(track)
    var knob = CircleElement.new("knob", {"cx": 90 if state.status == "on" else 30, "cy": 30, "r": 26, "fill": Color.WHITE})
    knob.drag_spec_callback = func():
        return DragSpecBuilder.between([
            DragSpecBuilder.fixed({"status": "off"}),
            DragSpecBuilder.fixed({"status": "on"}),
        ])
    g.add_child(knob)
    return g
```

### Verification
- [ ] Knob interpolates smoothly between off/on positions
- [ ] Background color transitions grey → green
- [ ] Drop snaps to nearest state

---

## 2. Three-Way Switch

**Operators**: `between`, `withFloating`, `withSnapRadius`  
**LOC (upstream)**: 101  
**Description**: Three states in a triangle. Knob can go anywhere in triangle between them. Clockwise-only movement challenge variant.

### Verification
- [ ] Knob moves freely in triangle
- [ ] Color interpolates during movement
- [ ] `withFloating` detaches knob from pointer
- [ ] `withSnapRadius` constrains movement near targets

---

## 3. Reorderable List

**Operators**: `between`, `closest`, `withFloating`, `withSnapRadius`  
**LOC (upstream)**: 116  
**Description**: List items can be reordered by dragging. Items float freely while others rearrange.

### State
```gdscript
{ "items": ["A", "B", "C", "D"] }
```

### Key Implementation
```gdscript
# For each item i:
func drag_spec_for_item(i: int, state: Dictionary) -> DragSpec:
    var all_orders = []
    for j in range(state.items.size()):
        var new_state = state.duplicate(true)
        var item = new_state.items[i]
        new_state.items.remove_at(i)
        new_state.items.insert(j, item)
        all_orders.append(DragSpecBuilder.fixed(new_state))
    return DragSpecBuilder.closest(all_orders).with_floating().with_snap_radius(10)
```

### Verification
- [ ] Items float freely during drag
- [ ] Other items rearrange to preview drop position
- [ ] Drop snaps to nearest valid position
- [ ] Smooth animation on drop

---

## 4. Slider

**Operators**: `vary`  
**LOC (upstream)**: 60  
**Description**: Continuous value slider. Knob moves along a track, value varies continuously.

### State
```gdscript
{ "value": 0.0 }  # 0 to 240
```

### Key Implementation
```gdscript
func drag_spec_for_slider(state: Dictionary) -> DragSpec:
    return DragSpecBuilder.vary(state, ["value"], {
        "constraint": func(s): return _in_order([0.0, s.value, 240.0])
    })
```

### Verification
- [ ] Knob moves continuously along track
- [ ] Value updates in real-time
- [ ] Constraint prevents out-of-bounds
- [ ] Smooth movement

---

## 5. Rotary Dial

**Operators**: `vary`  
**LOC (upstream)**: 75  
**Description**: Angle-based slider. Knob rotates around a center point, angle varies continuously.

### State
```gdscript
{ "angle": 0.0 }  # radians
```

### Key Implementation
```gdscript
func drag_spec_for_dial(state: Dictionary) -> DragSpec:
    return DragSpecBuilder.vary(state, ["angle"])
```

### Verification
- [ ] Knob rotates around center
- [ ] Angle varies continuously
- [ ] Works inside rotated groups
- [ ] Smooth rotation

---

## 6. Timeline

**Operators**: `closest`, `vary`, `withBranchTransition`  
**LOC (upstream)**: 104  
**Description**: Multi-track timeline. Clips move along tracks (continuous) and between tracks (discrete).

### State
```gdscript
{ "blocks": [{ "track": 0, "pos": 50.0 }] }
```

### Key Implementation
```gdscript
func drag_spec_for_block(i: int, state: Dictionary) -> DragSpec:
    var track_specs = []
    for track in range(NUM_TRACKS):
        var new_state = state.duplicate(true)
        new_state.blocks[i].track = track
        track_specs.append(
            DragSpecBuilder.vary(new_state, ["blocks", i, "pos"], {
                "constraint": func(s): return _in_order([0.0, s.blocks[i].pos, TRACK_W - BLOCK_W])
            })
        )
    return DragSpecBuilder.closest(track_specs).with_branch_transition(100)
```

### Verification
- [ ] Clips move smoothly along tracks
- [ ] Clips switch between tracks with animation
- [ ] `withBranchTransition` animates track switches
- [ ] Continuous + discrete combined correctly

---

## Performance Targets (from Paper §9)

| Metric | Target (Headless) |
|---|---|
| 6 examples load without errors | ✅ |
| Switch frame time | < 16ms |
| Reorderable List init (20 items) | < 100ms |
| Reorderable List frame time | < 16ms |
| Timeline init (10 blocks, 5 tracks) | < 200ms |
| No visual regression (Beckett screenshot) | ✅ |