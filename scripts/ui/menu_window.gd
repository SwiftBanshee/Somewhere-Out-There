class_name MenuWindow
extends CanvasLayer
## Shared bits for the bag and shop windows: a centred panel with a title, a
## line of text and tabs of buttons. Pauses player input while open.
## Subclasses fill the tabs in `_refresh()`.

var _panel: PanelContainer
var _title: Label
var _line: Label
var _tabs: TabContainer
var _lists: Dictionary = {}  ## tab name -> VBoxContainer


func _build(title: String, tab_names: Array) -> void:
	layer = 8
	var root := Control.new()
	root.theme = UITheme.get_theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	root.add_child(_panel)
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -380
	_panel.offset_right = 380
	_panel.offset_top = -320
	_panel.offset_bottom = 320
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)
	_title = UITheme.make_label(title, 34, true)
	v.add_child(_title)
	_line = UITheme.make_label("", 18)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_line)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_tabs)
	for t in tab_names:
		var scroll := ScrollContainer.new()
		scroll.name = t
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_tabs.add_child(scroll)
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation", 6)
		scroll.add_child(list)
		_lists[t] = list
	var close := Button.new()
	close.text = "Close  [Esc]"
	close.custom_minimum_size = Vector2(200, 44)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(close_window)
	v.add_child(close)
	_panel.visible = false
	Progress.changed.connect(func() -> void:
		if is_open():
			_refresh())


func is_open() -> bool:
	return _panel.visible


func open() -> void:
	if is_open() or EventBus.input_locked:
		return
	_panel.visible = true
	EventBus.input_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()


func close_window() -> void:
	if not is_open():
		return
	_panel.visible = false
	EventBus.input_locked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _refresh() -> void:
	pass


func _clear(tab: String) -> VBoxContainer:
	var list: VBoxContainer = _lists[tab]
	for c in list.get_children():
		c.queue_free()
	return list


func _heading(list: VBoxContainer, text: String) -> void:
	list.add_child(UITheme.make_label(text, 20, true))


func _note(list: VBoxContainer, text: String) -> void:
	var l := UITheme.make_label(text, 17)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.modulate = Color(1, 1, 1, 0.75)
	list.add_child(l)


## One row: a label on the left, a button on the right.
func _row(list: VBoxContainer, text: String, button: String, cb: Callable, enabled := true) -> void:
	var h := HBoxContainer.new()
	var l := UITheme.make_label(text, 18)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	if button != "":
		var b := Button.new()
		b.text = button
		b.custom_minimum_size = Vector2(150, 36)
		b.disabled = not enabled
		b.pressed.connect(cb)
		h.add_child(b)
	list.add_child(h)


func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player
