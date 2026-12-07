extends MenuWindow
## The Fernhollow town board: today's notices, odd jobs and town projects.

const COUNCIL := "NOTICE FROM VALLEY DISTRICT COUNCIL\nFernhollow has been placed under REVIEW for 'managed decline'. Route 0 and the postal round will be withdrawn unless the settlement shows measurable signs of life.\n\n(Underneath, in Hattie's handwriting: 'Signs of life? I'll give them signs of life.')"


func _ready() -> void:
	_build("Fernhollow Town Board", ["Notices", "Odd Jobs", "Projects", "Your Business", "Everything"])


func _unhandled_input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed("pause"):
		close_window()
		get_viewport().set_input_as_handled()


func open() -> void:
	super()
	if is_open() and Story.is_done("arrival"):
		Story.set_flag("council_notice")


func _refresh() -> void:
	_line.text = "Town spirit: %s (%d)   -   You have %s." % [Story.stage_name(), Story.revival, UITheme.coins(Progress.coins)]
	var notes := _clear("Notices")
	var goal := Story.goal_lines()
	_heading(notes, String(goal[0]))
	_note(notes, String(goal[1]))
	if Story.is_done("arrival") and not Story.is_done("signs_of_life"):
		_heading(notes, "PINNED, IN RED")
		_note(notes, COUNCIL)
	elif Story.is_done("signs_of_life"):
		_heading(notes, "PINNED, IN GREEN")
		_note(notes, "Council review POSTPONED INDEFINITELY. Route 0 and the post round stay. (Somebody has drawn a lot of exclamation marks.)")
	var board := get_tree().current_scene.get_node_or_null("Locations/Fernhollow/NoticeBoard/Readable") as Readable
	if board:
		_heading(notes, "EVERYTHING ELSE")
		_note(notes, board.text)

	var jl := _clear("Odd Jobs")
	_note(jl, "Small paid jobs, three new ones every morning. Take one, then hand the thing over to whoever asked.")
	for job_id in Story.todays_jobs():
		var id := String(job_id)
		var taken: bool = Story.jobs["taken"].has(id)
		var done: bool = (Story.jobs["done"] as Array).has(id)
		var label := "%s  -  %s" % [Story.job_text(id), UITheme.coins(Story.job_pay(id))]
		if done:
			_row(jl, "✓ " + label, "", Callable())
		else:
			_row(jl, label, "Taken" if taken else "Take job", func() -> void:
				Story.take_job(id)
				_refresh(), not taken)

	var pl := _clear("Projects")
	_note(pl, "Pay for something the town needs. Each one changes Fernhollow for good, and lifts the town's spirit.")
	for pid in Story.defs["projects"]:
		var p: Dictionary = Story.project_spec(pid)
		var id2 := String(pid)
		if Story.has_project(id2):
			_row(pl, "✓ " + String(p["name"]), "", Callable())
			continue
		if not Story.meets(String(p.get("requires", ""))):
			_row(pl, "?  %s  (not yet: %s)" % [p["name"], _why(String(p.get("requires", "")))], "", Callable())
			continue
		_row(pl, "%s  -  %d coins" % [p["name"], int(p["cost"])], "Fund", func() -> void:
			Story.fund(id2)
			_refresh(), Progress.coins >= int(p["cost"]))
		_note(pl, "      " + String(p["desc"]))


	_refresh_business()
	_refresh_everything()


## The 100% list. Nothing here is needed for the ending - it's for people who like ticking things off.
func _refresh_everything() -> void:
	var el := _clear("Everything")
	_note(el, "For the completionists. None of this is needed to finish the story.")
	var have := 0.0
	var rows: Array = Story.completion()
	for r in rows:
		have += clampf(float(r[1]) / maxf(float(r[2]), 1.0), 0.0, 1.0)
	_heading(el, "FERNHOLLOW %d%% COMPLETE" % roundi(have / maxf(rows.size(), 1.0) * 100.0))
	for r in rows:
		var done: bool = int(r[1]) >= int(r[2])
		_row(el, "%s  %s   %d / %d" % ["✓" if done else "·", r[0], r[1], r[2]], "", Callable())


## Your farm, stall, kitchen and post round at a glance, plus upgrades to buy.
func _refresh_business() -> void:
	var bl := _clear("Your Business")
	_heading(bl, "TODAY")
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
	for l in lines:
		_note(bl, l)
	_heading(bl, "UPGRADES")
	for uid in Story.defs["upgrades"]:
		var u: Dictionary = Story.upgrade_spec(uid)
		var id := String(uid)
		if Story.upgrades.has(id):
			_row(bl, "✓ " + String(u["name"]), "", Callable())
			continue
		if not Story.meets(String(u.get("requires", ""))):
			_row(bl, "?  %s  (not yet: %s)" % [u["name"], _why(String(u.get("requires", "")))], "", Callable())
			continue
		_row(bl, "%s  -  %d coins" % [u["name"], int(u["cost"])], "Buy", func() -> void:
			Story.buy_upgrade(id)
			_refresh(), Progress.coins >= int(u["cost"]))
		_note(bl, "      " + String(u["desc"]))


func _why(requires: String) -> String:
	var r := requires.split(":")
	match r[0]:
		"stage": return "town spirit must reach %s" % Story.stage_name(int(r[1]))
		"project": return "needs %s first" % Story.project_spec(r[1])["name"]
		"upgrade": return "needs %s first" % Story.upgrade_spec(r[1])["name"]
		"quest": return "keep following the story"
	return "later"
