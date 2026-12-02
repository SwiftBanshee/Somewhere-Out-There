class_name NPCBrain
extends Node
## A villager's MIND. Follows the daily schedule from the NPCProfile, and
## within each time block picks an activity using "utility" scoring:
## the schedule weight x personality x current needs x a bit of randomness.
## Then it runs that activity (travel -> do the thing -> finish).

const TICK := 0.25

var npc: NPC
var profile: NPCProfile
var blocks: Array = []        ## [{from, to, options: [{name, area, weight}]}]
var activity: Dictionary = {} ## Current activity (empty = deciding).

# Needs (0..1). Social rises when alone; energy falls while awake.
var social := 0.3
var energy := 1.0

var _block := -1
var _tick := 0.0
var _last_minutes := 0.0
var _hold_until := -1.0  ## Game minute until which we wait for another villager's chat.
var last_chat_minutes := -999.0  ## For the chat cooldown.
const CHAT_COOLDOWN := 90.0     ## Game minutes between chats.
const LINE_GAP := 3.2            ## Seconds between chat lines at normal speed.


func setup(n: NPC) -> void:
	npc = n
	profile = n.profile
	_parse_schedule()
	npc.arrived.connect(_on_arrived)
	TimeManager.time_skipped.connect(func(_m: float) -> void: replan(true))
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
			var tok := parts[i].split(":")
			var name_area := tok[0].split("@")
			block["options"].append({
				"name": name_area[0],
				"area": name_area[1] if name_area.size() > 1 else "",
				"weight": float(tok[1]) if tok.size() > 1 else 1.0,
			})
		blocks.append(block)


func _block_at(hour: float) -> int:
	for i in blocks.size():
		if hour >= blocks[i]["from"] and hour < blocks[i]["to"]:
			return i
	return blocks.size() - 1


func current_activity_name() -> String:
	return String(activity.get("name", ""))


func _block_end_minutes() -> float:
	var b: Dictionary = blocks[_block]
	var end_min: float = float(b["to"]) * 60.0
	var now := TimeManager.minutes
	var diff := end_min - now
	if diff < 0.0:
		diff += TimeManager.MINUTES_PER_DAY
	return TimeManager.total_minutes() + diff


# --- Main loop -------------------------------------------------------------

func _process(delta: float) -> void:
	if npc == null or npc.manager == null:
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
	if activity.get("name", "") != "sleep":
		energy = clampf(energy - dm * 0.0007, 0.0, 1.0)
		social = clampf(social + dm * 0.001 * (0.5 + profile.sociable), 0.0, 1.0)
	else:
		energy = clampf(energy + dm * 0.002, 0.0, 1.0)

	var b := _block_at(TimeManager.get_hours())
	if b != _block:
		_block = b
		if not activity.is_empty() and not _allowed_in_block(current_activity_name()):
			finish_activity()
	if activity.is_empty():
		if TimeManager.total_minutes() < _hold_until:
			return
		_choose_and_start(false)
	else:
		_update_activity(now)


func _allowed_in_block(act: String) -> bool:
	if act == "idle":
		return true
	for o in blocks[_block]["options"]:
		if o["name"] == act:
			return true
	return false


## Finish whatever we're doing and decide again (teleport = skip the walk).
func replan(teleport: bool) -> void:
	if npc == null or npc.manager == null:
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
		"sit":
			s *= (0.5 + profile.lazy) * (1.5 - energy)
		"wander", "shop":
			s *= 0.5 + profile.curious
		"garden", "fish":
			s *= 0.8 + profile.lazy * 0.4
	return s * randf_range(0.7, 1.3)


func _choose_and_start(teleport: bool) -> void:
	if _block < 0:
		_block = _block_at(TimeManager.get_hours())
	var scored: Array = []
	for o in blocks[_block]["options"]:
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
	match act:
		"sleep":
			var home := m.get_building(profile.home_building)
			if home:
				target = home.get_door_inside() + home.global_basis.z * -1.5
				building = home
			else:
				var hp := m.find_poi([profile.home_poi_kind], "", npc)
				if hp == null:
					return false
				a["poi"] = hp
				target = hp.get_approach_point()
			a["end"] = _block_end_minutes()
		"work":
			var wp := m.find_poi([profile.work_kind], "", npc)
			if wp == null:
				return false
			a["poi"] = wp
			a["end"] = _block_end_minutes()
		"sit":
			var sp := m.find_poi(["bench"], area, npc)
			if sp == null:
				return false
			a["poi"] = sp
			a["end"] = now + randf_range(30.0, 90.0)
		"wander":
			var vp := m.find_poi(["visit", "garden", "bell"], area, npc)
			if vp == null:
				return false
			a["poi"] = vp
			a["end"] = now + randf_range(10.0, 25.0)
		"shop":
			var shp := m.find_poi(["shop"], area, npc)
			if shp == null:
				return false
			a["poi"] = shp
			a["end"] = now + randf_range(10.0, 20.0)
		"fish":
			var fp := m.find_poi(["fish"], area, npc)
			if fp == null:
				return false
			a["poi"] = fp
			a["end"] = minf(now + randf_range(60.0, 150.0), _block_end_minutes())
		"garden":
			var gp := m.find_poi(["garden"], area, npc)
			if gp == null:
				return false
			a["poi"] = gp
			a["end"] = now + randf_range(15.0, 30.0)
		"stargaze":
			var stp := m.find_poi(["stargaze"], area, npc)
			if stp == null:
				return false
			a["poi"] = stp
			a["end"] = _block_end_minutes()
		"ring_bell":
			var bp := m.find_poi(["bell"], "", npc)
			if bp == null:
				return false
			a["poi"] = bp
			a["end"] = now + 6.0
		"deliver":
			a["end"] = _block_end_minutes()
		"socialize":
			if teleport or npc.current_building != null or TimeManager.total_minutes() - last_chat_minutes < CHAT_COOLDOWN:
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

	var poi: POI = a["poi"]
	if poi:
		m.reserve(poi, npc)
		target = poi.get_approach_point()
		building = poi.get_building()
	activity = a

	if act == "idle":
		a["arrived"] = true
		return true
	if act == "deliver":
		_start_deliveries(teleport)
		return true
	if act == "socialize":
		var partner2: NPC = a["partner"]
		partner2.brain.hold_for(npc)
		npc.start_steps(m.plan(npc, _chat_spot(partner2), null))
		return true
	if teleport:
		npc.place_at(target, building)
		_on_arrived()
	else:
		npc.start_steps(m.plan(npc, target, building))
	return true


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
	var from_building := npc.current_building
	for i in mini(stops.size(), 5):
		var b: Building = stops[i]
		if teleport and i == 0:
			npc.place_at(b.get_door_outside(), null)
			continue
		var leg: Array = m.plan(npc, b.get_door_outside(), null) if i == 0 else m.outdoor_walk(stops[i - 1].get_door_outside(), b.get_door_outside())
		steps.append_array(leg)
		steps.append({"type": "say", "text": ["Post!", "Nothing for you today!", "Lovely leaflets!", "Sign here. Just kidding."][randi() % 4]})
		steps.append({"type": "pause", "seconds": 2.5})
	if from_building and not teleport:
		pass  # plan() for the first leg already handles leaving the building
	npc.start_steps(steps)


# --- Arriving & doing ------------------------------------------------------

func _on_arrived() -> void:
	if activity.is_empty():
		return
	var act := current_activity_name()
	if act == "deliver":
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
	if act == "sleep":
		npc.hide_indoors()
		return
	if poi:
		var seat := poi.get_seat()
		if seat and act == "sit":
			npc.sit_on(seat)
		else:
			npc.visual.set_facing(poi.get_facing())
	if act == "fish":
		npc.rod.visible = true
		npc.holding_pose = true
	elif act == "ring_bell" and poi:
		var bell := Interactable.find_on(poi.get_node_or_null(poi.target_path)) if not poi.target_path.is_empty() else null
		if bell:
			bell.interact(npc)
		npc.say("Twelve o'clock!")
	elif act == "work" and profile.work_kind == "stall_vendor":
		npc.say("Apples! Fresh apples! ...Mostly fresh.")


func _update_activity(now: float) -> void:
	var act := current_activity_name()
	if act == "socialize":
		_update_chat()
		return
	if not activity.get("arrived", false):
		return
	if act == "sleep":
		return  # Woken by the block change.
	if act == "fish" and randf() < 0.01 and npc._bubble_t <= 0.0:
		npc.say(["Nothing biting.", "Come on, fishies.", "Got one! ...It's a boot.", "Patience. Patience."][randi() % 4])
	if act == "stargaze" and randf() < 0.008 and TimeManager.is_night():
		npc.say(["Come on... show yourself.", "There! No. That's a plane.", "I know you're up there."][randi() % 3])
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
		var pair: Array = npc.manager.pick_chat_pair(npc, partner)
		activity["pair"] = pair
		activity["tone"] = pair[2]
		npc.say(pair[0], 3.0)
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
	npc.rod.visible = false
	npc.holding_pose = false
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
