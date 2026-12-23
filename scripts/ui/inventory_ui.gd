extends CanvasLayer

@onready var list: ItemList = $Root/Panel/VBox/List
@onready var detail: Label = $Root/Panel/VBox/Detail

var _ids: Array[String] = []
var _last_use_frame: int = -1


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.inventory_changed.connect(_rebuild)
	$Root/Panel/VBox/Buttons/Use.pressed.connect(_on_use)
	$Root/Panel/VBox/Buttons/Close.pressed.connect(close_inventory)
	list.item_selected.connect(_on_selected)


func toggle_inventory() -> void:
	if visible:
		close_inventory()
	else:
		open_inventory()


func open_inventory() -> void:
	visible = true
	GameState.inventory_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_rebuild()


func close_inventory() -> void:
	visible = false
	GameState.inventory_open = false
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_method("capture_camera"):
		player.capture_camera()


func _rebuild() -> void:
	if not visible:
		return
	list.clear()
	_ids = GameState.inventory_ids()
	for item_id in _ids:
		var extra := ""
		if item_id == "flashlight":
			extra = "  [%s, %d%%]" % ["on" if GameState.flashlight_on else "off", int(GameState.flashlight_charge)]
		if item_id == "warm_layer" and GameState.wearing_layer:
			extra = "  [worn]"
		list.add_item("%s x%d%s" % [GameState.item_name(item_id), int(GameState.inventory[item_id]), extra])
	if _ids.is_empty():
		detail.text = "Nothing carried."
	elif list.get_selected_items().is_empty():
		list.select(0)
		_on_selected(0)


func _on_selected(index: int) -> void:
	if index < 0 or index >= _ids.size():
		return
	var item_id := _ids[index]
	var def := GameState.item_def(item_id)
	detail.text = "%s\nUse: %s" % [GameState.item_name(item_id), str(def.get("use", "none"))]


func _on_use() -> void:
	var frame := Engine.get_process_frames()
	if frame == _last_use_frame:
		return
	_last_use_frame = frame
	var selected := list.get_selected_items()
	if selected.is_empty():
		return
	var index := selected[0]
	if index < 0 or index >= _ids.size():
		return
	GameState.show_message(GameState.use_item(_ids[index]))
	_rebuild()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("use_item"):
		_on_use()
		get_viewport().set_input_as_handled()
