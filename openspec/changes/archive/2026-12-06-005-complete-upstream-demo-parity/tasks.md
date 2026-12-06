# Tasks

## 1. Upstream inventory and parity report skeleton

- [x] 1.1 Enumerate all upstream demos from `../dragology` (source/demo entries) and create `docs/upstream-demo-parity.md` with a complete table (`demo`, `upstream source`, `addon target`, `status`, `notes`), and verify every upstream demo appears exactly once.
- [x] 1.2 Classify each demo as `ported`, `todo`, or `not-applicable` with concrete reasons and record pairwise comparison columns (`simplicity verdict`, `rationale` placeholders), and verify no row has an empty status/reason.

## 2. Port missing portable demos (batch A)

- [x] 2.1 Implement the first batch of portable `todo` demos as `addons/dragology/examples/*_example.tscn/.gd` using existing Dragology patterns, and verify each new scene loads headlessly without runtime errors.
- [x] 2.2 Add/update smoke or focused behavior tests for batch A demos and document any intentional deviations in `docs/upstream-demo-parity.md`, and verify `python harness/run.py` passes.

## 3. Port remaining portable demos (batch B)

- [x] 3.1 Implement remaining portable `todo` demos (including study demos if portable) with matching core interactions, and verify each new scene loads headlessly without runtime errors.
- [x] 3.2 Add/update smoke or focused behavior tests for batch B demos and update parity statuses in `docs/upstream-demo-parity.md`, and verify `python harness/run.py` passes.

## 4. Pairwise simplicity comparison and final verification

- [x] 4.1 Complete pairwise code-simplicity comparison for every inventoried demo (upstream vs addon) with verdict (`equivalent`/`close`/`less-simple`) and rationale, and verify the report has no placeholder rows.
- [x] 4.2 Run final verification (`python harness/run.py` and any added focused demo checks) and record any `not-applicable`/blocked demos with evidence in `docs/upstream-demo-parity.md`, and verify all portable demos are marked `ported`.

## Workflow follow-up

- Archive the change after the project's review requirements are satisfied.
- Verify the archived result.
