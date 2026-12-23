extends CanvasLayer

@onready var status: Label = $Root/Panel/VBox/Status


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	$Root/Panel/VBox/Resume.pressed.connect(resume)
	$Root/Panel/VBox/Save.pressed.connect(_on_save)
	$Root/Panel/VBox/Load.pressed.connect(_on_load)
	$Root/Panel/VBox/ToTitle.pressed.connect(_on_title)
	$Root/Panel/VBox/Quit.pressed.connect(_on_quit)


func open_menu() -> void:
	visible = true
	GameState.paused = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	status.text = ""
	$Root/Panel/VBox/Load.disabled = not SaveSystem.has_save()


func resume() -> void:
	visible = false
	GameState.paused = false
	get_tree().paused = false
	status.text = ""
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_method("capture_camera"):
		player.capture_camera()


func _on_save() -> void:
	var world := get_parent()
	if world and world.has_method("save_now") and world.save_now():
		status.text = "Saved."
	else:
		status.text = SaveSystem.last_error if SaveSystem.last_error != "" else "Save failed."
	$Root/Panel/VBox/Load.disabled = not SaveSystem.has_save()


func _on_load() -> void:
	if not SaveSystem.load_game():
		status.text = SaveSystem.last_error
		return
	get_tree().paused = false
	GameState.paused = false
	get_tree().change_scene_to_file("res://scenes/world/world.tscn")


func _on_title() -> void:
	var world := get_parent()
	if world and world.has_method("save_now"):
		world.save_now()
	get_tree().paused = false
	GameState.paused = false
	GameState.playing = false
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _on_quit() -> void:
	var world := get_parent()
	if world and world.has_method("save_now"):
		world.save_now()
	get_tree().quit()
