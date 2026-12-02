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


func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_inputs()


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
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for key in ["mouse_sensitivity", "invert_y", "fov", "fullscreen", "show_fps"]:
		cfg.set_value("settings", key, get(key))
	cfg.save(SAVE_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for key in ["mouse_sensitivity", "invert_y", "fov", "fullscreen", "show_fps"]:
		set(key, cfg.get_value("settings", key, get(key)))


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
	_action("toggle_fullscreen", [KEY_F11])
	_action("toggle_fps", [KEY_F3])


func _action(action_name: StringName, keys: Array = [], joy_buttons: Array = [], joy_axes: Array = [], mouse_buttons: Array = []) -> void:
	if InputMap.has_action(action_name):
		return  # Respect bindings already defined in Project Settings.
	InputMap.add_action(action_name, 0.25)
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
