# Spec Delta

## ADDED Requirements

### Requirement: Remaining close demos are reviewed and upgraded with evidence
The system SHALL review every demo currently marked `close` in the parity report, apply feasible behavior/simplicity upgrades, and record an evidence-based verdict.

#### Scenario: Close demo is reviewed
- **WHEN** a demo is marked `close` at the start of this change
- **THEN** the change records the inspected upstream behavior gap and the resulting addon action (upgraded or kept close)

#### Scenario: Equivalent reclassification is evidence-based
- **WHEN** a demo is reclassified from `close` to `equivalent`
- **THEN** the parity report rationale cites concrete behavior/simplicity evidence showing the core interaction nearly matches upstream

#### Scenario: Unresolved gap remains explicit
- **WHEN** a demo remains `close`
- **THEN** the parity report rationale is narrowed to the specific remaining gap

### Requirement: Graph demo preserves core upstream interaction semantics
The system SHALL provide a `graph` demo whose core interactions match the upstream Dragology graph demo.

#### Scenario: Endpoint can snap or detach
- **WHEN** the user drags an edge head or tail
- **THEN** the endpoint can attach to a node target when near it and detach to a free point when dragged far

#### Scenario: Loose endpoint is cleaned up on drop
- **WHEN** an edge is dropped with a free (non-node) endpoint
- **THEN** the edge is removed from state

#### Scenario: Alt-drag creates and connects an edge
- **WHEN** the user Alt-drags from a node
- **THEN** a new edge is created and its dragged endpoint can be connected to a node target

#### Scenario: Graph routing remains readable
- **WHEN** the graph renders self-loops or multiple edges between nodes
- **THEN** edges render as curves with distributed ports/handles so endpoints remain distinguishable
