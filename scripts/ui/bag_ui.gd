extends MenuWindow
## Your bag (press I): things you've bagged with Q, furniture in storage,
## your outfit and your skills.


func _ready() -> void:
	_build("Your Bag", ["Bag", "Home", "Outfit", "Skills"])


func _unhandled_input(event: InputEvent) -> void:
	if is_open():
		if event.is_action_pressed("pause") or event.is_action_pressed("bag"):
			close_window()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("bag") and not EventBus.input_locked:
		open()
		get_viewport().set_input_as_handled()


func _refresh() -> void:
	_line.text = "%s   ·   %d / %d things in the bag" % [UITheme.coins(Progress.coins), Progress.bag.size(), Progress.BAG_SIZE]
	var bag := _clear("Bag")
	if Progress.bag.is_empty():
		_note(bag, "Empty. Hold something small and press Q to put it in your bag.")
	for i in Progress.bag.size():
		var e: Dictionary = Progress.bag[i]
		_row(bag, String(e["name"]), "Take out", _take_out.bind(i))
	_refresh_home()
	_refresh_outfit()
	_refresh_skills()


func _take_out(index: int) -> void:
	var p := _player()
	if p and p.interactor.is_carrying():
		EventBus.notify.emit("Your hands are full. Put down what you're holding first.")
		return
	close_window()
	Progress.take_out(index, p)


func _homes() -> Homes:
	return get_tree().get_first_node_in_group("homes") as Homes


func _refresh_home() -> void:
	var list := _clear("Home")
	var homes := _homes()
	var here := homes.home_at(_player().global_position) if homes else ""
	var owned: Array = []
	for id in Homes.HOMES:
		if Progress.owns(id):
			owned.append(Homes.HOMES[id]["name"])
	_heading(list, "YOUR HOMES")
	_note(list, ", ".join(owned) if not owned.is_empty() else "None yet. R.'s cabin in the woods might be waiting for someone... and the corner house is for sale.")
	_heading(list, "FURNITURE IN STORAGE")
	if Progress.furniture.is_empty():
		_note(list, "Nothing in storage. Mabel sells furniture.")
	elif here == "":
		_note(list, "Go to a home you own to place furniture.")
	for f in Progress.furniture:
		_row(list, "%s  x%d" % [Progress.FURNITURE[f]["name"], Progress.furniture[f]], "Place", _place.bind(String(f)), here != "")
	_note(list, "Tip: aim at furniture you placed and press X to pack it up again.")


func _place(furn_id: String) -> void:
	close_window()
	_homes().start_placing(furn_id)


func _refresh_outfit() -> void:
	var list := _clear("Outfit")
	_heading(list, "BODY")
	var bodies := Progress.available_bodies()
	for b in bodies:
		_row(list, String(bodies[b]) +("   (current)" if Progress.body == b else ""), "Choose", Progress.set_body.bind(String(b)), Progress.body != b)
	_heading(list, "HATS")
	for h in Progress.hats:
		_row(list, Progress.HATS[h]["name"] + ("   (wearing)" if Progress.hat == h else ""), "Wear", _wear_hat.bind(String(h)), Progress.hat != h)
	_heading(list, "JACKETS")
	for j in Progress.jackets:
		_row(list, Progress.JACKETS[j]["name"] + ("   (wearing)" if Progress.jacket == j else ""), "Wear", _wear_jacket.bind(String(j)), Progress.jacket != j)


func _wear_hat(h: String) -> void:
	Progress.wear(h, Progress.jacket)


func _wear_jacket(j: String) -> void:
	Progress.wear(Progress.hat, j)


func _refresh_skills() -> void:
	var list := _clear("Skills")
	for s in Progress.SKILLS:
		var lv := Progress.level(s)
		var x := int(Progress.xp.get(s, 0))
		var next := "max level" if lv >= Progress.LEVEL_XP.size() else "%d / %d xp" % [x, Progress.LEVEL_XP[lv]]
		_heading(list, "%s  -  level %d" % [Progress.SKILLS[s]["name"], lv])
		_note(list, "   %s   (%s)" % [Progress.SKILLS[s]["perk"], next])
	_note(list, "Fish, cook at the campfire, pick up collectibles and small finds, and feed animals to improve.")
	_heading(list, "FISH LOG  %d / %d" % [Progress.fish_log.size(), Progress.FISH.size()])
	for f in Progress.FISH:
		if Progress.fish_log.has(f):
			var e: Dictionary = Progress.fish_log[f]
			_note(list, "   %s  -  caught %d, best %.2f kg  (%s)" % [f, int(e["count"]), float(e["best"]), Progress.FISH[f]["water"]])
		else:
			_note(list, "   ???  (%s%s)" % [Progress.FISH[f]["water"], ", at night" if Progress.FISH[f].get("night", false) else ""])
	_heading(list, "STONE SKIPPING")
	_note(list, "   Best: %d skips" % Progress.best_skips if Progress.best_skips > 0 else "   No skips yet. Flat stones wash up by the lake and on the beach.")
