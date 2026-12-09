extends Node
## Player settings + input bindings (autoload "Settings").
##
## Input actions are registered here in code so the whole control scheme lives
## in one readable place. Settings are saved to user://settings.cfg.

signal changed

const SAVE_PATH := "user://settings.cfg"

var mouse_sensitivity := 0.22  ## Degrees of camera turn per pixel of mouse movement.
var invert_y := false
var fov := 72.0
var fullscreen := false
var show_fps := false
var master_volume := 1.0
var music_volume := 0.7
var effects_volume := 1.0
var voice_volume := 0.8
var footstep_volume := 0.6  ## Your own footsteps (part of sound effects).
var ui_scale := 1.0        ## Makes all text and menus bigger or smaller.
var toggle_run := false    ## Tap Shift to start/stop running instead of holding it.
var custom_keys: Dictionary = {}  ## action -> physical keycode the player chose
var shadow_quality := 2    ## 0 low, 1 medium, 2 high (shadow map size and softness)
var first_person := true   ## Look through your own eyes (V or scroll to switch).

const SAVED := ["mouse_sensitivity", "invert_y", "fov", "fullscreen", "show_fps", "master_volume",
	"music_volume", "effects_volume", "voice_volume", "footstep_volume", "ui_scale", "toggle_run", "custom_keys", "shadow_quality",
	"first_person"]
## Per shadow quality: [sun shadow map size, sun softness filter, lamp softness filter].
const SHADOW_LEVELS := [[2048, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW],
	[4096, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_LOW],
	[8192, RenderingServer.SHADOW_QUALITY_SOFT_HIGH, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM]]
## Actions the player can rebind, with friendly names (in the order shown).
const REBINDABLE := [["move_forward", "Walk forward"], ["move_back", "Walk back"], ["move_left", "Walk left"],
	["move_right", "Walk right"], ["jump", "Jump"], ["sprint", "Run"], ["interact", "Interact"],
	["use_item", "Use held item"], ["pocket", "Put in bag"], ["bag", "Open bag"], ["rotate_item", "Turn held item"],
	["tilt_item", "Tip held item"], ["pack_up", "Pack up furniture"], ["time_warp", "Fast-forward time"],
	["toggle_view", "First / third person"]]

var _default_keys: Dictionary = {}  ## action -> [physical keycodes] as registered


func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_inputs()
	_make_buses()


## Sound is split into "Music" and "Effects" so each can have its own volume.
func _make_buses() -> void:
	for bus_name in ["Music", "Effects", "Voices"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus_name)
			AudioServer.set_bus_send(i, "Master")
	if AudioServer.get_bus_index("Footsteps") == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Footsteps")
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Effects")


func _ready() -> void:
	load_settings()
	apply()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		set_value("fullscreen", not fullscreen)
	elif event.is_action_pressed("toggle_fps"):
		set_value("show_fps", not show_fps)


## Change one setting by name, apply it, save it and notify listeners.
func set_value(key: String, value: Variant) -> void:
	set(key, value)
	apply()
	save_settings()
	changed.emit()


func apply() -> void:
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(mode)
	for bus in [["Master", master_volume], ["Music", music_volume], ["Effects", effects_volume], ["Voices", voice_volume], ["Footsteps", footstep_volume]]:
		var i := AudioServer.get_bus_index(bus[0])
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(float(bus[1]), 0.0001)))
			AudioServer.set_bus_mute(i, float(bus[1]) <= 0.001)
	if is_inside_tree():
		get_tree().root.content_scale_factor = ui_scale
	var sh: Array = SHADOW_LEVELS[clampi(shadow_quality, 0, SHADOW_LEVELS.size() - 1)]
	RenderingServer.directional_shadow_atlas_set_size(int(sh[0]), true)
	RenderingServer.directional_soft_shadow_filter_set_quality(sh[1])
	RenderingServer.positional_soft_shadow_filter_set_quality(sh[2])
	_apply_keys()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for key in SAVED:
		cfg.set_value("settings", key, get(key))
	cfg.save(SAVE_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for key in SAVED:
		set(key, cfg.get_value("settings", key, get(key)))


# --- Key rebinding ------------------------------------------------------------------

## Bind an action to a new key (replacing its keyboard keys; gamepad stays).
func rebind(action: String, physical_keycode: int) -> void:
	custom_keys[action] = physical_keycode
	_apply_keys()
	save_settings()
	changed.emit()


func reset_keys() -> void:
	custom_keys.clear()
	_apply_keys()
	save_settings()
	changed.emit()


func key_name(action: String) -> String:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			var k := (e as InputEventKey).physical_keycode
			return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(k)) if DisplayServer.get_name() != "headless" else OS.get_keycode_string(k)
	return "(none)"


func _apply_keys() -> void:
	for pair in REBINDABLE:
		var action: String = pair[0]
		if not InputMap.has_action(action):
			continue
		for e in InputMap.action_get_events(action):
			if e is InputEventKey:
				InputMap.action_erase_event(action, e)
		var keys: Array = [custom_keys[action]] if custom_keys.has(action) else _default_keys.get(action, [])
		for k in keys:
			var ev := InputEventKey.new()
			ev.physical_keycode = int(k)
			InputMap.action_add_event(action, ev)


# --- Input map -------------------------------------------------------------

func _register_inputs() -> void:
	_action("move_forward", [KEY_W, KEY_UP], [], [[JOY_AXIS_LEFT_Y, -1.0]])
	_action("move_back", [KEY_S, KEY_DOWN], [], [[JOY_AXIS_LEFT_Y, 1.0]])
	_action("move_left", [KEY_A, KEY_LEFT], [], [[JOY_AXIS_LEFT_X, -1.0]])
	_action("move_right", [KEY_D, KEY_RIGHT], [], [[JOY_AXIS_LEFT_X, 1.0]])
	_action("look_left", [], [], [[JOY_AXIS_RIGHT_X, -1.0]])
	_action("look_right", [], [], [[JOY_AXIS_RIGHT_X, 1.0]])
	_action("look_up", [], [], [[JOY_AXIS_RIGHT_Y, -1.0]])
	_action("look_down", [], [], [[JOY_AXIS_RIGHT_Y, 1.0]])
	_action("jump", [KEY_SPACE], [JOY_BUTTON_A])
	_action("sprint", [KEY_SHIFT], [JOY_BUTTON_LEFT_STICK])
	_action("interact", [KEY_E], [JOY_BUTTON_X])
	_action("throw", [], [JOY_BUTTON_RIGHT_SHOULDER], [], [MOUSE_BUTTON_LEFT])
	_action("place_item", [], [JOY_BUTTON_LEFT_SHOULDER], [], [MOUSE_BUTTON_RIGHT])
	_action("rotate_item", [KEY_R], [JOY_BUTTON_DPAD_RIGHT])
	_action("tilt_item", [KEY_G], [JOY_BUTTON_DPAD_UP])
	_action("use_item", [KEY_F], [JOY_BUTTON_Y])
	_action("pause", [KEY_ESCAPE], [JOY_BUTTON_START])
	_action("time_warp", [KEY_T], [JOY_BUTTON_BACK])
	_action("pocket", [KEY_Q], [JOY_BUTTON_B])
	_action("bag", [KEY_I, KEY_TAB], [JOY_BUTTON_DPAD_DOWN])
	_action("pack_up", [KEY_X], [JOY_BUTTON_DPAD_LEFT])
	_action("toggle_fullscreen", [KEY_F11])
	_action("toggle_fps", [KEY_F3])
	_action("toggle_view", [KEY_V], [JOY_BUTTON_RIGHT_STICK])


func _action(action_name: StringName, keys: Array = [], joy_buttons: Array = [], joy_axes: Array = [], mouse_buttons: Array = []) -> void:
	if InputMap.has_action(action_name):
		return  # Respect bindings already defined in Project Settings.
	InputMap.add_action(action_name, 0.25)
	_default_keys[action_name] = keys.duplicate()
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action_name, e)
	for b in joy_buttons:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		InputMap.action_add_event(action_name, e)
	for a in joy_axes:
		var e := InputEventJoypadMotion.new()
		e.axis = a[0]
		e.axis_value = a[1]
		InputMap.action_add_event(action_name, e)
	for m in mouse_buttons:
		var e := InputEventMouseButton.new()
		e.button_index = m
		InputMap.action_add_event(action_name, e)
