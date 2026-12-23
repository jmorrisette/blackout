extends Node

signal time_changed(hours: float)

const DAY_LENGTH_SECONDS := 12.0 * 60.0
const START_HOURS := 7.5

var hours: float = START_HOURS
var first_night_started: bool = false
var bound: bool = false

var _sun: DirectionalLight3D
var _env: WorldEnvironment


func _ready() -> void:
	reset_clock()


func reset_clock() -> void:
	hours = START_HOURS
	first_night_started = false
	time_changed.emit(hours)


func bind_world(sun: DirectionalLight3D, env: WorldEnvironment) -> void:
	_sun = sun
	_env = env
	bound = true
	apply_lighting()


func unbind_world() -> void:
	_sun = null
	_env = null
	bound = false


func is_night() -> bool:
	return hours >= 19.0 or hours < 6.0


func clock_text() -> String:
	var h := int(hours) % 24
	var m := int((hours - floor(hours)) * 60.0)
	var suffix := "AM" if h < 12 else "PM"
	var display := h % 12
	if display == 0:
		display = 12
	return "%d:%02d %s" % [display, m, suffix]


func _process(delta: float) -> void:
	if not GameState.playing or GameState.paused or GameState.dead:
		if bound:
			apply_lighting()
		return
	hours += delta * (24.0 / DAY_LENGTH_SECONDS)
	if hours >= 24.0:
		hours -= 24.0
	if is_night():
		first_night_started = true
	time_changed.emit(hours)
	apply_lighting()
	GameState.apply_need_tick(delta, is_night())


func apply_lighting() -> void:
	if _sun == null or _env == null or _env.environment == null:
		return

	var sun_angle := _sun_elevation()
	_sun.rotation_degrees = Vector3(-sun_angle, 35.0, 0.0)

	var day_factor := clampf((sun_angle + 6.0) / 50.0, 0.0, 1.0)
	if is_night():
		day_factor = 0.0
	elif hours < 7.0:
		day_factor *= clampf((hours - 5.5) / 1.5, 0.15, 1.0)
	elif hours > 17.5:
		day_factor *= clampf((19.0 - hours) / 1.5, 0.05, 1.0)

	_sun.light_energy = lerpf(0.0, 1.15, day_factor)
	_sun.light_color = Color(1.0, 0.93, 0.82).lerp(Color(0.55, 0.62, 0.85), 1.0 - day_factor)
	_sun.shadow_enabled = day_factor > 0.02

	var env := _env.environment
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	if is_night():
		env.background_color = Color(0.01, 0.012, 0.02)
		env.ambient_light_color = Color(0.04, 0.05, 0.08)
		env.ambient_light_energy = 0.045
		env.fog_enabled = true
		env.fog_light_color = Color(0.02, 0.025, 0.04)
		env.fog_density = 0.035
	else:
		env.background_color = Color(0.42, 0.52, 0.62).lerp(Color(0.08, 0.09, 0.12), 1.0 - day_factor)
		env.ambient_light_color = Color(0.55, 0.58, 0.62)
		# Keep ambient low so rooms stay dim; window sun does the indoor work.
		env.ambient_light_energy = lerpf(0.08, 0.2, day_factor)
		env.fog_enabled = true
		env.fog_light_color = env.background_color
		env.fog_density = 0.008
	_update_window_fill(day_factor)


func _update_window_fill(day_factor: float) -> void:
	var tree := get_tree()
	if tree == null:
		return
	var energy := 0.04 if is_night() else lerpf(0.12, 0.7, day_factor)
	for light in tree.get_nodes_in_group("window_fill"):
		if light is OmniLight3D:
			light.light_energy = energy


func _sun_elevation() -> float:
	# 6:00 sunrise, 12:00 noon, 18:00 sunset.
	var t := (hours - 6.0) / 12.0
	return sin(clampf(t, 0.0, 1.0) * PI) * 62.0
