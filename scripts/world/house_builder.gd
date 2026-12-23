extends Node3D

const Graybox := preload("res://scripts/world/graybox.gd")

const WALL := Color(0.42, 0.41, 0.39)
const FLOOR := Color(0.28, 0.22, 0.18)
const CEILING := Color(0.33, 0.32, 0.3)
const TRIM := Color(0.22, 0.2, 0.18)
const FURN := Color(0.24, 0.2, 0.17)
const BED := Color(0.3, 0.28, 0.34)
const TILE := Color(0.45, 0.48, 0.5)

const X0 := -7.0
const X1 := 7.0
const Z0 := -5.0
const Z1 := 5.0
const H := 2.8
const T := 0.18


func _ready() -> void:
	_build_shell()
	_build_interior()
	_build_furniture()
	_build_front_door()
	_build_window_fill()


func _build_shell() -> void:
	Graybox.box(self, "Floor", Vector3(0, -0.08, 0), Vector3(14.2, 0.16, 10.2), FLOOR)
	Graybox.box(self, "Ceiling", Vector3(0, H + 0.08, 0), Vector3(14.2, 0.16, 10.2), CEILING)

	# Back wall z = Z0, windows in bedroom and bathroom.
	_wall_along_x(Z0, X0, X1, [
		{"kind": "window", "a": -5.4, "b": -3.8},
		{"kind": "window", "a": 3.8, "b": 5.4},
	])
	# Front wall z = Z1, front door in the hall and side windows.
	_wall_along_x(Z1, X0, X1, [
		{"kind": "window", "a": -5.2, "b": -3.6},
		{"kind": "door", "a": -0.6, "b": 0.6},
		{"kind": "window", "a": 3.6, "b": 5.2},
	])
	_wall_along_z(X0, Z0, Z1, [
		{"kind": "window", "a": -3.6, "b": -2.2},
	])
	_wall_along_z(X1, Z0, Z1, [
		{"kind": "window", "a": 2.4, "b": 3.8},
	])


func _build_interior() -> void:
	# Bedroom / bathroom split.
	_wall_along_z(0.0, Z0, -1.2, [])
	# Back rooms to hall.
	_wall_along_x(-1.2, X0, X1, [
		{"kind": "door", "a": -4.2, "b": -3.0},
		{"kind": "door", "a": 3.0, "b": 4.2},
	])
	# Hall to living / kitchen.
	_wall_along_x(1.2, X0, X1, [
		{"kind": "door", "a": -4.2, "b": -3.0},
		{"kind": "door", "a": 3.0, "b": 4.2},
	])
	# Living / kitchen split. Stop short of the front wall so the entry stays walkable.
	_wall_along_z(0.0, 1.2, 3.8, [
		{"kind": "door", "a": 2.6, "b": 3.8},
	])

	# Room labels, faint, so the graybox reads as rooms.
	_label("Bedroom", Vector3(-4.4, 2.35, -3.2))
	_label("Bathroom", Vector3(4.4, 2.35, -3.2))
	_label("Hall", Vector3(0, 2.35, 0))
	_label("Living Room", Vector3(-4.2, 2.35, 3.2))
	_label("Kitchen", Vector3(4.2, 2.35, 3.2))


func _build_furniture() -> void:
	Graybox.box(self, "Bed", Vector3(-5.3, 0.28, -3.4), Vector3(2.1, 0.45, 1.5), BED)
	Graybox.box(self, "Dresser", Vector3(-2.3, 0.45, -4.4), Vector3(1.3, 0.9, 0.5), FURN)
	Graybox.box(self, "Nightstand", Vector3(-6.3, 0.28, -2.3), Vector3(0.45, 0.5, 0.45), FURN)

	Graybox.box(self, "Tub", Vector3(5.4, 0.32, -3.8), Vector3(1.8, 0.55, 0.8), TILE)
	Graybox.box(self, "Sink", Vector3(2.0, 0.45, -4.4), Vector3(0.8, 0.85, 0.5), TILE)
	Graybox.box(self, "Toilet", Vector3(1.3, 0.28, -2.4), Vector3(0.45, 0.5, 0.6), TILE)

	Graybox.box(self, "Sofa", Vector3(-5.2, 0.35, 3.6), Vector3(2.2, 0.6, 0.85), Color(0.26, 0.3, 0.28))
	Graybox.box(self, "CoffeeTable", Vector3(-3.6, 0.22, 2.5), Vector3(1.1, 0.35, 0.6), FURN)
	Graybox.box(self, "Shelf", Vector3(-6.4, 0.8, 2.0), Vector3(0.4, 1.6, 1.2), FURN)

	Graybox.box(self, "Counter", Vector3(5.6, 0.5, 4.4), Vector3(2.2, 1.0, 0.7), Color(0.36, 0.34, 0.3))
	Graybox.box(self, "KitchenTable", Vector3(3.4, 0.4, 2.6), Vector3(1.4, 0.75, 0.9), FURN)
	Graybox.box(self, "Fridge", Vector3(6.3, 0.95, 2.0), Vector3(0.7, 1.9, 0.7), Color(0.5, 0.52, 0.54))

	Graybox.box(self, "HallTable", Vector3(5.6, 0.4, 0.0), Vector3(0.5, 0.8, 1.1), FURN)


func _build_front_door() -> void:
	var door := StaticBody3D.new()
	door.name = "FrontDoor"
	door.set_script(load("res://scripts/world/door.gd"))
	door.position = Vector3(0, 1.1, Z1)
	door.set("door_name", "Front Door")

	var mesh := MeshInstance3D.new()
	mesh.name = "Mesh"
	var box := BoxMesh.new()
	box.size = Vector3(1.15, 2.2, 0.08)
	mesh.mesh = box
	mesh.material_override = Graybox.material(Color(0.28, 0.18, 0.12))
	door.add_child(mesh)

	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(1.15, 2.2, 0.12)
	shape.shape = box_shape
	door.add_child(shape)

	add_child(door)


func _wall_along_x(z: float, x0: float, x1: float, openings: Array) -> void:
	_emit_wall_segments(true, z, x0, x1, openings)


func _wall_along_z(x: float, z0: float, z1: float, openings: Array) -> void:
	_emit_wall_segments(false, x, z0, z1, openings)


func _emit_wall_segments(along_x: bool, fixed: float, a0: float, a1: float, openings: Array) -> void:
	var cursor := a0
	var sorted := openings.duplicate()
	sorted.sort_custom(func(l, r): return float(l["a"]) < float(r["a"]))
	for opening in sorted:
		var oa := float(opening["a"])
		var ob := float(opening["b"])
		if oa > cursor:
			_solid_wall(along_x, fixed, cursor, oa)
		var kind := str(opening["kind"])
		if kind == "window":
			_window_wall(along_x, fixed, oa, ob)
		elif kind == "door":
			_door_lintel(along_x, fixed, oa, ob)
		cursor = ob
	if cursor < a1:
		_solid_wall(along_x, fixed, cursor, a1)


func _solid_wall(along_x: bool, fixed: float, a: float, b: float) -> void:
	var length := b - a
	if length <= 0.02:
		return
	var mid := (a + b) * 0.5
	if along_x:
		Graybox.box(self, "Wall", Vector3(mid, H * 0.5, fixed), Vector3(length, H, T), WALL)
	else:
		Graybox.box(self, "Wall", Vector3(fixed, H * 0.5, mid), Vector3(T, H, length), WALL)


func _window_wall(along_x: bool, fixed: float, a: float, b: float) -> void:
	var length := b - a
	var mid := (a + b) * 0.5
	var sill := 1.05
	var head := 2.15
	if along_x:
		Graybox.box(self, "Sill", Vector3(mid, sill * 0.5, fixed), Vector3(length, sill, T), WALL)
		Graybox.box(self, "Header", Vector3(mid, (head + H) * 0.5, fixed), Vector3(length, H - head, T), WALL)
	else:
		Graybox.box(self, "Sill", Vector3(fixed, sill * 0.5, mid), Vector3(T, sill, length), WALL)
		Graybox.box(self, "Header", Vector3(fixed, (head + H) * 0.5, mid), Vector3(T, H - head, length), WALL)


func _door_lintel(along_x: bool, fixed: float, a: float, b: float) -> void:
	var length := b - a
	var mid := (a + b) * 0.5
	var door_h := 2.2
	if along_x:
		Graybox.box(self, "Lintel", Vector3(mid, (door_h + H) * 0.5, fixed), Vector3(length, H - door_h, T), TRIM)
	else:
		Graybox.box(self, "Lintel", Vector3(fixed, (door_h + H) * 0.5, mid), Vector3(T, H - door_h, length), TRIM)


func _build_window_fill() -> void:
	# Dead house lights stay off. Windows still leak a little daylight.
	var spots := [
		Vector3(-4.6, 1.7, -4.6),
		Vector3(4.6, 1.7, -4.6),
		Vector3(-6.6, 1.7, -2.9),
		Vector3(-4.4, 1.7, 4.6),
		Vector3(4.4, 1.7, 4.6),
		Vector3(6.6, 1.7, 3.1),
	]
	for i in spots.size():
		var light := OmniLight3D.new()
		light.name = "WindowFill%d" % i
		light.position = spots[i]
		light.light_color = Color(0.78, 0.84, 0.95)
		light.light_energy = 0.55
		light.omni_range = 4.2
		light.shadow_enabled = false
		light.add_to_group("window_fill")
		add_child(light)


func _label(text: String, pos: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 42
	label.modulate = Color(0.75, 0.72, 0.64, 0.7)
	label.position = pos
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)
