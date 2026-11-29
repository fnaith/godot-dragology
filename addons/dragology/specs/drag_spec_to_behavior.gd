class_name DragSpecToBehavior
extends RefCounted

## Compiles a DragSpec AST into an Operator tree.
## Stub: returns null for all types. Full implementation in P3.

static func compile(p_spec: DragSpec, p_ctx: DragInitContext) -> Operator:
    if p_spec == null:
        return null
    # Phase 0-2: stub
    # Phase 3: implement per-type compilation
    push_warning("DragSpecToBehavior.compile not yet implemented for type: %s" % DragSpec.Type.keys()[p_spec.type])
    return null