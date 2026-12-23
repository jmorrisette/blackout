extends Node

signal needs_changed
signal inventory_changed
signal player_died
signal message(text: String)
signal indoors_changed(is_indoors: bool)

const SAVE_VERSION := 1
const NEED_MAX := 100.0

var items: Dictionary = {}
var regions: Dictionary = {}

var region_id: String = "house_street"
var hunger: float = 78.0
var thirst: float = 72.0
var warmth: float = 64.0
var health: float = 100.0
var inventory: Dictionary = {}
var taken_pickups: Array[String] = []
var unlocked_regions: Array[String] = ["house_street"]
var flags: Dictionary = {}

var wearing_layer: bool = false
var flashlight_on: bool = false
var flashlight_charge: float = 100.0
var indoors: bool = false
var playing: bool = false
var dead: bool = false
var inventory_open: bool = false
var paused: bool = false

var spawn_position: Vector3 = Vector3(-3.5, 0.05, -2.8)
var spawn_yaw: float = PI
var spawn_pitch: float = 0.0


func _ready() -> void:
	_load_data()
	reset_new_game()


func _load_data() -> void:
	items = _read_json("res://data/items.json")
	regions = _read_json("res://data/regions.json")


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("Missing data file: %s" % path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Could not read %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Invalid JSON in %s" % path)
		return {}
	return parsed


func reset_new_game() -> void:
	region_id = str(regions.get("start_region", "house_street"))
	hunger = 78.0
	thirst = 72.0
	warmth = 64.0
	health = 100.0
	inventory.clear()
	taken_pickups.clear()
	unlocked_regions = ["house_street"]
	flags.clear()
	wearing_layer = false
	flashlight_on = false
	flashlight_charge = 100.0
	indoors = true
	playing = false
	dead = false
	inventory_open = false
	paused = false
	spawn_position = Vector3(-3.5, 0.05, -2.8)
	spawn_yaw = PI
	spawn_pitch = 0.0
	needs_changed.emit()
	inventory_changed.emit()


func item_def(item_id: String) -> Dictionary:
	var def: Variant = items.get(item_id, {})
	if typeof(def) != TYPE_DICTIONARY:
		return {}
	return def


func item_name(item_id: String) -> String:
	return str(item_def(item_id).get("name", item_id))


func add_item(item_id: String, count: int = 1) -> void:
	inventory[item_id] = int(inventory.get(item_id, 0)) + count
	inventory_changed.emit()


func remove_item(item_id: String, count: int = 1) -> bool:
	var have := int(inventory.get(item_id, 0))
	if have < count:
		return false
	have -= count
	if have <= 0:
		inventory.erase(item_id)
		if item_id == "flashlight":
			flashlight_on = false
		if item_id == "warm_layer":
			wearing_layer = false
	else:
		inventory[item_id] = have
	inventory_changed.emit()
	return true


func has_item(item_id: String) -> bool:
	return int(inventory.get(item_id, 0)) > 0


func inventory_ids() -> Array[String]:
	var ids: Array[String] = []
	for key in inventory.keys():
		ids.append(str(key))
	ids.sort()
	return ids


func mark_pickup_taken(pickup_id: String) -> void:
	if pickup_id not in taken_pickups:
		taken_pickups.append(pickup_id)


func is_pickup_taken(pickup_id: String) -> bool:
	return pickup_id in taken_pickups


func set_indoors(value: bool) -> void:
	if indoors == value:
		return
	indoors = value
	indoors_changed.emit(indoors)


func show_message(text: String) -> void:
	message.emit(text)


func use_item(item_id: String) -> String:
	if not has_item(item_id):
		return "You do not have that."
	var def := item_def(item_id)
	var use := str(def.get("use", ""))
	match use:
		"eat":
			hunger = minf(NEED_MAX, hunger + float(def.get("restore_hunger", 30)))
			if bool(def.get("consume", true)):
				remove_item(item_id, 1)
			needs_changed.emit()
			return "You eat the %s." % item_name(item_id).to_lower()
		"drink":
			thirst = minf(NEED_MAX, thirst + float(def.get("restore_thirst", 30)))
			if bool(def.get("consume", true)):
				remove_item(item_id, 1)
			needs_changed.emit()
			return "You drink the %s." % item_name(item_id).to_lower()
		"toggle_light":
			if flashlight_charge <= 0.0:
				flashlight_on = false
				return "The flashlight is dead. It needs a battery."
			flashlight_on = not flashlight_on
			inventory_changed.emit()
			return "Flashlight on." if flashlight_on else "Flashlight off."
		"recharge":
			if not has_item("flashlight"):
				return "You have nothing that takes a battery."
			flashlight_charge = minf(100.0, flashlight_charge + float(def.get("restore_charge", 100)))
			if bool(def.get("consume", true)):
				remove_item(item_id)
			inventory_changed.emit()
			return "You fit the spare battery. The flashlight has power again."
		"wear":
			wearing_layer = not wearing_layer
			inventory_changed.emit()
			return "You pull on the warm layer." if wearing_layer else "You take off the warm layer."
		_:
			return "You cannot use that."


func apply_need_tick(delta: float, night: bool) -> void:
	if not playing or dead or paused:
		return

	hunger = maxf(0.0, hunger - 4.2 * delta / 60.0)
	thirst = maxf(0.0, thirst - 5.6 * delta / 60.0)

	if indoors:
		var indoor_target := 90.0 if wearing_layer else 82.0
		warmth = move_toward(warmth, indoor_target, 3.2 * delta)
	else:
		var drain := 0.38 if night else 0.14
		if wearing_layer:
			drain *= 0.55
		warmth = maxf(0.0, warmth - drain * delta)

	if flashlight_on:
		flashlight_charge = maxf(0.0, flashlight_charge - 0.16 * delta)
		if flashlight_charge <= 0.0:
			flashlight_on = false
			show_message("The flashlight dies.")
			inventory_changed.emit()

	var hurt := 0.0
	if hunger <= 0.0:
		hurt += 1.6
	if thirst <= 0.0:
		hurt += 2.1
	if warmth <= 0.0:
		hurt += 1.4
	if hurt > 0.0:
		health = maxf(0.0, health - hurt * delta)
	elif health < 100.0 and hunger > 20.0 and thirst > 20.0 and warmth > 20.0:
		health = minf(100.0, health + 0.8 * delta)

	needs_changed.emit()
	if health <= 0.0 and not dead:
		dead = true
		playing = false
		player_died.emit()


func to_save_dict(player: Node3D, camera: Node3D) -> Dictionary:
	var pos := spawn_position
	var yaw := spawn_yaw
	var pitch := spawn_pitch
	if player:
		pos = player.global_position
		yaw = player.rotation.y
	if camera:
		pitch = camera.rotation.x
	return {
		"save_version": SAVE_VERSION,
		"timestamp": Time.get_datetime_string_from_system(true, true),
		"region_id": region_id,
		"player_position": {"x": pos.x, "y": pos.y, "z": pos.z},
		"look_yaw": yaw,
		"look_pitch": pitch,
		"hunger": hunger,
		"thirst": thirst,
		"warmth": warmth,
		"health": health,
		"inventory": inventory.duplicate(true),
		"world_pickups": taken_pickups.duplicate(),
		"time_of_day": TimeOfDay.hours,
		"first_night_started": TimeOfDay.first_night_started,
		"unlocked_regions": unlocked_regions.duplicate(),
		"flags": flags.duplicate(true),
		"wearing_layer": wearing_layer,
		"flashlight_on": flashlight_on,
		"flashlight_charge": flashlight_charge,
	}


func from_save_dict(data: Dictionary) -> void:
	region_id = str(data.get("region_id", "house_street"))
	var pos: Variant = data.get("player_position", {})
	if typeof(pos) == TYPE_DICTIONARY:
		spawn_position = Vector3(float(pos.get("x", -3.5)), float(pos.get("y", 0.05)), float(pos.get("z", -2.8)))
	spawn_yaw = float(data.get("look_yaw", PI))
	spawn_pitch = float(data.get("look_pitch", 0.0))
	hunger = float(data.get("hunger", 78.0))
	thirst = float(data.get("thirst", 72.0))
	warmth = float(data.get("warmth", 64.0))
	health = float(data.get("health", 100.0))
	inventory.clear()
	var inv: Variant = data.get("inventory", {})
	if typeof(inv) == TYPE_DICTIONARY:
		for key in inv.keys():
			inventory[str(key)] = int(inv[key])
	taken_pickups.clear()
	var taken: Variant = data.get("world_pickups", [])
	if typeof(taken) == TYPE_ARRAY:
		for entry in taken:
			taken_pickups.append(str(entry))
	unlocked_regions.clear()
	var unlocked: Variant = data.get("unlocked_regions", ["house_street"])
	if typeof(unlocked) == TYPE_ARRAY:
		for entry in unlocked:
			unlocked_regions.append(str(entry))
	if unlocked_regions.is_empty():
		unlocked_regions = ["house_street"]
	flags.clear()
	var saved_flags: Variant = data.get("flags", {})
	if typeof(saved_flags) == TYPE_DICTIONARY:
		flags = saved_flags.duplicate(true)
	wearing_layer = bool(data.get("wearing_layer", false))
	flashlight_on = bool(data.get("flashlight_on", false))
	flashlight_charge = float(data.get("flashlight_charge", 100.0))
	TimeOfDay.hours = float(data.get("time_of_day", 7.5))
	TimeOfDay.first_night_started = bool(data.get("first_night_started", false))
	dead = false
	needs_changed.emit()
	inventory_changed.emit()
