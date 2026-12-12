# Spec Delta

## ADDED Requirements

### Requirement: Custom components use the wrapper-first protocol
The system SHALL allow demo/app-specific custom visuals to be integrated through `CustomElementWrapper` (or `ControlElementWrapper` for Control nodes) when the wrapped node implements the Dragology component protocol.

#### Scenario: Batched custom Node2D visual is wrapped
- **WHEN** a demo renders a composed visual using one custom `Node2D` wrapped by `CustomElementWrapper`
- **THEN** the wrapped node provides `_dragology_get_interpolatable_props()`, `_dragology_get_bounds()`, and `_dragology_interpolate_props(start, end, t)`
- **AND** Dragology can render/hit-test/interpolate the element without adding a demo-specific core builtin

#### Scenario: Wrapper is the default for demo-specific visuals
- **WHEN** a visual is specific to one demo or experiment
- **THEN** the implementation uses Tier 1 wrapper protocol first
- **AND** no new core builtin is added solely for that demo

### Requirement: Core builtin promotion is rule-based
The system SHALL promote a wrapper-based component to a core builtin only when it meets explicit reuse/stability/engine-benefit criteria.

#### Scenario: Reusable primitive is promoted
- **WHEN** a component is reusable by >=2 demos/examples, has a stable prop/bounds/interpolation schema, benefits from engine type identity, and is not domain-specific
- **THEN** it may be implemented as `addons/dragology/elements/builtin/<name>_element.gd` with SyncLayer/engine/tests updates

#### Scenario: Demo-specific component is not promoted
- **WHEN** a component is domain-specific or lacks reuse/engine-benefit evidence
- **THEN** it remains a Tier 1 wrapper and the reason is recorded in ADR/change notes

### Requirement: Default alternative for web/SVGX composed visuals is documented
The system SHALL document a Godot-native default alternative for web/SVGX-style composed visuals that avoids per-primitive node explosion.

#### Scenario: Performance-sensitive composed visual
- **WHEN** a demo would otherwise create many small built-in elements for one logical visual
- **THEN** the recommended default is a batched custom `Node2D` behind `CustomElementWrapper`
- **AND** core builtin promotion is considered only after Tier 2 criteria are satisfied
