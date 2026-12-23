extends CanvasLayer

const NEED_LOW := 20.0
const HUNGER_COLOR := Color(0.86, 0.50, 0.18)
const THIRST_COLOR := Color(0.22, 0.52, 0.88)
const WARMTH_COLOR := Color(0.88, 0.32, 0.22)
const HEALTH_COLOR := Color(0.30, 0.74, 0.40)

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
var _flash_t: float = 0.0
var _fills: Dictionary = {}


func _ready() -> void:
	GameState.needs_changed.connect(_refresh_needs)
	GameState.inventory_changed.connect(_refresh_inventory)
	GameState.message.connect(_on_message)
	TimeOfDay.time_changed.connect(_on_time)
	_style_need_bar(hunger_bar, HUNGER_COLOR)
	_style_need_bar(thirst_bar, THIRST_COLOR)
	_style_need_bar(warmth_bar, WARMTH_COLOR)
	_style_need_bar(health_bar, HEALTH_COLOR)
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
	_flash_t += delta
	_flash_need_bar(hunger_bar, GameState.hunger, HUNGER_COLOR)
	_flash_need_bar(thirst_bar, GameState.thirst, THIRST_COLOR)
	_flash_need_bar(warmth_bar, GameState.warmth, WARMTH_COLOR)
	_flash_need_bar(health_bar, GameState.health, HEALTH_COLOR)


func _style_need_bar(bar: ProgressBar, fill_color: Color) -> void:
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.10, 0.10, 0.11, 0.92)
	background.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", background)
	bar.add_theme_stylebox_override("fill", fill)
	_fills[bar] = fill


func _flash_need_bar(bar: ProgressBar, value: float, base: Color) -> void:
	var fill: StyleBoxFlat = _fills.get(bar)
	if fill == null:
		return
	if value < NEED_LOW:
		var pulse := 0.5 + 0.5 * sin(_flash_t * TAU * 2.2)
		fill.bg_color = base.lerp(Color(1.0, 1.0, 0.92), pulse)
		bar.modulate = Color(1.0, 1.0, 1.0, 0.4 + 0.6 * pulse)
	else:
		fill.bg_color = base
		bar.modulate = Color.WHITE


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
