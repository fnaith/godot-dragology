# embedding-support-matrix Specification

## Purpose

Ensure Dragology hosts keep correct pointer mapping, hit-testing, and preview behavior when embedded in common Godot scene and UI contexts.

## Requirements

### Requirement: Node2D host supports Camera2D embedding
The system SHALL map pointer input correctly for Node2D drag hosts used in scenes with an active `Camera2D` transform.

#### Scenario: Camera2D transform drag
- **WHEN** a user drags a Node2D draggable element in a scene affected by `Camera2D` zoom or offset
- **THEN** hit-testing, drag preview, and drop commit use the same world-space interaction point as the visible pointer

### Requirement: Node2D host supports CanvasLayer embedding
The system SHALL preserve correct Node2D drag interaction for supported `CanvasLayer` embedding cases documented by the support matrix.

#### Scenario: CanvasLayer drag
- **WHEN** a Node2D drag host and its draggable elements are placed in a supported `CanvasLayer` configuration
- **THEN** pointer hit-testing and drag preview align with the displayed element position in that layer

### Requirement: Control host supports scaled UI embedding
The system SHALL map pointer input correctly for Control drag hosts embedded in supported scaled or transformed Control containers.

#### Scenario: Scaled container drag
- **WHEN** a user drags a Control draggable inside a supported scaled Control container
- **THEN** hit-testing, drag preview, and drop commit follow the pointer position in the host's local drag space

### Requirement: Hosts support SubViewport embedding where feasible
The system SHALL support SubViewport embedding cases that are documented as supported and SHALL not claim unsupported SubViewport behavior as supported.

#### Scenario: Supported SubViewportContainer drag
- **WHEN** a drag host runs inside a supported `SubViewportContainer` embedding case
- **THEN** pointer mapping and drag lifecycle behave correctly for that documented case

#### Scenario: Unsupported SubViewport case is explicit
- **WHEN** a SubViewport embedding case is outside the documented support matrix
- **THEN** documentation marks it as unsupported or conditional and tests do not claim it as supported

### Requirement: Embedding support matrix is documented
The project SHALL document Phase 2 embedding support as a matrix with supported, conditional, and unsupported cases.

#### Scenario: Support matrix lists named embedding cases
- **WHEN** a developer reads the embedding support documentation
- **THEN** it lists `Camera2D`, `CanvasLayer`, scaled Control containers, and `SubViewportContainer` with explicit status and test coverage notes

### Requirement: Phase 1 behavior remains compatible
The system SHALL preserve existing Phase 1 Node2D and Control drag behavior in non-embedded supported configurations.

#### Scenario: Existing Phase 1 tests remain green
- **WHEN** Phase 2 embedding support is added
- **THEN** existing Node2D examples, Phase 1 Control tests, and mini-games continue to pass without behavior regression
