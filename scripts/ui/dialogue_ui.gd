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
var _opened_ms := 0
var _about_who: NPC  ## who "What do you make of ...?" asks about this time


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


var _babble_t := 0.0

## While their words type out, the villager babbles in their own voice.
func _process(delta: float) -> void:
	if is_open() and (_npc == null or not is_instance_valid(_npc) or not _npc.active):
		close()  # they've gone (a visitor leaving, someone moving away): don't talk to thin air
		return
	if not is_open() or _npc == null or _text.visible_ratio >= 1.0:
		return
	_babble_t -= delta
	if _babble_t > 0.0:
		return
	var p := _npc.profile
	_babble_t = randf_range(0.85, 1.2) / p.voice_speed
	var idx := int(_text.visible_ratio * _text.text.length())
	if idx >= _text.text.length():
		return
	var c := _text.text[idx]
	if c in ".,!?;:-\n":
		_babble_t += 0.12  # a little breath at punctuation
	elif c != " ":
		SoundBank.babble(_text.text, idx, p)
		_npc.speak_pulse()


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
	_opened_ms = Time.get_ticks_msec()
	_about_who = _pick_about_who()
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
		_say_goodbye()
		get_viewport().set_input_as_handled()
	elif (event.is_action_pressed("interact") or event.is_action_pressed("jump")) and Time.get_ticks_msec() - _opened_ms > 300:
		var first := _options.get_child(0) as Button if _options.get_child_count() > 0 else null
		if first:
			first.pressed.emit()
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


func _build_options(custom: Array = []) -> void:
	for c in _options.get_children():
		c.queue_free()
	var opts: Array = custom
	if opts.is_empty():
		# Keep it simple: chat, maybe one thing they need from you, and goodbye.
		opts.append(["Chat", _chat])
		var offers := Story.available_favours(_npc)
		var active := Story.favours_from(_npc.profile.id)
		if not offers.is_empty() and _npc.memory["met"]:
			opts.append(["Need a hand with anything?", _favour_offer.bind(String(offers[0]))])
		elif not active.is_empty():
			opts.append(["About \"%s\"" % Story.spec(active[0])["title"], _favour_progress.bind(String(active[0]))])
		if not bag_gifts().is_empty():
			opts.append(["Give from bag", _give_menu])
		opts.append(["Goodbye", _say_goodbye])
	_fit_panel.call_deferred()
	for i in opts.size():
		var b := Button.new()
		var hint := "   [E]" if i == 0 else ("   [Esc]" if i == opts.size() - 1 and opts.size() > 1 else "")
		b.text = String(opts[i][0]) + hint
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 19)
		b.pressed.connect(opts[i][1])
		if opts[i].size() > 2 and opts[i][2] is Texture2D:
			b.icon = opts[i][2]
		b.focus_mode = Control.FOCUS_NONE
		_options.add_child(b)


# --- Gifts from the bag ------------------------------------------------------

## Bag entries they'd take: [{id, name, count}], one per kind (parcels by name).
func bag_gifts() -> Array:
	var out: Array = []
	var seen := {}
	for e in Progress.bag:
		var key := String(e["id"]) + "|" + String(e["name"])
		if seen.has(key):
			out[int(seen[key])]["count"] += 1
		elif _npc.accepts_item(String(e["id"]), String(e["name"])):
			seen[key] = out.size()
			out.append({"id": String(e["id"]), "name": String(e["name"]), "count": 1})
	return out


func _give_menu() -> void:
	var opts: Array = []
	for g in bag_gifts().slice(0, 7):
		var label := String(g["name"]) + ("  x%d" % int(g["count"]) if int(g["count"]) > 1 else "")
		opts.append([label, give_from_bag.bind(String(g["id"]), String(g["name"])), _big_icon(String(g["id"]))])
	opts.append(["Never mind", func() -> void: _show("Anything else?")])
	_text.text = "What would you like to give %s?" % DialogueBank.first_name(_npc)
	_text.visible_ratio = 1.0
	_build_options(opts)


## Hand one over straight from the bag (if they don't take it, it goes back in).
func give_from_bag(item_id: String, item_name: String) -> void:
	var i := -1
	for k in Progress.bag.size():
		if Progress.bag[k]["id"] == item_id and Progress.bag[k]["name"] == item_name:
			i = k
			break
	if i < 0:
		_show("Hm?")
		return
	Progress.remove_from_bag(i)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var b := Progress.spawn_item(item_id, item_name, get_tree().current_scene, player.global_position + Vector3(0, 1.0, 0))
	var c := Interactable.find_on(b) as Carryable
	b.freeze = true
	var reply := _npc.receive_gift(c, true)
	if is_instance_valid(b) and not b.is_queued_for_deletion():
		Progress.add_to_bag(item_id, item_name)  # not taken: back in the bag
		b.queue_free()
	else:
		SoundBank.play("pickup", null, -12.0, 1.1)
	_update_header()
	_show(reply)


func _big_icon(item_id: String) -> Texture2D:
	var tex := PixelIcons.icon(item_id)
	if tex == null:
		return null
	var img := tex.get_image().duplicate() as Image
	img.resize(32, 32, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)


# --- Lines -------------------------------------------------------------------

## Shrink the window to fit its text and buttons (it grows upwards from the bottom).
func _fit_panel() -> void:
	await get_tree().process_frame
	_panel.offset_top = _panel.offset_bottom - _panel.get_combined_minimum_size().y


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
		var first_story := Story.talk_line(p.id)
		return p.greeting_first + ("\n\n" + first_story if first_story != "" else "")
	var story := Story.talk_line(p.id)  # the main story or a favour needs this conversation
	if story != "":
		return story
	var moment := Bonds.take_moment(_npc)  # you've just become friends
	if moment != "":
		return moment
	if Bonds.is_birthday(p.id) and int(mem.get("bday_said", -1)) != TimeManager.day:
		mem["bday_said"] = TimeManager.day
		return "It's my birthday today, you know! " + ["Don't make a fuss. ...A small fuss is fine.", "Another year older. Not wiser, mind.", "Not that I'm hinting. I'm hinting a little."][randi() % 3]
	var heard := _gossip_line()
	if heard != "":
		return heard
	var line := ""
	if mem["hits"] > 0 and mem.get("hit_mentioned", 0) < mem["hits"]:
		mem["hit_mentioned"] = mem["hits"]
		line = "You're the one who threw something at me. I haven't forgotten. "
	var authored := DialogueBank.line(_npc, "greet")
	if authored != "":
		return line + authored
	if _npc.player_affinity < -0.3:
		return line + "Oh. It's you."
	if TimeManager.is_between(22.0, 5.0):
		line += "Bit late to be wandering about, isn't it? "
	return line + _pick(p.greetings, "Hello again.")


## Somebody else they could tell you about (a villager you've met, picked fresh each chat).
func _pick_about_who() -> NPC:
	var m := get_tree().get_first_node_in_group("npc_manager") as NPCManager
	if m == null:
		return null
	var pool: Array = m.met_villagers().filter(func(o: NPC) -> bool: return o != _npc and o.profile.id != "visitor")
	if pool.is_empty():
		return null
	return pool[randi() % pool.size()]


func _ask_opinion() -> void:
	var who := _about_who
	_about_who = _pick_about_who()
	_show(DialogueBank.opinion(_npc, who) if who else "Everyone's lovely. Mostly.")


## "Chat": they pick what to talk about - something new about themselves if
## they're ready to share it, otherwise news, how they are, someone in town...
func _chat() -> void:
	var topics: Array[Callable] = []
	if _has_new_about():
		topics.append(_ask_about)
	topics.append_array([_ask_rumor, _ask_mood])
	if _about_who:
		topics.append(_ask_opinion)
	topics.append(_ask_about)
	if _npc.player_affinity < 0.15:
		topics.append(_ask_tip)
	var i := int(_npc.memory.get("chat_i", 0))
	_npc.memory["chat_i"] = i + 1
	topics[0 if _has_new_about() else i % topics.size()].call()


func _has_new_about() -> bool:
	var tiers: Array = DialogueBank.data(_npc.profile.id).get("about", [])
	var heard: Array = _npc.memory.get("about_heard", [])
	for k in tiers.size():
		if not heard.has(k) and DialogueBank.holds(_npc, String(tiers[k].get("if", ""))):
			return true
	return false


func _say_goodbye() -> void:
	var bye := DialogueBank.line(_npc, "farewell")
	var n := _npc
	close()
	if bye != "" and n:
		n.say(bye, 3.0)


func _favour_offer(fid: String) -> void:
	_show(String(Story.spec(fid)["ask"]))
	_build_options([
		["I'll see what I can do.", func() -> void:
			Story.accept_favour(fid)
			_npc.change_affinity(0.03)
			var yes := DialogueBank.line(_npc, "favour_yes")
			_show(yes if yes != "" else "Oh, would you? Thank you.")],
		["Sorry, not right now.", func() -> void:
			_show("No, no, of course. Another time.")],
	])


func _favour_progress(fid: String) -> void:
	var step := Story.current_step(fid)
	var hint := String(step.get("text", ""))
	var st: Dictionary = Story.state[fid]
	var counted := " (%d so far)" % int(st["count"]) if int(st["count"]) > 0 else ""
	_show(["Any luck? No rush. Well. A bit of rush.", "How's it going? I keep thinking about it.", "Still on it? You're a gem."][randi() % 3] + "\n\n(%s%s)" % [hint, counted])


func _ask_mood() -> void:
	var authored := DialogueBank.line(_npc, "mood")
	if authored != "":
		_show(authored)
		return
	var act := _npc.brain.current_activity_name()
	var lines: Array = MOOD.get(act, ["Oh, just pottering about.", "Can't complain. Well, I can, but I won't."])
	var line: String = lines[randi() % lines.size()]
	if _npc.profile.grumpy > 0.6 and randf() < 0.5:
		line = "Could be better. Could be worse. Mostly could be better."
	if _npc.brain.energy < 0.35:
		line += " A bit tired, if I'm honest."
	_show(line)


## Their story, a little more each time as you get closer (tiers in their dialogue file).
func _ask_about() -> void:
	var tiers: Array = DialogueBank.data(_npc.profile.id).get("about", [])
	var heard: Array = _npc.memory.get("about_heard", [])
	for i in tiers.size():
		var e: Dictionary = tiers[i]
		if not heard.has(i) and DialogueBank.holds(_npc, String(e.get("if", ""))):
			heard.append(i)
			_npc.memory["about_heard"] = heard
			_show(DialogueBank.fill(_npc, String(e["t"])))
			return
	var locked := tiers.size() > heard.size()
	var base := _npc.profile.about_me if _npc.profile.about_me != "" else "Not much to tell, really."
	if heard.is_empty():
		_show(base)
	else:
		var e2: Dictionary = tiers[heard[randi() % heard.size()]]
		if randf() < 0.5:
			_show(DialogueBank.fill(_npc, String(e2["t"])))
		else:
			_show(base + ("\n\n(They might open up more when you know each other better.)" if locked else ""))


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
	var news := DialogueBank.line(_npc, "news")
	if news != "" and randf() < 0.75:
		_show(news)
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
	if String(item.get("reply", "")) != "":
		var me := DialogueBank.first_name(_npc)  # (when the news is partly about them)
		if text.contains(me):
			return "You " + text.substr(4).replace(me + "'s been", "I've been").replace(me, "me") + " Well done. I mean it."
		return "Oh, I heard " + text + " " + String(item["reply"])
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