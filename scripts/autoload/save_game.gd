extends Node
## Saving and loading (autoload "SaveGame").
##
## One save slot, stored as readable JSON in the user folder
## (Windows: %APPDATA%/Godot/app_userdata/Somewhere Out There/savegame.json).
##
## What's saved: the clock, secrets, places, collections, coins, bag, skills,
## homes, furniture, outfit, where you are, villagers' friendships, memories
## and gossip, animals' trust and your pets, the mystery's progress, this
## trip's small finds, unlocked doors, and where every loose object is.
##
## How loading works: the title screen's Continue reads the file into
## `pending`, then the world builds itself normally and calls apply().

const DEFAULT_FILE := "savegame"
const SLOTS := 3

var pending: Dictionary = {}
## Which of the three save slots this game uses (chosen on the title screen).
var slot := 1


## Slot 1 keeps the original file name, so older saves carry on working.
func slot_path(n: int) -> String:
	return "user://%s.json" % (DEFAULT_FILE if n == 1 else "%s_%d" % [DEFAULT_FILE, n])


func path() -> String:
	if DevTools.args.has("savefile"):
		return "user://%s.json" % String(DevTools.args["savefile"])
	return slot_path(slot)


func has_save() -> bool:
	return FileAccess.file_exists(path()) or FileAccess.file_exists(path() + ".bak")


## Read the save without loading it (for the title screen's "Continue (Day 4)").
func peek() -> Dictionary:
	return _read(path())


func peek_slot(n: int) -> Dictionary:
	return _read(slot_path(n))


## Read a save. If the file is damaged (a crash or power cut while writing), fall
## back to the backup of the previous save rather than losing everything.
func _read(p: String) -> Dictionary:
	var d := _parse(p)
	if d.is_empty() and FileAccess.file_exists(p + ".bak"):
		d = _parse(p + ".bak")
		if not d.is_empty():
			push_warning("Save %s was unreadable; using its backup." % p)
	return d


func _parse(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {}
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary and (d as Dictionary).has("time") else {}


## One line describing a save, e.g. "Autumn, day 17  ·  Fernhollow is Waking  ·  230 coins".
func describe(d: Dictionary) -> String:
	var t: Dictionary = d.get("time", {})
	var day := int(t.get("day", 1))
	var season: String = TimeManager.SEASONS[int((day - 1) / TimeManager.SEASON_DAYS) % 4]
	var revival := int((d.get("story", {}) as Dictionary).get("revival", 0))
	var stage := "Fading"
	for s in Story.defs.get("stages", []):
		if revival >= int(s["at"]):
			stage = String(s["name"])
	var done := ((d.get("story", {}) as Dictionary).get("flags", []) as Array).has("the_end")
	return "%s%s, day %d   ·   Fernhollow is %s   ·   %d coins" % ["✓ Completed   ·   " if done else "", season, day, stage, int((d.get("progress", {}) as Dictionary).get("coins", 0))]


## Start a slot over: the file is deleted (asked twice on the title screen).
func erase_slot(n: int) -> void:
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(slot_path(n) + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(slot_path(n) + suffix))


## Title screen -> Continue: remember the save so the world applies it.
func load_pending() -> bool:
	pending = peek()
	return not pending.is_empty()


func new_game() -> void:
	pending = {}


func save_game() -> bool:
	var world := get_tree().current_scene
	if world == null or not world.has_node("Player"):
		return false
	var data := collect(world)
	return write_file(path(), JSON.stringify(data, "\t"))


## Write safely: into a temporary file first, check it reads back, keep the old
## save as a backup, then swap the new one in. A crash part-way leaves either the
## old save or the new one intact, never half of each.
func write_file(p: String, text: String) -> bool:
	var tmp := p + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Could not write save file: %s (error %d)" % [tmp, FileAccess.get_open_error()])
		return false
	f.store_string(text)
	f.close()
	if _parse(tmp).is_empty():
		push_warning("Save check failed; keeping the previous save.")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return false
	var abs_p := ProjectSettings.globalize_path(p)
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(abs_p + ".bak")
		DirAccess.rename_absolute(abs_p, abs_p + ".bak")
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), abs_p)
	if err != OK:
		push_warning("Could not finish saving (error %d)." % err)
		return false
	return true


# --- Helpers ----------------------------------------------------------------------

static func v(p: Vector3) -> Array:
	return [snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001)]


static func to_v(a: Variant, fallback := Vector3.ZERO) -> Vector3:
	if a is Array and (a as Array).size() >= 3:
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return fallback


## JSON turns every number into a float; put whole numbers back to ints.
static func _ints(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		var val = d[k]
		if val is float and is_equal_approx(val, roundf(val)):
			val = int(val)
		elif val is Dictionary:
			val = _ints(val)
		out[k] = val
	return out


func _find_all(node: Node, script_class: String, out: Array) -> void:
	var s := node.get_script() as Script
	if s and s.get_global_name() == script_class:
		out.append(node)
	for c in node.get_children():
		_find_all(c, script_class, out)


## Remember which objects came with the world, so a save can tell what's been
## eaten, burned or moved. Call once everything has been built.
func tag_items(world: Node) -> void:
	_known_ids = {}
	for b in get_tree().get_nodes_in_group("items"):
		if (b as Node).is_inside_tree() and not (b as Node).has_meta("save_id"):
			b.set_meta("save_id", str(world.get_path_to(b)))
			b.set_meta("orig_parent", (b as Node).get_parent())
		if (b as Node).has_meta("save_id"):
			_known_ids[String(b.get_meta("save_id"))] = true


## Every object the world started with this session (saved, so a later version of
## the game can tell "eaten or burned" from "added since this save was made").
var _known_ids: Dictionary = {}


# --- Collect --------------------------------------------------------------------

func collect(world: Node) -> Dictionary:
	var player := world.get_node("Player") as Player
	if player.bike is Bicycle:
		player.bike.call("remember")  # riding: the bike is wherever you are
	for h in get_tree().get_nodes_in_group("horse"):
		h.call("remember")
	var d := {"version": 1}
	d["time"] = {"day": TimeManager.day, "minutes": TimeManager.minutes}
	d["weather"] = Weather.to_dict()
	var collected := {}
	for s in DiscoveryManager.collected:
		collected[s] = (DiscoveryManager.collected[s] as Dictionary).keys()
	d["discovery"] = {"found": DiscoveryManager.found.keys(), "locations": DiscoveryManager.locations.duplicate(), "collected": collected}
	d["progress"] = Progress.to_dict()
	d["story"] = Story.to_dict()
	d["player"] = {"pos": v(player.global_position), "yaw": player.camera_rig.yaw}
	# Villagers.
	var manager := world.get_node("NPCManager") as NPCManager
	var npcs := {}
	for n in get_tree().get_nodes_in_group("npc"):
		var npc := n as NPC
		npcs[npc.profile.id] = {"affinity": npc.player_affinity, "memory": npc.memory.duplicate(), "doing": npc.brain.snapshot()}
	var news: Array = []
	for item in manager.news:
		var copy := {}
		for k in item:
			if not (item[k] is Object):
				copy[k] = item[k]
		news.append(copy)
	d["npcs"] = {"people": npcs, "relationships": manager.relationships.duplicate(true), "news": news}
	# Animals.
	var animals := {}
	for n in get_tree().get_nodes_in_group("animals"):
		var a := n as Animal
		if a.species == "stag" or (a.trust <= 0.0 and not a.is_friend):
			continue
		animals[str(world.get_path_to(a))] = {"trust": a.trust, "friend": a.is_friend, "pet": a.is_pet,
			"following": a.pet_following, "home": v(a.home), "pos": v(a.global_position)}
	var wl := world.get_node("Wildlife") as Wildlife
	d["wildlife"] = {"animals": animals, "seen": wl.seen.keys(), "friends": wl.friends.duplicate(), "stag_seen": wl.stag_seen}
	# Exploration and the mystery.
	var ex := world.get_node("Exploration") as Exploration
	d["exploration"] = {"revealed": ex.revealed, "pod_open": ex.pod_open, "fairy_night": ex.fairy_night}
	var wf := world.get_node("WildFinds") as WildFinds
	d["wild_finds"] = {"seed": wf.rng.seed, "found": wf.found.keys()}
	var stones := world.get_node_or_null("Locations/LookoutHill/StandingStones")
	var beacon: bool = stones != null and bool(stones.get("_beacon_on"))
	d["beacon"] = beacon
	# Doors.
	var doors := {}
	var all_doors: Array = []
	_find_all(world, "Door", all_doors)
	for door: Door in all_doors:
		doors[str(world.get_path_to(door))] = door.locked
	d["doors"] = doors
	# Loose objects.
	var originals := {}
	var spawned: Array = []
	var homes := world.get_node("Homes")
	for n in get_tree().get_nodes_in_group("items"):
		var b := n as RigidBody3D
		var c := Interactable.find_on(b) as Carryable
		if b == null or c == null or b.is_queued_for_deletion() or homes.is_ancestor_of(b):
			continue
		if beacon and c.item_id == "fragment":
			originals[b.get_meta("save_id", "")] = {"beacon": true}
			continue
		var st := {"id": c.item_id, "name": c.display_name, "pos": v(b.global_position),
			"rot": v(b.global_basis.get_euler())}
		st["home"] = b.freeze and b.has_meta("orig_parent") and b.get_parent() == b.get_meta("orig_parent")
		if b.has_meta("save_id"):
			originals[b.get_meta("save_id")] = st
		elif Progress.ITEMS.has(c.item_id):
			spawned.append(st)
	d["items"] = {"originals": originals, "spawned": spawned, "known": _known_ids.keys()}
	return d


# --- Apply ----------------------------------------------------------------------

func apply(world: Node, d: Dictionary) -> void:
	var player := world.get_node("Player") as Player
	var wl := world.get_node("Wildlife") as Wildlife
	# The clock: run it forward so villagers catch up and days tick over.
	var t: Dictionary = d.get("time", {})
	var target := (int(t.get("day", 1)) - 1) * TimeManager.MINUTES_PER_DAY + float(t.get("minutes", 480.0))
	var now := TimeManager.total_minutes()
	wl.suppress_restock = true
	if target > now:
		TimeManager.advance(target - now)
	wl.suppress_restock = false
	if d.has("weather"):
		Weather.from_dict(d["weather"])
	Story.from_dict(d.get("story", {}))
	# Secrets, places, collections.
	var disc: Dictionary = d.get("discovery", {})
	DiscoveryManager.found.clear()
	for id in disc.get("found", []):
		DiscoveryManager.found[id] = true
	DiscoveryManager.locations = (disc.get("locations", {}) as Dictionary).duplicate()
	DiscoveryManager.collected.clear()
	var col: Dictionary = disc.get("collected", {})
	for s in col:
		DiscoveryManager.collected[s] = {}
		for item_id in col[s]:
			DiscoveryManager.collected[s][item_id] = true
	for c in get_tree().get_nodes_in_group("collectibles"):
		var cc := c as Collectible
		if DiscoveryManager.has_item(cc.set_id, cc.item_id):
			cc.get_body().queue_free()
	Progress.from_dict(_ints(d.get("progress", {})))
	Progress.apply_look(player)
	# You.
	var p: Dictionary = d.get("player", {})
	player.global_position = to_v(p.get("pos"), player.global_position) + Vector3(0, 0.1, 0)
	player.velocity = Vector3.ZERO
	player.camera_rig.yaw = float(p.get("yaw", player.camera_rig.yaw))
	# Villagers.
	var npcd: Dictionary = d.get("npcs", {})
	var people: Dictionary = npcd.get("people", {})
	for n in get_tree().get_nodes_in_group("npc"):
		var npc := n as NPC
		if people.has(npc.profile.id):
			npc.player_affinity = float(people[npc.profile.id].get("affinity", 0.0))
			var mem := _ints(people[npc.profile.id].get("memory", {}))
			for k in mem:
				npc.memory[k] = mem[k]
			# Pick up where they were (same bench, same fishing spot) when that still fits.
			var doing: Dictionary = people[npc.profile.id].get("doing", {})
			if not doing.is_empty():
				if (world.get_node("NPCManager") as NPCManager).ready_done:
					npc.brain.resume(doing)
				else:
					npc.brain.pending_resume = doing  # the town's places aren't listed yet
	var manager := world.get_node("NPCManager") as NPCManager
	if npcd.has("relationships"):
		manager.relationships = (npcd["relationships"] as Dictionary).duplicate(true)
	manager.news.clear()
	for item in npcd.get("news", []):
		manager.news.append(item)
	# Animals.
	var wd: Dictionary = d.get("wildlife", {})
	var animals: Dictionary = wd.get("animals", {})
	for path_str in animals:
		var a := world.get_node_or_null(NodePath(path_str)) as Animal
		if a == null:
			continue
		var s: Dictionary = animals[path_str]
		a.trust = float(s.get("trust", 0.0))
		a.is_friend = bool(s.get("friend", false))
		a.is_pet = bool(s.get("pet", false))
		a.pet_following = bool(s.get("following", false))
		a.home = to_v(s.get("home"), a.home)
		if a.is_pet:
			a.global_position = to_v(s.get("pos"), a.global_position)
			a.state = Animal.State.FOLLOW if a.pet_following else Animal.State.STAY
			if a.pet_following:
				a.global_position = player.global_position + Vector3(1.5, 0, 1.5)
	wl.seen.clear()
	for s2 in wd.get("seen", []):
		wl.seen[s2] = true
	wl.friends = (wd.get("friends", []) as Array).duplicate()
	wl.stag_seen = bool(wd.get("stag_seen", false))
	# The mystery.
	var ex := world.get_node("Exploration") as Exploration
	var exd: Dictionary = d.get("exploration", {})
	ex.revealed = bool(exd.get("revealed", false))
	ex.pod_open = bool(exd.get("pod_open", false))
	ex.fairy_night = int(exd.get("fairy_night", -1))
	var wf := world.get_node("WildFinds") as WildFinds
	for k in (d.get("wild_finds", {}) as Dictionary).get("found", []):
		wf.found[k] = true
	# Doors.
	var doors: Dictionary = d.get("doors", {})
	for path_str in doors:
		var door := world.get_node_or_null(NodePath(path_str)) as Door
		if door:
			door.locked = bool(doors[path_str])
	# Loose objects: remove what's gone, move what moved, recreate what was made.
	var items: Dictionary = d.get("items", {})
	var originals: Dictionary = items.get("originals", {})
	# Objects this save knew about. Anything else is new since the save was made
	# (a game update): leave it be. Older saves didn't record this; trust them as before.
	var known := {}
	for k in items.get("known", []):
		known[String(k)] = true
	var scene := get_tree().current_scene
	for n in get_tree().get_nodes_in_group("items"):
		var b := n as RigidBody3D
		if b == null or not b.has_meta("save_id"):
			continue
		var sid: String = b.get_meta("save_id")
		if not originals.has(sid):
			if known.is_empty() or known.has(sid):
				b.queue_free()  # eaten, burned, sold... gone in that save
			continue
		var st: Dictionary = originals[sid]
		if st.get("beacon", false) or st.get("home", false):
			continue
		if b.get_parent() != scene:
			b.reparent(scene, false)
		b.freeze = false
		_place_item(b, st)
	for st in items.get("spawned", []):
		var b2 := Progress.spawn_item(String(st["id"]), String(st["name"]), scene, to_v(st["pos"]))
		if b2:
			b2.global_rotation = to_v(st.get("rot"))
	if bool(d.get("beacon", false)):
		var stones := world.get_node_or_null("Locations/LookoutHill/StandingStones")
		if stones and stones.has_method("restore_beacon"):
			stones.restore_beacon()
	(world.get_node("Homes") as Homes).apply_owned()
	(world.get_node("Pastimes") as Pastimes).apply_loaded()
	for h in get_tree().get_nodes_in_group("horse"):
		h.call("restore")
	var ev := world.get_node_or_null("TownEvents") as TownEvents
	if ev:
		ev.plan_day(TimeManager.day)
	EventBus.notify.emit("Welcome back. Day %d, %s." % [TimeManager.day, TimeManager.get_clock_text()])


func _place_item(b: RigidBody3D, st: Dictionary) -> void:
	b.global_position = to_v(st.get("pos"), b.global_position)
	b.global_rotation = to_v(st.get("rot"))
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	Progress.restore_kind(Interactable.find_on(b) as Carryable, String(st.get("id", "")), String(st.get("name", "")))
