extends CharacterBody3D

const WALK_SPEED := 4.2
const SPRINT_SPEED := 6.6
const CROUCH_SPEED := 2.1
const MOUSE_SENS := 0.0022
const STAND_HEIGHT := 1.7
const CROUCH_HEIGHT := 1.15
const STAND_CAM := 1.55
const CROUCH_CAM := 0.95

@onready var camera: Camera3D = $Camera3D
@onready var collision: CollisionShape3D = $CollisionShape3D
@onready var interact_ray: RayCast3D = $Camera3D/InteractRay
@onready var flashlight: SpotLight3D = $Camera3D/Flashlight

var pitch: float = 0.0
var crouching: bool = false
var current_target: Node = null


func _ready() -> void:
	add_to_group("player")
	floor_snap_length = 0.2
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_apply_saved_pose()
	_ensure_capsule(STAND_HEIGHT)


func _apply_saved_pose() -> void:
	global_position = GameState.spawn_position
	rotation.y = GameState.spawn_yaw
	pitch = GameState.spawn_pitch
	camera.rotation.x = pitch


func _ensure_capsule(height: float) -> void:
	var capsule := collision.shape as CapsuleShape3D
	if capsule == null:
		capsule = CapsuleShape3D.new()
		collision.shape = capsule
	capsule.radius = 0.32
	capsule.height = height
	collision.position.y = height * 0.5


func _unhandled_input(event: InputEvent) -> void:
	if GameState.paused or GameState.dead or GameState.inventory_open:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENS)
		pitch = clampf(pitch - event.relative.y * MOUSE_SENS, deg_to_rad(-85), deg_to_rad(85))
		camera.rotation.x = pitch
	if event.is_action_pressed("interact"):
		_try_interact()
	if event.is_action_pressed("flashlight"):
		if GameState.has_item("flashlight"):
			GameState.show_message(GameState.use_item("flashlight"))
		else:
			GameState.show_message("You have no light.")
	for i in range(1, 6):
		if event.is_action_pressed("hotbar_%d" % i):
			_use_hotbar(i - 1)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = 0.0

	var locked := GameState.paused or GameState.dead or GameState.inventory_open
	var input_dir := Vector2.ZERO
	if not locked:
		input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		_update_crouch()

	var speed := WALK_SPEED
	if crouching:
		speed = CROUCH_SPEED
	elif Input.is_action_pressed("sprint") and not locked:
		speed = SPRINT_SPEED

	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction != Vector3.ZERO and not locked:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)

	move_and_slide()
	_update_target()
	_update_flashlight()


func _update_crouch() -> void:
	var want := Input.is_action_pressed("crouch")
	if want == crouching:
		return
	if not want and _ceiling_blocked():
		return
	crouching = want
	_ensure_capsule(CROUCH_HEIGHT if crouching else STAND_HEIGHT)
	camera.position.y = CROUCH_CAM if crouching else STAND_CAM


func _ceiling_blocked() -> bool:
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(0, CROUCH_HEIGHT, 0)
	var to := global_position + Vector3(0, STAND_HEIGHT + 0.1, 0)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	var hit := space.intersect_ray(query)
	return not hit.is_empty()


func _update_target() -> void:
	current_target = null
	if interact_ray.is_colliding():
		var collider := interact_ray.get_collider()
		if collider and collider.has_method("get_prompt"):
			current_target = collider
		elif collider and collider.get_parent() and collider.get_parent().has_method("get_prompt"):
			current_target = collider.get_parent()


func _try_interact() -> void:
	if current_target and current_target.has_method("interact"):
		current_target.interact(self)


func get_prompt() -> String:
	if current_target and current_target.has_method("get_prompt"):
		return str(current_target.get_prompt())
	return ""


func _use_hotbar(index: int) -> void:
	var ids := GameState.inventory_ids()
	if index < 0 or index >= ids.size():
		return
	GameState.show_message(GameState.use_item(ids[index]))


func _update_flashlight() -> void:
	var lit := GameState.flashlight_on and GameState.has_item("flashlight") and GameState.flashlight_charge > 0.0
	flashlight.visible = lit
	flashlight.light_energy = 6.5 if lit else 0.0


func capture_camera() -> void:
	if not GameState.paused and not GameState.inventory_open and not GameState.dead:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
