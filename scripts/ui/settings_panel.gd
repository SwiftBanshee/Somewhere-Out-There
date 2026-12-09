class_name SettingsPanel
extends ScrollContainer
## Settings controls, shared by the main menu and the pause menu: sound,
## controls, display & accessibility, and key rebinding.

var _list: VBoxContainer
var _waiting := ""          ## action waiting for a new key
var _key_buttons: Dictionary = {}


func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	custom_minimum_size.y = 380
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 12)
	add_child(_list)
	_heading("DISPLAY & ACCESSIBILITY")
	_choice("Shadows", ["Low (fastest)", "Medium", "High (smoothest)"], "shadow_quality")
	_check("Fullscreen  (F11)", "fullscreen")
	_slider("Text and menu size", 0.8, 1.6, 0.05, "ui_scale")
	_slider("Field of view", 55.0, 100.0, 1.0, "fov")
	_check("Show FPS  (F3)", "show_fps")
	_heading("SOUND")
	_slider("Master volume", 0.0, 1.0, 0.05, "master_volume")
	_slider("Music", 0.0, 1.0, 0.05, "music_volume")
	_slider("Sound effects", 0.0, 1.0, 0.05, "effects_volume")
	_slider("Voices", 0.0, 1.0, 0.05, "voice_volume")
	_slider("Footsteps", 0.0, 1.0, 0.05, "footstep_volume")
	_heading("CONTROLS")
	_slider("Mouse sensitivity", 0.05, 0.8, 0.01, "mouse_sensitivity")
	_check("Invert camera up/down", "invert_y")
	_check("Tap to run (instead of holding)", "toggle_run")
	_check("First person view (V to switch)", "first_person")
	_heading("KEYS  (click, then press the new key)")
	for pair in Settings.REBINDABLE:
		_key_row(pair[0], pair[1])
	var reset := Button.new()
	reset.text = "Reset keys to defaults"
	reset.custom_minimum_size = Vector2(260, 40)
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	reset.pressed.connect(func() -> void:
		Settings.reset_keys()
		_refresh_keys())
	_list.add_child(reset)


func _heading(text: String) -> void:
	_list.add_child(UITheme.make_label(text, 20, true))


func _slider(label: String, lo: float, hi: float, step: float, key: String) -> void:
	var row := HBoxContainer.new()
	var l := UITheme.make_label(label, 19)
	l.custom_minimum_size.x = 240
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = Settings.get(key)
	s.custom_minimum_size.x = 240
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var value_label := UITheme.make_label(str(snappedf(s.value, step)), 18)
	value_label.custom_minimum_size.x = 60
	# Text size applies when you let go of the slider (so the menu doesn't
	# resize under your mouse); everything else applies straight away.
	var dragging := [false]
	s.drag_started.connect(func() -> void: dragging[0] = true)
	s.drag_ended.connect(func(_changed: bool) -> void:
		dragging[0] = false
		Settings.set_value(key, s.value))
	s.value_changed.connect(func(v: float) -> void:
		value_label.text = str(snappedf(v, step))
		if key != "ui_scale" or not dragging[0]:
			Settings.set_value(key, v))
	row.add_child(s)
	row.add_child(value_label)
	_list.add_child(row)


## A labelled drop-down; the setting holds the chosen index.
func _choice(label: String, options: Array, key: String) -> void:
	var row := HBoxContainer.new()
	var l := UITheme.make_label(label, 19)
	l.custom_minimum_size.x = 240
	row.add_child(l)
	var ob := OptionButton.new()
	for o in options:
		ob.add_item(String(o))
	ob.selected = clampi(int(Settings.get(key)), 0, options.size() - 1)
	ob.custom_minimum_size.x = 240
	ob.item_selected.connect(func(i: int) -> void: Settings.set_value(key, i))
	row.add_child(ob)
	_list.add_child(row)


func _check(label: String, key: String) -> void:
	var c := CheckBox.new()
	c.text = label
	c.flat = true  # readable light text on the dark panel (no button background)
	c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		c.add_theme_color_override(state, get_theme_color("font_color", "Label"))  # (cream on dark menus, ink in the journal)
	c.add_theme_font_size_override("font_size", 19)
	c.button_pressed = Settings.get(key)
	c.toggled.connect(func(on: bool) -> void: Settings.set_value(key, on))
	_list.add_child(c)


func _key_row(action: String, label: String) -> void:
	var row := HBoxContainer.new()
	var l := UITheme.make_label(label, 18)
	l.custom_minimum_size.x = 240
	row.add_child(l)
	var b := Button.new()
	b.custom_minimum_size = Vector2(180, 36)
	b.text = Settings.key_name(action)
	b.pressed.connect(func() -> void:
		_waiting = action
		b.text = "Press a key...")
	row.add_child(b)
	_key_buttons[action] = b
	_list.add_child(row)


func _refresh_keys() -> void:
	for action in _key_buttons:
		(_key_buttons[action] as Button).text = Settings.key_name(action)


func _input(event: InputEvent) -> void:
	if _waiting == "" or not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).physical_keycode
		if k != KEY_ESCAPE:
			Settings.rebind(_waiting, k)
		_waiting = ""
		_refresh_keys()
		get_viewport().set_input_as_handled()
