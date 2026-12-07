# 6. Rewind Run

- **Owner:** *TBD (Dev 6)*
- **SCAMPER Lens:** **Reverse**
- **HCI Rubric Principle:** **User control and freedom**

## Core Mechanic (Reversible Ant Grid)
- The Vanguard flies through a hazard field on the shared `AntGrid`.
- Because Langton's-ant rules are strictly reversible, pressing `rewind` (`Z`) steps time backwards cell-by-cell (`AntGrid.step_ant_reverse()`), letting the player undo a bad route and charge a different cell.

## Escalation Curve & Shards
- **Gets Harder:** Rewind charges drop across stages: **Unlimited → 3 → 1 → 0**.
- **Shards:** Crystals collected + bonus for every unused rewind left at the exit.
- **HCI Takeaway:** Undo encourages confident exploration; removing undo induces hesitation and freeze.
