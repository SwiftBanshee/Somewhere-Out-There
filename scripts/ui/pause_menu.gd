extends CanvasLayer
## Esc menu, made to look like your journal (a leather notebook with lined pages):
## the story, your notes, achievements, the hidden ??? list for achievement hunters,
## settings and controls.

const CONTROLS := "MOVE\n   W A S D  /  left stick\n   Space - jump        Shift - run\n\nCAMERA\n   Mouse  /  right stick\n   V (or click the right stick) - first person / third person\n   Scroll wheel - zoom in & out (scroll all the way in for first person)\n\nINTERACT\n   E - use, open, sit, read, pick up, drop, pet\n   E while carrying food - offer it to an animal\n   Q - put what you're carrying in your bag     I / Tab - open your bag\n   X - pack up furniture you placed (in your home)\n   Hold Left Mouse, release - throw what you're carrying\n   Walk into things to push them\n\nOTHER\n   Hold T - fast-forward time\n   F11 - fullscreen     F3 - FPS counter\n   Esc - this journal"

var _panel: PanelContainer
var _date: Label
var _story: VBoxContainer
var _journal: VBoxContainer
var _achievements: VBoxContainer
var _hidden: VBoxContainer
var _tabs: TabContainer


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.get_theme()
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.08, 0.6)
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# The cover, and the page inside it.
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UITheme.cover_box())
	root.add_child(_panel)
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -500
	_panel.offset_right = 500
	_panel.offset_top = -350
	_panel.offset_bottom = 350
	var page := PanelContainer.new()
	page.theme = UITheme.paper_theme()
	page.add_theme_stylebox_override("panel", UITheme.page_box(30))
	_panel.add_child(page)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	page.add_child(v)

	var head := HBoxContainer.new()
	v.add_child(head)
	var title := UITheme.make_label("My Journal", 40)
	title.add_theme_font_override("font", UITheme.hand_font())
	title.add_theme_color_override("font_color", UITheme.PAPER_HEAD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_date = UITheme.make_label("", 18)
	_date.add_theme_font_override("font", UITheme.hand_font())
	_date.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_date)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_tabs)
	_story = _page_tab("Story")
	_journal = _page_tab("Notes")
	_achievements = _page_tab("Achievements")
	_hidden = _page_tab("Hidden (???)")
	var settings := SettingsPanel.new()
	settings.name = "Settings"
	_tabs.add_child(settings)
	var controls := UITheme.make_label(CONTROLS, 18)
	controls.name = "Controls"
	_tabs.add_child(controls)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	_button(row, "Resume", close)
	_button(row, "Save", _save)
	_button(row, "Title Screen", _to_title)
	_button(row, "Quit Game", func() -> void:
		SaveGame.save_game()
		get_tree().quit())
	visible = false


func _page_tab(tab_name: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = tab_name
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	return list


func _button(parent: Control, text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(190, 46)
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
	var how_long := "my first day in the valley" if TimeManager.day <= 1 else ("my second day here" if TimeManager.day == 2 else "%d days out here now" % TimeManager.day)
	_date.text = "Day %d, %s  -  %s" % [TimeManager.day, TimeManager.get_clock_text(), how_long]
	_refresh_story()
	_refresh_journal()
	_refresh_achievements()
	_refresh_hidden()
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var hud := get_tree().current_scene.get_node_or_null("HUD")
	if hud and hud.has_method("hide_hint"):
		hud.call("hide_hint")  # (the early controls reminder peeked out under the menu)


func close() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _save() -> void:
	if SaveGame.save_game():
		EventBus.notify.emit("Game saved.")
		close()
	else:
		EventBus.notify.emit("Couldn't save the game, sorry.")


func _to_title() -> void:
	SaveGame.save_game()  # never lose progress by going back to the title
	get_tree().paused = false
	TimeManager.running = false
	get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn")


## One line of writing on a page. kind: "" plain ink, "head" a handwritten heading,
## "done" brown-gold (ticked off), "dim" faded pencil, "now" the thing to do next.
func _add(list: VBoxContainer, text: String, kind := "", size := 18) -> Label:
	var l := UITheme.make_label(text, size + (6 if kind == "head" else 0))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	match kind:
		"head":
			l.add_theme_font_override("font", UITheme.hand_font())
			l.add_theme_color_override("font_color", UITheme.PAPER_HEAD)
		"done":
			l.add_theme_color_override("font_color", UITheme.PAPER_DONE)
		"dim":
			l.add_theme_color_override("font_color", Color(UITheme.PAPER_INK, 0.55))
		"now":
			l.add_theme_color_override("font_color", Color(0.15, 0.3, 0.55))
	list.add_child(l)
	return l


func _gap(list: VBoxContainer) -> void:
	list.add_child(UITheme.make_label(" ", 8))


func _clear(list: VBoxContainer) -> void:
	for c in list.get_children():
		c.queue_free()


## The story so far, favours, today's jobs and the town's spirit.
func _refresh_story() -> void:
	_clear(_story)
	var s: Dictionary = Story.defs["stages"][Story.stage()]
	var goal := Story.goal_lines()
	_add(_story, String(goal[0]), "head", 18)
	_add(_story, "   " + String(goal[1]))
	_gap(_story)
	_add(_story, "Fernhollow is %s" % String(s["name"]), "head", 18)
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.value = Story.stage_progress()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 12)
	_story.add_child(bar)
	_add(_story, "   %s  (town spirit %d)" % [s["blurb"], Story.revival], "dim", 17)
	_gap(_story)
	_add(_story, "The story", "head", 18)
	var chapters: Array = Story.defs["quests"].keys()
	chapters.sort_custom(func(a, b) -> bool: return int(Story.spec(a)["chapter"]) < int(Story.spec(b)["chapter"]))
	for id in chapters:
		var q := Story.spec(id)
		if Story.is_done(id):
			_add(_story, "   ✓ %d. %s - %s" % [q["chapter"], q["title"], q.get("done", "")], "done", 17)
		elif Story.is_active(id):
			_add(_story, "   ★ %d. %s%s" % [q["chapter"], q["title"], "  (optional)" if q.get("optional", false) else ""], "", 19)
			_add(_story, "        %s" % q.get("summary", ""), "dim", 16)
			_add(_story, "        → %s" % Story.current_step(id).get("text", ""), "now", 17)
		else:
			_add(_story, "   ?  Chapter %d%s" % [int(q["chapter"]), " (optional)" if q.get("optional", false) else ""], "dim", 17)
	_gap(_story)
	_add(_story, "Favours  (%d done)" % Story.favours_done(), "head", 18)
	var any := false
	for id in Story.state:
		if Story.is_favour(id):
			any = true
			var f := Story.spec(id)
			if Story.is_done(id):
				_add(_story, "   ✓ %s" % f["title"], "done", 17)
			else:
				_add(_story, "   ★ %s  →  %s" % [f["title"], Story.current_step(id).get("text", "")], "", 17)
	if not any:
		_add(_story, "   Nobody's asked me for anything yet. Get to know people - they'll open up.", "dim", 17)
	_gap(_story)
	_add(_story, "Odd jobs today", "head", 18)
	if (Story.jobs.get("taken", {}) as Dictionary).is_empty():
		_add(_story, "   None taken. The Town Board in the square has three new ones every morning.", "dim", 17)
	for job_id in Story.jobs.get("taken", {}):
		_add(_story, "   ★ %s  (%s)" % [Story.job_text(job_id), UITheme.coins(Story.job_pay(job_id))], "", 17)
	_gap(_story)
	_add(_story, "Town projects  %d / %d" % [Story.projects.size(), (Story.defs["projects"] as Dictionary).size()], "head", 18)
	for pid in Story.defs["projects"]:
		var p := Story.project_spec(pid)
		if Story.has_project(pid):
			_add(_story, "   ✓ " + String(p["name"]), "done", 17)
		else:
			_add(_story, "   ·  " + String(p["name"]), "dim", 17)


## Places, people and animals you've come across.
func _refresh_journal() -> void:
	_clear(_journal)
	_add(_journal, "Places I've found", "head", 18)
	if DiscoveryManager.locations.is_empty():
		_add(_journal, "   Nowhere yet. Go for a walk.", "dim")
	for id in DiscoveryManager.locations:
		_add(_journal, "   " + str(DiscoveryManager.locations[id]))
	_gap(_journal)
	_add(_journal, "People", "head", 18)
	var manager := get_tree().get_first_node_in_group("npc_manager") as NPCManager
	var met: Array = manager.met_villagers() if manager else []
	if met.is_empty():
		_add(_journal, "   I haven't met anyone yet. Say hello!", "dim")
	for n: NPC in met:
		var heart_n := clampi(int((n.player_affinity + 0.05) / 0.2), 0, 5)
		var hearts := (" " + "♥".repeat(heart_n)) if heart_n > 0 else ""
		var bday := ""
		if Bonds.is_birthday(n.profile.id):
			bday = "   - birthday TODAY!"
		elif Bonds.knows_birthday(n) and Bonds.birthday_text(n.profile.id) != "":
			bday = "   - birthday " + Bonds.birthday_text(n.profile.id)
		_add(_journal, "   %s - %s  (%s%s)%s" % [n.profile.npc_name, n.profile.title, NPC.relationship_label(n.player_affinity, true), hearts, bday], "done" if Bonds.is_birthday(n.profile.id) else "")
	_gap(_journal)
	var w := get_tree().get_first_node_in_group("wildlife") as Wildlife
	if w == null:
		return
	_add(_journal, "Wildlife I've spotted  (%d / %d)" % [w.seen.size(), Species.GUIDE.size()], "head", 18)
	var names: Array = []
	for sp in Species.GUIDE:
		if w.seen.has(sp):
			names.append(Species.get_spec(sp)["name"])
	if w.stag_seen:
		names.append("White Stag (!)")
	_add(_journal, ("   " + ",  ".join(names)) if not names.is_empty() else "   Nothing yet. Keep your eyes open.", "" if not names.is_empty() else "dim")
	for p: Animal in w.pets():
		_add(_journal, "   ♥  %s, my %s  (%s)" % [p.animal_name, p.display_name().to_lower() if p.animal_name == "" else p.species, "with me" if p.pet_following else "waiting where I left them"], "done")
	if not w.friends.is_empty():
		_add(_journal, "   Animal friends: " + ", ".join(w.friends), "done")
	elif w.pets().is_empty():
		_add(_journal, "   No animal friends yet. Walk, don't run. Food helps.", "dim")


## What you've earned: secrets found, collections and finds. (The still-hidden ones
## live on their own page, for the achievement hunters.)
func _refresh_achievements() -> void:
	_clear(_achievements)
	_add(_achievements, "Little extras - none of them are needed to finish the story.", "dim", 16)
	_add(_achievements, "Secrets found  %d / %d" % [DiscoveryManager.secret_count(), DiscoveryManager.secret_total()], "head", 18)
	var any := false
	for id in DiscoveryManager.SECRETS:
		if DiscoveryManager.has_secret(id):
			any = true
			var s: Dictionary = DiscoveryManager.SECRETS[id]
			_add(_achievements, "   ★  %s" % s["title"], "done")
			_add(_achievements, "        " + String(s["hint"]), "dim", 15)
	if not any:
		_add(_achievements, "   None yet. The valley's full of them. (See the Hidden page for clues.)", "dim")
	for set_id in DiscoveryManager.COLLECTIONS:
		var spec: Dictionary = DiscoveryManager.COLLECTIONS[set_id]
		var items: Dictionary = spec["items"]
		_gap(_achievements)
		_add(_achievements, "%s  %d / %d" % [spec["title"], DiscoveryManager.collected_count(set_id), items.size()], "head", 18)
		var got: Array = []
		for item_id in items:
			if DiscoveryManager.has_item(set_id, item_id):
				got.append(String(items[item_id]))
		_add(_achievements, ("   ✿  " + ",  ".join(got)) if not got.is_empty() else "   None yet.", "done" if not got.is_empty() else "dim")
	var wf := get_tree().get_first_node_in_group("wild_finds") as WildFinds
	if wf:
		_gap(_achievements)
		_add(_achievements, "Small finds this trip  %d / %d" % [wf.found.size(), wf.total()], "head", 18)
		_add(_achievements, "   Every visit, the wilds hide different things. Wander off the paths.", "dim", 16)
		for kind in wf.found:
			_add(_achievements, "   ✿  " + String(WildFinds.TITLES[kind]).capitalize(), "done")


## Everything still marked ??? in one place, with a clue where there is one.
func _refresh_hidden() -> void:
	_clear(_hidden)
	_add(_hidden, "For achievement hunters: everything I haven't found yet. Each clue is only a nudge.", "dim", 16)
	var left := DiscoveryManager.secret_total() - DiscoveryManager.secret_count()
	_add(_hidden, "Secrets  (%d still hidden)" % left, "head", 18)
	for id in DiscoveryManager.SECRETS:
		if not DiscoveryManager.has_secret(id):
			_add(_hidden, "   ?  " + String(DiscoveryManager.SECRETS[id]["hint"]))
	if left == 0:
		_add(_hidden, "   Every last one. Well done!", "done")
	for set_id in DiscoveryManager.COLLECTIONS:
		var spec: Dictionary = DiscoveryManager.COLLECTIONS[set_id]
		var items: Dictionary = spec["items"]
		var missing := items.size() - DiscoveryManager.collected_count(set_id)
		if missing <= 0:
			continue
		_gap(_hidden)
		_add(_hidden, "%s  (%d missing)" % [spec["title"], missing], "head", 18)
		_add(_hidden, "   " + "   ".join(_qs(missing)))
	if Progress.fish_log.size() < Progress.FISH.size():
		_gap(_hidden)
		_add(_hidden, "Fish not caught yet  (%d)" % (Progress.FISH.size() - Progress.fish_log.size()), "head", 18)
		for f in Progress.FISH:
			if not Progress.fish_log.has(f):
				var spec: Dictionary = Progress.FISH[f]
				var where := "the lake" if spec["water"] == "lake" else ("deep water, from a boat" if spec.get("deep", false) else "the sea")
				_add(_hidden, "   ?  ???  (%s%s)" % [where, ", at night" if spec.get("night", false) else ""])
	var w := get_tree().get_first_node_in_group("wildlife") as Wildlife
	if w:
		var unseen := 0
		for sp in Species.GUIDE:
			if not w.seen.has(sp):
				unseen += 1
		if unseen > 0:
			_gap(_hidden)
			_add(_hidden, "Wildlife not spotted yet  (%d)" % unseen, "head", 18)
			_add(_hidden, "   " + "   ".join(_qs(unseen)))
			_add(_hidden, "   Some only come out at night, some only in certain seasons.", "dim", 16)


func _qs(n: int) -> PackedStringArray:
	var out := PackedStringArray()
	for i in n:
		out.append("???")
	return out
