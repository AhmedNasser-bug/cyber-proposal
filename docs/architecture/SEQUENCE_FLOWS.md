# Multi-Actor Sequence Flows (Graphify Dimension 5)

> Updated by Graphify on 2026-12-14. Traces the Café Arcade wave loop, orb staging risk/reward, Hick's Law card draft, Clothes Wallet sacrifice, and Voluntary Overtime alerts.

## Diagram

```mermaid
sequenceDiagram
  actor Player
  participant P2D as ArcadePlayer
  participant Arena as ArenaGenerator
  participant Entities as CrystalTowers/Enemies
  participant Boss as MathArtBoss
  participant HUD as ArcadeHUD/SharedHUD
  participant Cards as CardSystem
  participant GS as GameState

  Player->>P2D: Move / Wall-Jump / Melee / Shoot / Throw
  P2D->>Arena: Cross chunk frontier X
  Arena-->>P2D: Spawn new Brawlhalla islands + crumble old chunk
  Entities->>P2D: Drop magnetic orbs into limited Carrying Slots
  alt Carrying Slots Full (>= 80% / 100%)
    P2D-->>HUD: Pulse glow + warning chime (Error Prevention)
  end

  alt Crystal Tower Shattered
    P2D->>Entities: Heavy melee / void bomb finish
    Entities-->>GS: Bank staged orbs into Run Pot EGP
    Entities-->>HUD: Play bank chord + show multiplier gain
  end

  par Background Math-Art Boss Telemetry
    Boss-->>P2D: Brighten geometry / increase velocity before attack
    Boss->>P2D: Fire radial floral / attractor dash / moiré sweep
  and Voluntary Overtime Clock
    GS-->>HUD: Clock hits 00:00 -> Crimson +LATE & Farah SMS ping
  end

  Entities-->>HUD: Wave Cleared -> Open 8s Fast-Draft (2..5 cards)
  alt [F] Forge Merge
    Player->>Cards: Select 2 owned cards
    Cards->>GS: burn_clothes_egp(cost)
    GS-->>Cards: Deduct permanent Clothes Wallet
    Cards-->>P2D: Grant Corrupted Tier-II Card
  else [C] Cash Out Safely
    Player->>HUD: Cash Out
    HUD->>GS: deposit_arcade_pot(run_pot)
    HUD-->>Player: Return to 3D Café cabinet
  else [1..5] Pick Card & Double Down
    Player->>Cards: Draft upgrade card
    Cards-->>P2D: Apply infinite stack (clamping bullet-hell cap)
    Cards-->>Entities: Advance to next wave at higher multiplier
  end
```

## Analysis Notes

- **Parallel actors:** `MathArtBoss` background attack telegraphing and `GameState` global proposal clock tick concurrently while the player manages combat, orb slots, and wave checkpoints.
- **Error prevention & recovery:** Full orb slots trigger explicit glow/audio warnings before void-falls wipe unbanked orbs; permanent `Clothes Wallet` EGP remains safe on wipe unless willingly sacrificed in Card Forge.
