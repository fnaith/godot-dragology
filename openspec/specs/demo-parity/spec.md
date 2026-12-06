# demo-parity Specification

## Purpose

Define complete upstream demo coverage for the Dragology addon and a repeatable pairwise simplicity comparison between upstream and ported demos.

## Requirements

### Requirement: Upstream demo inventory is complete
The system SHALL maintain a demo inventory that covers every upstream Dragology demo and records its port status.

#### Scenario: Inventory lists all upstream demos
- **WHEN** a developer reviews the demo parity inventory for this change
- **THEN** every upstream demo is listed with a status of `ported`, `todo`, or `not-applicable`

#### Scenario: Non-portable demo is justified
- **WHEN** an upstream demo is marked `not-applicable`
- **THEN** the inventory records a concrete reason why it is not portable or not meaningful in the Godot addon

### Requirement: Portable upstream demos are ported
The system SHALL provide Godot addon demo scenes/scripts for portable upstream demos that are not yet ported.

#### Scenario: Missing portable demo is added
- **WHEN** a portable upstream demo is marked `todo` in the inventory
- **THEN** the change adds a corresponding addon example scene and script that preserves the demo's core interaction

#### Scenario: Ported demo is loadable
- **WHEN** automated example smoke tests run
- **THEN** each newly ported demo scene loads without runtime errors

### Requirement: Pairwise simplicity comparison is documented
The system SHALL provide a pairwise comparison report for each upstream demo and its addon counterpart.

#### Scenario: Comparison entry exists per demo
- **WHEN** a developer opens the parity report
- **THEN** each upstream demo has an entry that identifies upstream and addon source files and a simplicity verdict

#### Scenario: Verdict includes rationale
- **WHEN** a demo is marked `equivalent`, `close`, or `less-simple`
- **THEN** the report includes a short rationale based on observable code structure or boilerplate differences
