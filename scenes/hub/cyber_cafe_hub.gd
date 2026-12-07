extends Node2D
## Egyptian Cyber Café Hub stub (flat top-down room or clickable patron gig list).
## TODO(hub-owner): Replace launcher buttons with top-down café room + patron stations.

@onready var mg01_button: Button = %Mg01Button
@onready var mg02_button: Button = %Mg02Button
@onready var mg03_button: Button = %Mg03Button
@onready var mg04_button: Button = %Mg04Button
@onready var mg05_button: Button = %Mg05Button
@onready var mg06_button: Button = %Mg06Button
@onready var shop_button: Button = %ShopButton


func _ready() -> void:
	GameState.current_zone_label = "Cyber Café"
	mg01_button.pressed.connect(func() -> void: SceneRouter.go_to("mg_01"))
	mg02_button.pressed.connect(func() -> void: SceneRouter.go_to("mg_02"))
	mg03_button.pressed.connect(func() -> void: SceneRouter.go_to("mg_03"))
	mg04_button.pressed.connect(func() -> void: SceneRouter.go_to("mg_04"))
	mg05_button.pressed.connect(func() -> void: SceneRouter.go_to("mg_05"))
	mg06_button.pressed.connect(func() -> void: SceneRouter.go_to("mg_06"))
	shop_button.pressed.connect(func() -> void: SceneRouter.go_to("outfit_hunt"))
