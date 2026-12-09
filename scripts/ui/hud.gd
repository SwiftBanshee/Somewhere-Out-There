extends CanvasLayer
## In-game HUD: crosshair, interaction prompt, clock, toast messages,
## location titles, the reading panel for notes, and screen fades.

const CONTROLS_HINT := "WASD  move     Mouse  look     Space  jump     Shift  run     V  first / third person\nE  interact / pick up / drop     Hold Left Mouse  throw     Q  bag it     I  open bag\nHold T  fast-forward time     Esc  menu, journal & save"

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
var _tip: Label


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

	# What E / F / the mouse do right now: low and out of the way, above the bottom edge.
	_prompt = _anchored_label(20, 0.0, 1.0, 1.0, -194.0, -162.0)
	var side := _anchored_label(16, 0.0, 1.0, 1.0, -160.0, -136.0)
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
	_clock.offset_left = -520
	_clock.offset_right = -28
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fps = _anchored_label(16, 1.0, 1.0, 0.0, 84.0, 108.0)
	_fps.offset_left = -200
	_fps.offset_right = -28
	_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	# What you're up to: the current story step, plus favours and jobs on the go.
	# A small card, top right: which story chapter you're in, and in big letters the ONE
	# thing to do next. Side business (favours, jobs, parcels) and a tip sit quietly under it.
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.08, 0.07, 0.06, 0.55)
	card_style.border_color = Color(1.0, 0.8, 0.4, 0.9)
	card_style.border_width_left = 4
	card_style.set_corner_radius_all(8)
	card_style.content_margin_left = 16
	card_style.content_margin_right = 14
	card_style.content_margin_top = 8
	card_style.content_margin_bottom = 9
	card.add_theme_stylebox_override("panel", card_style)
	_root.add_child(card)
	card.anchor_left = 1.0
	card.anchor_right = 1.0
	card.offset_left = -420
	card.offset_right = -24
	card.offset_top = 112
	card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(col)
	var q_title := UITheme.make_label("", 14)
	q_title.modulate = Color(1.0, 0.82, 0.45)
	var q_step := UITheme.make_label("", 19)
	q_step.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q_step.custom_minimum_size.x = 360
	var q_extra := UITheme.make_label("", 13)
	q_extra.modulate = Color(0.85, 0.82, 0.75, 0.85)
	_tip = UITheme.make_label("", 13)
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.custom_minimum_size.x = 360
	_tip.modulate = Color(0.75, 0.92, 1.0, 0.85)
	for l in [q_title, q_step, q_extra, _tip]:
		(l as Label).mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(l)
	var update_tracker := func() -> void:
		var parts := _tracker_parts()
		var new_step: String = parts[1]
		if new_step != q_step.text and q_step.text != "":  # a new step: a little glow instead of a message
			var tw := card.create_tween()
			tw.tween_property(card, "modulate", Color(1.5, 1.3, 0.8), 0.25)
			tw.tween_property(card, "modulate", Color(1, 1, 1), 1.2)
		q_title.text = parts[0]
		q_step.text = ("→ " + new_step) if new_step != "" else ""
		q_extra.text = parts[2]
		q_title.visible = q_title.text != ""
		q_step.visible = q_step.text != ""
		q_extra.visible = q_extra.text != ""
		card.visible = q_step.visible or q_extra.visible or _tip.text != ""
		(func() -> void: card.size.y = 0.0).call_deferred()  # shrink to fit when lines go away	Story.changed.connect(update_tracker)
	update_tracker.call()
	var update_tip := func() -> void:
		var s := Story.suggestion()
		_tip.text = ("Tip: " + s) if s != "" else ""
		_tip.visible = s != ""
		update_tracker.call()
	Story.changed.connect(update_tip)
	Progress.changed.connect(update_tip)
	TimeManager.hour_changed.connect(func(h: int) -> void:
		update_tip.call()
		if h == 22 and Story.is_done("arrival") and not get_tree().get_first_node_in_group("player").get("bike"):
			_toast("Your eyes are getting heavy. A bed would be lovely about now."))
	update_tip.call()

	# Everyday messages: bottom-left, newest at the bottom, at most three.
	_toasts = VBoxContainer.new()
	_toasts.custom_minimum_size.x = 480
	_toasts.add_theme_constant_override("separation", 6)
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toasts.alignment = BoxContainer.ALIGNMENT_END
	_root.add_child(_toasts)
	_toasts.anchor_top = 1.0
	_toasts.anchor_bottom = 1.0
	_toasts.offset_left = 24
	_toasts.offset_right = 504
	_toasts.offset_top = -330
	_toasts.offset_bottom = -150
	_toasts.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_build_card()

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
	EventBus.achievement.connect(_queue_card)
	EventBus.big_title.connect(_show_title)
	EventBus.show_reading.connect(_open_reading)
	EventBus.fade_transition.connect(_do_fade)
	var player := get_tree().get_first_node_in_group("player") as Player
	if player:
		player.interactor.prompt_changed.connect(func(t: String) -> void: _prompt.text = t)
		player.interactor.charge_changed.connect(_on_charge)


## [chapter title, next step, side business] for the quest card.
func _tracker_parts() -> Array:
	var title := ""
	var step := ""
	var best_ch := 99
	var favours := 0
	for id in Story.state:
		if not Story.is_active(id):
			continue
		var q := Story.spec(id)
		if Story.is_favour(id):
			favours += 1
		elif int(q.get("chapter", 99)) < best_ch and not q.get("optional", false):
			best_ch = int(q["chapter"])
			title = "★ Chapter %d: %s" % [best_ch, q["title"]]
			step = String(Story.current_step(id).get("text", ""))
	if step == "":
		var between := Story.between_chapters_text().split("\n")
		if between.size() == 2:
			title = between[0]
			step = between[1]
	var extra: Array = []
	if favours > 0:
		extra.append("%d favour%s" % [favours, "" if favours == 1 else "s"])
	var jobs: int = (Story.jobs.get("taken", {}) as Dictionary).size()
	if jobs > 0:
		extra.append("%d odd job%s" % [jobs, "" if jobs == 1 else "s"])
	if not Story.deliveries.is_empty():
		extra.append("%d parcel%s" % [Story.deliveries.size(), "" if Story.deliveries.size() == 1 else "s"])
	return [title, step, ("Also: " + ", ".join(extra)) if not extra.is_empty() else ""]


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
		elif int(q.get("chapter", 99)) < best_ch and not q.get("optional", false):
			best_ch = int(q["chapter"])
			best = "★ %s\n%s" % [q["title"], Story.current_step(id).get("text", "")]
	if best == "":
		best = Story.between_chapters_text()  # no chapter on the go: say what the next one is waiting for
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
	_toasts.visible = not EventBus.input_locked  # keep conversations and notes uncluttered
	_tip.visible = not EventBus.input_locked
	_title.visible = not EventBus.input_locked  # (a title already showing steps aside for a conversation)
	_subtitle.visible = _title.visible
	_next_title()
	if EventBus.input_locked and _hint.visible:
		_hint.hide()  # the early controls reminder steps aside for conversations and notes (for good)
	_clock.text = "%s, day %d   %s   %s" % [TimeManager.season_name(), TimeManager.day, TimeManager.get_period(), TimeManager.get_clock_text()]
	_coins.text = UITheme.coins(Progress.coins)
	_fps.visible = Settings.show_fps
	if _fps.visible:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()


func _unhandled_input(event: InputEvent) -> void:
	if _reading.visible and (event.is_action_pressed("interact") or event.is_action_pressed("pause") or event.is_action_pressed("jump")):
		_close_reading()
		get_viewport().set_input_as_handled()


func _toast(text: String) -> void:
	if DevTools.args.has("logtoasts"):
		print("TOAST %.1fs: %s" % [Time.get_ticks_msec() / 1000.0, text])
	# The same message (or the same kind, e.g. "Town spirit +3" -> "+5") already
	# showing? Update it in place and keep it up longer, instead of stacking.
	var key := _message_key(text)
	for c in _toasts.get_children():
		if c.has_meta("key") and c.get_meta("key") == key and not c.is_queued_for_deletion():
			var lbl := c.get_node("Label") as Label
			var same: bool = c.get_meta("text") == text
			var count := int(c.get_meta("count", 1)) + 1 if same else 1
			c.set_meta("count", count)
			c.set_meta("text", text)
			lbl.text = text + ("   x%d" % count if count > 1 else "")
			_show_toast(c as Control, text)
			return
	var p := PanelContainer.new()
	p.set_meta("key", key)
	p.set_meta("text", text)
	var l := UITheme.make_label(text, 17)
	l.name = "Label"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 440
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toasts.add_child(p)
	while _toasts.get_child_count() > 3:
		_toasts.get_child(0).free()
	_show_toast(p, text)


## Messages of the same kind replace each other: "Town spirit +3" / "Town spirit +5",
## "Radio: polka" / "Radio: soup recipe", "Field guide: Cat..." / "Field guide: Fox...".
func _message_key(text: String) -> String:
	var colon := text.find(":")
	var head := text.left(colon) if colon > 0 and colon < 30 else text
	return RegEx.create_from_string("[0-9]+").sub(head, "#", true)


func _show_toast(p: Control, text: String) -> void:
	if p.has_meta("tween"):
		(p.get_meta("tween") as Tween).kill()
	var tw := p.create_tween()
	p.set_meta("tween", tw)
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.tween_interval(4.0 + text.length() * 0.03)
	tw.tween_property(p, "modulate:a", 0.0, 0.8)
	tw.tween_callback(p.queue_free)


# --- Achievement / secret card ---------------------------------------------------

var _card: PanelContainer
var _card_icon: Label
var _card_title: Label
var _card_text: Label
var _card_queue: Array = []
var _card_busy := false


func _build_card() -> void:
	_card = PanelContainer.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_card)
	_card.anchor_left = 0.5
	_card.anchor_right = 0.5
	_card.offset_left = -260
	_card.offset_right = 260
	_card.offset_top = 22
	_card.offset_bottom = 100
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	_card.add_child(h)
	_card_icon = UITheme.make_label("★", 40, true)
	_card_icon.custom_minimum_size.x = 48
	_card_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(_card_icon)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	_card_title = UITheme.make_label("", 22, true)
	v.add_child(_card_title)
	_card_text = UITheme.make_label("", 16)
	_card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_text.modulate = Color(1, 1, 1, 0.8)
	v.add_child(_card_text)
	_card.modulate.a = 0.0
	_card.visible = false


## kind: "achievement" (gold star, fanfare) or "secret" (sparkle, soft twinkle).
func _queue_card(title: String, detail: String, kind: String) -> void:
	for q in _card_queue:
		if q[0] == title:
			return
	_card_queue.append([title, detail, kind])
	if not _card_busy:
		_next_card()


func _next_card() -> void:
	if _card_queue.is_empty():
		_card_busy = false
		return
	_card_busy = true
	var c: Array = _card_queue.pop_front()
	var secret: bool = c[2] == "secret"
	_card_icon.text = "✦" if secret else "★"
	_card_icon.modulate = Color(0.7, 0.9, 1.0) if secret else Color(1.0, 0.82, 0.35)
	_card_title.text = c[0]
	_card_text.text = c[1]
	_card.visible = true
	SoundBank.play("secret" if secret else "achieve", null, -6.0 if secret else -3.0)
	var tw := create_tween()
	tw.tween_property(_card, "modulate:a", 1.0, 0.35)
	tw.tween_interval(4.2)
	tw.tween_property(_card, "modulate:a", 0.0, 0.6)
	tw.tween_interval(0.5)  # breathing room before the next one
	tw.tween_callback(_next_card)


## The early controls reminder goes for good (opening the menu shows the full controls).
func hide_hint() -> void:
	if _hint:
		_hint.hide()


## Big titles wait their turn: not over a conversation or a menu, and one at a time.
var _titles: Array = []


func _show_title(title: String, subtitle: String) -> void:
	if DevTools.args.has("logtoasts"):
		print("TITLE %.1fs: %s / %s" % [Time.get_ticks_msec() / 1000.0, title, subtitle])
	for t in _titles:
		if t[0] == title:
			return  # (already waiting)
	_titles.append([title, subtitle])
	_next_title()


func _next_title() -> void:
	if _titles.is_empty() or EventBus.input_locked or (_title_tween and _title_tween.is_running()):
		return
	var t: Array = _titles.pop_front()
	_play_title(String(t[0]), String(t[1]))


func _play_title(title: String, subtitle: String) -> void:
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
