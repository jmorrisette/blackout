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
	_assert_street_layout(world)
	_assert_need_bar_colors(world)
	await _assert_front_door_passage(world, player)
	await _assert_gate_stays_locked(world, player)
	await _assert_map_edges_hold(player)
	await _assert_need_bar_flash(world)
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
	gs.add_item("water_bottle", 3)
	gs.thirst = 30.0
	gs.use_item("water_bottle")
	_assert(int(gs.inventory.get("water_bottle", 0)) == 2, "drinking consumes one bottle from a stack")
	_assert(gs.thirst > 30.0, "one bottle still restores thirst")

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


func _assert_front_door_passage(world: Node, player: CharacterBody3D) -> void:
	var door: StaticBody3D = world.get_node("House/FrontDoor")
	_assert(door != null, "front door node")
	if door == null:
		return

	_assert(not bool(door.get("is_open")), "front door starts closed")
	_assert(_doorway_blocked(player), "closed front door blocks the doorway")

	door.interact(player)
	await physics_frame
	await physics_frame
	_assert(bool(door.get("is_open")), "front door opens")
	_assert(not _doorway_blocked(player), "open front door clears the doorway")
	_assert(int(door.collision_layer) == 4, "open front door stays interactable")

	player.global_position = Vector3(0.0, 0.05, 3.7)
	player.rotation.y = PI
	for _i in 70:
		player.velocity = Vector3(0.0, 0.0, 4.2)
		player.move_and_slide()
		await physics_frame
	_assert(player.global_position.z > 5.4, "player walks out through the open front door")

	for _i in 70:
		player.velocity = Vector3(0.0, 0.0, -4.2)
		player.move_and_slide()
		await physics_frame
	_assert(player.global_position.z < 4.4, "player walks back in through the open front door")

	door.interact(player)
	await physics_frame
	await physics_frame
	_assert(not bool(door.get("is_open")), "front door closes")
	_assert(_doorway_blocked(player), "closed front door blocks the doorway again")
	_assert(int(door.collision_layer) == 5, "closed front door blocks and stays interactable")

	door.interact(player)
	await physics_frame
	_assert(bool(door.get("is_open")), "front door toggles open again")
	door.interact(player)
	await physics_frame
	_assert(not bool(door.get("is_open")), "front door toggles closed again")


func _assert_street_layout(world: Node) -> void:
	_assert(world.get_node_or_null("House/Floor") != null, "starting house remains")
	for house_name in ["NeighborLeft", "NeighborRight", "AcrossLeft", "AcrossRight"]:
		_assert(world.get_node_or_null("Street/%s" % house_name) == null, "%s removed" % house_name)
	for wall_name in ["BoundWest", "BoundEast", "BoundSouth", "BoundNorth"]:
		_assert(world.get_node_or_null("Street/%s" % wall_name) != null, "%s edge wall exists" % wall_name)


func _assert_need_bar_colors(world: Node) -> void:
	var hud: CanvasLayer = world.get_node("HUD")
	var hunger := _bar_fill_color(hud.get_node("Root/Needs/Hunger/Bar"))
	var thirst := _bar_fill_color(hud.get_node("Root/Needs/Thirst/Bar"))
	var warmth := _bar_fill_color(hud.get_node("Root/Needs/Warmth/Bar"))
	var health := _bar_fill_color(hud.get_node("Root/Needs/Health/Bar"))
	_assert(hunger != thirst and hunger != warmth and hunger != health, "hunger bar color is distinct")
	_assert(thirst != warmth and thirst != health, "thirst bar color is distinct")
	_assert(warmth != health, "warmth bar color is distinct")


func _bar_fill_color(bar: ProgressBar) -> Color:
	var fill := bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill == null:
		return Color.BLACK
	return fill.bg_color


func _assert_need_bar_flash(world: Node) -> void:
	var hud: CanvasLayer = world.get_node("HUD")
	var thirst_bar: ProgressBar = hud.get_node("Root/Needs/Thirst/Bar")
	gs.thirst = 12.0
	gs.needs_changed.emit()
	var saw_flash := false
	for _i in 24:
		await process_frame
		if thirst_bar.modulate.a < 0.95:
			saw_flash = true
			break
	_assert(saw_flash, "thirst bar flashes below 20 percent")
	gs.thirst = 72.0
	gs.needs_changed.emit()
	await process_frame
	await process_frame
	_assert(thirst_bar.modulate.a > 0.99, "thirst bar stops flashing when restored")


func _assert_gate_stays_locked(world: Node, player: CharacterBody3D) -> void:
	var gate: StaticBody3D = world.get_node("Street/StreetGate")
	player.global_position = Vector3(19.0, 0.05, 11.2)
	player.velocity = Vector3.ZERO
	await physics_frame
	for _i in 80:
		player.velocity = Vector3(4.2, 0.0, 0.0)
		player.move_and_slide()
		await physics_frame
	_assert(player.global_position.x < 21.1, "locked gate blocks the road")
	_assert(player.global_position.y > -0.5, "player stays on the ground at the gate")
	gate.interact(player)
	_assert(bool(gs.flags.get("gate_inspected", false)), "gate inspect still reports locked")


func _assert_map_edges_hold(player: CharacterBody3D) -> void:
	var walks := [
		{"name": "west", "pos": Vector3(-18.0, 0.05, 8.0), "vel": Vector3(-6.6, 0.0, 0.0)},
		{"name": "east", "pos": Vector3(18.0, 0.05, 18.0), "vel": Vector3(6.6, 0.0, 0.0)},
		{"name": "far", "pos": Vector3(0.0, 0.05, 20.0), "vel": Vector3(0.0, 0.0, 6.6)},
		{"name": "back", "pos": Vector3(0.0, 0.05, -10.0), "vel": Vector3(0.0, 0.0, -6.6)},
	]
	for walk in walks:
		player.global_position = walk["pos"]
		player.velocity = Vector3.ZERO
		await physics_frame
		for _i in 160:
			player.velocity = walk["vel"]
			player.move_and_slide()
			await physics_frame
		_assert(player.global_position.y > -0.5, "player does not fall off the %s edge" % walk["name"])
		_assert(absf(player.global_position.x) < 28.0, "player stays inside the %s x bound" % walk["name"])
		_assert(player.global_position.z > -14.0 and player.global_position.z < 26.0, "player stays inside the %s z bound" % walk["name"])


func _doorway_blocked(player: CharacterBody3D) -> bool:
	var space := player.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(Vector3(0.0, 1.1, 3.5), Vector3(0.0, 1.1, 6.5))
	query.collision_mask = 1
	query.exclude = [player.get_rid()]
	var hit := space.intersect_ray(query)
	return not hit.is_empty()


func _assert(cond: bool, label: String) -> void:
	if cond:
		print("ok  ", label)
	else:
		_failures.append(label)
		print("bad ", label)
