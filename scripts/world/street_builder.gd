extends Node3D

const Graybox := preload("res://scripts/world/graybox.gd")

const GRASS := Color(0.16, 0.2, 0.14)
const ASPHALT := Color(0.14, 0.14, 0.15)
const WALK := Color(0.32, 0.32, 0.31)
const FENCE := Color(0.2, 0.18, 0.15)
const RUBBLE := Color(0.25, 0.23, 0.2)


func _ready() -> void:
	_ground()
	_road()
	_yards()
	_bounds()
	_gate()
	_edge_walls()


func _ground() -> void:
	Graybox.box(self, "Ground", Vector3(0, -0.12, 6), Vector3(56, 0.16, 40), GRASS)


func _road() -> void:
	Graybox.box(self, "Road", Vector3(0, -0.02, 11.2), Vector3(42, 0.06, 5.2), ASPHALT)
	Graybox.box(self, "SidewalkNear", Vector3(0, 0.0, 6.6), Vector3(42, 0.08, 2.0), WALK)
	Graybox.box(self, "SidewalkFar", Vector3(0, 0.0, 15.8), Vector3(42, 0.08, 2.0), WALK)
	Graybox.box(self, "Driveway", Vector3(0, 0.0, 5.6), Vector3(2.4, 0.07, 1.6), WALK)


func _yards() -> void:
	Graybox.box(self, "HedgeLeft", Vector3(-8.6, 0.45, 6.4), Vector3(0.4, 0.9, 2.2), Color(0.12, 0.18, 0.1))
	Graybox.box(self, "HedgeRight", Vector3(8.6, 0.45, 6.4), Vector3(0.4, 0.9, 2.2), Color(0.12, 0.18, 0.1))
	Graybox.box(self, "YardShed", Vector3(-12.5, 1.0, 2.0), Vector3(2.4, 2.0, 2.2), Color(0.28, 0.22, 0.16))
	Graybox.box(self, "DeadTree", Vector3(11.5, 1.6, 3.2), Vector3(0.35, 3.2, 0.35), Color(0.18, 0.14, 0.1))
	Graybox.box(self, "BackFence", Vector3(0, 0.7, -8.2), Vector3(28, 1.4, 0.16), FENCE)


func _bounds() -> void:
	Graybox.box(self, "WestBlock", Vector3(-22.5, 1.2, 11.2), Vector3(1.2, 2.4, 8.0), RUBBLE)
	Graybox.box(self, "WestFence", Vector3(-21.6, 0.8, 4.0), Vector3(0.18, 1.6, 18.0), FENCE)
	Graybox.box(self, "EastFenceA", Vector3(21.6, 0.8, 2.0), Vector3(0.18, 1.6, 14.0), FENCE)
	Graybox.box(self, "FarFence", Vector3(0, 0.8, 23.6), Vector3(44, 1.6, 0.18), FENCE)
	Graybox.box(self, "DarkMass", Vector3(28, 2.0, 11.2), Vector3(8, 4.0, 18), Color(0.05, 0.05, 0.06))


func _gate() -> void:
	var gate := StaticBody3D.new()
	gate.name = "StreetGate"
	gate.set_script(load("res://scripts/world/region_gate.gd"))
	gate.position = Vector3(21.2, 1.15, 11.2)

	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.2, 2.3, 5.4)
	mesh.mesh = box
	mesh.material_override = Graybox.material(Color(0.52, 0.44, 0.3))
	gate.add_child(mesh)

	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(0.28, 2.3, 5.4)
	shape.shape = box_shape
	gate.add_child(shape)

	var label := Label3D.new()
	label.text = "Locked Gate"
	label.font_size = 36
	label.modulate = Color(0.85, 0.8, 0.65)
	label.position = Vector3(-0.4, 1.5, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	gate.add_child(label)

	add_child(gate)

	Graybox.box(self, "GatePostL", Vector3(21.2, 1.2, 8.3), Vector3(0.3, 2.4, 0.3), FENCE)
	Graybox.box(self, "GatePostR", Vector3(21.2, 1.2, 14.1), Vector3(0.3, 2.4, 0.3), FENCE)
	Graybox.box(self, "Rubble", Vector3(19.4, 0.35, 12.6), Vector3(1.4, 0.7, 1.1), RUBBLE)


func _edge_walls() -> void:
	# Ground spans x -28..28 and z -14..26. Invisible walls sit just inside that lip
	# so the player cannot walk off while the street is redesigned.
	_invisible_wall("BoundWest", Vector3(-27.4, 4.0, 6.0), Vector3(1.2, 10.0, 42.0))
	_invisible_wall("BoundEast", Vector3(27.4, 4.0, 6.0), Vector3(1.2, 10.0, 42.0))
	_invisible_wall("BoundSouth", Vector3(0.0, 4.0, -13.4), Vector3(56.0, 10.0, 1.2))
	_invisible_wall("BoundNorth", Vector3(0.0, 4.0, 25.4), Vector3(56.0, 10.0, 1.2))


func _invisible_wall(node_name: String, center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	body.add_child(shape)
	add_child(body)
