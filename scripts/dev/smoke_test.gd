extends SceneTree

var _failures: PackedStringArray = []
var gs: Node
var saves: Node
var clock: Node


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("Blackout smoke test starting")
	gs = root.get_node("GameState")
	saves = root.get_node("SaveSystem")
	clock = root.get_node("TimeOfDay")
	_assert(ProjectSettings.get_setting("application/config/name") == "Blackout", "project name")

	var err := change_scene_to_file("res://scenes/main.tscn")
	_assert(err == OK, "load title scene")
	await process_frame
	await process_frame
	_assert(current_scene != null, "title scene instanced")

	gs.reset_new_game()
	clock.reset_clock()
	err = change_scene_to_file("res://scenes/world/world.tscn")
	_assert(err == OK, "load world scene")
	await process_frame
	await process_frame
	await physics_frame
	await physics_frame
	await physics_frame

	var world := current_scene
	_assert(world != null, "world exists")
	var player: CharacterBody3D = world.get_node_or_null("Player")
	_assert(player != null, "player exists")
	_assert(world.get_node_or_null("House") != null, "house exists")
	_assert(world.get_node_or_null("Street") != null, "street exists")
	_assert(world.get_node_or_null("Street/StreetGate") != null, "closed gate exists")
	_assert(world.get_node_or_null("House/FrontDoor") != null, "front door exists")
	_assert(world.get_node("Pickups").get_child_count() >= 5, "pickups spawned")
	_assert(player.global_position.y > -0.5, "player did not fall through the floor")
	_assert(world.get_node("House").get_child_count() > 10, "house graybox built")

	var flashlight_pickup: Node = null
	for child in world.get_node("Pickups").get_children():
		if str(child.get("pickup_id")) == "pickup_flashlight_bedroom":
			flashlight_pickup = child
			break
	_assert(flashlight_pickup != null, "flashlight pickup present")
	if flashlight_pickup and flashlight_pickup.has_method("interact"):
		flashlight_pickup.interact(player)
	_assert(gs.has_item("flashlight"), "flashlight taken")

	gs.add_item("canned_food")
	gs.add_item("water_bottle")
	gs.hunger = 40.0
	gs.use_item("canned_food")
	_assert(gs.hunger > 40.0, "food restores hunger")
	gs.thirst = 40.0
	gs.use_item("water_bottle")
	_assert(gs.thirst > 40.0, "water restores thirst")

	clock.hours = 21.0
	clock.apply_lighting()
	_assert(clock.is_night(), "night flag")
	gs.use_item("flashlight")
	_assert(gs.flashlight_on, "flashlight toggles on")

	var saved: bool = saves.save_game(player, player.get_node_or_null("Camera3D"))
	_assert(saved, "save writes")
	var saved_hour: float = clock.hours
	var saved_hunger: float = gs.hunger
	gs.reset_new_game()
	clock.reset_clock()
	_assert(saves.load_game(), "load reads")
	_assert(is_equal_approx(clock.hours, saved_hour), "time restored")
	_assert(is_equal_approx(gs.hunger, saved_hunger), "hunger restored")
	_assert(gs.has_item("flashlight"), "inventory restored")
	_assert(gs.is_pickup_taken("pickup_flashlight_bedroom"), "taken pickup restored")

	if _failures.is_empty():
		print("Blackout smoke test passed")
		quit(0)
	else:
		for failure in _failures:
			push_error("FAIL: %s" % failure)
			print("FAIL: %s" % failure)
		quit(1)


func _assert(cond: bool, label: String) -> void:
	if cond:
		print("ok  ", label)
	else:
		_failures.append(label)
		print("bad ", label)
