extends Node2D
## Outfit Hunt: Sherlock-style hidden-object proposal shop.
## SCAMPER Lens: Put to other use | HCI Principle: Recognition over recall.
## TODO(shop-owner): Implement cluttered shop scene, ~9 silhouette items (3 per style),
## optional sweets box, difficulty-scaled hint recharge, and hero preview before checkout.

@onready var checkout_button: Button = %CheckoutButton
@onready var back_button: Button = %BackButton
@onready var confirm_dialog: ConfirmDialog = %ConfirmDialog


func _ready() -> void:
	GameState.current_zone_label = "Outfit Hunt Shop"
	checkout_button.pressed.connect(_on_checkout_pressed)
	back_button.pressed.connect(func() -> void: SceneRouter.go_to("hub"))
	confirm_dialog.confirmed.connect(_on_checkout_confirmed)


func _on_checkout_pressed() -> void:
	confirm_dialog.open(
		"Confirm Outfit Purchase?",
		"Head to her family's house with your current outfit?",
		"Checkout"
	)


func _on_checkout_confirmed() -> void:
	SceneRouter.go_to("family_ending")
