class_name NPCBrain
extends Node
## A villager's MIND. Follows the daily schedule from the NPCProfile, and
## within each time block picks an activity using "utility" scoring:
## the schedule weight x personality x current needs x a bit of randomness.
## Town events (market day, festival, a lost dog...) can add extra options.
## Then it runs that activity (travel -> do the thing -> finish).

const TICK := 0.25
const CHAT_COOLDOWN := 90.0     ## Game minutes between chats.
const LINE_GAP := 3.2            ## Seconds between chat lines at normal speed.

const GOSSIP_REACTIONS_GOOD := ["Oh, how lovely!", "Good for them.", "Well I never. How nice.", "See? I knew they were alright."]
const GOSSIP_REACTIONS_BAD := ["No! Really?", "Well, I never.", "Hmph. I'll keep an eye on them.", "That's not very neighbourly."]
const GOSSIP_REACTIONS_NEUTRAL := ["Typical.", "Nothing changes round here.", "Fancy that."]

var npc: NPC
var profile: NPCProfile
var blocks: Array = []        ## [{from, to, options: [{name, area, weight}]}]
var activity: Dictionary = {} ## Current activity (empty = deciding).

# Needs (0..1). Social rises when alone; energy falls while awake.
var social := 0.3
var energy := 1.0
var last_chat_minutes := -999.0

var _block := -1
var _tick := 0.0
var _last_minutes := 0.0
var _hold_until := -1.0  ## Game minute until which we wait for another villager's chat.
var pending_resume: Dictionary = {}  ## From a save, picked up once the town is ready.


func setup(n: NPC) -> void:
	npc = n
	profile = n.profile
	_parse_schedule()
	npc.arrived.connect(_on_arrived)
	TimeManager.time_skipped.connect(func(_m: float) -> void:
		if is_processing():  # (a paused brain - a staged test - keeps its villager where it is)
			replan(true))
	_last_minutes = TimeManager.total_minutes()


func _parse_schedule() -> void:
	blocks.clear()
	for line in profile.schedule:
		var parts := line.strip_edges().split(" ", false)
		if parts.size() < 2:
			continue
		var range_parts := parts[0].split("-")
		var block := {"from": float(range_parts[0]), "to": float(range_parts[1]), "options": []}
		for i in range(1, parts.size()):
			block["options"].append(_parse_option(parts[i]))
		blocks.append(block)


static func _parse_option(token: String) -> Dictionary:
	var tok := token.split(":")
	var name_area := tok[0].split("@")
	return {
		"name": name_area[0],
		"area": name_area[1] if name_area.size() > 1 else "",
		"weight": float(tok[1]) if tok.size() > 1 else 1.0,
	}


func _block_at(hour: float) -> int:
	for i in blocks.size():
		if hour >= blocks[i]["from"] and hour < blocks[i]["to"]:
			return i
	return blocks.size() - 1


func current_activity_name() -> String:
	return String(activity.get("name", ""))


func is_asleep() -> bool:
	return current_activity_name() == "sleep" and activity.get("arrived", false)


func _block_end_minutes() -> float:
	var b: Dictionary = blocks[_block]
	var end_min: float = float(b["to"]) * 60.0
	var diff := end_min - TimeManager.minutes
	if diff < 0.0:
		diff += TimeManager.MINUTES_PER_DAY
	return TimeManager.total_minutes() + diff


func _events() -> TownEvents:
	return get_tree().get_first_node_in_group("town_events") as TownEvents


## Schedule options for this block, plus anything today's town events add.
func _options() -> Array:
	var opts: Array = (blocks[_block]["options"] as Array).duplicate()
	var ev := _events()
	if ev:
		opts.append_array(ev.extra_options(npc))
	if _may_visit_garden():
		opts.append({"name": "garden_visit", "area": "", "weight": 0.8})
	return opts


## Good friends sometimes drop by your garden for a sit (if you've put out a bench or a
## picnic table): daytime, dry weather, one visitor a day.
func _may_visit_garden() -> bool:
	if current_activity_name() == "garden_visit":
		return true  # (already there: still allowed)
	if npc.player_affinity < 0.4 or Weather.is_raining() or not TimeManager.is_between(10.0, 18.0):
		return false
	return npc.manager != null and npc.manager.garden_visit_day != TimeManager.day


# --- Main loop -------------------------------------------------------------

func _process(delta: float) -> void:
	if npc == null or npc.manager == null or not npc.active:
		return
	_tick += delta
	if _tick < TICK:
		return
	_tick = 0.0
	var now := TimeManager.total_minutes()
	var dm := now - _last_minutes
	_last_minutes = now
	if npc.talk_partner is Player:
		return  # Paused while chatting with the player.
	if current_activity_name() != "sleep":
		energy = clampf(energy - dm * 0.0007, 0.0, 1.0)
		social = clampf(social + dm * 0.001 * (0.5 + profile.sociable), 0.0, 1.0)
	else:
		energy = clampf(energy + dm * 0.002, 0.0, 1.0)

	var b := _block_at(TimeManager.get_hours())
	if b != _block:
		_block = b
		if not activity.is_empty() and not _allowed_now(current_activity_name()):
			finish_activity()
	if activity.is_empty():
		if TimeManager.total_minutes() < _hold_until:
			return
		_choose_and_start(false)
	else:
		_update_activity(now)


func _allowed_now(act: String) -> bool:
	if act == "idle":
		return true
	for o in _options():
		if o["name"] == act:
			return true
	return false


## Activities that can be picked up again after loading a save (the others are
## either indoors at home, which replanning gets right anyway, or involve someone else).
const RESUMABLE := ["relax", "garden_visit", "work", "sit", "wander", "shop", "fish", "garden", "feed_ducks", "stargaze", "festival", "idle"]


## What we're up to, for the save file.
func snapshot() -> Dictionary:
	var act := current_activity_name()
	if act in ["deliver", "fetch_water"] and npc.current_building == null:
		return {"act": act, "poi": -1, "pos": SaveGame.v(npc.global_position),
			"left": float(activity.get("end", 0.0)) - TimeManager.total_minutes()}
	if act == "socialize" and npc.current_building == null:
		var partner: NPC = activity.get("partner")
		if activity.get("arrived", false) and partner and is_instance_valid(partner):
			# Mid-conversation: both sides are saved and pick it up again together.
			return {"act": "socialize", "with": partner.profile.id, "pos": SaveGame.v(npc.global_position),
				"rounds": int(activity.get("rounds", 0)), "left": float(activity.get("end", 0.0)) - TimeManager.total_minutes()}
		act = "idle"  # (still walking over: reload them standing where they were)
	elif act == "" and npc.talk_partner is NPC and npc.current_building == null:
		return {"act": "held", "with": (npc.talk_partner as NPC).profile.id, "pos": SaveGame.v(npc.global_position)}
	elif not RESUMABLE.has(act):
		return {}
	var poi: POI = activity.get("poi")
	return {"act": act, "area": String(activity.get("area", "")),
		"poi": npc.manager.pois.find(poi) if poi else -1,
		"left": float(activity.get("end", 0.0)) - TimeManager.total_minutes(),
		"arrived": bool(activity.get("arrived", false)),
		"pos": SaveGame.v(npc.global_position), "inside": npc.current_building != null}


## After loading: carry on with what we were doing, where we were doing it.
## Returns false (and changes nothing) if that no longer makes sense.
func resume(s: Dictionary) -> bool:
	var act := String(s.get("act", ""))
	if blocks.is_empty() or not npc.active or npc.manager == null:
		return false
	_block = _block_at(TimeManager.get_hours())  # (still -1 if the brain hasn't ticked yet)
	if act in ["socialize", "held"]:
		return _resume_chat(act, s)
	if act in ["deliver", "fetch_water"] and _allowed_now(act):
		# Out on the round (or off to the well): set off again from where we were.
		finish_activity()
		var t := TimeManager.total_minutes()
		_last_minutes = t
		activity = {"name": act, "area": "", "poi": null, "arrived": false,
			"end": t + maxf(float(s.get("left", 30.0)), 10.0)}
		npc.place_at(SaveGame.to_v(s.get("pos"), npc.global_position), null)
		if act == "deliver":
			_start_deliveries(false)
		elif not _start_fetch_water(false):
			activity = {}
			return false
		return true
	if not RESUMABLE.has(act) or not _allowed_now(act):
		return false
	if act == "relax":
		# Back in the armchair at home (whichever seat is free), for the rest of the sit.
		finish_activity()
		_last_minutes = TimeManager.total_minutes()
		if not _start("relax", "", true):
			activity = {}
			return false
		activity["end"] = TimeManager.total_minutes() + maxf(float(s.get("left", 30.0)), 5.0)
		return true
	var m := npc.manager
	var poi: POI = null
	var idx := int(s.get("poi", -1))
	if act != "idle":
		if idx < 0 or idx >= m.pois.size():
			return false
		poi = m.pois[idx]
		if act in ["fish", "feed_ducks"] and _lake_frozen_at(poi.global_position):
			return false  # (saved in autumn, loaded into winter)
		if poi.reserved_by != null and poi.reserved_by != npc and is_instance_valid(poi.reserved_by):
			return false
		if poi.get_seat() and poi.get_seat().occupant != null and poi.get_seat().occupant != npc:
			return false
	elif bool(s.get("inside", false)):
		return false  # idling indoors: we don't know which building
	finish_activity()
	var now := TimeManager.total_minutes()
	_block = _block_at(TimeManager.get_hours())
	_last_minutes = now
	activity = {"name": act, "area": String(s.get("area", "")), "poi": poi,
		"end": now + maxf(float(s.get("left", 10.0)), 5.0), "arrived": false}
	var pos := SaveGame.to_v(s.get("pos"), npc.global_position)
	if poi == null:
		npc.place_at(pos, null)
		activity["arrived"] = true
		return true
	m.reserve(poi, npc)
	if bool(s.get("arrived", false)) or bool(s.get("inside", false)):
		npc.place_at(poi.get_approach_point(), poi.get_building())
		_on_arrived()
	else:
		npc.place_at(pos, null)  # mid-walk outdoors: set off again from here
		npc.start_steps(m.plan(npc, poi.get_approach_point(), poi.get_building()))
	return true


## A conversation two villagers were in the middle of when you saved. Only if both
## halves were saved (the talker and the one listening), so neither is left talking to air.
func _resume_chat(act: String, s: Dictionary) -> bool:
	var other: NPC = null
	for n in npc.manager.npcs:
		if n.profile.id == String(s.get("with", "")):
			other = n
	if other == null or not other.active:
		return false
	var other_act := String(other.brain.pending_resume.get("act", ""))
	var paired := String(other.brain.pending_resume.get("with", "")) == profile.id \
		and other_act == ("held" if act == "socialize" else "socialize")
	if not paired:  # (the other side was resumed already: check what it's doing)
		paired = (act == "held" and other.brain.current_activity_name() == "socialize" and other.brain.activity.get("partner") == npc) \
			or (act == "socialize" and other.talk_partner == npc)
	if not paired:
		return false
	finish_activity()
	var now := TimeManager.total_minutes()
	_last_minutes = now
	npc.place_at(SaveGame.to_v(s.get("pos"), npc.global_position), null)
	if act == "held":
		hold_for(other)
		return true
	activity = {"name": "socialize", "area": "", "poi": null, "partner": other, "arrived": true, "next_line": 0.0,
		"rounds": int(s.get("rounds", 0)), "end": now + maxf(float(s.get("left", 20.0)), 10.0)}
	other.brain.hold_for(npc)
	npc.talk_partner = other
	npc.visual.set_facing(other.global_position - npc.global_position)
	return true


## Finish whatever we're doing and decide again (teleport = skip the walk).
func replan(teleport: bool) -> void:
	if npc == null or npc.manager == null or not npc.active:
		return
	finish_activity()
	_block = _block_at(TimeManager.get_hours())
	_last_minutes = TimeManager.total_minutes()
	_choose_and_start(teleport)


# --- Choosing --------------------------------------------------------------

func _score(option: Dictionary) -> float:
	var s: float = option["weight"]
	match String(option["name"]):
		"socialize":
			s *= (0.4 + profile.sociable) * (0.5 + social)
		"sit", "relax":
			s *= (0.5 + profile.lazy) * (1.5 - energy)
		"wander", "shop", "feed_ducks":
			s *= 0.5 + profile.curious
		"garden", "fish", "fetch_water":
			s *= 0.8 + profile.lazy * 0.4
	# Rain: most people would rather be indoors.
	if Weather.is_raining():
		match String(option["name"]):
			"sit", "wander", "garden", "feed_ducks", "fetch_water", "stargaze", "socialize":
				s *= 0.2
			"fish":
				s *= 0.6 if profile.id in ["gerald", "ada"] else 0.2  # the keen ones don't mind
			"relax", "shop":
				s *= 2.5
	return s * randf_range(0.7, 1.3)


func _choose_and_start(teleport: bool) -> void:
	if _block < 0:
		_block = _block_at(TimeManager.get_hours())
	var scored: Array = []
	for o in _options():
		scored.append([_score(o), o])
	scored.sort_custom(func(a: Array, b2: Array) -> bool: return a[0] > b2[0])
	for pair in scored:
		var o: Dictionary = pair[1]
		if _start(o["name"], o["area"], teleport):
			return
	_start("idle", "", teleport)


# --- Starting activities ---------------------------------------------------

func _start(act: String, area: String, teleport: bool) -> bool:
	var m := npc.manager
	var now := TimeManager.total_minutes()
	var a := {"name": act, "area": area, "poi": null, "end": now + 30.0, "arrived": false}
	var target := Vector3.ZERO
	var building: Building = null
	var home := m.get_building(profile.home_building)
	match act:
		"sleep":
			a["end"] = _block_end_minutes()
			if home:
				building = home
				var bed := m.free_bed(home, npc)
				if bed:
					a["bed"] = bed
					target = bed.get_body().global_position + bed.get_body().global_basis.x * 0.95
				else:
					target = home.get_door_inside() + home.global_basis.z * -1.5
			else:
				var hp := m.find_poi([profile.home_poi_kind], "", npc)
				if hp == null:
					return false
				a["poi"] = hp
		"relax":
			if home == null:
				return false
			building = home
			var seat := m.free_seat_in(home, npc)
			if seat:
				a["seat"] = seat
				target = seat.get_sit_transform().origin + seat.get_body().global_basis.z * 0.7 - Vector3(0, 0.45, 0)
			else:
				target = home.get_door_inside() + home.global_basis.z * -1.6
			a["end"] = minf(now + randf_range(40.0, 120.0), _block_end_minutes())
		"work":
			a["poi"] = m.find_poi([profile.work_kind], "", npc)
			a["end"] = _block_end_minutes()
		"garden_visit":
			a["poi"] = m.find_poi(["garden_visit"], "", npc)
			a["end"] = now + 600.0  # (the visit itself is timed from arrival: it's a long walk)
			if a["poi"] != null:
				m.garden_visit_day = TimeManager.day
		"sit":
			a["poi"] = m.find_poi(["bench"], area, npc)
			a["end"] = now + randf_range(30.0, 90.0)
		"wander":
			a["poi"] = m.find_poi(["visit", "garden", "bell"], area, npc)
			a["end"] = now + randf_range(10.0, 25.0)
		"shop":
			a["poi"] = m.find_poi(["shop"], area, npc)
			a["end"] = now + randf_range(10.0, 20.0)
		"fish":
			a["poi"] = m.find_poi(["fish"], area, npc)
			a["end"] = minf(now + randf_range(60.0, 150.0), _block_end_minutes())
		"garden":
			a["poi"] = m.find_poi(["garden"], area, npc)
			a["end"] = now + randf_range(15.0, 30.0)
		"feed_ducks":
			a["poi"] = m.find_poi(["duck_feed"], "", npc)
			a["end"] = now + randf_range(20.0, 40.0)
		"stargaze":
			a["poi"] = m.find_poi(["stargaze"], area, npc)
			a["end"] = _block_end_minutes()
		"festival":
			a["poi"] = m.find_poi(["festival"], "", npc)
			a["end"] = _block_end_minutes()
		"search_dog":
			a["poi"] = m.find_poi(["dog_search"], "", npc)
			a["end"] = now + randf_range(20.0, 40.0)
		"ring_bell":
			a["poi"] = m.find_poi(["bell"], "", npc)
			a["end"] = now + 6.0
		"deliver", "fetch_water":
			a["end"] = _block_end_minutes() if act == "deliver" else now + 60.0
		"socialize":
			if teleport or npc.current_building != null or now - last_chat_minutes < CHAT_COOLDOWN:
				return false
			var partner := m.find_chat_partner(npc)
			if partner == null:
				return false
			a["partner"] = partner
			a["end"] = now + 45.0
			a["rounds"] = 0
		"idle":
			a["end"] = now + 10.0
		_:
			return false

	var needs_poi := ["garden_visit", "work", "sit", "wander", "shop", "fish", "garden", "feed_ducks", "stargaze", "festival", "search_dog", "ring_bell"]
	if needs_poi.has(act) and a["poi"] == null:
		return false
	if act in ["fish", "feed_ducks"] and _lake_frozen_at((a["poi"] as POI).global_position):
		return false  # winter: the lake's iced over and the ducks have gone south
	var poi: POI = a["poi"]
	if poi:
		m.reserve(poi, npc)
		target = poi.get_approach_point()
		building = poi.get_building()
	activity = a

	match act:
		"idle":
			a["arrived"] = true
		"deliver":
			_start_deliveries(teleport)
		"fetch_water":
			if not _start_fetch_water(teleport):
				activity = {}
				return false
		"socialize":
			var partner2: NPC = a["partner"]
			partner2.brain.hold_for(npc)
			npc.start_steps(m.plan(npc, _chat_spot(partner2), null))
		_:
			if teleport:
				npc.place_at(target, building)
				_on_arrived()
			else:
				npc.start_steps(m.plan(npc, target, building))
	return true


func _lake_frozen_at(p: Vector3) -> bool:
	var ice := npc.get_tree().get_first_node_in_group("frozen_lake") as FrozenLake
	return ice != null and ice.near(p)


func _chat_spot(partner: NPC) -> Vector3:
	var away := npc.global_position - partner.global_position
	away.y = 0.0
	if away.length() < 0.1:
		away = Vector3.FORWARD
	return partner.global_position + away.normalized() * 1.3


func _start_deliveries(teleport: bool) -> void:
	var m := npc.manager
	var stops: Array = m.delivery_buildings()
	stops.shuffle()
	var steps: Array = []
	for i in mini(stops.size(), 5):
		var b: Building = stops[i]
		if teleport and i == 0:
			npc.place_at(b.get_door_outside(), null)
			continue
		var leg: Array = m.plan(npc, b.get_door_outside(), null) if i == 0 else m.outdoor_walk(stops[i - 1].get_door_outside(), b.get_door_outside())
		steps.append_array(leg)
		steps.append({"type": "say", "text": ["Post!", "Nothing for you today!", "Lovely leaflets!", "Sign here. Just kidding."][randi() % 4]})
		steps.append({"type": "pause", "seconds": 2.5})
	npc.start_steps(steps)


## Walk to the well, fill a bucket, carry it to a flower box and water it.
func _start_fetch_water(teleport: bool) -> bool:
	var m := npc.manager
	var well := m.find_poi(["well"], "", npc)
	var garden := m.find_poi(["garden"], "", npc)
	if well == null or garden == null:
		return false
	if teleport:
		npc.place_at(garden.get_approach_point(), null)
		activity["end"] = TimeManager.total_minutes() + 10.0
		activity["arrived"] = true
		return true
	var steps: Array = m.plan(npc, well.get_approach_point(), null)
	steps.append({"type": "say", "text": "Water for my flowers..."})
	steps.append({"type": "pause", "seconds": 2.0})
	steps.append({"type": "prop", "name": "bucket"})
	steps.append_array(m.outdoor_walk(well.get_approach_point(), garden.get_approach_point()))
	steps.append({"type": "say", "text": ["There you go, my lovelies.", "Drink up!", "Grow, grow, grow."][randi() % 3]})
	steps.append({"type": "pause", "seconds": 3.0})
	steps.append({"type": "prop", "name": ""})
	npc.start_steps(steps)
	return true


# --- Arriving & doing ------------------------------------------------------

func _on_arrived() -> void:
	if activity.is_empty():
		return
	var act := current_activity_name()
	if act == "deliver" or act == "fetch_water":
		finish_activity()
		return
	if act == "socialize":
		var partner: NPC = activity["partner"]
		if is_instance_valid(partner) and partner.global_position.distance_to(npc.global_position) < 3.0:
			npc.talk_partner = partner
			partner.talk_partner = npc
			activity["arrived"] = true
			activity["next_line"] = 0.0
		else:
			finish_activity()
		return
	activity["arrived"] = true
	var poi: POI = activity.get("poi")
	match act:
		"sleep":
			var bed: Bed = activity.get("bed")
			if bed:
				npc.lie_on(bed)
			else:
				npc.hide_indoors()
			return
		"relax":
			var seat: Seat = activity.get("seat")
			if seat and seat.occupant == null:
				npc.sit_on(seat)
			return
	if poi:
		var seat := poi.get_seat()
		if seat and act in ["sit", "garden_visit"]:
			npc.sit_on(seat)
		else:
			npc.visual.set_facing(poi.get_facing())
		if act == "garden_visit":
			activity["end"] = TimeManager.total_minutes() + randf_range(50.0, 90.0)
			npc.memory["garden_visits"] = int(npc.memory.get("garden_visits", 0)) + 1
		if act == "garden_visit" and not Story.flags.has("garden_visited"):
			Story.flags["garden_visited"] = true  # the first time anyone comes round
			EventBus.notify.emit("%s has come round to sit in your garden at Hollow Farm." % DialogueBank.first_name(npc))
		if not poi.arrive_lines.is_empty() and randf() < 0.7:
			npc.say(poi.arrive_lines[randi() % poi.arrive_lines.size()])
	match act:
		"fish":
			npc.show_prop("rod")
		"feed_ducks":
			npc.show_prop("bag")
			npc.say("Here, duckies! Here!")
		"ring_bell":
			if poi and not poi.target_path.is_empty():
				var bell := Interactable.find_on(poi.get_node_or_null(poi.target_path))
				if bell:
					bell.interact(npc)
			npc.say("Twelve o'clock!")
		"work":
			if profile.work_kind == "stall_vendor":
				npc.say("Apples! Fresh apples! ...Mostly fresh.")
		"festival":
			npc.say(["What a night!", "I love Lantern Night.", "Has anyone seen my dancing shoes?"][randi() % 3])
		"search_dog":
			npc.say("Biscuit! BISCUIT! Here boy!", 4.0)


func _update_activity(now: float) -> void:
	var act := current_activity_name()
	if act == "socialize":
		_update_chat()
		return
	if not activity.get("arrived", false):
		return
	if act == "sleep":
		if npc.lying and randf() < 0.02 and npc.player_nearby(8.0):
			npc.say("Zzz...", 2.5)
		return  # Woken by the block change.
	var quiet := npc._bubble_t <= 0.0
	if act == "fish" and randf() < 0.01 and quiet:
		npc.say(["Nothing biting.", "Come on, fishies.", "Got one! ...It's a boot.", "Patience. Patience."][randi() % 4])
	elif act == "stargaze" and randf() < 0.008 and TimeManager.is_night() and quiet:
		npc.say(["Come on... show yourself.", "There! No. That's a plane.", "I know you're up there."][randi() % 3])
	elif act == "feed_ducks":
		EventBus.duck_food_point = npc.global_position
		EventBus.duck_food_until = Time.get_ticks_msec() + 3000
		if randf() < 0.02 and quiet:
			npc.say(["Quack quack!", "Not all at once!", "That one's a greedy one."][randi() % 3])
	elif act == "festival":
		npc.dancing = true
		if randf() < 0.008 and quiet:
			npc.say(["Wheee!", "Lovely lanterns this year.", "Who's on the music?", "One more dance!"][randi() % 4])
	elif act == "search_dog" and randf() < 0.015 and quiet:
		npc.say(["Biscuit! Where are you?", "Has anyone seen a little brown dog?", "BISCUIT!"][randi() % 3])
	if now >= float(activity["end"]):
		finish_activity()


func _update_chat() -> void:
	var partner: NPC = activity.get("partner")
	if partner == null or not is_instance_valid(partner) or partner.talk_partner is Player:
		finish_activity()
		return
	if not activity.get("arrived", false):
		if TimeManager.total_minutes() > float(activity["end"]):
			finish_activity()
		return
	var t := Time.get_ticks_msec() / 1000.0
	if t < float(activity["next_line"]):
		return
	var rounds: int = activity["rounds"]
	if rounds >= 4:
		npc.manager.after_chat(npc, partner, activity.get("tone", "friendly"))
		social = 0.0
		partner.brain.social = 0.0
		last_chat_minutes = TimeManager.total_minutes()
		partner.brain.last_chat_minutes = last_chat_minutes
		finish_activity()
		return
	if rounds % 2 == 0:
		var pair: Array = []
		# Sometimes, pass on a bit of gossip instead of small talk.
		var news: Dictionary = npc.manager.share_gossip(npc, partner) if randf() < 0.5 else {}
		if not news.is_empty():
			var tone: float = news["tone"]
			var reactions: Array = GOSSIP_REACTIONS_GOOD if tone > 0.0 else (GOSSIP_REACTIONS_BAD if tone < 0.0 else GOSSIP_REACTIONS_NEUTRAL)
			pair = ["Did you hear? " + String(news["text"]).capitalize().left(1) + String(news["text"]).substr(1), reactions[randi() % reactions.size()], "friendly"]
		else:
			pair = npc.manager.pick_chat_pair(npc, partner)
		activity["pair"] = pair
		activity["tone"] = pair[2]
		npc.say(pair[0], 3.5)
	else:
		partner.say(activity["pair"][1], 3.0)
	activity["rounds"] = rounds + 1
	activity["next_line"] = t + LINE_GAP / maxf(1.0, TimeManager.effective_speed())


## Another villager wants to chat: stand still for a bit.
func hold_for(other: NPC) -> void:
	npc.talk_partner = other
	_hold_until = TimeManager.total_minutes() + 40.0


## The other villager is done (or gave up): carry on.
func release_hold(other: NPC) -> void:
	if npc.talk_partner == other:
		npc.talk_partner = null
	_hold_until = -1.0


func finish_activity() -> void:
	if activity.is_empty():
		return
	var act := current_activity_name()
	if npc.seat:
		npc.stand_up()
	if npc.lying:
		npc.get_up()
	npc.show_prop("")
	npc.dancing = false
	if act == "socialize":
		var partner: NPC = activity.get("partner")
		if partner and is_instance_valid(partner):
			partner.brain.release_hold(npc)
		if npc.talk_partner is NPC:
			npc.talk_partner = null
	if npc.hidden_indoors:
		npc.unhide()
	var poi: POI = activity.get("poi")
	if poi:
		npc.manager.release(poi, npc)
	npc.stop_travel()
	activity = {}
