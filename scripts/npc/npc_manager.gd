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
}
const LINK_DISTANCE := 19.0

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

var _terrain: Terrain


func _ready() -> void:
	add_to_group("npc_manager")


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
	for n in npcs:
		n.setup(self)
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


## Every outdoor Seat (bench, picnic table, log...) becomes a "bench" POI.
func _create_seat_pois(node: Node) -> void:
	if node is Building:
		return  # skip furniture inside houses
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

func find_poi(kinds: Array, area: String, npc: NPC) -> POI:
	var candidates: Array[POI] = []
	var weights: Array[float] = []
	for p in pois:
		if not kinds.has(p.kind):
			continue
		if area != "" and p.area != area:
			continue
		if area == "" and p.area == "wild" and not p.kind.begins_with("home") and p.kind != "stargaze":
			continue
		if not p.is_available(npc):
			continue
		candidates.append(p)
		# Strongly prefer nearby places (nobody walks a mile to find a bench).
		var closeness := 1.0 / (1.0 + p.global_position.distance_to(npc.global_position) / 20.0)
		weights.append(closeness * closeness)
	if candidates.is_empty():
		return null
	var total := 0.0
	for w in weights:
		total += w
	var r := randf() * total
	for i in candidates.size():
		r -= weights[i]
		if r <= 0.0:
			return candidates[i]
	return candidates[-1]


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
		if other == npc or other.hidden_indoors or other.current_building != null or other.talk_partner != null:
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
