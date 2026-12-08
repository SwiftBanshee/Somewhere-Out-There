extends MenuWindow
## The Fernhollow town board: a cork board in a wooden frame, with today's notices,
## odd jobs, town projects and upgrades pinned up on it as sheets of paper.

const COUNCIL := "Fernhollow has been placed under REVIEW for 'managed decline'. Route 0 and the postal round will be withdrawn unless the settlement shows measurable signs of life.\n\n(Underneath, in Hattie's handwriting: 'Signs of life? I'll give them signs of life.')"
const PINS := [Color(0.82, 0.16, 0.12), Color(0.15, 0.45, 0.8), Color(0.95, 0.75, 0.15), Color(0.25, 0.6, 0.3)]
const SHEET_W := 296.0

var _sheets: Array = []   ## [sheet, tilt] to re-tilt after the board lays them out


func _ready() -> void:
	_build("Fernhollow Town Board", ["Notices", "Odd Jobs", "Projects", "Your Business", "Everything"])
	# Wider than the other windows: room for three notices side by side.
	_panel.offset_left = -540
	_panel.offset_right = 540
	_panel.offset_top = -345
	_panel.offset_bottom = 345
	# A wooden frame with cork inside.
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.4, 0.26, 0.15)
	frame.set_corner_radius_all(6)
	frame.set_border_width_all(4)
	frame.border_color = Color(0.25, 0.15, 0.08)
	frame.set_content_margin_all(16)
	frame.shadow_color = Color(0, 0, 0, 0.5)
	frame.shadow_size = 16
	_panel.add_theme_stylebox_override("panel", frame)
	var inner := _panel.get_child(0)
	_panel.remove_child(inner)
	var cork := PanelContainer.new()
	cork.add_theme_stylebox_override("panel", _cork_box())
	_panel.add_child(cork)
	cork.add_child(inner)
	_title.add_theme_font_override("font", UITheme.hand_font())
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _cork_box() -> StyleBoxTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var base := Color(0.7, 0.51, 0.32)
	for y in 128:
		for x in 128:
			img.set_pixel(x, y, base.darkened(rng.randf() * 0.12).lightened(rng.randf() * 0.06))
	for i in 260:  # darker and lighter flecks
		var c := base.darkened(0.3) if rng.randf() < 0.6 else base.lightened(0.2)
		img.set_pixel(rng.randi() % 128, rng.randi() % 128, c)
	var s := StyleBoxTexture.new()
	s.texture = ImageTexture.create_from_image(img)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.set_content_margin_all(18)
	return s


func _unhandled_input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed("pause"):
		close_window()
		get_viewport().set_input_as_handled()


func open() -> void:
	super()
	if is_open() and Story.is_done("arrival"):
		Story.set_flag("council_notice")


## A fresh patch of cork to pin sheets on, in one of the tabs.
func _cork(tab: String) -> HFlowContainer:
	var list := _clear(tab)
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 20)
	flow.add_theme_constant_override("v_separation", 22)
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	list.add_child(flow)
	flow.sort_children.connect(func() -> void: _tilt.call_deferred())
	return flow


## Pins a sheet of paper to the board. Returns its inside, so a button can go on it.
func _sheet(flow: HFlowContainer, title: String, body: String, tint := UITheme.PAPER, width := SHEET_W) -> VBoxContainer:
	var sheet := PanelContainer.new()
	sheet.theme = UITheme.paper_theme()
	sheet.add_theme_stylebox_override("panel", UITheme.sheet_box(tint))
	sheet.custom_minimum_size.x = width
	flow.add_child(sheet)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	sheet.add_child(v)
	var h := absi(hash(title + body))
	var pin := Panel.new()
	var pin_style := StyleBoxFlat.new()
	pin_style.bg_color = PINS[h % PINS.size()]
	pin_style.set_corner_radius_all(8)
	pin_style.shadow_color = Color(0, 0, 0, 0.4)
	pin_style.shadow_size = 2
	pin_style.shadow_offset = Vector2(1, 2)
	pin.add_theme_stylebox_override("panel", pin_style)
	pin.custom_minimum_size = Vector2(15, 15)
	pin.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pin.position.y = -10
	v.add_child(pin)
	if title != "":
		var t := UITheme.make_label(title, 21)
		t.add_theme_font_override("font", UITheme.hand_font())
		t.add_theme_color_override("font_color", UITheme.PAPER_HEAD)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
	if body != "":
		var b := UITheme.make_label(body, 16)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(b)
	_sheets.append([sheet, (float(h % 7) - 3.0) * 0.55])
	return v


## A stamp across the bottom of a sheet ("FUNDED", "DONE"...).
func _stamp(v: VBoxContainer, text: String, col := Color(0.2, 0.5, 0.25)) -> void:
	var s := UITheme.make_label(text, 20, true)
	s.add_theme_color_override("font_color", col)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.rotation_degrees = -4.0
	v.add_child(s)


func _sheet_button(v: VBoxContainer, text: String, cb: Callable, enabled := true) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(160, 38)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.disabled = not enabled
	b.pressed.connect(cb)
	v.add_child(b)


## Pinned paper is never quite straight. (The board lays sheets out straight, so tip
## them again each time it does.)
func _tilt() -> void:
	for pair in _sheets:
		var sheet := pair[0] as Control
		if is_instance_valid(sheet):
			sheet.pivot_offset = sheet.size * 0.5
			sheet.rotation_degrees = float(pair[1])


func _refresh() -> void:
	_sheets.clear()
	_line.text = "Town spirit: %s (%d)   -   You have %s." % [Story.stage_name(), Story.revival, UITheme.coins(Progress.coins)]
	var notes := _cork("Notices")
	var goal := Story.goal_lines()
	_sheet(notes, String(goal[0]), String(goal[1]))
	if Story.is_done("arrival") and not Story.is_done("signs_of_life"):
		_sheet(notes, "NOTICE FROM VALLEY DISTRICT COUNCIL", COUNCIL, Color(1.0, 0.88, 0.86))
	elif Story.is_done("signs_of_life"):
		_sheet(notes, "Council review POSTPONED", "Indefinitely! Route 0 and the post round stay. (Somebody has drawn a lot of exclamation marks.)", Color(0.88, 0.97, 0.86))
	var board := get_tree().current_scene.get_node_or_null("Locations/Fernhollow/NoticeBoard/Readable") as Readable
	if board:
		# The board's own odds and ends: one little sheet each.
		for chunk in board.text.split("\n\n", false):
			_sheet(notes, "", String(chunk).strip_edges(), Color(0.98, 0.96, 0.9).lerp(Color(1, 0.97, 0.8), float(absi(hash(chunk)) % 3) * 0.4))

	var jl := _cork("Odd Jobs")
	_sheet(jl, "Odd jobs", "Three new ones every morning. Take one, then hand the thing over to whoever asked.", Color(1, 0.97, 0.8))
	for job_id in Story.todays_jobs():
		var id := String(job_id)
		var taken: bool = Story.jobs["taken"].has(id)
		var done: bool = (Story.jobs["done"] as Array).has(id)
		var v := _sheet(jl, "Wanted", "%s\n\nPays %s." % [Story.job_text(id), UITheme.coins(Story.job_pay(id))])
		if done:
			_stamp(v, "DONE  ✓")
		elif taken:
			_stamp(v, "TAKEN", Color(0.45, 0.3, 0.15))
		else:
			_sheet_button(v, "Take job", func() -> void:
				Story.take_job(id)
				_refresh())

	var pl := _cork("Projects")
	for pid in Story.defs["projects"]:
		var p: Dictionary = Story.project_spec(pid)
		var id2 := String(pid)
		if Story.has_project(id2):
			_stamp(_sheet(pl, String(p["name"]), String(p["desc"]), Color(0.9, 0.97, 0.86)), "FUNDED  ✓")
			continue
		if not Story.meets(String(p.get("requires", ""))):
			_sheet(pl, String(p["name"]), "Not yet: %s." % _why(String(p.get("requires", ""))), Color(0.82, 0.8, 0.76))
			continue
		var v2 := _sheet(pl, String(p["name"]), "%s\n\nCost: %d coins." % [p["desc"], int(p["cost"])])
		_sheet_button(v2, "Fund it", func() -> void:
			Story.fund(id2)
			_refresh(), Progress.coins >= int(p["cost"]))

	_refresh_business()
	_refresh_everything()
	_tilt.call_deferred()


## The 100% list. Nothing here is needed for the ending - it's for people who like ticking things off.
func _refresh_everything() -> void:
	var el := _cork("Everything")
	var have := 0.0
	var rows: Array = Story.completion()
	for r in rows:
		have += clampf(float(r[1]) / maxf(float(r[2]), 1.0), 0.0, 1.0)
	var lines: Array = []
	for r in rows:
		var done: bool = int(r[1]) >= int(r[2])
		lines.append("%s  %s   %d / %d" % ["✓" if done else "·", r[0], r[1], r[2]])
	_sheet(el, "Fernhollow %d%% complete" % roundi(have / maxf(rows.size(), 1.0) * 100.0),
		"For the completionists. None of this is needed to finish the story.\n\n" + "\n".join(lines), UITheme.PAPER, 560.0)


## Your farm, stall, kitchen and post round at a glance, plus upgrades to buy.
func _refresh_business() -> void:
	var bl := _cork("Your Business")
	var lines: Array = []
	lines.append("%s. %s" % [TimeManager.season_name(), ["Carrots grow best in spring.", "Long bright days.", "Pumpkins grow best in autumn.", "Everything grows a night slower in winter."][TimeManager.season()]])
	if Story.has_project("farm_fields"):
		var ready := 0
		var growing := 0
		for i in Story.plot_count():
			match Story.plot_state(i):
				"ready": ready += 1
				"growing": growing += 1
		lines.append("Farm: %d beds - %d ready to harvest, %d growing, %d empty." % [Story.plot_count(), ready, growing, Story.plot_count() - ready - growing])
	if Story.has_project("produce_stall"):
		lines.append("Stall: %d / %d on display, %d coins in the tin. Wanted today: %s (double price)." % [(Story.stall["stock"] as Array).size(), Story.stall_capacity(), int(Story.stall["takings"]), Progress.item_display_name(Story.demand_today()).to_lower()])
	if Story.has_project("post_office"):
		lines.append("Post: %s" % ("round taken, %d parcels left to deliver." % Story.deliveries.size() if Story.delivery_day == TimeManager.day else "today's round is waiting at the parcel rack by the post office."))
	if Story.is_fair_day():
		lines.append(Story.fair_name().to_upper() + " TODAY - enter a pumpkin or a dish at the judging table before 4 PM.")
	else:
		lines.append("Next fair: day %d." % (TimeManager.day + Story.FAIR_EVERY - TimeManager.day % Story.FAIR_EVERY))
	if lines.size() <= 2:
		lines.insert(1, "Nothing to run yet. Fund the farm, the fields and a stall in Projects to get started.")
	_sheet(bl, "Today", "\n".join(lines), Color(1, 0.97, 0.8), 400.0)
	for uid in Story.defs["upgrades"]:
		var u: Dictionary = Story.upgrade_spec(uid)
		var id := String(uid)
		if Story.upgrades.has(id):
			_stamp(_sheet(bl, String(u["name"]), String(u["desc"]), Color(0.9, 0.97, 0.86)), "BOUGHT  ✓")
			continue
		if not Story.meets(String(u.get("requires", ""))):
			_sheet(bl, String(u["name"]), "Not yet: %s." % _why(String(u.get("requires", ""))), Color(0.82, 0.8, 0.76))
			continue
		var v := _sheet(bl, String(u["name"]), "%s\n\nCost: %d coins." % [u["desc"], int(u["cost"])])
		_sheet_button(v, "Buy", func() -> void:
			Story.buy_upgrade(id)
			_refresh(), Progress.coins >= int(u["cost"]))


func _why(requires: String) -> String:
	var r := requires.split(":")
	match r[0]:
		"stage": return "town spirit must reach %s" % Story.stage_name(int(r[1]))
		"project": return "needs %s first" % Story.project_spec(r[1])["name"]
		"upgrade": return "needs %s first" % Story.upgrade_spec(r[1])["name"]
		"quest": return "keep following the story"
	return "later"
