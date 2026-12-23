extends CanvasLayer

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	$Root/Panel/VBox/Load.pressed.connect(_on_load)
	$Root/Panel/VBox/ToTitle.pressed.connect(_on_title)


func show_death() -> void:
	visible = true
	$Root/Panel/VBox/Load.disabled = not SaveSystem.has_save()


func _on_load() -> void:
	if not SaveSystem.load_game():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main.tscn")
		return
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/world/world.tscn")


func _on_title() -> void:
	get_tree().paused = false
	GameState.playing = false
	get_tree().change_scene_to_file("res://scenes/main.tscn")
