# Architecture Decision Records (ADRs)

This directory contains Architecture Decision Records for the Dragology Godot addon port.

## Index

| ADR | Title | Status | Date |
|-----|-------|--------|------|
| [0001](0001-adopt-protocol-driven-element-model-for-dragology-port.md) | Adopt a protocol-driven custom node element model for the Dragology Godot addon port | Accepted | 2026-11-29 |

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
