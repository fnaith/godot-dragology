# Design

## Context

See `proposal.md` (Why/What). The addon already contains several ported examples in `addons/dragology/examples/` and smoke coverage in `tests/`. Upstream Dragology demos live in `../dragology` (read-only) and include study/perf/interactive demos with web-specific rendering. This change is planning for parity coverage and simplicity comparison, not a new drag core.

## Goals / Non-Goals

**Goals:**
- Produce a complete upstream demo inventory with explicit port status.
- Port remaining portable demos using existing Dragology addon APIs/patterns.
- Add a pairwise upstream-vs-addon simplicity report with concrete rationale.
- Keep verification green (`python harness/run.py`) and extend smoke/focused tests for new demos.

**Non-Goals:**
- No new core operator/renderer semantics unless a blocking gap is proven.
- No ADR-0002 Phase 3 touch/multitouch work.
- No pixel-perfect visual parity with web demos.
- No forced port of web-only demos that have no meaningful Godot equivalent (document as `not-applicable`).

## Decisions

### 1) Inventory-first, then port
- **Decision:** Build `docs/upstream-demo-parity.md` inventory table first (all upstream demos), then port `todo` portable items.
- **Rationale:** Prevents missing demos and makes "all original demos" auditable.
- **Alternative:** Port opportunistically. Rejected because coverage would be ambiguous.

### 2) Reuse existing addon demo pattern
- **Decision:** New demos follow existing pattern: `*_example.gd` + `.tscn` in `addons/dragology/examples/`, `DragController`/`ControlDragController` + `DragSpecBuilder`/spec callbacks, minimal scene script.
- **Rationale:** Preserves simplicity and matches current project conventions.
- **Alternative:** Introduce a demo framework. Rejected as unnecessary abstraction.

### 3) Simplicity comparison is evidence-based
- **Decision:** Pairwise report compares each demo by (a) source files, (b) LOC/shape, (c) boilerplate/setup, (d) behavior parity notes, (e) verdict (`equivalent`/`close`/`less-simple`).
- **Rationale:** "Equally concise" needs explicit, reviewable criteria.
- **Alternative:** Subjective summary only. Rejected as non-auditable.

### 4) Handle non-portable demos explicitly
- **Decision:** Mark web-only/non-meaningful demos `not-applicable` with reason; do not fake parity.
- **Rationale:** Keeps scope honest while still covering "all original demos" in inventory.
- **Alternative:** Force ports. Rejected due to platform mismatch.

## Risks / Trade-offs

- [Upstream source unavailable in environment] -> Inventory task must use `../dragology` when present; if missing, block with clear path requirement and do not guess.
- [Demo needs missing core capability] -> Record gap; prefer minimal additive fix in separate focused task, otherwise mark blocked/deferred with evidence.
- [Simplicity comparison becomes subjective] -> Require file links + concrete rationale per demo.
- [More demos increase smoke time] -> Keep smoke/headless checks targeted; reuse existing example smoke harness.

## Migration Plan

1. Create inventory/report skeleton in `docs/upstream-demo-parity.md`.
2. Port missing portable demos and wire into smoke tests.
3. Complete pairwise comparison entries and final statuses.
4. Run `python harness/run.py` and any focused demo tests.

Rollback: revert added demo/report/test files; no data migration.

## Open Questions

- None blocking. Upstream demo enumeration source of truth is `../dragology` demo/source layout at apply time.
