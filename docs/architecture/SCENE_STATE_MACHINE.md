# Scene & Arcade State Machine (Graphify Dimension 4)

> Updated by Graphify on 2026-12-18 for v3.0 Interconnected 3D Cairo Overworld, Net Café Interior, Boutique Shop, Live 3D Family Salon Proposal, and Incremental/Brawlhalla Arcade Loop.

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
    [*] --> CairoStreet3D
    CairoStreet3D --> NetCafe3D : Enter Cyber El-Sa3ada Doorway
    NetCafe3D --> CairoStreet3D : Exit to Street (Spawn @ Café Door)
    CairoStreet3D --> Boutique3D : Enter El-Anaqa Boutique Doorway
    Boutique3D --> CairoStreet3D : Exit to Street (Spawn @ Boutique Door)
    CairoStreet3D --> FamilySalon3D : Enter Farah Building Doorway (Non-Cozy)
  }

  NetCafe3D --> CafeArcade : Press [E] at CRT-04 Cabinet

  state CafeArcade {
    [*] --> WaveCombat
    WaveCombat --> BossEncounter : Wave % 3 == 0 (Math-Art Boss Active)
    BossEncounter --> WaveCheckpoint : Boss / Wave Cleared
    WaveCombat --> WaveCheckpoint : Towers & Monotonic Wave Quota Cleared
    WaveCombat --> RunWipe : HP == 0 (Lose Unbanked Orbs)
    WaveCheckpoint --> StatUpgradeSpend : [Z/X/V/B] Spend Pot on Punch/Gun/Agi/Vit (+40% Rebate)
    StatUpgradeSpend --> WaveCheckpoint : Live Build & Gun Tier Updated
    WaveCheckpoint --> CardForgeModal : [F] Burn Clothes EGP & Merge 2
    CardForgeModal --> WaveCheckpoint : Corrupted Fusion Applied
    WaveCheckpoint --> WaveCombat : Pick Card [1..5] (Double Down)
    WaveCheckpoint --> CashOutSuccess : [C] Bank Pot + Rebate to Wallet
  }

  CashOutSuccess --> NetCafe3D : Spawn Next to CRT-04 Cabinet
  RunWipe --> NetCafe3D : Spawn Next to CRT-04 Cabinet
  Boutique3D --> OutfitHunt : Press [E] at Mirror / Mannequins
  OutfitHunt --> Overworld3D : Checkout Confirmed (Spawn @ Boutique -> Walk to Salon!)
  Boutique3D --> FamilySalon3D : Walk Back to Street -> Family Building

  FamilySalon3D --> ProposalCutscene3D : Step onto Salon Proposal Rug / Press [E]
  ProposalCutscene3D --> EndingVerdictScreen : Show 1 of 9 Family Reactions + Overtime Note
  EndingVerdictScreen --> MainMenuSunlit : Return to Menu
  EndingVerdictScreen --> PhoneCall : Play Again

  note right of WaveCombat
    If global clock hits 00:00 in Easy/Med/Hard,
    Voluntary Overtime activates (+LATE + Farah SMS)
    instead of kicking the player out.
  end note
```

## Analysis Notes

- **3D Journey Loop:** Every major transition is spatially grounded in 3D: Youssef walks down the 76m Cairo street to Cyber El-Sa3ada, sits at CRT-04, exits onto the street to El-Anaqa Boutique, tries/buys his outfit (instantly updated on his 3D `GangBeastsAvatar3D`), and physically walks down the block into Farah's building for the live 3D salon cutscene.
- **Guard conditions:** `FamilySalon3D` is locked until Cozy mode is off; `CardForgeModal` requires `owned_cards.size() >= 2` and `GameState.egp_balance >= merge_cost`.
