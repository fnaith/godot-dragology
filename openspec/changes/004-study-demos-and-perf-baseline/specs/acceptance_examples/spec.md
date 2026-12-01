# Spec Delta

## ADDED Requirements

### Requirement: Study switch clickable example
The system SHALL provide a study switch clickable example that preserves the switch drag behavior and supports click-to-toggle interaction.

#### Scenario: Click toggles switch state
- **WHEN** a user clicks the switch clickable example without performing a drag gesture
- **THEN** the switch state toggles between on and off

#### Scenario: Drag still commits switch state
- **WHEN** a user drags the switch clickable example knob across the switch range
- **THEN** the example previews and commits the dragged switch state using Dragology drag semantics

### Requirement: Study timeline substate example
The system SHALL provide a study timeline substate example that preserves timeline drag behavior using a Godot-equivalent implementation when upstream substate API is unavailable.

#### Scenario: Block moves within track
- **WHEN** a user drags a timeline block horizontally in the timeline substate example
- **THEN** the block position updates within the track constraints

#### Scenario: Block moves across tracks
- **WHEN** a user drags a timeline block near another track in the timeline substate example
- **THEN** the example allows the block to change tracks with the same branch-transition behavior as the timeline study example

### Requirement: Study timeline embed example
The system SHALL provide a study timeline embed example that preserves timeline drag behavior using a Godot-equivalent composition when upstream embed API is unavailable.

#### Scenario: Embedded block drag behavior matches timeline
- **WHEN** a user drags a block in the timeline embed example
- **THEN** the block supports horizontal movement and track changes with the same timeline drag semantics

#### Scenario: Adaptation is documented
- **WHEN** a developer reviews the timeline embed example documentation or test description
- **THEN** the Godot-equivalent composition is identified as an adaptation of the upstream embed-based study demo

### Requirement: Study demo parity coverage
The system SHALL include remaining study demos in acceptance smoke coverage and record intentional adaptations from upstream implementations.

#### Scenario: Example smoke coverage includes study demos
- **WHEN** automated example smoke tests run
- **THEN** the three added study demo examples load successfully alongside existing acceptance examples

#### Scenario: Intentional adaptation is explicit
- **WHEN** a study demo is ported with a Godot-equivalent pattern instead of a missing upstream API
- **THEN** the change records the adaptation and verifies the user-visible drag behavior is preserved
