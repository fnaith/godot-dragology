# Spec Delta

## ADDED Requirements

### Requirement: Sync layer supports host-specific canvas targets
The system SHALL support syncing speculative preview elements to the display target required by the active drag host while preserving existing Node2D sync behavior.

#### Scenario: Node2D host sync remains unchanged
- **WHEN** a Node2D drag host syncs a layered preview
- **THEN** existing Node2D display nodes are created, updated, removed, and reordered as before

#### Scenario: Control host can sync preview
- **WHEN** a Control drag host syncs a layered preview
- **THEN** the sync layer updates the Control host display target without requiring operator or spec changes

### Requirement: Sync layer preserves custom element write-back boundaries
The system SHALL keep host-specific property write-back within wrapper/host contracts when syncing custom or Control-backed elements.

#### Scenario: Control wrapper write-back uses contract
- **WHEN** a synced element represents a wrapped Control
- **THEN** visual updates are applied through the wrapper/host contract rather than by forking core operator behavior
