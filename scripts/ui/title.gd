extends Control

@onready var load_button: Button = $Center/Panel/VBox/LoadGame
@onready var status: Label = $Center/Panel/VBox/Status


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	GameState.playing = false
	load_button.disabled = not SaveSystem.has_save()
	status.text = ""
	$Center/Panel/VBox/NewGame.pressed.connect(_on_new_game)
	$Center/Panel/VBox/LoadGame.pressed.connect(_on_load_game)
	$Center/Panel/VBox/Quit.pressed.connect(_on_quit)


func _on_new_game() -> void:
	GameState.reset_new_game()
	TimeOfDay.reset_clock()
	SaveSystem.pending_load = false
	get_tree().change_scene_to_file("res://scenes/world/world.tscn")


func _on_load_game() -> void:
	if not SaveSystem.load_game():
		status.text = SaveSystem.last_error
		load_button.disabled = not SaveSystem.has_save()
		return
	get_tree().change_scene_to_file("res://scenes/world/world.tscn")


func _on_quit() -> void:
	get_tree().quit()
