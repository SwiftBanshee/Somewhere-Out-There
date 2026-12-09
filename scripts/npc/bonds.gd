class_name Bonds
extends RefCounted
## Friendship with villagers beyond the numbers: birthdays, the moment you
## become Friends / Good friends (a heartfelt line + a keepsake), and a daily
## limit on how much presents can buy you. Data: data/story/bonds.json.
## Everything lives in NPC.memory, so it saves with the villager.

const PATH := "res://data/story/bonds.json"
const LEVELS := {"friend": 0.4, "close": 0.7}
## How much each present today counts: the first fully, the second half, then nothing.
const GIFT_FALLOFF := [1.0, 0.5]

static var _data: Dictionary = {}


static func spec(id: String) -> Dictionary:
	if _data.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		_data = d if d is Dictionary else {"_": {}}
	return _data.get(id, {})


# --- Birthdays ------------------------------------------------------------------

static func birthday(id: String) -> Array:
	return spec(id).get("birthday", [])


static func is_birthday(id: String, day := -1) -> bool:
	var b := birthday(id)
	if b.size() < 2:
		return false
	var d := TimeManager.day if day < 0 else day
	return int((d - 1) / TimeManager.SEASON_DAYS) % 4 == int(b[0]) and (d - 1) % TimeManager.SEASON_DAYS + 1 == int(b[1])


static func birthday_text(id: String) -> String:
	var b := birthday(id)
	return "%s %d" % [TimeManager.SEASONS[int(b[0])], int(b[1])] if b.size() >= 2 else ""


## You learn a villager's birthday once they like you (or on the day itself).
static func knows_birthday(npc: NPC) -> bool:
	return npc.memory["met"] and (npc.player_affinity >= 0.15 or is_birthday(npc.profile.id))


# --- Presents ---------------------------------------------------------------------

## How much a present counts right now (and counts it). Birthdays double the first one.
static func gift_weight(npc: NPC) -> float:
	var m := npc.memory
	if int(m.get("gift_day", -1)) != TimeManager.day:
		m["gift_day"] = TimeManager.day
		m["gifts_today"] = 0
	var n := int(m["gifts_today"])
	m["gifts_today"] = n + 1
	var w: float = GIFT_FALLOFF[n] if n < GIFT_FALLOFF.size() else 0.0
	if n == 0 and is_birthday(npc.profile.id):
		w = 2.0
	return w


## Their birthday thanks (once per birthday), or "".
static func birthday_thanks(npc: NPC) -> String:
	if not is_birthday(npc.profile.id) or int(npc.memory.get("bday_gift_day", -1)) == TimeManager.day:
		return ""
	npc.memory["bday_gift_day"] = TimeManager.day
	npc.memory["bdays"] = int(npc.memory.get("bdays", 0)) + 1
	DiscoveryManager.find_secret("many_happy_returns")
	return String(spec(npc.profile.id).get("bday", "My birthday present! You remembered! Thank you!"))


# --- Milestones -------------------------------------------------------------------

## Called whenever affinity changes: queue the moment for their next hello.
static func check(npc: NPC) -> void:
	for level in LEVELS:
		var key := "bond_" + String(level)
		if npc.player_affinity >= float(LEVELS[level]) and not npc.memory.has(key) and spec(npc.profile.id).has(level):
			npc.memory[key] = "pending"


## The heartfelt line for a newly reached level (gives the keepsake), or "".
static func take_moment(npc: NPC) -> String:
	for level in LEVELS:
		var key := "bond_" + String(level)
		if str(npc.memory.get(key, "")) != "pending":
			continue
		npc.memory[key] = TimeManager.day
		var s: Dictionary = spec(npc.profile.id)[level]
		var gift := ""
		if s.has("furniture") and Progress.FURNITURE.has(s["furniture"]):
			Progress.add_furniture(String(s["furniture"]))
			gift = Progress.FURNITURE[s["furniture"]]["name"] + " (in your furniture storage)"
		elif s.has("jacket") and Progress.JACKETS.has(s["jacket"]):
			if not Progress.jackets.has(s["jacket"]):
				Progress.jackets.append(String(s["jacket"]))
				Progress.changed.emit()
			gift = Progress.JACKETS[s["jacket"]]["name"] + " (wear it from your bag: Outfit)"
		var who := DialogueBank.first_name(npc)
		EventBus.achievement.emit(("Friends with %s" if level == "friend" else "Good friends with %s") % who, "Keepsake: " + gift if gift != "" else "", "friend")
		if level == "close":
			DiscoveryManager.find_secret("kindred")
			EventBus.player_deed.emit("good_friend", {"target": who, "victim": npc}, npc.global_position)
		return String(s["t"])
	return ""
