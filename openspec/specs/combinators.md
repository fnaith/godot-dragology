# Spec: Combinator Operators

**Status**: Active  
**Related**: `drag_spec.md`, `primitives.md`, ADR-0001  
**Upstream**: `ops/whenFar.tsx`

---

## Purpose

Combinator operators compose multiple behaviors into a single behavior. Phase 1 includes one combinator: `whenFar`.

---

## 1. `WhenFarOp` (spec.whenFar)

```gdscript
class_name WhenFarOp
extends Operator

var _foreground: Operator
var _background: Operator
var _gap_threshold: float = 50.0  # Default 50px

func _init(ctx: DragInitContext, foreground: Operator, background: Operator, opts: Dictionary = {}) -> void:
    super._init(ctx)
    self._foreground = foreground
    self._background = background
    self._gap_threshold = opts.get("gap", 50.0)
    self.name = "whenFar"

func frame(frame: DragFrame) -> DragResult:
    var fg_result = _foreground.frame(frame)
    
    if fg_result.gap > _gap_threshold:
        # Far from foreground targets - switch to background
        var bg_result = _background.frame(frame)
        bg_result.active_path = "whenFar:bg"
        return bg_result
    
    fg_result.active_path = "whenFar:fg"
    return fg_result
```

---

## Verification Criteria

- [ ] `WhenFarOp.frame()` uses foreground when gap <= threshold
- [ ] `WhenFarOp.frame()` switches to background when gap > threshold
- [ ] Threshold configurable via opts
- [ ] Active path correctly indicates which branch is driving
- [ ] `tree_view()` shows both foreground and background children