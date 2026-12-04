extends Control
## Title screen.

const BACKDROP := preload("res://scripts/ui/menu_backdrop.gd")
const WORLD_SCENE := "res://scenes/world/world.tscn"

var _settings_panel: PanelContainer
var _loading: Label
var _buttons: VBoxContainer
var _slots: VBoxContainer
var _erase_armed := 0  ## slot whose Start over was pressed once


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	TimeManager.running = false
	theme = UITheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := Control.new()
	bg.set_script(BACKDROP)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	add_child(col)
	col.anchor_left = 0.07
	col.anchor_top = 0.12
	col.anchor_right = 0.6
	col.anchor_bottom = 0.9

	var title := UITheme.make_label("Somewhere\nOut There", 84, true)
	title.add_theme_constant_override("outline_size", 12)
	title.add_theme_constant_override("line_spacing", -12)
	col.add_child(title)
	col.add_child(UITheme.make_label("a little countryside, a lot of maybe", 24))
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 30
	col.add_child(spacer)

	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 12)
	col.add_child(_buttons)
	var first := _button("Play", _show_slots)
	_button("Settings", func() -> void: _settings_panel.visible = not _settings_panel.visible)
	_button("Quit", func() -> void: get_tree().quit())
	first.grab_focus()
	# The three save slots (shown after Play).
	_slots = VBoxContainer.new()
	_slots.add_theme_constant_override("separation", 10)
	_slots.visible = false
	col.add_child(_slots)
	if DevTools.args.has("slots"):  # screenshots: open straight onto the save slots
		_show_slots.call_deferred()
	_loading = UITheme.make_label("", 26, true)
	col.add_child(_loading)

	_settings_panel = PanelContainer.new()
	_settings_panel.visible = false
	add_child(_settings_panel)
	_settings_panel.anchor_left = 0.55
	_settings_panel.anchor_right = 0.95
	_settings_panel.anchor_top = 0.3
	_settings_panel.anchor_bottom = 0.3
	_settings_panel.add_child(SettingsPanel.new())

	var footer := UITheme.make_label("Version 1.0  ·  made with Godot", 16)
	add_child(footer)
	footer.anchor_left = 1.0
	footer.anchor_right = 1.0
	footer.anchor_top = 1.0
	footer.anchor_bottom = 1.0
	footer.offset_left = -360
	footer.offset_right = -20
	footer.offset_top = -40
	footer.offset_bottom = -12
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(260, 54)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(cb)
	_buttons.add_child(b)
	return b


## One row per slot: a big button to continue (or begin), and a small "Start over".
func _show_slots() -> void:
	_buttons.visible = false
	_slots.visible = true
	for c in _slots.get_children():
		c.queue_free()
	_slots.add_child(UITheme.make_label("Choose a save", 26, true))
	for n in range(1, SaveGame.SLOTS + 1):
		var d := SaveGame.peek_slot(n)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_slots.add_child(row)
		var b := Button.new()
		b.custom_minimum_size = Vector2(560, 58)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = ("  %d.   %s" % [n, SaveGame.describe(d)]) if not d.is_empty() else ("  %d.   Empty - begin a new life in Fernhollow" % n)
		var slot_n := n
		b.pressed.connect(func() -> void: _play_slot(slot_n))
		row.add_child(b)
		if not d.is_empty():
			var e := Button.new()
			e.text = "Sure? Erase it" if _erase_armed == n else "Start over"
			e.custom_minimum_size = Vector2(150, 58)
			e.pressed.connect(func() -> void: _erase(slot_n))
			row.add_child(e)
		if n == 1:
			b.grab_focus()
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(160, 44)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void:
		_erase_armed = 0
		_slots.visible = false
		_buttons.visible = true)
	_slots.add_child(back)


func _erase(n: int) -> void:
	if _erase_armed != n:
		_erase_armed = n  # ask once more: this can't be undone
	else:
		SaveGame.erase_slot(n)
		_erase_armed = 0
	_show_slots()


func _play_slot(n: int) -> void:
	SaveGame.slot = n
	if SaveGame.peek_slot(n).is_empty():
		SaveGame.new_game()
	else:
		SaveGame.load_pending()
	_start()


func _start() -> void:
	_buttons.visible = false
	_slots.visible = false
	_settings_panel.visible = false
	_loading.text = "Picking up where you left off..." if not SaveGame.pending.is_empty() else "Getting pleasantly lost..."
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file(WORLD_SCENE)