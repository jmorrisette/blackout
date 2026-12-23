extends CanvasLayer

@onready var hunger_bar: ProgressBar = $Root/Needs/Hunger/Bar
@onready var thirst_bar: ProgressBar = $Root/Needs/Thirst/Bar
@onready var warmth_bar: ProgressBar = $Root/Needs/Warmth/Bar
@onready var health_bar: ProgressBar = $Root/Needs/Health/Bar
@onready var prompt: Label = $Root/Prompt
@onready var clock: Label = $Root/Clock
@onready var toast: Label = $Root/Toast
@onready var inventory_list: Label = $Root/InvPreview
@onready var light_label: Label = $Root/Light

var player: Node = null
var _toast_left: float = 0.0


func _ready() -> void:
	GameState.needs_changed.connect(_refresh_needs)
	GameState.inventory_changed.connect(_refresh_inventory)
	GameState.message.connect(_on_message)
	TimeOfDay.time_changed.connect(_on_time)
	_refresh_needs()
	_refresh_inventory()
	_on_time(TimeOfDay.hours)
	toast.text = ""


func bind_player(p: Node) -> void:
	player = p


func _process(delta: float) -> void:
	if player and player.has_method("get_prompt"):
		prompt.text = player.get_prompt()
	else:
		prompt.text = ""
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0:
			toast.text = ""
	_refresh_light()
	_on_time(TimeOfDay.hours)


func _refresh_needs() -> void:
	hunger_bar.value = GameState.hunger
	thirst_bar.value = GameState.thirst
	warmth_bar.value = GameState.warmth
	health_bar.value = GameState.health


func _refresh_inventory() -> void:
	var lines: PackedStringArray = []
	var ids := GameState.inventory_ids()
	if ids.is_empty():
		inventory_list.text = "Pack empty"
		return
	for i in ids.size():
		var item_id := ids[i]
		var extra := ""
		if item_id == "flashlight" and GameState.flashlight_on:
			extra = " (on)"
		if item_id == "warm_layer" and GameState.wearing_layer:
			extra = " (worn)"
		lines.append("%d  %s x%d%s" % [i + 1, GameState.item_name(item_id), int(GameState.inventory[item_id]), extra])
	inventory_list.text = "\n".join(lines)


func _refresh_light() -> void:
	if GameState.has_item("flashlight"):
		var state := "on" if GameState.flashlight_on else "off"
		light_label.text = "Flashlight %s  %d%%" % [state, int(GameState.flashlight_charge)]
	else:
		light_label.text = ""


func _on_time(_hours: float) -> void:
	var night := "Night" if TimeOfDay.is_night() else "Day"
	var place := "Indoors" if GameState.indoors else "Outside"
	clock.text = "%s   %s   %s" % [TimeOfDay.clock_text(), night, place]


func _on_message(text: String) -> void:
	toast.text = text
	_toast_left = 3.2
