# Upstream Demo Parity

Upstream source: `C:\Users\fnaith\Documents\dragology\dragology\src\demos` (106 demos)
Addon examples: `addons/dragology/examples`

Status snapshot (2026-12-06): 92 ported, 14 not-applicable, 0 todo (all inventoried demos classified; remaining complex ports are simplified drag-core versions marked close).

| demo | upstream source | addon target | status | simplicity verdict | rationale / notes |
|---|---|---|---|---|---|
| alt-to-copy.tsx | ../dragology/src/demos/alt-to-copy.tsx | addons/dragology/examples/alt_to_copy_example.gd | ported | equivalent | Alt+reactTo+switchToStateAndFollow copy ported; double-click delete supported via example input handling. |
| angle.tsx | ../dragology/src/demos/angle.tsx | addons/dragology/examples/angle_example.gd | ported | equivalent | Same vary(angle) model; only SVG/Node2D API syntax differs. |
| angle-via-transform.tsx | ../dragology/src/demos/angle-via-transform.tsx | addons/dragology/examples/angle_via_transform_example.gd | ported | equivalent | Same vary(angle) behavior; transform grouping expressed with Godot nodes. |
| aztec-diamond.tsx | ../dragology/src/demos/aztec-diamond.tsx | addons/dragology/examples/aztec_diamond_example.gd | ported | close | Core flip-drag (varyFunc+closest+onDrop) ported with fixed config; height overlay/config UI omitted. |
| between-with-vary.tsx | ../dragology/src/demos/between-with-vary.tsx | addons/dragology/examples/between_with_vary_example.gd | ported | equivalent | Same between(vary,fixed...) drag behavior; only constraint callback syntax differs for GDScript. |
| bezier.tsx | ../dragology/src/demos/bezier.tsx | addons/dragology/examples/bezier_example.gd | ported | equivalent | Pin-based curve translation and endpoint/control vary handles ported. |
| braid.tsx | ../dragology/src/demos/braid.tsx | addons/dragology/examples/braid_example.gd | ported | close | Simplified core (drag crossings to commute far-apart braid generators via closest states); full braid relations/closure/cross-section UI omitted. |
| braid-old.tsx | ../dragology/src/demos/braid-old.tsx | - | not-applicable | n/a | Click-to-flip crossings (setState) with no drag spec; not a portable drag demo. |
| canvas-of-lists.tsx | ../dragology/src/demos/canvas-of-lists.tsx | addons/dragology/examples/canvas_of_lists_example.gd | ported | close | Same row vary + item closest/floating/whenFar(vary new row) behavior; manual enumeration replaces amb. |
| card-piles.tsx | ../dragology/src/demos/card-piles.tsx | addons/dragology/examples/card_piles_example.gd | ported | pending | Port exists; pairwise comparison pending. |
| carousel.tsx | ../dragology/src/demos/carousel.tsx | addons/dragology/examples/carousel_example.gd | ported | close | Drag navigation (slide/drag-dot) preserved; arrow/dot click navigation omitted (no click input). |
| catalan-explorer.tsx | ../dragology/src/demos/catalan-explorer.tsx | addons/dragology/examples/catalan_explorer_example.gd | ported | close | Triangulation diagonal-flip core ported (closest between rotated tree states); multi-view/lattice/config omitted. |
| chain-of-links.tsx | ../dragology/src/demos/chain-of-links.tsx | addons/dragology/examples/chain_of_links_example.gd | ported | close | Core vary+during+chaining drag behavior ported; mode selector UI omitted (Normal mode). |
| change-frame.tsx | ../dragology/src/demos/change-frame.tsx | addons/dragology/examples/change_frame_example.gd | ported | equivalent | Uses new `change_frame` modifier with vary; same reflected-pointer behavior. |
| click-and-drag.tsx | ../dragology/src/demos/click-and-drag.tsx | addons/dragology/examples/click_and_drag_example.gd | ported | close | Drag+dropTransition preserved; click-to-cycle-color omitted (no click input). |
| clock.tsx | ../dragology/src/demos/clock.tsx | addons/dragology/examples/clock_example.gd | ported | equivalent | Same single-state hour hand drag model; three handles share same vary spec. |
| component-elements.tsx | ../dragology/src/demos/component-elements.tsx | - | not-applicable | n/a | React component embedding/context/local-state demo; not representable in DragElement/GDScript runtime. |
| component-elements-lerp.tsx | ../dragology/src/demos/component-elements-lerp.tsx | - | not-applicable | n/a | React component embedding/local-state demo; not representable in DragElement/GDScript runtime. |
| constrained-slider.tsx | ../dragology/src/demos/constrained-slider.tsx | addons/dragology/examples/constrained_slider_example.gd | ported | equivalent | Same vary(value)+range constraint; numeric callback replaces inOrder helper. |
| controlled.tsx | ../dragology/src/demos/controlled.tsx | - | not-applicable | n/a | Controlled React state/rendering pattern; addon examples use DragController-owned state. |
| dragon.tsx | ../dragology/src/demos/dragon.tsx | addons/dragology/examples/dragon_example.gd | ported | close | Core vary+recursive dragon drag ported; level/tilt UI controls fixed (no panel). |
| drag-spec-designer.tsx | ../dragology/src/demos/drag-spec-designer.tsx | - | not-applicable | n/a | Meta web inspector for Dragology specs; not a user-facing drag demo to port |
| drag-to-copy.tsx | ../dragology/src/demos/drag-to-copy.tsx | addons/dragology/examples/drag_to_copy_example.gd | ported | equivalent | Same switchToStateAndFollow+vary copy-drag behavior; double-click delete supported via example input handling. |
| emerge-from.tsx | ../dragology/src/demos/emerge-from.tsx | addons/dragology/examples/emerge_from_example.gd | ported | equivalent | Core between+dragologyEmergeFrom behavior ported (snap config UI omitted). |
| error-study-reorderable-list.tsx | ../dragology/src/demos/error-study-reorderable-list.tsx | - | not-applicable | n/a | Intentional broken/error-study demo (`hideByDefault`, `fuzz:false`, missing id); not a behavior parity target. |
| face-creator.tsx | ../dragology/src/demos/face-creator.tsx | addons/dragology/examples/face_creator_example.gd | ported | close | Simplified drag-core port (eyes/mouth handles via vary+constraints); full bezier face-outline/bulge/config UI omitted. |
| fifteen.tsx | ../dragology/src/demos/fifteen.tsx | addons/dragology/examples/fifteen_example.gd | ported | equivalent | Same blank-tile swap via closest(between)+snapRadius(chain); Godot uses dict lookup helpers. |
| floating-dynamic-switch.tsx | ../dragology/src/demos/floating-dynamic-switch.tsx | addons/dragology/examples/floating_dynamic_switch_example.gd | ported | equivalent | Same between+withFloating(tether) behavior. |
| frobenius-algebra.tsx | ../dragology/src/demos/frobenius-algebra.tsx | addons/dragology/examples/frobenius_algebra_example.gd | ported | close | Simplified core (drag generators vertically to reorder levels); algebra-axiom rewrites/puzzles/isomorphism UI omitted. |
| frobenius-tangle.tsx | ../dragology/src/demos/frobenius-tangle.tsx | addons/dragology/examples/frobenius_tangle_example.gd | ported | close | Simplified core (drag nodes freely / isotopy via vary); axiom rewrites/puzzles/goals/click actions omitted. |
| gantt.tsx | ../dragology/src/demos/gantt.tsx | addons/dragology/examples/gantt_example.gd | ported | close | Core bar drag (lag) + duration-handle drag with derived schedule/deps ported; dep editing/critical-path/lane UI omitted. |
| gears.tsx | ../dragology/src/demos/gears.tsx | addons/dragology/examples/gears_example.gd | ported | close | Core vary/closest/whenFar/floating/during + equal constraints ported; gear mesh logic simplified visually. |
| git-graph-surgery.tsx | ../dragology/src/demos/git-graph-surgery.tsx | addons/dragology/examples/git_graph_surgery_example.gd | ported | close | Reparent drag core ported (closest/whenFar); rehash/gc/cherry-pick/reorder/amend/ghost/branch UI omitted. |
| graph.tsx | ../dragology/src/demos/graph.tsx | addons/dragology/examples/graph_example.gd | ported | close | Node drag/create/delete core ported (reactTo+switchToStateAndFollow+dropTarget); endpoint substate drag/curved routing omitted. |
| graspable-math.tsx | ../dragology/src/demos/graspable-math.tsx | addons/dragology/examples/graspable_math_example.gd | ported | close | Simplified core (drag term across equals to move side/sign-flip via closest states); general expression engine/rules/UI omitted. |
| grid-poly.tsx | ../dragology/src/demos/grid-poly.tsx | addons/dragology/examples/grid_poly_example.gd | ported | equivalent | Same grid-point move states with duplicate-point filtering; manual enumeration replaces amb. |
| grid-poly-vary.tsx | ../dragology/src/demos/grid-poly-vary.tsx | addons/dragology/examples/grid_poly_vary_example.gd | ported | equivalent | Same vary+during clamp+onDrop round+snapRadius behavior; only state update syntax differs (no immer). |
| hanoi.tsx | ../dragology/src/demos/hanoi.tsx | addons/dragology/examples/hanoi_example.gd | ported | equivalent | Same legal-move enumeration/drag rules (3-disk state); manual move generation replaces amb. |
| insert-and-remove.tsx | ../dragology/src/demos/insert-and-remove.tsx | addons/dragology/examples/insert_and_remove_example.gd | ported | close | Same switchToStateAndFollow+closest+dropTarget+whenFar structure; amb enumeration replaced by manual loops. |
| insert-and-remove-original.tsx | ../dragology/src/demos/insert-and-remove-original.tsx | addons/dragology/examples/insert_and_remove_original_example.gd | ported | close | Same store/list/delete behavior; amb enumeration replaced by manual loops. |
| kanban.tsx | ../dragology/src/demos/kanban.tsx | addons/dragology/examples/kanban_example.gd | ported | close | Same column/card reorder+cross-column move model; manual enumeration replaces amb. |
| layout-editor.tsx | ../dragology/src/demos/layout-editor.tsx | addons/dragology/examples/layout_editor_example.gd | ported | close | Simplified core (drag leaf to reorder across boxes via closest states; resize handle via vary); DOM measure/grid/gap/padding editor UI omitted. |
| lerping-keys.tsx | ../dragology/src/demos/lerping-keys.tsx | addons/dragology/examples/lerping_keys_example.gd | ported | equivalent | Uses `dragologyKey` interpolation-key support (child pairing by dragologyKey/id). |
| lerping-text.tsx | ../dragology/src/demos/lerping-text.tsx | addons/dragology/examples/lerping_text_example.gd | ported | equivalent | Same between-state corner drag and text labels. |
| linear-track.tsx | ../dragology/src/demos/linear-track.tsx | addons/dragology/examples/linear_track_example.gd | ported | equivalent | Same between+snap+dropTransition structure; Godot version uses explicit node setup. |
| linear-track-chained.tsx | ../dragology/src/demos/linear-track-chained.tsx | addons/dragology/examples/linear_track_chained_example.gd | ported | equivalent | Same adjacent-between + closest + snapRadius(chain) structure. |
| linked-sliders.tsx | ../dragology/src/demos/linked-sliders.tsx | addons/dragology/examples/linked_sliders_example.gd | ported | equivalent | Uses new `vary_func` + in_order constraints; same coupled-slider behavior. |
| lists-2d.tsx | ../dragology/src/demos/lists-2d.tsx | addons/dragology/examples/lists_2d_example.gd | ported | close | Same row/item reorder model; manual enumeration replaces amb. |
| lists-2d-sizes.tsx | ../dragology/src/demos/lists-2d-sizes.tsx | addons/dragology/examples/lists_2d_sizes_example.gd | ported | close | Same variable-size reorder model; manual enumeration replaces amb. |
| lists-in-lists.tsx | ../dragology/src/demos/lists-in-lists.tsx | addons/dragology/examples/lists_in_lists_example.gd | ported | pending | Port exists; pairwise comparison pending. |
| lists-in-lists-vanilla.tsx | ../dragology/src/demos/lists-in-lists-vanilla.tsx | - | not-applicable | n/a | Vanilla React pointer-handling implementation (not a Dragology spec demo). |
| lock-past.tsx | ../dragology/src/demos/lock-past.tsx | addons/dragology/examples/lock_past_example.gd | ported | equivalent | Core lockPast+chaining behavior ported; lockPast selectable (keys 1-4/Left-Right) matching upstream options (UI replaced by keyboard). |
| magnetic-targets.tsx | ../dragology/src/demos/magnetic-targets.tsx | addons/dragology/examples/magnetic_targets_example.gd | ported | equivalent | Uses new `change_gap` modifier with closest/fixed; same weighted-target behavior. |
| multi-circle-points.tsx | ../dragology/src/demos/multi-circle-points.tsx | addons/dragology/examples/multi_circle_points_example.gd | ported | equivalent | Same closest(vary-per-circle) + radial constraint model. |
| multi-circle-points-vanilla.tsx | ../dragology/src/demos/multi-circle-points-vanilla.tsx | - | not-applicable | n/a | Vanilla React pointer-handling implementation (not a Dragology spec demo). |
| nodes-and-noodles.tsx | ../dragology/src/demos/nodes-and-noodles.tsx | addons/dragology/examples/nodes_and_noodles_example.gd | ported | pending | Port exists; pairwise comparison pending. |
| orbiting-planet.tsx | ../dragology/src/demos/orbiting-planet.tsx | addons/dragology/examples/orbiting_planet_example.gd | ported | equivalent | Same closest-of-vary orbits structure; Godot API syntax differs only. |
| orbiting-planet-with-background.tsx | ../dragology/src/demos/orbiting-planet-with-background.tsx | addons/dragology/examples/orbiting_planet_with_background_example.gd | ported | equivalent | Same closest(orbit vary) whenFar(free vary) composition. |
| outline.tsx | ../dragology/src/demos/outline.tsx | addons/dragology/examples/outline_example.gd | ported | close | Same tree remove/insert-all-positions reorder with closest+whenFar+floating; connectors omitted for compactness. |
| perm.tsx | ../dragology/src/demos/perm.tsx | addons/dragology/examples/perm_example.gd | ported | equivalent | Same reorder-by-between over all insertion positions. |
| perm-double.tsx | ../dragology/src/demos/perm-double.tsx | addons/dragology/examples/perm_double_example.gd | ported | equivalent | Same row/column permutation enumeration with snap radius. |
| perm-floating.tsx | ../dragology/src/demos/perm-floating.tsx | addons/dragology/examples/perm_floating_example.gd | ported | equivalent | Same closest+whenFar+floating reorder model; manual enumeration replaces amb. |
| permutation-lab.tsx | ../dragology/src/demos/permutation-lab.tsx | addons/dragology/examples/permutation_lab_example.gd | ported | close | Simplified core (draggable one-line permutation tiles via closest permutation states); multi-view/word/braid/config UI omitted. |
| pivot-table.tsx | ../dragology/src/demos/pivot-table.tsx | addons/dragology/examples/pivot_table_example.gd | ported | close | Simplified core (drag field chips between zones, closest state reassignment, tiny aggregate table); config/options/full UI omitted. |
| plane-partition.tsx | ../dragology/src/demos/plane-partition.tsx | addons/dragology/examples/plane_partition_example.gd | ported | close | Core cube add/remove drag (closest/dropTarget/switchToStateAndFollow/whenFar) ported; fixed config, no shuffle/config UI. |
| point-in-circle.tsx | ../dragology/src/demos/point-in-circle.tsx | addons/dragology/examples/point_in_circle_example.gd | ported | equivalent | Same vary(x,y)+distance constraint; minimal API-shape differences only. |
| point-in-polygon.tsx | ../dragology/src/demos/point-in-polygon.tsx | addons/dragology/examples/point_in_polygon_example.gd | ported | equivalent | Same point-in-convex-polygon inequality constraints and vary(x,y). |
| point-on-circle-via-constraint.tsx | ../dragology/src/demos/point-on-circle-via-constraint.tsx | addons/dragology/examples/point_on_circle_via_constraint_example.gd | ported | close | Uses angle parameterization (upstream-noted equivalent) instead of exact equality constraint. |
| point-on-curve.tsx | ../dragology/src/demos/point-on-curve.tsx | addons/dragology/examples/point_on_curve_example.gd | ported | equivalent | Uses `equal(a,b)` helper constraints in vary; same Cassini-oval constraint behavior. |
| rectangle.tsx | ../dragology/src/demos/rectangle.tsx | addons/dragology/examples/rectangle_example.gd | ported | close | Pin+constraint resize handles ported; hover affordance visuals omitted. |
| ring-of-beads.tsx | ../dragology/src/demos/ring-of-beads.tsx | addons/dragology/examples/ring_of_beads_example.gd | ported | close | Ports the whenFar+floating+onDrop stage (most feature-rich); UI stage selector omitted. |
| robot-arm.tsx | ../dragology/src/demos/robot-arm.tsx | addons/dragology/examples/robot_arm_example.gd | ported | close | Arm/base drag core (vary+constraints) ported; balls/bin/grab/drop UI omitted. |
| rush-hour.tsx | ../dragology/src/demos/rush-hour.tsx | addons/dragology/examples/rush_hour_example.gd | ported | equivalent | Same legal-slide enumeration and between states; manual loop replaces imperative JS builder. |
| scene-3d.tsx | ../dragology/src/demos/scene-3d.tsx | - | not-applicable | n/a | 3D web demo; outside 2D Dragology addon demo scope |
| scheduler.tsx | ../dragology/src/demos/scheduler.tsx | addons/dragology/examples/scheduler_example.gd | ported | equivalent | Same room-between+snap and endpoint vary+constraints behavior. |
| simplest-clicker.tsx | ../dragology/src/demos/simplest-clicker.tsx | - | not-applicable | n/a | Click-only demo (no drag spec); addon runtime does not provide click/setState interaction. |
| simple-triangle.tsx | ../dragology/src/demos/simple-triangle.tsx | addons/dragology/examples/simple_triangle_*_example.gd (4 modes) | ported | close | Four mode variants ported as separate scenes; original combined them in one UI page. |
| simple-triangle-custom.tsx | ../dragology/src/demos/simple-triangle-custom.tsx | addons/dragology/examples/simple_triangle_custom_example.gd | ported | close | Uses existing `custom` API; operator is GDScript class (different shape, same behavior). |
| snap-to-islands.tsx | ../dragology/src/demos/snap-to-islands.tsx | addons/dragology/examples/snap_to_islands_example.gd | ported | equivalent | Same closest+floating+whenFar(vary) structure and state shape. |
| snap-to-islands-in-out.tsx | ../dragology/src/demos/snap-to-islands-in-out.tsx | addons/dragology/examples/snap_to_islands_in_out_example.gd | ported | equivalent | Same fixed+whenFar(vary) with gapIn/gapOut behavior. |
| sokoban.tsx | ../dragology/src/demos/sokoban.tsx | addons/dragology/examples/sokoban_example.gd | ported | close | Same move/push rules and closest+lockPast+snapRadius(chain); level-edit toggle omitted (core gameplay ported). |
| spinny.tsx | ../dragology/src/demos/spinny.tsx | addons/dragology/examples/spinny_example.gd | ported | close | Same reorder-via-between+snapRadius(chain) model; transform composition is explicit in Godot. |
| sprouting-tree.tsx | ../dragology/src/demos/sprouting-tree.tsx | addons/dragology/examples/sprouting_tree_example.gd | ported | close | Drag-to-sprout/prune core ported (simple layout); compact-layout toggle omitted. |
| stickiness.tsx | ../dragology/src/demos/stickiness.tsx | addons/dragology/examples/stickiness_example.gd | ported | close | Same closest stickiness behavior; fixed stickiness value (no UI selector). |
| stretchy-rot.tsx | ../dragology/src/demos/stretchy-rot.tsx | addons/dragology/examples/stretchy_rot_example.gd | ported | close | Same vary(angle,scaleX) logic; Godot expresses transform composition explicitly. |
| stretchy-xy.tsx | ../dragology/src/demos/stretchy-xy.tsx | addons/dragology/examples/stretchy_xy_example.gd | ported | close | Same 2-param vary; Godot uses Transform2D scaling instead of SVG transform helpers. |
| study-reorderable-list.tsx | ../dragology/src/demos/study-reorderable-list.tsx | addons/dragology/examples/reorderable_list_example.gd | ported | pending | Port exists; pairwise comparison pending. |
| study-rotary-dial.tsx | ../dragology/src/demos/study-rotary-dial.tsx | addons/dragology/examples/rotary_dial_example.gd | ported | pending | Port exists; pairwise comparison pending. |
| study-slider.tsx | ../dragology/src/demos/study-slider.tsx | addons/dragology/examples/slider_example.gd | ported | pending | Port exists; pairwise comparison pending. |
| study-switch.tsx | ../dragology/src/demos/study-switch.tsx | addons/dragology/examples/switch_example.gd | ported | pending | Port exists; pairwise comparison pending. |
| study-switch-clickable.tsx | ../dragology/src/demos/study-switch-clickable.tsx | - | not-applicable | n/a | Requires click-to-toggle interaction; Dragology addon runtime has no click/setState input path (drag-only). |
| study-three-way-switch.tsx | ../dragology/src/demos/study-three-way-switch.tsx | addons/dragology/examples/three_way_switch_example.gd | ported | pending | Port exists; pairwise comparison pending. |
| study-timeline.tsx | ../dragology/src/demos/study-timeline.tsx | addons/dragology/examples/timeline_example.gd | ported | pending | Port exists; pairwise comparison pending. |
| study-timeline-embed.tsx | ../dragology/src/demos/study-timeline-embed.tsx | addons/dragology/examples/study_timeline_embed_example.gd | ported | close | Same behavior/composition intent; manual function composition replaces embed(). |
| study-timeline-substate.tsx | ../dragology/src/demos/study-timeline-substate.tsx | addons/dragology/examples/study_timeline_substate_example.gd | ported | close | Same behavior (track closest+vary+branch transition); manual state update replaces d.substate(). |
| switch-with-sharpness.tsx | ../dragology/src/demos/switch-with-sharpness.tsx | addons/dragology/examples/switch_with_sharpness_example.gd | ported | equivalent | Same between+sharpness grid; no SVG filter shadow in Godot port. |
| tableaux.tsx | ../dragology/src/demos/tableaux.tsx | addons/dragology/examples/tableaux_example.gd | ported | close | Simplified jeu-de-taquin core (drag hole through legal slides via closest states); full essay/RSK/stepper/editors omitted. |
| tactile-tessellations.tsx | ../dragology/src/demos/tactile-tessellations.tsx | addons/dragology/examples/tactile_tessellations_example.gd | ported | pending | Port exists; pairwise comparison pending. |
| text-box.tsx | ../dragology/src/demos/text-box.tsx | - | not-applicable | n/a | Uses foreignObject text input + setState (no drag spec); not a Dragology drag-demo port target. |
| tiles.tsx | ../dragology/src/demos/tiles.tsx | addons/dragology/examples/tiles_example.gd | ported | equivalent | Same orthogonal move closest+between+snapRadius(chain)+branchTransition behavior. |
| todo.tsx | ../dragology/src/demos/todo.tsx | - | not-applicable | n/a | Relies on foreignObject text input + setState editing; drag reorder is secondary to non-drag UI. |
| tromino.tsx | ../dragology/src/demos/tromino.tsx | addons/dragology/examples/tromino_example.gd | ported | close | Core between(all-states) tromino tiling drag ported (fixed level 3, no mode toggles). |
| two-kinds-of-tree.tsx | ../dragology/src/demos/two-kinds-of-tree.tsx | addons/dragology/examples/two_kinds_of_tree_example.gd | ported | close | Same closest/whenFar+floating+vary tree-reparent model; layout/enumeration simplified manually. |
| weird-floating-vs-fixed.tsx | ../dragology/src/demos/weird-floating-vs-fixed.tsx | addons/dragology/examples/weird_floating_vs_fixed_example.gd | ported | close | Same closest(fixed/floating) structure; ghost opacity option not visually identical. |
| with-pointer-delay.tsx | ../dragology/src/demos/with-pointer-delay.tsx | - | not-applicable | n/a | Custom Modifier/public-library API demo; addon has no equivalent external modifier API surface. |
| zx-string-diagram.tsx | ../dragology/src/demos/zx-string-diagram.tsx | addons/dragology/examples/zx_string_diagram_example.gd | ported | close | Simplified core (drag spiders horizontally / reorder levels via closest states); fusion/Hopf/snake/phase rewrite rules and puzzles omitted. |

## Notes

- Addon-only examples (not upstream 1:1): `card_hand_manager_example`, `embedding_showcase_example`, `mini_inventory_example`, `perf_stress_example`.
- Status values: `ported`, `todo`, `not-applicable`.
- Simplicity verdict values: `equivalent`, `close`, `less-simple`, `pending`, `n/a`.
