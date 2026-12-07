extends CanvasLayer
## Esc menu: resume, journal (secrets & places), settings, controls, quit.

const CONTROLS := "MOVE\n   W A S D  /  left stick\n   Space - jump        Shift - run\n\nCAMERA\n   Mouse  /  right stick\n   Scroll wheel - zoom in & out\n\nINTERACT\n   E - use, open, sit, read, pick up, drop, pet\n   E while carrying food - offer it to an animal\n   Q - put what you're carrying in your bag     I / Tab - open your bag\n   X - pack up furniture you placed (in your home)\n   Hold Left Mouse, release - throw what you're carrying\n   Walk into things to push them\n\nOTHER\n   Hold T - fast-forward time\n   F11 - fullscreen     F3 - FPS counter\n   Esc - this menu"

var _panel: PanelContainer
var _journal: VBoxContainer
var _collection: VBoxContainer
var _story: VBoxContainer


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
	_panel.offset_left = -470
	_panel.offset_right = 470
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
	var sscroll := ScrollContainer.new()
	sscroll.name = "Story"
	sscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(sscroll)
	_story = VBoxContainer.new()
	_story.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_story.add_theme_constant_override("separation", 4)
	sscroll.add_child(_story)
	var scroll := ScrollContainer.new()
	scroll.name = "Journal"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	_journal = VBoxContainer.new()
	_journal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_journal.add_theme_constant_override("separation", 4)
	scroll.add_child(_journal)
	var cscroll := ScrollContainer.new()
	cscroll.name = "Collection"
	cscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(cscroll)
	_collection = VBoxContainer.new()
	_collection.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_collection.add_theme_constant_override("separation", 4)
	cscroll.add_child(_collection)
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
	_button(row, "Save", _save)
	_button(row, "Title Screen", _to_title)
	_button(row, "Quit Game", func() -> void:
		SaveGame.save_game()
		get_tree().quit())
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
	_refresh_story()
	_refresh_journal()
	_refresh_collection()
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


func _line(text: String, size := 18, col := Color.WHITE) -> void:
	var l := UITheme.make_label(text, size, size >= 20)
	l.modulate = col
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story.add_child(l)


## The story so far, favours, today's jobs and the town's spirit.
func _refresh_story() -> void:
	for c in _story.get_children():
		c.queue_free()
	var gold := Color(1, 0.88, 0.55)
	var dim := Color(1, 1, 1, 0.55)
	var s: Dictionary = Story.defs["stages"][Story.stage()]
	var goal := Story.goal_lines()
	_line(String(goal[0]), 20, gold)
	_line("   " + String(goal[1]), 17)
	_line(" ", 8)
	_line("FERNHOLLOW IS %s" % String(s["name"]).to_upper(), 22)
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.value = Story.stage_progress()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 12)
	_story.add_child(bar)
	_line("   %s  (town spirit %d)" % [s["blurb"], Story.revival], 17, dim)
	_line(" ", 8)
	_line("THE STORY", 20)
	var chapters: Array = Story.defs["quests"].keys()
	chapters.sort_custom(func(a, b) -> bool: return int(Story.spec(a)["chapter"]) < int(Story.spec(b)["chapter"]))
	for id in chapters:
		var q := Story.spec(id)
		if Story.is_done(id):
			_line("   ✓ %d. %s - %s" % [q["chapter"], q["title"], q.get("done", "")], 17, gold)
		elif Story.is_active(id):
			_line("   ★ %d. %s%s" % [q["chapter"], q["title"], "  (optional)" if q.get("optional", false) else ""], 19)
			_line("        %s" % q.get("summary", ""), 16, dim)
			_line("        → %s" % Story.current_step(id).get("text", ""), 17, gold)
		else:
			_line("   ?  Chapter %d%s" % [int(q["chapter"]), " (optional)" if q.get("optional", false) else ""], 17, dim)
	_line(" ", 8)
	_line("FAVOURS  (%d done)" % Story.favours_done(), 20)
	var any := false
	for id in Story.state:
		if Story.is_favour(id):
			any = true
			var f := Story.spec(id)
			if Story.is_done(id):
				_line("   ✓ %s" % f["title"], 17, gold)
			else:
				_line("   ★ %s  →  %s" % [f["title"], Story.current_step(id).get("text", "")], 17)
	if not any:
		_line("   Nobody's asked you for anything yet. Get to know people - they'll open up.", 17, dim)
	_line(" ", 8)
	_line("ODD JOBS TODAY", 20)
	if (Story.jobs.get("taken", {}) as Dictionary).is_empty():
		_line("   None taken. The Town Board in the square has three new ones every morning.", 17, dim)
	for job_id in Story.jobs.get("taken", {}):
		_line("   ★ %s  (%s)" % [Story.job_text(job_id), UITheme.coins(Story.job_pay(job_id))], 17)
	_line(" ", 8)
	_line("TOWN PROJECTS  %d / %d" % [Story.projects.size(), (Story.defs["projects"] as Dictionary).size()], 20)
	for pid in Story.defs["projects"]:
		var p := Story.project_spec(pid)
		_line(("   ✓ " if Story.has_project(pid) else "   ·  ") + String(p["name"]), 17, gold if Story.has_project(pid) else dim)


## Collectible sets, plus this playthrough's small finds.
func _refresh_collection() -> void:
	for c in _collection.get_children():
		c.queue_free()
	for set_id in DiscoveryManager.COLLECTIONS:
		var spec: Dictionary = DiscoveryManager.COLLECTIONS[set_id]
		var items: Dictionary = spec["items"]
		_collection.add_child(UITheme.make_label("%s  %d / %d" % [String(spec["title"]).to_upper(), DiscoveryManager.collected_count(set_id), items.size()], 20, true))
		for item_id in items:
			var got := DiscoveryManager.has_item(set_id, item_id)
			var l := UITheme.make_label(("   ✿  " + String(items[item_id])) if got else "   ?  ???", 18)
			l.modulate = Color(1, 0.88, 0.55) if got else Color(1, 1, 1, 0.5)
			_collection.add_child(l)
		_collection.add_child(UITheme.make_label(" ", 8))
	var wf := get_tree().get_first_node_in_group("wild_finds") as WildFinds
	if wf:
		_collection.add_child(UITheme.make_label("SMALL FINDS THIS TRIP  %d / %d" % [wf.found.size(), wf.total()], 20, true))
		_collection.add_child(UITheme.make_label("   Every visit, the wilds hide different things. Wander off the paths.", 16))
		for kind in wf.found:
			_collection.add_child(UITheme.make_label("   ✿  " + String(WildFinds.TITLES[kind]).capitalize(), 18))


## Field guide, animal friends and pets.
func _add_wildlife() -> void:
	var w := get_tree().get_first_node_in_group("wildlife") as Wildlife
	if w == null:
		return
	_journal.add_child(UITheme.make_label("WILDLIFE  -  field guide %d / %d" % [w.seen.size(), Species.GUIDE.size()], 20, true))
	var names: Array = []
	for s in Species.GUIDE:
		names.append(Species.get_spec(s)["name"] if w.seen.has(s) else "???")
	if w.stag_seen:
		names.append("White Stag (!)")
	var guide := UITheme.make_label("   " + ",  ".join(names), 18)
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_journal.add_child(guide)
	for p: Animal in w.pets():
		_journal.add_child(UITheme.make_label("   ♥  %s, your %s  (%s)" % [p.animal_name, p.display_name().to_lower() if p.animal_name == "" else p.species, "with you" if p.pet_following else "waiting where you left them"], 18))
	if not w.friends.is_empty():
		var f := UITheme.make_label("   Animal friends: " + ", ".join(w.friends), 18)
		f.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_journal.add_child(f)
	elif w.pets().is_empty():
		_journal.add_child(UITheme.make_label("   No animal friends yet. Walk, don't run. Food helps.", 18))


func _refresh_journal() -> void:
	for c in _journal.get_children():
		c.queue_free()
	var how_long := "Your first day in the valley." if TimeManager.day <= 1 else ("Your second day here." if TimeManager.day == 2 else "You've been out here %d days now." % TimeManager.day)
	_journal.add_child(UITheme.make_label("Day %d, %s.  %s" % [TimeManager.day, TimeManager.get_clock_text(), how_long], 18))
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
	_add_wildlife()
	_journal.add_child(UITheme.make_label(" ", 8))
	_journal.add_child(UITheme.make_label("SECRETS  %d / %d   (little extras - none are needed to finish the story)" % [DiscoveryManager.secret_count(), DiscoveryManager.secret_total()], 20, true))
	for id in DiscoveryManager.SECRETS:
		var s: Dictionary = DiscoveryManager.SECRETS[id]
		var found := DiscoveryManager.has_secret(id)
		var l := UITheme.make_label(("   ★  " + s["title"]) if found else ("   ?  " + s["hint"]), 18)
		l.modulate = Color(1, 0.88, 0.55) if found else Color(1, 1, 1, 0.6)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_journal.add_child(l)
