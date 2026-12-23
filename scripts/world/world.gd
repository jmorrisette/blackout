extends Node3D

const PICKUPS := [
	{"id": "pickup_flashlight_bedroom", "item": "flashlight", "pos": Vector3(-2.3, 0.98, -4.4)},
	{"id": "pickup_layer_bedroom", "item": "warm_layer", "pos": Vector3(-6.3, 0.62, -2.3)},
	{"id": "pickup_food_kitchen", "item": "canned_food", "pos": Vector3(5.4, 1.08, 4.35)},
	{"id": "pickup_water_kitchen", "item": "water_bottle", "pos": Vector3(3.4, 0.86, 2.6)},
	{"id": "pickup_battery_living", "item": "spare_battery", "pos": Vector3(-6.4, 1.05, 2.0)},
	{"id": "pickup_food_yard", "item": "canned_food", "pos": Vector3(-12.5, 0.28, 3.3)},
	{"id": "pickup_water_street", "item": "water_bottle", "pos": Vector3(11.2, 0.22, 6.5)},
]

@onready var player: CharacterBody3D = $Player
@onready var sun: DirectionalLight3D = $Sun
@onready var env: WorldEnvironment = $WorldEnvironment
@onready var indoor_zone: Area3D = $IndoorZone
@onready var hud: CanvasLayer = $HUD
@onready var pause_menu: CanvasLayer = $PauseMenu
@onready var inventory_ui: CanvasLayer = $InventoryUI
@onready var death_screen: CanvasLayer = $DeathScreen


func _ready() -> void:
	GameState.playing = true
	GameState.dead = false
	GameState.paused = false
	GameState.inventory_open = false
	TimeOfDay.bind_world(sun, env)
	_spawn_pickups()
	indoor_zone.body_entered.connect(_on_indoor_entered)
	indoor_zone.body_exited.connect(_on_indoor_exited)
	GameState.player_died.connect(_on_player_died)
	SaveSystem.consume_pending_load()
	player.call_deferred("capture_camera")
	# Bedroom is indoors at spawn.
	GameState.set_indoors(true)
	if hud.has_method("bind_player"):
		hud.bind_player(player)


func _exit_tree() -> void:
	TimeOfDay.unbind_world()
	GameState.playing = false


func _spawn_pickups() -> void:
	var packed: PackedScene = load("res://scenes/items/pickup.tscn")
	for entry in PICKUPS:
		var pickup: Area3D = packed.instantiate()
		pickup.pickup_id = str(entry["id"])
		pickup.item_id = str(entry["item"])
		pickup.position = entry["pos"]
		$Pickups.add_child(pickup)


func _on_indoor_entered(body: Node) -> void:
	if body.is_in_group("player"):
		GameState.set_indoors(true)


func _on_indoor_exited(body: Node) -> void:
	if body.is_in_group("player"):
		GameState.set_indoors(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if GameState.dead:
			return
		if GameState.inventory_open:
			inventory_ui.close_inventory()
			get_viewport().set_input_as_handled()
			return
		if GameState.paused:
			pause_menu.resume()
		else:
			pause_menu.open_menu()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory") and not GameState.paused and not GameState.dead:
		inventory_ui.toggle_inventory()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		SaveSystem.save_on_quit(player, player.get_node_or_null("Camera3D"))
		get_tree().quit()


func _on_player_died() -> void:
	death_screen.show_death()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true


func save_now() -> bool:
	return SaveSystem.save_game(player, player.get_node_or_null("Camera3D"))
