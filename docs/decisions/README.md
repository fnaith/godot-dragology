# Architecture Decision Records (ADRs)

This directory contains Architecture Decision Records for the Dragology Godot addon port.

## Index

| ADR | Title | Status | Date |
|-----|-------|--------|------|
| [0001](0001-adopt-protocol-driven-element-model-for-dragology-port.md) | Adopt a protocol-driven custom node element model for the Dragology Godot addon port | Accepted | 2026-11-29 |
| [0002](0002-godot-native-interaction-and-embedding-strategy.md) | Adopt a Godot-native interaction and embedding strategy with dual controllers sharing a core engine | Accepted | 2026-11-30 |
| [0003](0003-custom-component-api-and-builtin-promotion.md) | Define custom component API and wrapper-to-builtin promotion rules | Proposed | 2026-12-12 |

## Conventions

- ADRs are numbered sequentially (`NNNN-short-title.md`)
- Status values: `Proposed`, `Accepted`, `Rejected`, `Deprecated`, `Superseded by NN...`
- Each ADR follows the MADR template (context, drivers, options, outcome, consequences, implementation plan, verification)
- Implementation plans are written to be agent-actionable
- Verification criteria are specific and testable

## Adding a new ADR

1. Create a new file `NNNN-title.md` following the template
2. Update this index
3. Reference the ADR in code comments: `// ADR-NNNN: ...`
