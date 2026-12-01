# Spec Delta

## ADDED Requirements

### Requirement: DragFrame carries host-aware pointer context
The system SHALL allow `DragFrame` to provide host-aware pointer context while preserving `pointer` as a Vector2 in the host drag coordinate space.

#### Scenario: Existing pointer consumers remain compatible
- **WHEN** an existing operator or test reads `frame.pointer`
- **THEN** it receives a Vector2 pointer value with the same coordinate semantics as before for that host

#### Scenario: Host can attach additional pointer context
- **WHEN** a host constructs a drag frame with additional pointer metadata
- **THEN** the frame exposes that metadata without changing existing pointer-based operator behavior

### Requirement: DragInitContext carries host-aware drag start context
The system SHALL allow `DragInitContext` to provide host-aware drag start context while preserving existing `pointer_start`, `anchor_pos`, and `start_state` fields.

#### Scenario: Existing init context consumers remain compatible
- **WHEN** existing code reads `pointer_start`, `anchor_pos`, or `start_state` from `DragInitContext`
- **THEN** those fields remain available with the same meaning as before

#### Scenario: Host-specific context is available
- **WHEN** a Node2D or Control host initializes a drag session
- **THEN** the init context can carry host-specific mapping information needed by the host/session without requiring operator forks
