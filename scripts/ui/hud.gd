extends CanvasLayer
## In-game HUD: crosshair, interaction prompt, clock, toast messages,
## location titles, the reading panel for notes, and screen fades.

const CONTROLS_HINT := "WASD  move     Mouse  look     Space  jump     Shift  run\nE  interact / pick up / drop     Hold Left Mouse  throw     Q  bag it     I  open bag\nHold T  fast-forward time     Esc  menu, journal & save"

var _root: Control
var _prompt: Label
var _clock: Label
var _toasts: VBoxContainer
var _title: Label
var _subtitle: Label
var _title_tween: Tween
var _reading: PanelContainer
var _reading_title: Label
var _reading_body: Label
var _fade: ColorRect
var _charge: ProgressBar
var _fps: Label
var _hint: PanelContainer
var _coins: Label


func _ready() -> void:
	layer = 5
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UITheme.get_theme()
	add_child(_root)

	var cross := ColorRect.new()
	cross.color = Color(1, 1, 1, 0.85)
	cross.size = Vector2(6, 6)
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(cross)
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)

	_prompt = _anchored_label(22, 0.0, 1.0, 0.5, 40.0, 80.0)
	var side := _anchored_label(18, 0.0, 1.0, 0.5, 74.0, 104.0)
	side.modulate = Color(1, 0.9, 0.65)
	EventBus.side_hint.connect(func(t: String) -> void: side.text = t)
	_coins = _anchored_label(20, 1.0, 1.0, 0.0, 50.0, 80.0)
	_coins.offset_left = -320
	_coins.offset_right = -28
	_coins.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_coins.modulate = Color(1, 0.88, 0.5)
	_charge = ProgressBar.new()
	_charge.show_percentage = false
	_charge.max_value = 1.0
	_charge.custom_minimum_size = Vector2(140, 10)
	_charge.visible = false
	_root.add_child(_charge)
	_charge.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	_charge.position.y += 22

	_clock = _anchored_label(24, 1.0, 1.0, 0.0, 18.0, 60.0)
	_clock.offset_left = -320
	_clock.offset_right = -28
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fps = _anchored_label(16, 1.0, 1.0, 0.0, 84.0, 108.0)
	_fps.offset_left = -200
	_fps.offset_right = -28
	_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	# What you're up to: the current story step, plus favours and jobs on the go.
	var tracker := _anchored_label(17, 1.0, 1.0, 0.0, 112.0, 230.0)
	tracker.offset_left = -470
	tracker.offset_right = -28
	tracker.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tracker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tracker.modulate = Color(1, 0.95, 0.82, 0.92)
	var update_tracker := func() -> void: tracker.text = _tracker_text()
	Story.changed.connect(update_tracker)
	update_tracker.call()

	_toasts = VBoxContainer.new()
	_toasts.position = Vector2(28, 22)
	_toasts.custom_minimum_size.x = 560
	_toasts.add_theme_constant_override("separation", 8)
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_toasts)

	_title = _anchored_label(58, 0.0, 1.0, 0.2, -40.0, 30.0)
	_title.add_theme_font_override("font", UITheme.title_font())
	_title.add_theme_constant_override("outline_size", 10)
	_subtitle = _anchored_label(22, 0.0, 1.0, 0.2, 34.0, 70.0)
	_title.modulate.a = 0.0
	_subtitle.modulate.a = 0.0

	_build_reading_panel()
	_build_hint()

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	EventBus.notify.connect(_toast)
	EventBus.big_title.connect(_show_title)
	EventBus.show_reading.connect(_open_reading)
	EventBus.fade_transition.connect(_do_fade)
	var player := get_tree().get_first_node_in_group("player") as Player
	if player:
		player.interactor.prompt_changed.connect(func(t: String) -> void: _prompt.text = t)
		player.interactor.charge_changed.connect(_on_charge)


func _tracker_text() -> String:
	var best := ""
	var best_ch := 99
	var favours := 0
	for id in Story.state:
		if not Story.is_active(id):
			continue
		var q := Story.spec(id)
		if Story.is_favour(id):
			favours += 1
		elif int(q.get("chapter", 99)) < best_ch:
			best_ch = int(q["chapter"])
			best = "★ %s\n%s" % [q["title"], Story.current_step(id).get("text", "")]
	var extra: Array = []
	if favours > 0:
		extra.append("%d favour%s" % [favours, "" if favours == 1 else "s"])
	var jobs: int = (Story.jobs.get("taken", {}) as Dictionary).size()
	if jobs > 0:
		extra.append("%d odd job%s" % [jobs, "" if jobs == 1 else "s"])
	if not Story.deliveries.is_empty():
		extra.append("%d parcel%s to deliver" % [Story.deliveries.size(), "" if Story.deliveries.size() == 1 else "s"])
	if not extra.is_empty():
		best += ("\n" if best != "" else "") + "+ " + ", ".join(extra) + " (Journal: Esc)"
	return best


func _anchored_label(size: int, a_left: float, a_right: float, a_v: float, top: float, bottom: float) -> Label:
	var l := UITheme.make_label("", size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(l)
	l.anchor_left = a_left
	l.anchor_right = a_right
	l.anchor_top = a_v
	l.anchor_bottom = a_v
	l.offset_left = 0
	l.offset_right = 0
	l.offset_top = top
	l.offset_bottom = bottom
	return l


func _build_reading_panel() -> void:
	_reading = PanelContainer.new()
	_reading.visible = false
	_root.add_child(_reading)
	_reading.anchor_left = 0.5
	_reading.anchor_right = 0.5
	_reading.anchor_top = 0.5
	_reading.anchor_bottom = 0.5
	_reading.offset_left = -340
	_reading.offset_right = 340
	_reading.offset_top = -230
	_reading.offset_bottom = 230
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(0.96, 0.92, 0.82)
	paper.set_corner_radius_all(6)
	paper.set_content_margin_all(34)
	paper.shadow_color = Color(0, 0, 0, 0.4)
	paper.shadow_size = 18
	_reading.add_theme_stylebox_override("panel", paper)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	_reading.add_child(v)
	_reading_title = UITheme.make_label("", 30, true)
	_reading_title.add_theme_color_override("font_color", UITheme.INK)
	_reading_title.add_theme_constant_override("outline_size", 0)
	v.add_child(_reading_title)
	_reading_body = UITheme.make_label("", 20)
	_reading_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reading_body.add_theme_color_override("font_color", Color(0.22, 0.2, 0.17))
	_reading_body.add_theme_constant_override("outline_size", 0)
	_reading_body.add_theme_font_override("font", UITheme.title_font())
	_reading_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_reading_body)
	var close := UITheme.make_label("[E] or [Esc] to put it down", 16)
	close.add_theme_color_override("font_color", Color(0.45, 0.4, 0.33))
	close.add_theme_constant_override("outline_size", 0)
	close.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(close)


func _build_hint() -> void:
	_hint = PanelContainer.new()
	_root.add_child(_hint)
	_hint.anchor_left = 0.5
	_hint.anchor_right = 0.5
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_left = -400
	_hint.offset_right = 400
	_hint.offset_top = -130
	_hint.offset_bottom = -30
	var l := UITheme.make_label(CONTROLS_HINT, 18)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_child(l)
	var tw := create_tween()
	tw.tween_interval(22.0)
	tw.tween_property(_hint, "modulate:a", 0.0, 2.0)
	tw.tween_callback(_hint.hide)


func _process(_delta: float) -> void:
	_clock.text = "%s, day %d   %s   %s" % [TimeManager.season_name(), TimeManager.day, TimeManager.get_period(), TimeManager.get_clock_text()]
	_coins.text = "%d coins" % Progress.coins
	_fps.visible = Settings.show_fps
	if _fps.visible:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()


func _unhandled_input(event: InputEvent) -> void:
	if _reading.visible and (event.is_action_pressed("interact") or event.is_action_pressed("pause") or event.is_action_pressed("jump")):
		_close_reading()
		get_viewport().set_input_as_handled()


func _toast(text: String) -> void:
	var p := PanelContainer.new()
	var l := UITheme.make_label(text, 19)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 500
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toasts.add_child(p)
	while _toasts.get_child_count() > 5:
		_toasts.get_child(0).free()
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.25)
	tw.tween_interval(5.0 + text.length() * 0.03)
	tw.tween_property(p, "modulate:a", 0.0, 0.8)
	tw.tween_callback(p.queue_free)


func _show_title(title: String, subtitle: String) -> void:
	_title.text = title
	_subtitle.text = subtitle
	if _title_tween:
		_title_tween.kill()
	_title_tween = create_tween().set_parallel(true)
	_title_tween.tween_property(_title, "modulate:a", 1.0, 1.2)
	_title_tween.tween_property(_subtitle, "modulate:a", 1.0, 1.6)
	_title_tween.chain().tween_interval(3.5)
	_title_tween.chain().tween_property(_title, "modulate:a", 0.0, 1.5)
	_title_tween.parallel().tween_property(_subtitle, "modulate:a", 0.0, 1.5)


func _open_reading(title: String, body: String) -> void:
	_reading_title.text = title
	_reading_body.text = body
	_reading.visible = true
	EventBus.input_locked = true


func _close_reading() -> void:
	_reading.visible = false
	EventBus.input_locked = false


func _do_fade(midpoint: Callable) -> void:
	EventBus.input_locked = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.8)
	tw.tween_callback(midpoint)
	tw.tween_interval(0.8)
	tw.tween_property(_fade, "color:a", 0.0, 1.0)
	tw.tween_callback(func() -> void: EventBus.input_locked = false)


func _on_charge(v: float) -> void:
	_charge.visible = v >= 0.0
	_charge.value = maxf(v, 0.0)
