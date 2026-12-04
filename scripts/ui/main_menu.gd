extends Control
## Title screen.

const BACKDROP := preload("res://scripts/ui/menu_backdrop.gd")
const WORLD_SCENE := "res://scenes/world/world.tscn"

var _settings_panel: PanelContainer
var _loading: Label
var _buttons: VBoxContainer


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
	var first: Button
	var save := SaveGame.peek()
	if not save.is_empty():
		var t: Dictionary = save.get("time", {})
		var mins := int(t.get("minutes", 480))
		first = _button("Continue  (Day %d, %02d:%02d)" % [int(t.get("day", 1)), mins / 60, mins % 60], _continue)
		first.custom_minimum_size.x = 360
		_button("New Game", _new_game)
	else:
		first = _button("Begin", _start)
	_button("Settings", func() -> void: _settings_panel.visible = not _settings_panel.visible)
	_button("Quit", func() -> void: get_tree().quit())
	first.grab_focus()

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

	var footer := UITheme.make_label("Version 0.10  ·  made with Godot", 16)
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


func _continue() -> void:
	SaveGame.load_pending()
	_start()


## Starting over: the old save is kept until you save again (sleeping, the menu...).
func _new_game() -> void:
	if not _confirming:
		_confirming = true
		_loading.text = "Your saved game will be replaced the next time you save.\nPress New Game again to start fresh."
		return
	SaveGame.new_game()
	_start()


var _confirming := false


func _start() -> void:
	_buttons.visible = false
	_settings_panel.visible = false
	_loading.text = "Picking up where you left off..." if not SaveGame.pending.is_empty() else "Getting pleasantly lost..."
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file(WORLD_SCENE)
