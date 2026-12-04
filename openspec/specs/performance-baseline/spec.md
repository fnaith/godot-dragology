# performance-baseline Specification

## Purpose

Provide a repeatable headless performance baseline for Dragology so example complexity and optimization work can be measured and compared consistently.

## Requirements

### Requirement: Headless performance baseline harness
The system SHALL provide a headless performance baseline workflow that measures representative Dragology scenes using fixed run parameters.

#### Scenario: Baseline run produces metrics
- **WHEN** a developer runs the performance baseline workflow in headless mode with a selected scene and fixed run parameters
- **THEN** the workflow completes and reports timing metrics for the measured scene

#### Scenario: Baseline run is repeatable
- **WHEN** a developer runs the same baseline scenario with the same parameters on the same machine
- **THEN** the workflow uses the same scenario definition and emits metrics in a consistent report format for comparison

### Requirement: Representative performance scene suite
The system SHALL define a representative performance scene suite that includes existing complex examples and evaluated complex demo candidates with explicit feasibility status.

#### Scenario: Suite covers multiple stress types
- **WHEN** a developer inspects the performance baseline suite definition
- **THEN** it includes scenarios covering multiple stress types such as multi-element lists, overlapping/z-index interactions, embedding contexts, and continuous geometry updates

#### Scenario: Initial included suite is defined
- **WHEN** the baseline suite is created
- **THEN** it includes `reorderable_list_example`, `timeline_example`, `embedding_showcase_example`, and `card_hand_manager_example` as initial included scenes

#### Scenario: Selected perf demo ports are recorded
- **WHEN** the initial complex demo feasibility assessment is reviewed
- **THEN** it records `card-piles`, `nodes-and-noodles`, `lists-in-lists`, and `tactile-tessellations` as included perf demo ports for this change with status and reason, and records non-selected candidates as deferred or excluded with reason

#### Scenario: Candidate feasibility is explicit
- **WHEN** an upstream complex demo candidate is evaluated for the performance suite
- **THEN** the suite records whether the candidate is included, candidate, deferred, or excluded and states the reason

### Requirement: Optimization claims require baseline evidence
The system SHALL require before-and-after baseline evidence for performance optimization claims.

#### Scenario: Optimization report includes comparison
- **WHEN** a developer reports a performance optimization for a covered scenario
- **THEN** the report includes before and after metrics from the same baseline workflow and scenario parameters

#### Scenario: Behavior remains correct
- **WHEN** a performance optimization is applied
- **THEN** existing automated verification for affected examples and drag behavior remains green
