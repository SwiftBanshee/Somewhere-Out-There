class_name DialogueBank
extends RefCounted
## Authored, context-aware lines for villagers, loaded from data/dialogue/.
##
## Each villager has <id>.json with lists of lines by TOPIC:
##   greet, mood, about, news, bark, farewell   - lists of {"t": text, "if": conditions}
##   opinions                                   - {other villager id: [lines]}
## _town.json holds lines everyone can use (and villager-to-villager chats).
##
## CONDITIONS ("if") are comma-separated; all must hold; "!" in front negates:
##   time   morning afternoon evening night      weather  rain fog clear
##   season spring summer autumn winter
##   you    stranger new friendly friend close cold   (how they feel about you)
##   memory gifted hit favoured talked_today visited_garden (came and sat in your garden)
##   home   garden:<n> (garden pieces you've put out)  furnished:<n> (pieces placed anywhere)
##   story  stage1..stage4  done:<quest or favour> (also favour:<id>)  active:<quest>  flag:<f>  project:<p>  secret:<s>  owns:<home>
##   world  event:<market|festival|lost_dog|power_cut|visitor>  doing:<activity>  at:<area>
## More specific lines (more conditions) win more often. Recently said lines
## are skipped, so people don't repeat themselves.
##
## PLACEHOLDERS: {me} their first name, {friend}/{rival} someone they like / don't,
##   {other} the villager being discussed, {stage} the town's state, {weather}.

const DIR := "res://data/dialogue/"
const RECENT := 14

static var _cache: Dictionary = {}


static func data(id: String) -> Dictionary:
	if not _cache.has(id):
		var path := DIR + id + ".json"
		var d: Variant = null
		if FileAccess.file_exists(path):
			d = JSON.parse_string(FileAccess.get_file_as_string(path))
		_cache[id] = d if d is Dictionary else {}
	return _cache[id]


## Pick a fitting line on `topic` for this villager that they haven't said
## lately ("" if none - callers then fall back to the profile's own lines).
## Also uses the shared _town.json lines.
static func line(npc: NPC, topic: String, extra := {}) -> String:
	var pool: Array = (data(npc.profile.id).get(topic, []) as Array).duplicate()
	pool.append_array(data("_town").get(topic, []))
	return pick(npc, pool, extra, false)


## Choose from authored entries ({t, if}) for this villager.
static func pick(npc: NPC, entries: Array, extra := {}, allow_stale := true) -> String:
	var said: Array = npc.memory.get("said", [])
	var fresh: Array = []
	var stale: Array = []
	for e in entries:
		var entry: Dictionary = e if e is Dictionary else {"t": String(e)}
		var cond := String(entry.get("if", ""))
		if not holds(npc, cond, extra):
			continue
		var weight := 1.0 + 1.5 * cond.split(",", false).size()
		if said.has(String(entry["t"]).hash()):
			stale.append([entry, weight])
		else:
			fresh.append([entry, weight])
	var choices := fresh if not fresh.is_empty() or not allow_stale else stale
	if choices.is_empty():
		return ""
	var total := 0.0
	for c in choices:
		total += float(c[1])
	var r := randf() * total
	var chosen: Dictionary = choices[0][0]
	for c in choices:
		r -= float(c[1])
		if r <= 0.0:
			chosen = c[0]
			break
	remember(npc, String(chosen["t"]))
	return fill(npc, String(chosen["t"]), extra)


static func remember(npc: NPC, text: String) -> void:
	var said: Array = npc.memory.get("said", [])
	said.append(text.hash())
	while said.size() > RECENT:
		said.pop_front()
	npc.memory["said"] = said


# --- Conditions -------------------------------------------------------------------

static func holds(npc: NPC, conditions: String, extra := {}) -> bool:
	for raw in conditions.split(",", false):
		var c := raw.strip_edges()
		var negate := c.begins_with("!")
		if negate:
			c = c.substr(1)
		if _test(npc, c, extra) == negate:
			return false
	return true


static func _test(npc: NPC, c: String, extra: Dictionary) -> bool:
	var aff := npc.player_affinity
	var met: bool = npc.memory["met"]
	match c:
		"morning": return TimeManager.is_between(5.0, 11.0)
		"afternoon": return TimeManager.is_between(11.0, 17.0)
		"evening": return TimeManager.is_between(17.0, 21.0)
		"night": return TimeManager.is_between(21.0, 5.0)
		"rain": return Weather.rain > 0.3
		"fog": return Weather.fog > 0.5
		"clear": return Weather.rain < 0.1 and Weather.fog < 0.3
		"stranger": return not met
		"new": return met and aff < 0.15 and aff >= -0.3
		"friendly": return aff >= 0.15
		"friend": return aff >= 0.4
		"close": return aff >= 0.7
		"cold": return aff < -0.3
		"gifted": return int(npc.memory.get("gifts", 0)) > 0
		"hit": return int(npc.memory.get("hits", 0)) > 0
		"favoured": return int(npc.memory.get("favours", 0)) > 0
		"talked_today": return int(npc.memory.get("last_chat_day", -1)) == TimeManager.day
		"visited_garden": return int(npc.memory.get("garden_visits", 0)) > 0
		"spring", "summer", "autumn", "winter": return TimeManager.season_name().to_lower() == c
	var p := c.split(":")
	if c.begins_with("stage") and p.size() == 1:
		return Story.stage() >= int(c.substr(5))
	if p.size() < 2:
		return bool(extra.get(c, false))
	var arg := p[1]
	match p[0]:
		"done", "favour", "quest": return Story.is_done(arg)
		"active": return Story.is_active(arg)
		"flag": return Story.flags.has(arg)
		"project": return Story.has_project(arg)
		"upgrade": return Story.upgrades.has(arg)
		"secret": return DiscoveryManager.has_secret(arg)
		"owns": return Progress.owns(arg)
		"doing": return npc.brain and npc.brain.current_activity_name() == arg
		"at": return npc.manager and npc.manager.area_of(npc.global_position) == arg
		"event":
			var ev := npc.get_tree().get_first_node_in_group("town_events") as TownEvents
			return ev != null and ev.is_active(arg)
		"with": return String(extra.get("with", "")) == arg
		"garden", "furnished":
			var n := 0
			for e in Progress.placed:
				if p[0] == "furnished" or bool(Progress.FURNITURE.get(String(e["id"]), {}).get("outdoor", false)):
					n += 1
			return n >= int(arg)
	return false


# --- Placeholders -----------------------------------------------------------------

static func first_name(n: NPC) -> String:
	var parts := n.profile.npc_name.split(" ")
	return parts[1] if parts[0] in ["Captain", "The"] and parts.size() > 1 else parts[0]


static func fill(npc: NPC, text: String, extra := {}) -> String:
	if not text.contains("{"):
		return text
	text = text.replace("{me}", first_name(npc))
	text = text.replace("{stage}", Story.stage_name().to_lower())
	text = text.replace("{weather}", "rain" if Weather.rain > 0.3 else ("fog" if Weather.fog > 0.5 else "sunshine"))
	if extra.has("other"):
		text = text.replace("{other}", String(extra["other"]))
	if npc.manager and (text.contains("{friend}") or text.contains("{rival}")):
		var best: NPC = null
		var worst: NPC = null
		for o in npc.manager.npcs:
			if o == npc or o.profile.id == "visitor":
				continue
			if best == null or npc.manager.get_rel(npc, o) > npc.manager.get_rel(npc, best):
				best = o
			if worst == null or npc.manager.get_rel(npc, o) < npc.manager.get_rel(npc, worst):
				worst = o
		text = text.replace("{friend}", first_name(best) if best else "everyone")
		text = text.replace("{rival}", first_name(worst) if worst else "nobody")
	return text


# --- About other people ---------------------------------------------------------------

## What this villager thinks of another one.
static func opinion(npc: NPC, other: NPC) -> String:
	var own: Array = (data(npc.profile.id).get("opinions", {}) as Dictionary).get(other.profile.id, [])
	var extra := {"other": first_name(other)}
	var text := pick(npc, own, extra)
	if text != "":
		return text
	var rel := npc.manager.get_rel(npc, other) if npc.manager else 0.0
	var key := "opinion_fond" if rel > 0.45 else ("opinion_cool" if rel < -0.05 else "opinion_neutral")
	return pick(npc, data("_town").get(key, []), extra)


## A short exchange between two villagers, or [] if nothing authored fits.
## Entries in _town.json "chat": {"a": line, "b": reply, "if": ..., "who": "id1,id2" (optional), "tone"}.
static func chat_pair(a: NPC, b: NPC, rel: float) -> Array:
	var options: Array = []
	for e: Dictionary in data("_town").get("chat", []):
		var who := String(e.get("who", ""))
		if who != "" and not (who.contains(a.profile.id) and who.contains(b.profile.id)):
			continue
		if String(e.get("tone", "friendly")) == "rival" and rel >= -0.05:
			continue
		if not holds(a, String(e.get("if", ""))):
			continue
		options.append(e)
	if options.is_empty():
		return []
	var e: Dictionary = options[randi() % options.size()]
	var extra := {"other": first_name(b)}
	return [fill(a, String(e["a"]), extra), fill(b, String(e["b"]), {"other": first_name(a)}), String(e.get("tone", "friendly"))]
