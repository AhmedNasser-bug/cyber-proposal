# Data & Alignment Flow (Graphify Dimension 2)

Traces player choices, timer budgets, Egyptian Pound (EGP) scoring & wallet spend, and 3×3 alignment calculation.

```mermaid
flowchart LR
  classDef store fill:#0d2137,stroke:#4ecdc4,color:#fff
  classDef error fill:#2d0000,stroke:#ff4444,color:#fff

  PHONE(["PhoneCall Choice: 9 PM / 7 PM / 5 PM"]) --> DIFF{"Difficulty Config"}
  DIFF -->|"Relaxed: 90s, x1.0"| RUN_STATE[("GameState")]:::store
  DIFF -->|"Normal: 60s, x1.5"| RUN_STATE
  DIFF -->|"Rush: 40s, x2.0"| RUN_STATE

  RUN_STATE --> GIGS["6 SCAMPER Minigames"]
  GIGS -->|"Collect EGP Coins x Multiplier"| EARNED[("total_egp_earned")]:::store
  GIGS -->|"Pod Hit / Breach Penalty"| PENALTY(["EGP Penalty"]):::error
  PENALTY --> EARNED

  EARNED -->|"Spendable Balance"| EGP[("egp_balance")]:::store
  EARNED -->|"total / max_for_difficulty"| PCT{"Score Share %"}

  PCT -->|"75% or more"| MORAL_G["MoralAxis: GOOD"]
  PCT -->|"40% to 74%"| MORAL_N["MoralAxis: NEUTRAL"]
  PCT -->|"Under 40%"| MORAL_E["MoralAxis: EVIL"]

  EGP --> SHOP["OutfitHunt (Buy Pieces + Optional Sweets)"]
  SHOP -->|"Dominant Piece Style"| ORDER{"OrderAxis"}
  ORDER -->|"Formal"| ORD_L["OrderAxis: LAWFUL"]
  ORDER -->|"Smart Casual"| ORD_N["OrderAxis: NEUTRAL"]
  ORDER -->|"Wild"| ORD_C["OrderAxis: CHAOTIC"]

  MORAL_G --> ENDING["3x3 FamilyEnding Lookup"]
  MORAL_N --> ENDING
  MORAL_E --> ENDING
  ORD_L --> ENDING
  ORD_N --> ENDING
  ORD_C --> ENDING
```
