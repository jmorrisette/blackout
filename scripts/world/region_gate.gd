extends StaticBody3D

func _ready() -> void:
	collision_layer = 5
	collision_mask = 0
	add_to_group("interactable")


func get_prompt() -> String:
	return "E  Inspect the gate"


func interact(_player: Node) -> void:
	GameState.show_message("The gate is locked. The road past it is blocked.")
	GameState.flags["gate_inspected"] = true
