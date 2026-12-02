extends CanvasLayer
## Esc menu: resume, journal (secrets & places), settings, controls, quit.

const CONTROLS := "MOVE\n   W A S D  /  left stick\n   Space - jump        Shift - run\n\nCAMERA\n   Mouse  /  right stick\n   Scroll wheel - zoom in & out\n\nINTERACT\n   E - use, open, sit, read, pick up, drop\n   Hold Left Mouse, release - throw what you're carrying\n   Walk into things to push them\n\nOTHER\n   Hold T - fast-forward time\n   F11 - fullscreen     F3 - FPS counter\n   Esc - this menu"

var _panel: PanelContainer
var _journal: VBoxContainer


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.get_theme()
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.08, 0.55)
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_panel = PanelContainer.new()
	root.add_child(_panel)
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -420
	_panel.offset_right = 420
	_panel.offset_top = -330
	_panel.offset_bottom = 330
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	_panel.add_child(v)
	var title := UITheme.make_label("Paused", 42, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(tabs)
	var scroll := ScrollContainer.new()
	scroll.name = "Journal"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	_journal = VBoxContainer.new()
	_journal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_journal.add_theme_constant_override("separation", 4)
	scroll.add_child(_journal)
	var settings := SettingsPanel.new()
	settings.name = "Settings"
	tabs.add_child(settings)
	var controls := UITheme.make_label(CONTROLS, 18)
	controls.name = "Controls"
	tabs.add_child(controls)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	_button(row, "Resume", close)
	_button(row, "Title Screen", _to_title)
	_button(row, "Quit Game", func() -> void: get_tree().quit())
	visible = false


func _button(parent: Control, text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(190, 48)
	b.pressed.connect(cb)
	parent.add_child(b)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if visible:
			close()
		elif not EventBus.input_locked:
			open()
		get_viewport().set_input_as_handled()


func open() -> void:
	_refresh_journal()
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _to_title() -> void:
	get_tree().paused = false
	TimeManager.running = false
	get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn")


func _refresh_journal() -> void:
	for c in _journal.get_children():
		c.queue_free()
	_journal.add_child(UITheme.make_label("Day %d, %s.  You've been out here a while." % [TimeManager.day, TimeManager.get_clock_text()], 18))
	_journal.add_child(UITheme.make_label(" ", 8))
	_journal.add_child(UITheme.make_label("PLACES DISCOVERED", 20, true))
	if DiscoveryManager.locations.is_empty():
		_journal.add_child(UITheme.make_label("   Nowhere yet. Go for a walk.", 18))
	for id in DiscoveryManager.locations:
		_journal.add_child(UITheme.make_label("   " + str(DiscoveryManager.locations[id]), 18))
	_journal.add_child(UITheme.make_label(" ", 8))
	_journal.add_child(UITheme.make_label("PEOPLE", 20, true))
	var manager := get_tree().get_first_node_in_group("npc_manager") as NPCManager
	var met: Array = manager.met_villagers() if manager else []
	if met.is_empty():
		_journal.add_child(UITheme.make_label("   You haven't met anyone yet. Say hello!", 18))
	for n: NPC in met:
		_journal.add_child(UITheme.make_label("   %s - %s  (%s)" % [n.profile.npc_name, n.profile.title, NPC.relationship_label(n.player_affinity, true)], 18))
	_journal.add_child(UITheme.make_label(" ", 8))
	_journal.add_child(UITheme.make_label("SECRETS  %d / %d" % [DiscoveryManager.secret_count(), DiscoveryManager.secret_total()], 20, true))
	for id in DiscoveryManager.SECRETS:
		var s: Dictionary = DiscoveryManager.SECRETS[id]
		var found := DiscoveryManager.has_secret(id)
		var l := UITheme.make_label(("   ★  " + s["title"]) if found else ("   ?  " + s["hint"]), 18)
		l.modulate = Color(1, 0.88, 0.55) if found else Color(1, 1, 1, 0.6)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_journal.add_child(l)
