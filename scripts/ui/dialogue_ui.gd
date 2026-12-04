extends CanvasLayer
## Conversation window for talking to villagers. Lines are picked from the
## villager's NPCProfile plus what they're doing right now, the time of day,
## and what they remember about you.
## Keys: 1-5 pick an option, Esc leaves.

const MOOD := {
	"work": ["Busy, busy! Well. Busy-ish.", "Working. Obviously.", "Just minding the shop. Literally."],
	"fish": ["Waiting for the fish to cooperate.", "Shh, you'll scare them. Not that there are any."],
	"sit": ["Just resting my legs. Lovely spot, this.", "Doing a bit of sitting. Highly recommended."],
	"garden": ["Up to my elbows in petunias.", "These flowers won't water themselves. Well. Sometimes it rains."],
	"stargaze": ["Shh. I'm watching the sky. Tonight could be the night.", "Keep your eyes up. You'll see."],
	"deliver": ["Delivering the post! Well, mostly leaflets.", "Neither rain nor sleet nor gnome shall stop me."],
	"shop": ["Picking up a few bits.", "Just browsing. Mabel hates that."],
	"socialize": ["Just catching up with the neighbours.", "You know how it is. Gossip doesn't share itself."],
	"relax": ["Just putting my feet up. Make yourself at home.", "Ah, my favourite chair. Don't tell the other chairs."],
	"festival": ["Isn't this wonderful? Lantern Night is the best night of the year!", "I've danced so much my feet have gone on strike."],
	"search_dog": ["Have you seen Biscuit? Little brown dog? He's never wandered this far before...", "We've looked everywhere. He could be anywhere out there!"],
	"feed_ducks": ["Feeding the ducks. They're terrible company, but very honest.", "Bread for the ducks. Don't tell them it's stale."],
	"fetch_water": ["Flowers get thirsty too, you know."],
}

var _npc: NPC
var _panel: PanelContainer
var _name: Label
var _rel: Label
var _text: Label
var _options: VBoxContainer
var _text_tween: Tween


func _ready() -> void:
	layer = 7
	var root := Control.new()
	root.theme = UITheme.get_theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	root.add_child(_panel)
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -470
	_panel.offset_right = 470
	_panel.offset_top = -360
	_panel.offset_bottom = -24
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	_name = UITheme.make_label("", 30, true)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_name)
	_rel = UITheme.make_label("", 16)
	_rel.modulate = Color(1, 0.88, 0.6)
	head.add_child(_rel)
	_text = UITheme.make_label("", 21)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.y = 56
	v.add_child(_text)
	_options = VBoxContainer.new()
	_options.add_theme_constant_override("separation", 6)
	v.add_child(_options)
	_panel.visible = false
	EventBus.start_dialogue.connect(func(n: Node) -> void: open(n as NPC))


func is_open() -> bool:
	return _panel.visible


func open(n: NPC) -> void:
	if n == null or is_open():
		return
	_npc = n
	var player := get_tree().get_first_node_in_group("player") as Node3D
	n.begin_talk(player)
	if player is Player:
		(player as Player).camera_rig.focus_on(n)
		(player as Player).visual.set_facing(n.global_position - player.global_position)
	EventBus.input_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_panel.visible = true
	_show(_greeting())
	_update_header()


func close() -> void:
	if not is_open():
		return
	_panel.visible = false
	if _npc and is_instance_valid(_npc):
		_npc.end_talk()
	var player := get_tree().get_first_node_in_group("player") as Player
	if player:
		player.camera_rig.focus_on(null)
	_npc = null
	EventBus.input_locked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if not is_open():
		return
	if event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if k >= KEY_1 and k <= KEY_9:
			var i := k - KEY_1
			var buttons := _options.get_children()
			if i < buttons.size():
				(buttons[i] as Button).pressed.emit()
				get_viewport().set_input_as_handled()


func _update_header() -> void:
	_name.text = _npc.profile.npc_name if _npc.memory["met"] else "%s (%s)" % [_npc.profile.npc_name, _npc.profile.title]
	_rel.text = NPC.relationship_label(_npc.player_affinity, _npc.memory["met"])


func _show(text: String) -> void:
	_text.text = text
	_text.visible_ratio = 0.0
	if _text_tween:
		_text_tween.kill()
	_text_tween = create_tween()
	_text_tween.tween_property(_text, "visible_ratio", 1.0, clampf(text.length() * 0.018, 0.2, 2.0))
	_build_options()


func _build_options() -> void:
	for c in _options.get_children():
		c.queue_free()
	var opts := [
		["How are you?", _ask_mood],
		["Tell me about yourself.", _ask_about],
		["Any tips for a newcomer?", _ask_tip],
		["Heard anything strange lately?", _ask_rumor],
		["Goodbye.", close],
	]
	for i in opts.size():
		var b := Button.new()
		b.text = "%d.  %s" % [i + 1, opts[i][0]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 19)
		b.pressed.connect(opts[i][1])
		b.focus_mode = Control.FOCUS_NONE
		_options.add_child(b)


# --- Lines -------------------------------------------------------------------

func _pick(arr: PackedStringArray, fallback: String) -> String:
	return arr[randi() % arr.size()] if not arr.is_empty() else fallback


func _greeting() -> String:
	var p := _npc.profile
	var mem := _npc.memory
	mem["talks"] += 1
	if not mem["met"]:
		mem["met"] = true
		_npc.change_affinity(0.05)
		_check_met_everyone()
		if p.meet_secret != "":
			DiscoveryManager.find_secret(p.meet_secret)
		return p.greeting_first
	var heard := _gossip_line()
	if heard != "":
		return heard
	var line := ""
	if mem["hits"] > 0 and mem.get("hit_mentioned", 0) < mem["hits"]:
		mem["hit_mentioned"] = mem["hits"]
		line = "You're the one who threw something at me. I haven't forgotten. "
	if _npc.player_affinity < -0.3:
		return line + "Oh. It's you."
	if TimeManager.is_between(22.0, 5.0):
		line += "Bit late to be wandering about, isn't it? "
	return line + _pick(p.greetings, "Hello again.")


func _ask_mood() -> void:
	var act := _npc.brain.current_activity_name()
	var lines: Array = MOOD.get(act, ["Oh, just pottering about.", "Can't complain. Well, I can, but I won't."])
	var line: String = lines[randi() % lines.size()]
	if _npc.profile.grumpy > 0.6 and randf() < 0.5:
		line = "Could be better. Could be worse. Mostly could be better."
	if _npc.brain.energy < 0.35:
		line += " A bit tired, if I'm honest."
	_show(line)


func _ask_about() -> void:
	_show(_npc.profile.about_me if _npc.profile.about_me != "" else "Not much to tell, really.")


func _ask_tip() -> void:
	var tips := _npc.profile.town_tips
	if tips.is_empty():
		_show("Just enjoy yourself. That's the whole tip.")
		return
	var i: int = _npc.memory["tip_i"] % tips.size()
	_npc.memory["tip_i"] += 1
	_show(tips[i])


func _ask_rumor() -> void:
	var ev := get_tree().get_first_node_in_group("town_events") as TownEvents
	if ev and randf() < 0.6:
		var line := _event_rumor(ev)
		if line != "":
			_show(line)
			return
	var list := _npc.profile.rumors
	if DiscoveryManager.has_secret("beacon") and not _npc.profile.rumors_late.is_empty():
		list = _npc.profile.rumors_late
	if list.is_empty():
		_show("Strange? Here? Never. Well. Define strange.")
		return
	var i: int = _npc.memory["rumor_i"] % list.size()
	_npc.memory["rumor_i"] += 1
	_show(list[i])


func _check_met_everyone() -> void:
	var m := get_tree().get_first_node_in_group("npc_manager") as NPCManager
	if m == null:
		return
	var met: Array = m.met_villagers().map(func(n: NPC) -> String: return n.profile.id)
	var town := ["mabel", "gerald", "otis", "hattie", "juniper", "toby"]
	if town.all(func(id: String) -> bool: return met.has(id)):
		DiscoveryManager.find_secret("local")
	if ["ada", "nell", "wendell"].all(func(id: String) -> bool: return met.has(id)):
		DiscoveryManager.find_secret("salty")


## If they've heard something about the player through the grapevine, say so.
func _gossip_line() -> String:
	var m := get_tree().get_first_node_in_group("npc_manager") as NPCManager
	if m == null:
		return ""
	var item := m.untold_news(_npc)
	if item.is_empty():
		return ""
	var tone: float = item["tone"]
	var text := String(item["text"]).replace("the newcomer", "you")
	if tone > 0.0:
		return "Oh, I heard " + text.replace("!", ".") + " That was really nice of you."
	return "I heard " + text + " " + ["What was that about?", "I hope it was an accident.", "We don't do that sort of thing round here."][randi() % 3]


## Something to say about today's town events.
func _event_rumor(ev: TownEvents) -> String:
	var id := _npc.profile.id
	if ev.is_active("lost_dog"):
		if id == "otis" or id == "hattie":
			return "Biscuit's gone missing! He's never run off before. If you see a little brown dog out in the wilds... please bring him home."
		return "Did you hear? Otis and Hattie's dog Biscuit has gone missing. Poor things are beside themselves."
	if ev.is_active("festival"):
		return "It's Lantern Night tonight! Lanterns go up in the square at seven, and there's music. You have to come."
	if ev.is_active("market"):
		return "It's Market Day! Well. Hattie's stall plus the usual. But we make a fuss about it."
	if ev.is_active("power_cut"):
		if not EventBus.power_on:
			return "The power's out! The fuse box is round by the post office. Somebody ought to flip it. Somebody young."
		return "The electricity board posted a notice. Apparently the lights might go out tonight. Exciting."
	if ev.is_active("visitor") and TimeManager.is_night():
		return "There's someone up on Lookout Hill tonight. Long coat. Just standing there. Looking up."
	return ""