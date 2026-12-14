# Scene & Arcade State Machine (Graphify Dimension 4)

> Updated by Graphify on 2026-12-14. Models screen transitions, Dual-Style Menu flashes, Café Arcade wave/draft/forge flow, Cozy endless mode, and Voluntary Overtime.

## Diagram

```mermaid
stateDiagram-v2
  [*] --> MainMenuSunlit
  MainMenuSunlit --> MainMenuHorrorFlash : Glitch Timer (0.09-0.20s)
  MainMenuHorrorFlash --> MainMenuSunlit : Restore Painterly State
  MainMenuSunlit --> PhoneCall : Start Proposal Run
  MainMenuSunlit --> Overworld3D : Cozy Raincheck Mode

  PhoneCall --> Overworld3D : Easy / Medium / Hard / Cozy Selected

  state Overworld3D {
    [*] --> CairoStreet
    CairoStreet --> CyberCafeInterior : Sprint & Enter Doorway
    CyberCafeInterior --> NearArcadeRig : Approach Cabinet
    CyberCafeInterior --> OutfitShopExit : Approach Street Door (Non-Cozy)
  }

  Overworld3D --> CafeArcade : Press [E] at Arcade Rig

  state CafeArcade {
    [*] --> WaveCombat
    WaveCombat --> BossEncounter : Wave % 3 == 0 (Math-Art Boss Active)
    BossEncounter --> WaveCheckpoint : Boss / Wave Cleared
    WaveCombat --> WaveCheckpoint : Towers & Quota Cleared
    WaveCombat --> RunWipe : HP == 0 (Lose Unbanked Orbs)
    WaveCheckpoint --> CardForgeModal : [F] Burn Clothes EGP & Merge 2
    CardForgeModal --> WaveCheckpoint : Fusion Applied
    WaveCheckpoint --> WaveCombat : Pick Card [1..5] (Double Down)
    WaveCheckpoint --> CashOutSuccess : [C] Bank Pot to Clothes Wallet
  }

  CashOutSuccess --> Overworld3D : Spawn Next to Cabinet
  RunWipe --> Overworld3D : Spawn Next to Cabinet (Keep Safe Wallet)

  Overworld3D --> OutfitHunt : Exit Café -> El-Anaqa Boutique
  OutfitHunt --> FamilyEnding : Confirm Purchase -> Arrive at Salon
  FamilyEnding --> MainMenuSunlit : Return to Menu
  FamilyEnding --> PhoneCall : Play Again

  note right of WaveCombat
    If global clock hits 00:00 in Easy/Med/Hard,
    Voluntary Overtime activates (+LATE + Farah SMS)
    instead of kicking the player out.
  end note
```

## Analysis Notes

- **Terminal states:** `FamilyEnding` completes a proposal run; `Cozy` mode disables `OutfitHunt` deadline pressure so the player loops endlessly inside `Overworld3D <-> CafeArcade`.
- **Guard conditions:** `CardForgeModal` requires `owned_cards.size() >= 2` and `GameState.egp_balance >= merge_cost`.
