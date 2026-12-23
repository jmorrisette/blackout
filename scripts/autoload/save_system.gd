extends Node

const SLOT_PATH := "user://saves/slot_1.json"
const SAVE_VERSION := 1

var pending_load: bool = false
var last_error: String = ""


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))


func has_save() -> bool:
	return FileAccess.file_exists(SLOT_PATH)


func save_game(player: Node3D = null, camera: Node3D = null) -> bool:
	last_error = ""
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var payload := GameState.to_save_dict(player, camera)
	var json := JSON.stringify(payload, "\t")
	var file := FileAccess.open(SLOT_PATH, FileAccess.WRITE)
	if file == null:
		last_error = "Could not write the save file."
		return false
	file.store_string(json)
	return true


func load_game() -> bool:
	last_error = ""
	pending_load = false
	if not has_save():
		last_error = "No save found."
		return false
	var file := FileAccess.open(SLOT_PATH, FileAccess.READ)
	if file == null:
		last_error = "Could not read the save file."
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		last_error = "The save file is broken."
		return false
	var data: Dictionary = parsed
	if int(data.get("save_version", 0)) > SAVE_VERSION:
		last_error = "This save is from a newer build."
		return false
	GameState.from_save_dict(data)
	pending_load = true
	return true


func consume_pending_load() -> bool:
	var was := pending_load
	pending_load = false
	return was


func save_on_quit(player: Node3D = null, camera: Node3D = null) -> void:
	if GameState.playing or GameState.paused:
		save_game(player, camera)
