class_name SettingsPanel
extends VBoxContainer
## Settings controls, shared by the main menu and the pause menu.

func _ready() -> void:
	add_theme_constant_override("separation", 14)
	_slider("Mouse sensitivity", 0.05, 0.8, 0.01, "mouse_sensitivity")
	_slider("Field of view", 55.0, 100.0, 1.0, "fov")
	_check("Invert camera up/down", "invert_y")
	_check("Fullscreen  (F11)", "fullscreen")
	_check("Show FPS  (F3)", "show_fps")


func _slider(label: String, lo: float, hi: float, step: float, key: String) -> void:
	var row := HBoxContainer.new()
	var l := UITheme.make_label(label, 20)
	l.custom_minimum_size.x = 240
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = Settings.get(key)
	s.custom_minimum_size.x = 260
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var value_label := UITheme.make_label(str(snappedf(s.value, step)), 18)
	value_label.custom_minimum_size.x = 60
	s.value_changed.connect(func(v: float) -> void:
		value_label.text = str(snappedf(v, step))
		Settings.set_value(key, v))
	row.add_child(s)
	row.add_child(value_label)
	add_child(row)


func _check(label: String, key: String) -> void:
	var c := CheckBox.new()
	c.text = label
	c.button_pressed = Settings.get(key)
	c.toggled.connect(func(on: bool) -> void: Settings.set_value(key, on))
	add_child(c)
