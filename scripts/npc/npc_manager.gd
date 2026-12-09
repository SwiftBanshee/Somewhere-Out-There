class_name NPCManager
extends Node3D
## Shared knowledge for all villagers:
## - the WAYPOINT network (Marker3D children of this node, placed along roads;
##   they're dropped onto the ground and linked automatically)
## - points of interest (POI nodes anywhere in the world + every outdoor Seat)
## - who-likes-whom (relationships between villagers)
## - route planning, including going in and out of buildings.

const AREAS := {
	"town": [Vector3(0, 0, 15), 45.0],
	"lake": [Vector3(-38, 0, -52), 28.0],
	"camp": [Vector3(-18, 0, -104), 18.0],
	"hill": [Vector3(-85, 0, 40), 16.0],
	"cove": [Vector3(310, 0, -10), 85.0],
}
const LINK_DISTANCE := 19.0
## Waypoints along the town -> farm road, then round the north side of the farmhouse (clear of
## the beds on the south side) to the open ground east of it.
const FARM_WAYPOINTS := [Vector2(49, 18.5), Vector2(60, 22), Vector2(70, 25), Vector2(80, 28), Vector2(88, 25),
	Vector2(92, 19.5), Vector2(98, 19), Vector2(104, 19.5), Vector2(108, 23), Vector2(110, 29)]

const CHAT_FRIENDLY := [
	["Lovely day, isn't it?", "Couldn't ask for better.", "friendly"],
	["Heard the gnome turned up somewhere odd again.", "That gnome has a richer social life than I do.", "friendly"],
	["How are things?", "Oh, you know. Things.", "friendly"],
	["Have you tried Hattie's apples?", "Best in the valley. Only ones in the valley, mind.", "friendly"],
	["The bus came through again. Didn't stop.", "It never stops. I'm not convinced it's a real bus.", "friendly"],
	["Seen the new face in town?", "Ooh. Do they seem nice?", "friendly"],
	["Mabel says the store's open.", "Mabel says a lot of things.", "friendly"],
	["My knee says rain.", "Your knee has been wrong for eleven years.", "friendly"],
]
const CHAT_NIGHT := [
	["Did you see the light over the hill?", "Don't start that again.", "friendly"],
	["Odd humming tonight.", "That'll be the fridge. Probably.", "friendly"],
]
const CHAT_RIVAL := [
	["Oh. It's you.", "Lovely to see you too.", "rival"],
	["You're in my spot.", "It's a whole town.", "rival"],
	["Your fishing is a crime against fish.", "At least I catch something. Eventually.", "rival"],
]
const CHAT_LOVE := [
	["There you are, love.", "Here I am. Missed me?", "love"],
	["Brought you a flower.", "From my own garden again, I see.", "love"],
]

var npcs: Array[NPC] = []
var pois: Array[POI] = []
var buildings: Dictionary = {}   ## node name -> Building
var relationships: Dictionary = {}  ## id -> {other id -> float}
var astar := AStar3D.new()
var ready_done := false
## Things that happened, which villagers can gossip about.
## Each: {text, tone (-1..1), about ("player" or a villager id), known: {villager id: true}, told_player: {}}
var news: Array = []

## How the town talks about each kind of thing the player does.
const DEEDS := {
	"gift": {"tone": 0.6, "text": "the newcomer gave %s a present. How sweet is that?"},
	"hit": {"tone": -1.0, "text": "the newcomer threw something at %s! Right at them!"},
	"soaked": {"tone": -0.5, "text": "the newcomer tipped a whole bucket of water over %s!"},
	"gnome": {"tone": 1.0, "text": "the newcomer found Gerald's gnome and brought it back!", "public": true},
	"smash": {"tone": -0.3, "text": "the newcomer smashed one of the clay pots. Bits everywhere."},
	"fish": {"tone": 0.3, "text": "the newcomer caught a fish off the dock. Gerald is furious."},
	"bell13": {"tone": -0.3, "text": "somebody rang the bell thirteen times. THIRTEEN.", "public": true},
	"dog": {"tone": 1.0, "text": "the newcomer found Biscuit and brought him home!", "public": true},
	"power": {"tone": 1.0, "text": "the newcomer got the lights back on during the power cut!", "public": true},
	"house": {"tone": 0.9, "text": "the newcomer bought the corner house! They're staying!", "public": true},
	"adopt": {"tone": 0.8, "text": "the newcomer took in %s. That stray finally has a home!", "public": true},
	"project": {"tone": 1.0, "text": "the newcomer paid for '%s' out of their own pocket!", "public": true},
	# Big moments: the whole town hears, and says so (reply replaces "That was really nice of you.").
	"fair": {"tone": 0.8, "text": "the newcomer won first prize at the fair! Beat Hattie and everything!", "public": true, "reply": "Hattie's pretending she doesn't mind. She minds."},
	"big_fish": {"tone": 0.5, "text": "the newcomer landed %s! Gerald's been after that one for years!", "public": true, "reply": "You'll be on the wall of the Kipper next."},
	"stag": {"tone": 0.4, "text": "the newcomer saw the white stag up in the woods!", "public": true, "reply": "My nan used to say it only shows itself to people the valley's decided to keep."},
	"master": {"tone": 0.5, "text": "the newcomer is the best %s in the valley now. Properly good at it!", "public": true, "reply": "You'll have to teach me some time."},
	"good_friend": {"tone": 0.3, "text": "the newcomer and %s are thick as thieves these days.", "public": true, "reply": "It's lovely to see, honestly."},
}

var _terrain: Terrain


func _ready() -> void:
	add_to_group("npc_manager")
	TimeManager.hour_changed.connect(_birthday_reminder)


## One quiet note in the morning when a friend's birthday comes round.
func _birthday_reminder(hour: int) -> void:
	if hour != 8:
		return
	for n: NPC in npcs:
		if n.active and Bonds.is_birthday(n.profile.id) and Bonds.knows_birthday(n) and n.player_affinity >= 0.15:
			EventBus.notify.emit("It's %s's birthday today. A present would go down well." % DialogueBank.first_name(n))
			return


## Called by the World once everything else is set up.
func start() -> void:
	_terrain = get_tree().get_first_node_in_group("terrain") as Terrain
	await get_tree().physics_frame
	await get_tree().physics_frame
	_collect_buildings(get_tree().current_scene)
	for n in get_tree().get_nodes_in_group("poi"):
		pois.append(n as POI)
	_create_seat_pois(get_tree().current_scene)
	for p in pois:
		if p.area == "":
			p.area = area_of(p.global_position)
	_build_graph()
	for n in get_tree().get_nodes_in_group("npc"):
		npcs.append(n as NPC)
	for n in npcs:
		relationships[n.profile.id] = {}
		for other in npcs:
			if other != n:
				relationships[n.profile.id][other.profile.id] = float(n.profile.relationships.get(other.profile.id, 0.1))
	ready_done = true
	EventBus.player_deed.connect(_on_player_deed)
	for n in npcs:
		n.setup(self)
		var resumed := not n.brain.pending_resume.is_empty() and n.brain.resume(n.brain.pending_resume)
		n.brain.pending_resume = {}
		if not resumed:
			n.brain.replan(true)
	print("NPCManager: %d villagers, %d places, %d waypoints" % [npcs.size(), pois.size(), astar.get_point_count()])


func _collect_buildings(node: Node) -> void:
	if node is Building:
		buildings[node.name] = node
	for c in node.get_children():
		_collect_buildings(c)


func get_building(building_name: String) -> Building:
	return buildings.get(building_name) as Building


func delivery_buildings() -> Array:
	var out: Array = []
	for b: Building in buildings.values():
		if not b.abandoned and area_of(b.global_position) == "town":
			out.append(b)
	return out


func area_of(pos: Vector3) -> String:
	for a in AREAS:
		var c: Vector3 = AREAS[a][0]
		if Vector2(pos.x - c.x, pos.z - c.z).length() < float(AREAS[a][1]):
			return a
	return "wild"


## Seats in the garden you've laid out (Homes): friends may come and sit ("garden_visit").
var garden_visit_day := -1   ## one visitor a day


func register_garden_seats(root: Node3D) -> void:
	if root == null or (Progress.FURNITURE.get(String(root.get_meta("furniture_id", "")), {}) as Dictionary).get("outdoor", false) == false:
		return
	var seats: Array = []
	_find_all(root, "Seat", seats)  # (find_children can't match script classes)
	for s in seats:
		var p := POI.new()
		p.kind = "garden_visit"
		p.area = "garden"
		p.seat = s as Seat
		p.arrive_lines = PackedStringArray(["What a lovely spot you've made.", "Ooh, this is nice. Mind if I sit a while?", "You've done wonders with the place.", "I could get used to this view."])
		add_child(p)
		p.global_position = (s as Seat).get_body().global_position
		p.set_meta("garden_root", root)
		pois.append(p)


## Packing furniture away: its visitors get up and go.
func unregister_garden_seats(root: Node3D) -> void:
	for p in pois.duplicate():
		if p.has_meta("garden_root") and p.get_meta("garden_root") == root:
			if p.reserved_by is NPC and is_instance_valid(p.reserved_by):
				(p.reserved_by as NPC).brain.finish_activity()
			pois.erase(p)
			p.queue_free()


## Every outdoor Seat (bench, picnic table, log...) becomes a "bench" POI.
func _create_seat_pois(node: Node) -> void:
	if node is Building:
		return  # skip furniture inside houses
	if node.has_meta("placed_uid"):
		register_garden_seats(node as Node3D)  # your own garden furniture: for visitors only
		return
	if node is Seat:
		var seat := node as Seat
		var p := POI.new()
		p.kind = "bench"
		p.seat = seat
		add_child(p)
		p.global_position = seat.get_body().global_position
		pois.append(p)
	for c in node.get_children():
		_create_seat_pois(c)


# --- Waypoint graph --------------------------------------------------------

func _build_graph() -> void:
	astar.clear()
	var points: Array[Vector3] = []
	for c in get_children():
		if c is Marker3D and not c is POI:
			var p := (c as Marker3D).global_position
			if _terrain:
				p.y = _terrain.sample_height(p.x, p.z)
			points.append(p)
	for w in FARM_WAYPOINTS:  # out along the east road to Hollow Farm (garden visits)
		points.append(Vector3(w.x, _terrain.sample_height(w.x, w.y) if _terrain else 0.0, w.y))
	for i in points.size():
		astar.add_point(i, points[i])
	for i in points.size():
		var links := 0
		for j in range(i + 1, points.size()):
			if points[i].distance_to(points[j]) < LINK_DISTANCE and has_line_of_sight(points[i], points[j]):
				astar.connect_points(i, j)
				links += 1
	# Never leave a waypoint stranded: link it to its nearest neighbour.
	for i in points.size():
		if astar.get_point_connections(i).is_empty():
			var best := -1
			var best_d := 1e9
			for j in points.size():
				if j != i and points[i].distance_to(points[j]) < best_d:
					best_d = points[i].distance_to(points[j])
					best = j
			if best >= 0:
				astar.connect_points(i, best)


func has_line_of_sight(a: Vector3, b: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var exclude: Array[RID] = []
	if _terrain and _terrain.has_node("TerrainBody"):
		exclude.append((_terrain.get_node("TerrainBody") as StaticBody3D).get_rid())
	for npc in npcs:
		exclude.append(npc.get_rid())
	var q := PhysicsRayQueryParameters3D.create(a + Vector3(0, 1.0, 0), b + Vector3(0, 1.0, 0), 1, exclude)
	return space.intersect_ray(q).is_empty()


## Outdoor walking route from `from` to `to` (list of points).
func outdoor_path(from: Vector3, to: Vector3) -> Array:
	if from.distance_to(to) < 14.0 and has_line_of_sight(from, to):
		return [to]
	if astar.get_point_count() == 0:
		return [to]
	var a := astar.get_closest_point(from)
	var b := astar.get_closest_point(to)
	var pts := astar.get_point_path(a, b)
	var out: Array = []
	for p in pts:
		out.append(p)
	# Skip the first waypoint if it's behind us.
	if out.size() >= 2 and from.distance_to(out[1]) < out[0].distance_to(out[1]):
		out.remove_at(0)
	out.append(to)
	return out


func outdoor_walk(from: Vector3, to: Vector3) -> Array:
	var steps: Array = []
	for p in outdoor_path(from, to):
		steps.append({"type": "walk", "pos": p})
	return steps


## Full plan: leave the current building (if any), walk, enter the target
## building (if any), walk to the spot. Returns a list of steps for NPC.
func plan(npc: NPC, to_pos: Vector3, to_building: Building) -> Array:
	var steps: Array = []
	var start := npc.global_position
	var cb := npc.current_building
	if cb and cb != to_building:
		var door := cb.get_door()
		steps.append({"type": "walk", "pos": cb.get_door_inside()})
		steps.append({"type": "door_open", "door": door})
		steps.append({"type": "walk", "pos": cb.get_door_outside()})
		steps.append({"type": "inside", "building": null})
		steps.append({"type": "door_close", "door": door})
		start = cb.get_door_outside()
	if to_building and to_building != cb:
		steps.append_array(outdoor_walk(start, to_building.get_door_outside()))
		var door2 := to_building.get_door()
		steps.append({"type": "door_open", "door": door2})
		steps.append({"type": "walk", "pos": to_building.get_door_inside()})
		steps.append({"type": "inside", "building": to_building})
		steps.append({"type": "door_close", "door": door2})
		steps.append({"type": "walk", "pos": to_pos})
	elif to_building and to_building == cb:
		steps.append({"type": "walk", "pos": to_pos})
	else:
		steps.append_array(outdoor_walk(start, to_pos))
	return steps


# --- Places ----------------------------------------------------------------

const MAX_TRIP := 140.0  ## metres: about two game hours on foot


func find_poi(kinds: Array, area: String, npc: NPC) -> POI:
	var candidates: Array[POI] = []
	var weights: Array[float] = []
	for p in pois:
		if not kinds.has(p.kind):
			continue
		if area != "" and p.area != area:
			continue
		if area == "" and p.area == "wild" and not p.kind.begins_with("home") and not p.kind in ["stargaze", "dog_search", "visitor_spot", "duck_feed", "garden_visit"]:
			continue
		if not p.is_available(npc):
			continue
		candidates.append(p)
		# Strongly prefer nearby places (nobody walks a mile to find a bench).
		var closeness := 1.0 / (1.0 + p.global_position.distance_to(npc.global_position) / 20.0)
		weights.append(closeness * closeness * _company_factor(p, npc))
	if candidates.is_empty():
		return null
	# A hard limit too: if anywhere within a sensible walk is free, forget the far side
	# of the map (Juniper used to spend half the night walking to the cove to stargaze).
	var near_c: Array[POI] = []
	var near_w: Array[float] = []
	for i in candidates.size():
		if candidates[i].global_position.distance_to(npc.global_position) <= MAX_TRIP:
			near_c.append(candidates[i])
			near_w.append(weights[i])
	if not near_c.is_empty():
		candidates = near_c
		weights = near_w
	var total := 0.0
	for w in weights:
		total += w
	var r := randf() * total
	for i in candidates.size():
		r -= weights[i]
		if r <= 0.0:
			return candidates[i]
	return candidates[-1]


## Friends like being near each other; rivals keep their distance.
func _company_factor(p: POI, npc: NPC) -> float:
	var f := 1.0
	for other in npcs:
		if other == npc or not other.active or other.hidden_indoors:
			continue
		if other.global_position.distance_to(p.global_position) < 10.0:
			var rel := get_rel(npc, other)
			if rel > 0.35:
				f *= 1.0 + rel * 2.5
			elif rel < -0.1:
				f *= 0.15
	return f


func reserve(p: POI, npc: NPC) -> void:
	p.reserved_by = npc


func release(p: POI, npc: NPC) -> void:
	if p.reserved_by == npc:
		p.reserved_by = null


# --- Relationships & chatting ---------------------------------------------

func get_rel(a: NPC, b: NPC) -> float:
	return float(relationships.get(a.profile.id, {}).get(b.profile.id, 0.0))


func adjust_rel(a: NPC, b: NPC, delta: float) -> void:
	for pair in [[a, b], [b, a]]:
		var x: NPC = pair[0]
		var y: NPC = pair[1]
		relationships[x.profile.id][y.profile.id] = clampf(get_rel(x, y) + delta, -1.0, 1.0)


func find_chat_partner(npc: NPC) -> NPC:
	var best: NPC = null
	var best_score := -99.0
	for other in npcs:
		if other == npc or not other.active or other.lying or other.hidden_indoors or other.current_building != null or other.talk_partner != null:
			continue
		if ["sleep", "work", "stargaze", "deliver", "ring_bell", "socialize"].has(other.brain.current_activity_name()):
			continue
		if TimeManager.total_minutes() - other.brain.last_chat_minutes < NPCBrain.CHAT_COOLDOWN:
			continue
		var d := other.global_position.distance_to(npc.global_position)
		if d > 50.0:
			continue
		var rel := get_rel(npc, other)
		# Grumpy villagers sometimes seek out an argument.
		var score := absf(rel) * (1.0 if rel > 0.0 else npc.profile.grumpy) + randf() * 0.4 - d / 100.0
		if score > best_score:
			best_score = score
			best = other
	return best


func pick_chat_pair(a: NPC, b: NPC) -> Array:
	var rel := get_rel(a, b)
	if randf() < 0.65:
		var authored := DialogueBank.chat_pair(a, b, rel)  # data/dialogue/_town.json: weather, story, each other
		if not authored.is_empty():
			return authored
	if rel > 0.75 and randf() < 0.6:
		return CHAT_LOVE[randi() % CHAT_LOVE.size()]
	if rel < -0.1:
		return CHAT_RIVAL[randi() % CHAT_RIVAL.size()]
	if TimeManager.is_between(20.0, 5.0) and randf() < 0.5:
		return CHAT_NIGHT[randi() % CHAT_NIGHT.size()]
	return CHAT_FRIENDLY[randi() % CHAT_FRIENDLY.size()]


func after_chat(a: NPC, b: NPC, tone: String) -> void:
	adjust_rel(a, b, -0.01 if tone == "rival" else 0.03)


## Villagers the player has met (for the journal).
func met_villagers() -> Array:
	var out: Array = []
	for n in npcs:
		if n.memory["met"]:
			out.append(n)
	return out


# --- Gossip ------------------------------------------------------------------

## Someone (the player) did something. Villagers who saw it remember it, and
## will pass it on when chatting.
func _on_player_deed(kind: String, data: Dictionary, pos: Vector3) -> void:
	if not DEEDS.has(kind):
		return
	var spec: Dictionary = DEEDS[kind]
	var text: String = spec["text"]
	if text.contains("%s"):
		text = text % String(data.get("target", "someone"))
	var item := {"text": text, "tone": float(spec["tone"]), "about": "player", "known": {}, "told_player": {}, "kind": kind, "reply": String(spec.get("reply", ""))}
	var victim: Node = data.get("victim")
	for n in npcs:
		var saw: bool = spec.get("public", false) or n == victim
		if not saw and n.active and not n.hidden_indoors and not n.brain.is_asleep() and n.global_position.distance_to(pos) < 18.0:
			saw = true
			# Watching it happen changes how they feel (the victim already reacted).
			n.change_affinity(float(spec["tone"]) * 0.04)
		if saw:
			item["known"][n.profile.id] = true
			item["told_player"][n.profile.id] = n == victim  # the victim already said their piece
	if (item["known"] as Dictionary).is_empty():
		return  # Nobody saw. Phew.
	news.append(item)
	_check_talk_of_town()


## Pass one piece of news from a to b. Returns it, or {} if a has nothing new for b.
func share_gossip(a: NPC, b: NPC) -> Dictionary:
	for item in news:
		var known: Dictionary = item["known"]
		if known.has(a.profile.id) and not known.has(b.profile.id):
			known[b.profile.id] = true
			if item["about"] == "player":
				# Hearing about it shifts their opinion too, a bit less than seeing it.
				b.change_affinity(float(item["tone"]) * 0.03 * (0.5 + maxf(get_rel(b, a), 0.0)))
			_check_talk_of_town()
			return item
	return {}


## Something a villager heard about the player but hasn't mentioned to them yet.
func untold_news(n: NPC) -> Dictionary:
	for item in news:
		if item["about"] == "player" and (item["known"] as Dictionary).has(n.profile.id) and not item["told_player"].get(n.profile.id, false):
			item["told_player"][n.profile.id] = true
			return item
	return {}


func _check_talk_of_town() -> void:
	var heard := {}
	for item in news:
		if item["about"] == "player":
			for id in item["known"]:
				heard[id] = true
	if heard.size() >= 4:
		DiscoveryManager.find_secret("talk_of_town")


# --- Homes -------------------------------------------------------------------

func _find_all(node: Node, cls: String, out: Array) -> void:
	for c in node.get_children():
		if c.get_script() and (c.get_script() as Script).get_global_name() == cls:
			out.append(c)
		_find_all(c, cls, out)


## A bed in this building nobody else is sleeping in.
func free_bed(b: Building, npc: NPC) -> Bed:
	var beds: Array = []
	_find_all(b, "Bed", beds)
	for bed: Bed in beds:
		var sleeper = bed.get_meta("sleeper") if bed.has_meta("sleeper") else null
		var claimed = bed.get_meta("claimed_by") if bed.has_meta("claimed_by") else null
		if (sleeper == null or sleeper == npc) and (claimed == null or claimed == npc or not is_instance_valid(claimed)):
			bed.set_meta("claimed_by", npc)
			return bed
	return null


## An armchair or chair inside this building that's free.
func free_seat_in(b: Building, npc: NPC) -> Seat:
	var seats: Array = []
	_find_all(b, "Seat", seats)
	for s: Seat in seats:
		if s.occupant == null or s.occupant == npc:
			return s
	return null


func residents_of(b: Building) -> Array:
	var out: Array = []
	for n in npcs:
		if n.profile.home_building == b.name:
			out.append(n)
	return out


## The player knocks on a locked door. Returns {"open": bool, "message": String},
## or {} if nobody lives there.
func knock(b: Building) -> Dictionary:
	var residents := residents_of(b)
	if residents.is_empty():
		return {}
	var home: Array = []
	for n: NPC in residents:
		if n.active and n.current_building == b:
			home.append(n)
	if home.is_empty():
		return {"open": false, "message": "You knock. Nobody's home right now."}
	var awake: Array = home.filter(func(n: NPC) -> bool: return not n.brain.is_asleep())
	if awake.is_empty():
		return {"open": false, "message": "You can hear gentle snoring inside. Probably best not to wake them."}
	var best: NPC = awake[0]
	for n: NPC in awake:
		if n.player_affinity > best.player_affinity:
			best = n
	if best.player_affinity >= 0.15:
		DiscoveryManager.find_secret("welcome_in")
		return {"open": true, "message": "%s: Oh, it's you! Come in, come in." % best.profile.npc_name}
	if not best.memory["met"]:
		return {"open": false, "message": "%s (through the door): Who is it? ...I don't think we've met. Maybe say hello outside sometime?" % best.profile.npc_name}
	return {"open": false, "message": "%s (through the door): Ah... not right now, thanks." % best.profile.npc_name}