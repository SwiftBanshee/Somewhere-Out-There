extends MenuWindow
## Your bag (press I): things you've bagged with Q, furniture in storage,
## your outfit and your skills.


## A little picture for each kind of thing (matched on its id, first match wins).
const ICONS := [["key", "🔑"], ["rod", "🎣"], ["soup", "🍲"], ["pie", "🥧"], ["crumble", "🥧"], ["supper", "🍽"],
	["baked_apple", "🍎"], ["apple", "🍎"], ["seeds", "🌱"], ["carrot", "🥕"], ["bread", "🍞"], ["fish", "🐟"],
	["boot", "🥾"], ["firewood", "🌲"], ["fragment", "💠"], ["bucket", "🧺"], ["stone", "⚫"], ["bedroll", "🛏"],
	["berr", "🍇"], ["mushroom", "🍄"], ["kite", "🪁"], ["marshmallow", "🍡"], ["bait", "🐛"], ["pumpkin", "🎃"],
	["parcel", "📦"], ["logbook", "📓"], ["letter", "✉"], ["shell", "🐚"], ["feather", "🍃"], ["flower", "🌼"]]


func _ready() -> void:
	_build("Your Bag", ["Bag", "Home", "Outfit", "Skills"])
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Stitched leather, like a satchel.
	var leather := StyleBoxFlat.new()
	leather.bg_color = Color(0.36, 0.22, 0.13, 0.98)
	leather.set_corner_radius_all(18)
	leather.set_border_width_all(3)
	leather.border_color = Color(0.85, 0.68, 0.42, 0.7)
	leather.set_expand_margin_all(4)
	leather.set_content_margin_all(26)
	leather.shadow_color = Color(0, 0, 0, 0.5)
	leather.shadow_size = 18
	_panel.add_theme_stylebox_override("panel", leather)
	_panel.offset_left = -440  # room for six pockets across
	_panel.offset_right = 440
	_panel.offset_top = -350
	_panel.offset_bottom = 350


static func icon_for(item_id: String) -> String:
	for pair in ICONS:
		if item_id.contains(String(pair[0])):
			return String(pair[1])
	return "✦"


## One square pocket in the bag: a picture, the name and what it's worth. Click to take it out.
func _slot(grid: GridContainer, e: Dictionary, index: int) -> void:
	var b := Button.new()
	b.custom_minimum_size = Vector2(124, 106)
	b.tooltip_text = "Take out " + String(e["name"])
	var id := String(e.get("id", ""))
	var spec: Dictionary = Progress.ITEMS.get(id, {})
	var tint: Color = spec.get("tint", Color(0.85, 0.7, 0.45))
	for state in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.24, 0.15, 0.09) if state == "normal" else Color(0.42, 0.28, 0.16)
		s.set_corner_radius_all(12)
		s.set_border_width_all(2 if state == "normal" else 3)
		s.border_color = tint.lerp(Color(0.9, 0.75, 0.5), 0.5) if state == "normal" else Color(1, 0.85, 0.5)
		if state == "focus":
			s.draw_center = false
		b.add_theme_stylebox_override(state, s)
	b.pressed.connect(_take_out.bind(index))
	grid.add_child(b)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	var icon := UITheme.make_label(icon_for(id), 40)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(icon)
	var name_l := UITheme.make_label(String(e["name"]), 14)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_l.custom_minimum_size.x = 110
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(name_l)
	var worth := int(spec.get("sell", 0))
	if worth > 0:
		var w := UITheme.make_label(UITheme.coins(worth), 12)
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		w.modulate = Color(1, 0.85, 0.5, 0.85)
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(w)


func _empty_slot(grid: GridContainer) -> void:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(124, 106)
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.2, 0.12, 0.07, 0.6)
	s.set_corner_radius_all(12)
	s.set_border_width_all(2)
	s.border_color = Color(0.6, 0.45, 0.3, 0.35)
	p.add_theme_stylebox_override("panel", s)
	grid.add_child(p)


func _unhandled_input(event: InputEvent) -> void:
	if is_open():
		if event.is_action_pressed("pause") or event.is_action_pressed("bag"):
			close_window()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("bag") and not EventBus.input_locked:
		open()
		get_viewport().set_input_as_handled()


func _refresh() -> void:
	_line.text = "💰 %s      ·      %d / %d pockets used" % [UITheme.coins(Progress.coins), Progress.bag.size(), Progress.BAG_SIZE]
	var bag := _clear("Bag")
	_note(bag, "Empty. Hold something small and press Q to put it in your bag." if Progress.bag.is_empty() else "Click something to take it out.")
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bag.add_child(grid)
	for i in Progress.BAG_SIZE:
		if i < Progress.bag.size():
			_slot(grid, Progress.bag[i], i)
		else:
			_empty_slot(grid)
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
			_note(list, "   🐟 %s  -  caught %d, best %.2f kg  (%s)" % [f, int(e["count"]), float(e["best"]), Progress.FISH[f]["water"]])
	if Progress.fish_log.size() < Progress.FISH.size():
		_note(list, "   %d still to catch (clues: Esc > Hidden (???))" % (Progress.FISH.size() - Progress.fish_log.size()))
	_heading(list, "STONE SKIPPING")
	_note(list, "   Best: %d skips" % Progress.best_skips if Progress.best_skips > 0 else "   No skips yet. Flat stones wash up by the lake and on the beach.")
