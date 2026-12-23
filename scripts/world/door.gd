extends StaticBody3D

const LAYER_CLOSED := 5
const LAYER_OPEN := 4
const DOOR_WIDTH := 1.15
const OPEN_ANGLE := PI * 0.5

@export var door_name: String = "Door"
var is_open: bool = false
var _closed_xform: Transform3D
var _mesh: MeshInstance3D
var _shape: CollisionShape3D


func _ready() -> void:
	collision_layer = LAYER_CLOSED
	collision_mask = 0
	add_to_group("interactable")
	_closed_xform = transform
	_mesh = get_node_or_null("Mesh")
	_shape = get_node_or_null("Collision")
	_apply_open_state()


func get_prompt() -> String:
	return "E  Close %s" % door_name if is_open else "E  Open %s" % door_name


func interact(_player: Node) -> void:
	is_open = not is_open
	_apply_open_state()
	GameState.show_message("%s %s." % [door_name, "opened" if is_open else "closed"])


func _apply_open_state() -> void:
	transform = _closed_xform
	if is_open:
		# Swing inward around the hinge so the opening stays walkable and E can still reach the door.
		var hinge_local := Vector3(-DOOR_WIDTH * 0.5, 0.0, 0.0)
		var hinge := transform * hinge_local
		rotate_object_local(Vector3.UP, OPEN_ANGLE)
		var hinge_after := transform * hinge_local
		global_position += hinge - hinge_after
		# Keep the interact layer so E can still close the door.
		collision_layer = LAYER_OPEN
	else:
		collision_layer = LAYER_CLOSED
	if _shape:
		_shape.disabled = false
