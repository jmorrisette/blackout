extends StaticBody3D

@export var door_name: String = "Door"
var is_open: bool = false
var _closed_xform: Transform3D
var _mesh: MeshInstance3D
var _shape: CollisionShape3D


func _ready() -> void:
	collision_layer = 5
	collision_mask = 0
	add_to_group("interactable")
	_closed_xform = transform
	_mesh = get_node_or_null("Mesh")
	_shape = get_node_or_null("Collision")


func get_prompt() -> String:
	return "E  Close %s" % door_name if is_open else "E  Open %s" % door_name


func interact(_player: Node) -> void:
	is_open = not is_open
	if is_open:
		# Slide into the wall so the opening stays walkable.
		transform = _closed_xform
		translate_object_local(Vector3(1.15, 0.0, 0.0))
		if _shape:
			_shape.disabled = true
	else:
		transform = _closed_xform
		if _shape:
			_shape.disabled = false
	GameState.show_message("%s %s." % [door_name, "opened" if is_open else "closed"])
