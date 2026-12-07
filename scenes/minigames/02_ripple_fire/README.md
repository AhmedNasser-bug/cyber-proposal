# 2. Ripple Fire

- **Owner:** *TBD (Dev 2)*
- **SCAMPER Lens:** **Combine**
- **HCI Rubric Principle:** **Feedback**

## Core Mechanic (Shooter + Ant Puzzle)
- Classic space shooter combined with the shared `AntGrid`: every missed shot flips the rule cell it lands on.
- Warden drones advance according to Langton's-ant rules, meaning misses dynamically reshape enemy trajectories.

## Escalation Curve & EGP Payout
- **Gets Harder:** Wave 1 has instant hit flash + SFX; later waves delay feedback by **0.5s**, then **mute** flash/sound for a wave, before the final wave restores instant feedback.
- **Payout (EGP):** Drone kills + combo bonus for **3 consecutive kills without a miss**.
- **HCI Takeaway:** Aim falls apart when feedback lags or disappears, then snaps right back when restored.
