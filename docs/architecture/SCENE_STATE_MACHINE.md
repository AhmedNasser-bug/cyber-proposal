# Scene State Machine (Graphify Dimension 3)

Maps high-level scene transitions, global `PauseMenu` (`Esc`) behavior, and confirmation dialogs.

```mermaid
stateDiagram-v2
  [*] --> MainMenu
  MainMenu --> PhoneCall : Play
  MainMenu --> ConfirmExit : Exit

  PhoneCall --> CyberCafeHub : Arrival Time Selected

  CyberCafeHub --> Minigame : Launch Gig (1..6)
  Minigame --> CyberCafeHub : Gig Completed
  Minigame --> ConfirmLeaveGig : Leave Early
  ConfirmLeaveGig --> CyberCafeHub : Confirmed
  ConfirmLeaveGig --> Minigame : Cancelled

  CyberCafeHub --> OutfitHunt : Go Shopping
  OutfitHunt --> ConfirmCheckout : Checkout Selected
  ConfirmCheckout --> FamilyEnding : Purchase Confirmed
  ConfirmCheckout --> OutfitHunt : Cancelled

  FamilyEnding --> MainMenu : Return to Menu
  FamilyEnding --> PhoneCall : Play Again

  state GlobalOverlay {
    [*] --> Active
    Active --> Paused : Esc Pressed
    Paused --> Active : Resume
    Paused --> ConfirmRestart : Restart
    Paused --> ConfirmMainMenu : Main Menu
    Paused --> ConfirmExit : Exit
  }
```
