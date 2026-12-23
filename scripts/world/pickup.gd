extends Area3D

const Graybox := preload("res://scripts/world/graybox.gd")

@export var pickup_id: String = ""
@export var item_id: String = ""

var _taken: bool = false


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	monitoring = false
	monitorable = true
	add_to_group("interactable")
	if GameState.is_pickup_taken(pickup_id):
		_disable()
		return
	_build_visual()


func _build_visual() -> void:
	var color := Color(0.75, 0.75, 0.7)
	match item_id:
		"water_bottle":
			color = Color(0.35, 0.55, 0.85)
		"canned_food":
			color = Color(0.7, 0.35, 0.22)
		"flashlight":
			color = Color(0.85, 0.78, 0.3)
		"spare_battery":
			color = Color(0.3, 0.7, 0.4)
		"warm_layer":
			color = Color(0.55, 0.32, 0.28)

	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.22, 0.18, 0.22)
	mesh_instance.mesh = mesh
	mesh_instance.material_override = Graybox.material(color, 0.55)
	add_child(mesh_instance)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.4, 0.35, 0.4)
	shape.shape = box
	add_child(shape)

	var label := Label3D.new()
	label.text = GameState.item_name(item_id)
	label.font_size = 28
	label.modulate = Color(0.92, 0.9, 0.82)
	label.position = Vector3(0, 0.28, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = false
	add_child(label)


func get_prompt() -> String:
	if _taken:
		return ""
	return "E  Take %s" % GameState.item_name(item_id)


func interact(_player: Node) -> void:
	if _taken:
		return
	_taken = true
	GameState.add_item(item_id)
	GameState.mark_pickup_taken(pickup_id)
	GameState.show_message("Picked up %s." % GameState.item_name(item_id))
	_disable()


func _disable() -> void:
	_taken = true
	visible = false
	collision_layer = 0
	monitorable = false
