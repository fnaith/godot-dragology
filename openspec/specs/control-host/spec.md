# control-host Specification

## Purpose

Enable Godot Control nodes to participate in Dragology dragging through a dedicated host and wrapper contract while sharing core drag semantics.

## Requirements

### Requirement: Control host drag lifecycle
The system SHALL provide a Control-based drag host that runs drag start, move, and end through the shared drag session semantics used by Node2D dragging.

#### Scenario: Control drag commits drop state
- **WHEN** a user presses, drags, and releases a draggable Control in a Control host
- **THEN** the host produces speculative preview updates during drag and commits the resulting drop state on release

#### Scenario: Control drag cancel/idle
- **WHEN** a pointer press does not hit a draggable Control
- **THEN** the host remains idle and does not change drag state

### Requirement: Control pointer and hit-test mapping
The system SHALL map Control input coordinates into the host drag coordinate space before hit-testing and operator evaluation.

#### Scenario: Pointer mapping is host-local
- **WHEN** a Control host receives pointer input in Control space
- **THEN** the drag frame and hit-test use the mapped host coordinate space consistently for the drag session

### Requirement: Control element wrapper contract
The system SHALL allow an existing Control node to participate as a draggable/speculative element through an adaptor/wrapper contract without requiring the Control to change its base class.

#### Scenario: Default Control wrapper supports common properties
- **WHEN** a standard Control is wrapped by the default Control wrapper
- **THEN** the wrapper exposes bounds and interpolatable properties needed for speculative preview and applies accepted visual updates back to the Control

#### Scenario: Custom Control wrapper override
- **WHEN** a custom Control provides wrapper hook overrides for extraction or application
- **THEN** the host uses those overrides for speculative interpolation and write-back during drag

### Requirement: Control host backward-compatible coexistence
The system SHALL allow Control host support to coexist with existing Node2D host behavior without changing Node2D drag semantics.

#### Scenario: Node2D behavior remains valid
- **WHEN** existing Node2D drag examples run in a project that includes Control host support
- **THEN** their drag outcomes and state transitions remain unchanged
