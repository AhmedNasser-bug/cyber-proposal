# Data & Economy Flow (Graphify Dimension 2)

> Updated by Graphify on 2026-12-14. Traces unified EGP currency, orb staging, wave gambling, card forge sacrifice, Voluntary Overtime, and 3x3 family alignment.

## Diagram

```mermaid
flowchart LR
  classDef async fill:#1a1a2e,stroke:#e94560,color:#fff
  classDef error fill:#2d0000,stroke:#ff4444,color:#fff
  classDef store fill:#0d2137,stroke:#4ecdc4,color:#fff

  CALL(["PhoneCall Choice"]) -->|"Easy / Med / Hard"| CLOCK[("Global Proposal Clock")]:::store
  CALL -->|"Cozy Raincheck"| COZY[("Endless Mode: No Clock / No Ending")]:::store

  WAVE["Arcade Wave Combat (~20:1 Enemy:Tower)"] -->|"Enemy Defeated / Ring-Out"| ORB(["Tiered Magnetic Orbs"]):::async
  ORB -->|"Pull into Limited Carrying Slots"| SLOTS[("Staged Orbs Buffer")]:::store
  SLOTS -->|"Player Void Fall / 0 HP"| LOST(["Staged Orbs Lost!"]):::error
  SLOTS -->|"Shatter Crystal Tower / Wave Clear"| POT[("Live Run Pot (EGP x Streak)")]:::store

  POT --> DRAFT{"8s Fast-Draft Checkpoint"}
  DRAFT -->|"[C] Cash Out Safely"| WALLET[("Clothes Wallet (GameState.egp_balance)")]:::store
  DRAFT -->|"Pick Upgrade Card [1..5] (Double Down)"| POT
  WALLET -->|"[F] Forge Merge 2 Cards (Burns EGP!)"| CORRUPT["Corrupted Tier-II Card"]

  CLOCK -->|"Reaches 00:00 & Player Keeps Playing"| OVERTIME[("Crimson +LATE Overtime Counter")]:::error
  OVERTIME -->|"Every ~35s Threshold"| SMS(["Farah Frantic SMS Bezel Ping"]):::async
  OVERTIME -->|"FASHIONABLY_LATE / BABA_FUMING / STOOD_UP"| RAGE[("LateTier Modifier")]:::store

  WALLET -->|"Leaves Café for El-Anaqa Boutique"| SHOP["OutfitHunt Shop"]
  SHOP -->|"Formal / Smart Casual / Wild"| ORDER{"OrderAxis (Lawful / Neutral / Chaotic)"}
  WALLET -->|"Total Earned / Difficulty Target"| MORAL{"MoralAxis (Good / Neutral / Evil)"}

  ORDER --> VERDICT["Family Salon Verdict"]
  MORAL --> VERDICT
  RAGE --> VERDICT
```

## Analysis Notes

- **Dual tension loop:** Gambling into extra waves grows `Run Pot` multipliers, while merging cards directly burns permanent `Clothes Wallet` EGP (`GameState.burn_clothes_egp`), and lingering past `00:00` feeds `Overtime Rage`.
- **Async / timed boundaries:** Magnetic orb pull, crystal tower reinforcement cadence, 8-second wave draft countdown, and Voluntary Overtime SMS alerts.
