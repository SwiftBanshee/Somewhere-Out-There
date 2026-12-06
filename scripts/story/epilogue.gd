class_name Epilogue
extends CanvasLayer
## The end of the story. After the finale's choice: a few slow camera shots of
## the valley, each with a short caption about what became of the town, the farm
## and the people (it depends on what you did), then "The End", the credits and
## a choice: keep playing in this save, or go back to the title screen.
## Text lives in data/story/epilogue.json.

const DATA := "res://data/story/epilogue.json"
const FRIEND_AT := 0.4  ## affinity counted as a friend (same as the "Friend" label)

var _data: Dictionary = {}
var _root: Control
var _black: ColorRect
var _caption: PanelContainer
var _cap_title: Label
var _cap_text: Label
var _cap_hint: Label
var _end: Control
var _cam: Camera3D
var _hidden: Array = []
var _waiting := false
var _running := false

signal _advance


func _ready() -> void:
	add_to_group("epilogue")
	layer = 12
	var f := FileAccess.open(DATA, FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		_data = d if d is Dictionary else {}
	_root = Control.new()
	_root.theme = UITheme.get_theme()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_caption = PanelContainer.new()
	_root.add_child(_caption)
	_caption.anchor_left = 0.5
	_caption.anchor_right = 0.5
	_caption.anchor_top = 1.0
	_caption.anchor_bottom = 1.0
	_caption.offset_left = -460
	_caption.offset_right = 460
	_caption.offset_top = -250
	_caption.offset_bottom = -40
	_caption.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_caption.add_child(v)
	_cap_title = UITheme.make_label("", 30, true)
	v.add_child(_cap_title)
	_cap_text = UITheme.make_label("", 19)
	_cap_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cap_text.custom_minimum_size.x = 880
	v.add_child(_cap_text)
	_cap_hint = UITheme.make_label("[E] / click  continue", 15)
	_cap_hint.modulate = Color(1, 1, 1, 0.6)
	_cap_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_cap_hint)
	_caption.visible = false
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_black)
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.modulate.a = 0.0
	visible = false


func is_running() -> bool:
	return _running


func _unhandled_input(event: InputEvent) -> void:
	if not _waiting:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("jump") or event.is_action_pressed("ui_accept") \
			or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT):
		_waiting = false
		get_viewport().set_input_as_handled()
		_advance.emit()


# --- What to say --------------------------------------------------------------------

func _t(section: String, key: String) -> String:
	return String((_data.get(section, {}) as Dictionary).get(key, ""))


## The epilogue's shots, in order: [{title, text, at: Vector3 (look at), from: Vector3 (camera offset)}].
func build_cards(which: String) -> Array:
	var world := get_tree().current_scene
	var cards: Array = []
	var square := _spot(world, "Locations/Fernhollow", Vector3.ZERO)
	var thriving := Story.stage() >= 3
	cards.append({"title": _t("morning", "title"),
		"text": _t("morning", which) + "\n\n" + _t("morning", "high" if thriving else "low"),
		"at": square + Vector3(0, 2, 0), "from": Vector3(-16, 9, 18)})
	var farm_key := "fields" if Story.has_project("farm_fields") else ("repaired" if Story.has_project("farm_repair") else "plain")
	cards.append({"title": _t("farm", "title"), "text": _t("farm", farm_key),
		"at": _spot(world, "Locations/HollowFarm/Farmhouse", square) + Vector3(0, 2, 0), "from": Vector3(18, 10, 14)})
	var people := people_lines()
	for i in range(0, people.size(), 3):  # three people to a card
		cards.append({"title": "The People of Fernhollow" if i == 0 else "And...", "text": "\n\n".join(people.slice(i, i + 3)),
			"at": square + Vector3(0, 1.6, 0), "from": Vector3(9, 4, -11) if i == 0 else Vector3(-10, 4, -9)})
	var built: Array = []
	for pid in Story.defs.get("projects", {}):
		if Story.has_project(pid):
			built.append("·  " + String(Story.project_spec(pid)["name"]))
	cards.append({"title": _t("projects", "title"),
		"text": ("\n".join(built) + "\n\n" + _t("projects", "some")) if not built.is_empty() else _t("projects", "none"),
		"at": square + Vector3(0, 3, 0), "from": Vector3(20, 14, -6)})
	var lighthouse := world.find_child("Lighthouse", true, false) as Node3D
	if lighthouse and DiscoveryManager.locations.has("brindle_cove"):
		cards.append({"title": _t("cove", "title"), "text": _t("cove", "lit" if Story.has_project("lighthouse") else "dark"),
			"at": lighthouse.global_position + Vector3(0, 6, 0), "from": Vector3(-22, 6, 20)})
	cards.append({"title": _t("hill", "title"), "text": _t("hill", which),
		"at": _spot(world, "Locations/LookoutHill/StandingStones", square) + Vector3(0, 3, 0), "from": Vector3(-20, 8, 16)})
	return cards


## One line per villager you've met (friends first), from epilogue.json.
func people_lines() -> Array:
	var met: Array = []
	for n in get_tree().get_nodes_in_group("npc"):
		var npc := n as NPC
		if npc == null or not (_data.get("people", {}) as Dictionary).has(npc.profile.id):
			continue
		if met.any(func(m) -> bool: return (m as NPC).profile.id == npc.profile.id):
			continue
		met.append(npc)
	met.sort_custom(func(a, b) -> bool: return (a as NPC).player_affinity > (b as NPC).player_affinity)
	var out: Array = []
	for npc: NPC in met:
		var lines: Dictionary = _data["people"][npc.profile.id]
		out.append(String(lines["close" if npc.player_affinity >= FRIEND_AT else "else"]))
	return out.slice(0, 6)


func _spot(world: Node, path: String, fallback: Vector3) -> Vector3:
	var n := world.get_node_or_null(path) as Node3D
	return n.global_position if n else fallback


# --- Playing it ---------------------------------------------------------------------

func play(which: String) -> void:
	if _running:
		return
	_running = true
	visible = true
	EventBus.input_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var world := get_tree().current_scene
	await _fade(1.0, 1.2)
	# Morning, and everything else on screen put away.
	var now := fmod(TimeManager.minutes, TimeManager.MINUTES_PER_DAY)
	var to_morning := fposmod(8.0 * 60.0 - now, TimeManager.MINUTES_PER_DAY)
	if to_morning > 1.0:
		TimeManager.advance(to_morning)
	TimeManager.running = false
	for c in world.get_children():
		if c is CanvasLayer and c != self and (c as CanvasLayer).visible:
			_hidden.append(c)
			(c as CanvasLayer).visible = false
	_cam = Camera3D.new()
	_cam.far = 1200.0
	world.add_child(_cam)
	_cam.make_current()
	var regions := world.get_node_or_null("Regions")
	for card: Dictionary in build_cards(which):
		await _show_card(card, regions)
	_caption.visible = false
	await _fade(1.0, 1.5)
	mark_complete()
	_show_end(which)
	await _fade(0.0, 1.5)


## The save now says this story is finished.
func mark_complete() -> void:
	Story.set_flag("the_end")
	SaveGame.save_game()


func _show_card(card: Dictionary, regions: Node) -> void:
	var at: Vector3 = card["at"]
	var from: Vector3 = at + (card["from"] as Vector3)
	var terrain := get_tree().get_first_node_in_group("terrain") as Terrain
	if terrain:
		from.y = maxf(from.y, terrain.sample_height(from.x, from.z) + 3.0)
	_cam.global_position = from
	_cam.look_at(at)
	if regions and regions.has_method("update_now"):
		regions.call("update_now")
	# Drift slowly sideways while the caption is up.
	var side := _cam.global_basis.x * 4.0
	var drift := create_tween()
	drift.tween_method(func(k: float) -> void:
		_cam.global_position = from + side * k
		_cam.look_at(at), 0.0, 1.0, 14.0)
	_cap_title.text = String(card["title"])
	_cap_text.text = String(card["text"])
	_caption.visible = false
	# Fit the box to the words (grows upwards from the bottom of the screen).
	_caption.offset_top = _caption.offset_bottom - 40.0
	await get_tree().process_frame
	_caption.offset_top = _caption.offset_bottom - _caption.get_combined_minimum_size().y
	await _fade(0.0, 1.2)
	_caption.visible = true
	_caption.modulate.a = 0.0
	create_tween().tween_property(_caption, "modulate:a", 1.0, 0.5)
	if DevTools.args.has("epilogue_auto"):
		await get_tree().create_timer(float(DevTools.args.get("epilogue_auto", "2"))).timeout
	else:
		_waiting = true
		await _advance
	create_tween().tween_property(_caption, "modulate:a", 0.0, 0.4)
	await _fade(1.0, 0.9)
	drift.kill()


func _fade(to: float, secs: float) -> void:
	var tw := create_tween()
	tw.tween_property(_black, "modulate:a", to, secs)
	await tw.finished


# --- The End ------------------------------------------------------------------------

func _show_end(which: String) -> void:
	_end = Control.new()
	_root.add_child(_end)
	_root.move_child(_end, _black.get_index())  # under the black, so it fades in
	_end.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.07)
	_end.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	_end.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := UITheme.make_label("Somewhere Out There", 64, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var the_end := UITheme.make_label("The End", 34, true)
	the_end.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	the_end.modulate = Color(1, 0.88, 0.55)
	v.add_child(the_end)
	var stats := UITheme.make_label(end_summary(which), 19)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.modulate = Color(1, 1, 1, 0.8)
	v.add_child(stats)
	# Credits, rolling up through a window.
	var clip := Control.new()
	clip.clip_contents = true
	clip.custom_minimum_size = Vector2(760, 230)
	clip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(clip)
	var credits := UITheme.make_label(CREDITS, 18)
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credits.modulate = Color(1, 1, 1, 0.75)
	clip.add_child(credits)
	credits.custom_minimum_size.x = 760
	credits.position = Vector2(0, 230)
	var roll := create_tween().set_loops()
	roll.tween_property(credits, "position:y", -credits.get_minimum_size().y - 20.0, 26.0).from(230.0)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	v.add_child(row)
	var keep := Button.new()
	keep.text = "Keep playing"
	keep.custom_minimum_size = Vector2(260, 54)
	keep.pressed.connect(_keep_playing)
	row.add_child(keep)
	var menu := Button.new()
	menu.text = "Title screen"
	menu.custom_minimum_size = Vector2(260, 54)
	menu.pressed.connect(_to_title)
	row.add_child(menu)
	keep.grab_focus()


const CREDITS := "A homemade game\n\nMade with Godot 4\n\nThe valley, the villagers' voices, the animals,\nthe weather, the sounds and the music\nare all made by the game's own code\n\nCharacter models\nQuaternius - Ultimate Animated Character Pack (CC0)\n\nAnimals and vehicles\nQuaternius - Ultimate Animated Animal, Farm Animal,\nPublic Transport and Ships packs (CC0)\n\nThank you for helping Fernhollow.\nIt was quietly giving up before you came."


## "52 days in Fernhollow  ·  town spirit Thriving  ·  6 of 7 projects  ·  5 friends  ·  31 of 74 secrets"
func end_summary(which: String) -> String:
	var friends := 0
	for n in get_tree().get_nodes_in_group("npc"):
		if (n as NPC).player_affinity >= FRIEND_AT:
			friends += 1
	return "%d days in Fernhollow   ·   town spirit: %s   ·   %d of %d projects\n%d friends   ·   %d of %d secrets   ·   you %s" % [
		TimeManager.day, Story.stage_name(), Story.projects.size(), (Story.defs.get("projects", {}) as Dictionary).size(),
		friends, DiscoveryManager.secret_count(), DiscoveryManager.secret_total(),
		"stayed" if which == "stay" else "went, and came back"]


func _keep_playing() -> void:
	await _fade(1.0, 0.8)
	_end.queue_free()
	_end = null
	for c in _hidden:
		if is_instance_valid(c):
			(c as CanvasLayer).visible = true
	_hidden.clear()
	if _cam:
		_cam.queue_free()
		_cam = null
	var player := get_tree().get_first_node_in_group("player") as Player
	if player:
		player.camera_rig.camera.make_current()
	TimeManager.running = true
	EventBus.input_locked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _fade(0.0, 1.0)
	visible = false
	_running = false
	EventBus.notify.emit("The story's told. Fernhollow carries on, and so can you.")


func _to_title() -> void:
	get_tree().paused = false
	TimeManager.running = false
	EventBus.input_locked = false
	get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn")
