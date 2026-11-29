# Upstream Test Parity (Dragology TS → Godot addon)

Snapshot date: 2026-11-29  
Upstream: `C:\Users\fnaith\Documents\dragology\dragology\src` (32 test files)  
Godot: `tests/` + `harness/run.py` (strict N/N)

## Status legend

- **Ported**: equivalent behavior covered in Godot tests (API adapted).
- **Adapted/Partial**: feasible subset ported; remaining cases non-portable or pending.
- **Feasible**: logic appears portable but not yet ported/adapted.
- **Needs feature**: requires missing Godot port feature/module.
- **Not portable**: SVG/React/DOM/fuzz/harness/demo-specific; no 1:1 core value in Godot addon.
- **Out of scope**: demo-internal logic; port only if corresponding demo is ported.

## Inventory

| Upstream test | Lines | Status | Godot coverage / equivalent | Notes |
|---|---:|---|---|---|
| `amb.test.ts` | 231 | Needs feature | — | `amb` module not present in Godot port. Revisit if nondeterministic search primitive is added. |
| `closest.test.tsx` | 68 | Adapted/Partial | `tests/test_p2.gd` covers `ClosestOp lockPast` behavior | Upstream is JSX/SVG drag harness; core lockPast semantics already exercised. Verify any remaining harness-specific assertions during T7.8 follow-up. |
| `demo/demos.test.tsx` | 43 | Not portable | `tests/test_examples.gd` (loads 6 ported examples) | Upstream renders every TS demo; Godot has different example set/runtime. |
| `demo/registry.test.ts` | 15 | Not portable | — | TS demo registry/file layout check. |
| `demos/animate-algebra/asts.test.ts` | 433 | Out of scope | — | Demo-internal algebra/AST logic. |
| `demos/animate-algebra/nool-tree.test.ts` | 413 | Out of scope | — | Demo-internal tree logic. |
| `demos/knot/knot.test.ts` | 303 | Out of scope | — | Demo-internal knot move logic. |
| `demos/lambda/examples.test.ts` | 116 | Out of scope | — | Demo-internal lambda examples. |
| `demos/lambda/terms.test.ts` | 243 | Out of scope | — | Demo-internal lambda term logic. |
| `demos/proof-by-dragging/logic.test.ts` | 222 | Out of scope | — | Demo-internal proof logic. |
| `demos/regex-nfa/regex.test.ts` | 82 | Out of scope | — | Demo-internal regex/NFA logic. |
| `demos/stock-and-flow/model.test.ts` | 103 | Out of scope | — | Demo-internal simulation model. |
| `demos/twisted-trees/layout.test.ts` | 44 | Out of scope | — | Demo-internal layout logic. |
| `demos/twisted-trees/trees.test.ts` | 310 | Out of scope | — | Demo-internal morph/tree logic. |
| `fuzz/demos.fuzz.test.tsx` | 139 | Not portable | — | Randomized browser/SVG fuzz harness; not applicable to current headless Godot harness. |
| `grabPos.test.tsx` | 69 | Adapted/Partial | `tests/test_p2.gd` grabPos rendered-preview cases | Ported feasible subset: fixed/between/closest/withSnapRadius/between(sharpness)/between(natural-neighbor), changeResult preview-replace grabPos behavior. SVG/React rendering assertions adapted to DragElement protocol. |
| `math/delaunay.test.ts` | 87 | Feasible | `addons/dragology/utils/delaunay.gd` exists; no dedicated parity test yet | Adapt to `DragDelaunay` API: coincident-point handling, findTriangle/collinear cases. Define Godot-expected error/return semantics before porting. |
| `math/natural-neighbor.test.ts` | 276 | Ported | `tests/test_natural_neighbor.gd` (10/10) | Sibson/Tinfour behavior adapted to Godot arrays/vectors; includes projectOutside case. |
| `math/optimization.test.ts` | 334 | Ported | `tests/test_optimization.gd` (13/13) | DistanceMinimizer/warm-start/constraints covered. Full COBYLA linear-approx parity still separate (T4.5). |
| `op/loadOrder.test.ts` | 10 | Not portable | — | JS module load-order concern; GDScript class loading differs. |
| `paths.test.ts` | 308 | Ported | `tests/test_paths.gd` (25/25) | Path get/set/immutability semantics adapted to GDScript Dictionary/Array. |
| `svgx/bounds.test.tsx` | 50 | Adapted/Partial | `tests/test_bounds_layers.gd` (bounds section) | Ported polygon/polyline/empty/group-transformed/empty-group + rect/circle/line. `foreignObject` not portable. |
| `svgx/componentHost.test.tsx` | 71 | Not portable | — | React component hosting/pointer bubbling inside React tree; Godot uses CustomElementWrapper/node protocol. |
| `svgx/helpers.test.tsx` | 50 | Not portable / Needs feature | — | SVG helper functions (`draggableLine` etc.) not present as Godot helper API. |
| `svgx/index.test.tsx` | 84 | Not portable | — | SVG/React `findElement`/children key semantics. DragElement tree has different traversal/path model. |
| `svgx/layers.test.tsx` | 1122 | Adapted/Partial | `tests/test_bounds_layers.gd` (layers section) | Ported feasible semantics: ID extraction, transform/opacity accumulation, nested IDs/descendents, absolute z-index, compareStackingPaths, duplicate-id/invalid-z warnings. Not ported: JSX snapshots, Fragment/data-path, drawLayered/layeredExtract/merge/transform React API shape. |
| `svgx/lerp.test.tsx` | 703 | Adapted/Partial | `tests/test_interpolation.gd` (22/22) | Core numeric/transform/color/children interpolation covered. SVG-node-specific prop shapes, mismatch-throw semantics, and full SVGX API not 1:1. |
| `svgx/path.test.tsx` | 544 | Feasible / Adapted? | Partial coverage via element IDs/paths in renderer | `assignPaths`/`dragologyKey`/data-path are SVGX tree concerns. Evaluate against DragElement id/path conventions and SyncLayer lookup needs before porting. |
| `svgx/transform.test.ts` | 243 | Ported | `tests/test_transform.gd` (24/24) | SVG-semantics parse/serialize/compose adapted to Transform2D/TransformUtils. |
| `userOps.test.tsx` | 106 | Feasible | — | User-defined operator/modifier concept feasible through GDScript Operator/Modifier subclasses; add small protocol test if public extension API is stabilized. |
| `ValueView.test.tsx` | 62 | Not portable | — | React inspection UI component. |
| `withOverlay.test.tsx` | 40 | Feasible | `WithOverlayOp` exists; `tests/test_p2.gd` has overlay coverage | Add/confirm dedicated rendered-preview overlay parity case if missing; upstream is small. |

## Godot test suites (current)

| Godot test | Checks | Notes |
|---|---:|---|
| `tests/test_scene.gd` | 13 | P0+P1 smoke/skeleton |
| `tests/test_optimization.gd` | 13 | P4 DistanceMinimizer |
| `tests/test_transform.gd` | 24 | TransformUtils/SVG semantics |
| `tests/test_interpolation.gd` | 22 | lerp/fade/emerge/layered |
| `tests/test_paths.gd` | 25 | Paths get/set |
| `tests/test_p2.gd` | 47 | grabPos/lockPast/overlay/sharpness/natural-neighbor/changeResult |
| `tests/test_natural_neighbor.gd` | 10 | Sibson weights |
| `tests/test_bounds_layers.gd` | 58 | Bounds/layers feasible subset |
| `tests/test_examples.gd` | 6 | 6 acceptance examples load |

## Recommended next parity targets

1. **`math/delaunay.test.ts`** - feasible, small, strengthens NN/between foundation. Define API parity (error vs null/empty) first.
2. **`userOps.test.tsx`** - feasible, validates extensibility protocol (custom operator/modifier).
3. **`withOverlay.test.tsx`** - feasible, tiny; confirm dedicated parity case.
4. **`svgx/path.test.tsx` / `svgx/index.test.tsx`** - evaluate only the ID/path semantics that matter to DragElement/SyncLayer; ignore React tree specifics.
5. **Do not port** demo/fuzz/React UI/harness tests as core parity; track demo-internal tests only alongside demo ports.

## Known unsupported/intentional gaps

- No `amb` module.
- No `natural-neighbor` SVG/React demo harness parity claims beyond math/weight behavior.
- No `changeResult` React wrapper semantics beyond DragResult patching/grabPos rule (already supported).
- No full COBYLA linear approximation parity (penalty Nelder-Mead currently).
- No SVG foreignObject/React component host/ValueView/browser fuzz harness.
- Dragology Godot stacking path includes sibling index per ID level; absolute `/N` supported.
