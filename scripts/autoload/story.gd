extends Node
## The story and the town's revival (autoload "Story").
##
## Everything you can be asked to do lives in data/story/story.json:
##   quests   - the main storyline, in chapters (start on their own)
##   favours  - residents' personal problems (they ask you in conversation)
##   jobs     - small paid odd jobs; three new ones on the notice board each day
##   projects - things you fund at the notice board that visibly change the world
##
## GOALS are short strings, "type:arg[:arg]":
##   place:<location id>   secret:<secret id>   flag:<flag>      stage:<n>
##   talk:<npc id>         give:<npc>:<item>[:count]             favours:<n>
##   projects:<n>          species:<n> (fish species caught)     catch:<fish name>
##   quest:<id> / favour:<id> / project:<id> (done) - also used in "requires"
##
## Town spirit ("revival" points) comes from favours, jobs, projects and the
## story. Its stage (Fading .. Home) changes what people say and what happens.

signal changed
signal stage_changed(stage: int)
signal project_funded(id: String)
signal flag_set(flag: String)
## A main chapter finished, for the Cutscene player (only while chapter_scenes is on).
signal chapter_done(id: String)
var chapter_scenes := false

const DATA := "res://data/story/story.json"
const JOBS_PER_DAY := 3

var defs: Dictionary = {}
var state: Dictionary = {}     ## quest/favour id -> {step, count, done}
var flags: Dictionary = {}
var revival := 0
var projects: Dictionary = {}  ## funded project id -> day funded
var jobs: Dictionary = {}      ## {day, offers: [job ids], taken: {id: count}, done: [ids]}
var stall: Dictionary = {}     ## {stock: [{id, name}], takings}
var plots: Array = []          ## farm beds: [{planted: day or -1, crop}]
var upgrades: Dictionary = {}  ## bought business upgrade id -> true
var deliveries: Dictionary = {}  ## today's parcels: villager id -> pay
var delivery_day := -1
var museum: Dictionary = {}    ## {takings}: visitors' donations waiting in the box
var fair: Dictionary = {}      ## this week's Harvest Fair entry: {day, item, name, score, judged}
var orchard: Dictionary = {}   ## fruit trees at Hollow Farm: {planted: day, picked: {tree index (string): day}}

signal upgrade_bought(id: String)

const PLOTS_BASE := 6
const PLOTS_MAX := 12
const FAIR_EVERY := 7          ## the Harvest Fair is on day 7, 14, 21...
var _checking := false
var _running := false  ## false while the world is still loading (no quests start, no toasts)


func _ready() -> void:
	var f := FileAccess.open(DATA, FileAccess.READ)
	if f:
		defs = JSON.parse_string(f.get_as_text())
	DiscoveryManager.secret_found.connect(func(_id: String) -> void: check())
	DiscoveryManager.location_discovered.connect(func(_id: String) -> void: check())
	Progress.changed.connect(check)
	TimeManager.day_changed.connect(func(_d: int) -> void: _new_day())
	# Mastery: checked when your things change (a new fish...) and every hour (friends, wildlife).
	Progress.changed.connect(_queue_mastery)
	TimeManager.hour_changed.connect(func(_h: int) -> void: _queue_mastery())
	reset()


func reset() -> void:
	_running = false
	state.clear()
	flags.clear()
	revival = 0
	projects.clear()
	jobs = {"day": -1, "offers": [], "taken": {}, "done": []}
	stall = {"stock": [], "takings": 0}
	plots = []
	for i in PLOTS_MAX:
		plots.append({"planted": -1, "crop": "carrot"})
	upgrades.clear()
	deliveries.clear()
	delivery_day = -1
	fair = {"day": -1}
	museum = {"takings": 0}
	bakery = {}
	boat = {}
	orchard = {}


## Called by the world once everything is loaded. `fresh` = a brand-new game.
func begin(fresh: bool) -> void:
	_running = true
	check()
	if fresh and (DevTools.args.is_empty() or DevTools.args.has("asnew")):
		await get_tree().create_timer(1.0).timeout
		var intro: Dictionary = defs.get("intro", {})
		EventBus.show_reading.emit(String(intro.get("title", "")), String(intro.get("body", "")))


# --- Lookups --------------------------------------------------------------------

func spec(id: String) -> Dictionary:
	var q: Dictionary = defs["quests"].get(id, {})
	return q if not q.is_empty() else defs["favours"].get(id, {})


func is_favour(id: String) -> bool:
	return defs["favours"].has(id)


func is_active(id: String) -> bool:
	return state.has(id) and not state[id]["done"]


func is_done(id: String) -> bool:
	return state.has(id) and state[id]["done"]


func has_project(id: String) -> bool:
	return projects.has(id)


func current_step(id: String) -> Dictionary:
	var steps: Array = spec(id).get("steps", [])
	var i: int = state[id]["step"]
	return steps[i] if i < steps.size() else {}


func favours_done() -> int:
	var n := 0
	for id in state:
		if is_favour(id) and state[id]["done"]:
			n += 1
	return n


func stage() -> int:
	var s := 0
	var stages: Array = defs["stages"]
	for i in stages.size():
		if revival >= int(stages[i]["at"]):
			s = i
	return s


func stage_name(s := -1) -> String:
	return String(defs["stages"][stage() if s < 0 else s]["name"])


## 0..1 progress towards the next stage.
func stage_progress() -> float:
	var stages: Array = defs["stages"]
	var s := stage()
	if s >= stages.size() - 1:
		return 1.0
	var lo := float(stages[s]["at"])
	return clampf((revival - lo) / (float(stages[s + 1]["at"]) - lo), 0.0, 1.0)


## The game's goal and how far along you are, for the Town Board and the pause menu.
## For the top-right tracker while no chapter is under way (after "Signs of Life",
## the last chapter waits for a Thriving town with 5 projects funded).
func between_chapters_text() -> String:
	if not is_done("signs_of_life") or flags.has("the_end") or is_active("radio_sings") or is_done("radio_sings"):
		return ""
	# One clear next step (projects first: they raise the town spirit too).
	var target := int(defs["stages"][3]["at"])
	if projects.size() < 5:
		return "★ Bring Fernhollow back to life\nFund a town project at the Town Board (%d/5 done)" % projects.size()
	if stage() < 3:
		return "★ Bring Fernhollow back to life\nCheer the town up: favours and odd jobs (spirit %d/%d)" % [revival, target]
	return ""


func goal_lines() -> Array:
	var main := 0
	var main_done := 0
	for id in defs.get("quests", {}):
		var q: Dictionary = defs["quests"][id]
		if String(q.get("kind", "")) == "main" and not q.get("optional", false):
			main += 1
			if is_done(id):
				main_done += 1
	var town := "Fernhollow is %s" % stage_name()
	if stage() >= 3 and projects.size() >= 5:
		town += "  ✓"
	else:
		town += "  (the ending needs Thriving and 5 projects, %d done)" % projects.size()
	if flags.has("the_end"):
		return ["THE STORY IS TOLD  ✓   Fernhollow carries on - and so can you.", "%s   ·   Main story %d / %d" % [town, main_done, main]]
	return ["GOAL: bring Fernhollow back to life, and find out where R. went.",
		"%s   ·   Main story: %d of %d chapters done" % [town, main_done, main]]


## Everything there is to do, for the 100% list: [[label, have, total], ...]. None of it is needed for the ending.
func completion() -> Array:
	var out: Array = []
	var chapters := 0
	var chapters_done := 0
	for id in defs.get("quests", {}):
		chapters += 1
		if is_done(id):
			chapters_done += 1
	out.append(["Story chapters (including the optional one)", chapters_done, chapters])
	out.append(["Town projects funded", projects.size(), (defs.get("projects", {}) as Dictionary).size()])
	out.append(["Business upgrades bought", upgrades.size(), (defs.get("upgrades", {}) as Dictionary).size()])
	var favours := 0
	for id in defs.get("favours", {}):
		favours += 1
	out.append(["Favours done", mini(favours_done(), favours), favours])
	var people := 0
	var friends := 0
	var seen := {}
	for n in get_tree().get_nodes_in_group("npc"):
		var npc := n as NPC
		if npc == null or npc.profile.id == "visitor" or seen.has(npc.profile.id):
			continue
		seen[npc.profile.id] = true
		people += 1
		if npc.player_affinity >= 0.4:
			friends += 1
	out.append(["Villagers who call you a friend", friends, people, "beloved"])
	var w := get_tree().get_first_node_in_group("wildlife") as Wildlife
	if w:
		out.append(["Field guide: animals spotted", mini(w.seen.size(), Species.GUIDE.size()), Species.GUIDE.size(), "naturalist"])
	out.append(["Kinds of fish caught", Progress.fish_log.size(), Progress.FISH.size(), "angler"])
	var grown := 0
	for crop in defs.get("crops", {}):
		if flags.has("grew_" + String(crop)):
			grown += 1
	out.append(["Kinds of crop grown at Hollow Farm", grown, (defs.get("crops", {}) as Dictionary).size(), "grower"])
	out.append(["Secrets found", DiscoveryManager.secret_count(), DiscoveryManager.secret_total()])
	return out


## Long-term goals: finish one of these lists for a keepsake jacket (Progress.JACKETS "reward").
## "fernhollow" = every list on the 100% page except secrets (those stay optional).
const MASTERY := {"naturalist": "Field guide complete", "angler": "Every fish in the valley", "beloved": "Everyone's friend",
	"grower": "Every crop grown", "fernhollow": "Fernhollow, completed"}


## Hand out any mastery rewards newly earned (once each; flag "mastery_<id>").
var _mastery_queued := false


func _queue_mastery() -> void:
	if not _mastery_queued:
		_mastery_queued = true
		(func() -> void:
			_mastery_queued = false
			check_mastery()).call_deferred()


func check_mastery() -> void:
	if not _running:
		return
	var all_done := true
	for r in completion():
		var done: bool = int(r[1]) >= int(r[2])
		if r[0] != "Secrets found" and not done:
			all_done = false
		if r.size() > 3 and done:
			_grant_mastery(String(r[3]))
	if all_done:
		_grant_mastery("fernhollow")


func _grant_mastery(id: String) -> void:
	if flags.has("mastery_" + id):
		return
	flags["mastery_" + id] = true
	var jacket := "m_" + id
	if Progress.JACKETS.has(jacket) and not Progress.jackets.has(jacket):
		Progress.jackets.append(jacket)
		Progress.changed.emit()
	EventBus.achievement.emit(String(MASTERY.get(id, id)), "Reward: %s (wear it from your bag: Outfit)" % Progress.JACKETS.get(jacket, {}).get("name", "a keepsake"), "achievement")

func set_flag(flag: String) -> void:
	if flags.has(flag):
		return
	flags[flag] = true
	flag_set.emit(flag)
	check()


# --- Conditions -----------------------------------------------------------------

## True if every comma-separated condition holds.
func meets(requires: String) -> bool:
	for c in requires.split(",", false):
		if not _goal_met(c.strip_edges()):
			return false
	return true


func _goal_met(goal: String) -> bool:
	var p := goal.split(":")
	var arg := p[1] if p.size() > 1 else ""
	match p[0]:
		"place": return DiscoveryManager.locations.has(arg)
		"secret": return DiscoveryManager.has_secret(arg)
		"flag": return flags.has(arg)
		"stage": return stage() >= int(arg)
		"favours": return favours_done() >= int(arg)
		"projects": return projects.size() >= int(arg)
		"species": return Progress.fish_log.size() >= int(arg)
		"catch": return Progress.fish_log.has(arg)
		"quest", "favour": return is_done(arg)
		"project": return projects.has(arg)
		"upgrade": return upgrades.has(arg)
		"home": return Progress.owns(arg)
		"season": return TimeManager.season_name().to_lower() in arg.split("|")  # season:summer|autumn
		"day": return TimeManager.day >= int(arg)  # day:22 (on or after day 22)
	return false  # talk / give are events, not states


# --- Progress -------------------------------------------------------------------

## Start quests whose time has come and tick off goals that are already true.
func check() -> void:
	if _checking or not _running or defs.is_empty():
		return
	_checking = true
	var again := true
	while again:
		again = false
		for id in defs["quests"]:
			var q: Dictionary = defs["quests"][id]
			if not state.has(id) and q.get("auto", false) and meets(String(q.get("requires", ""))):
				_start(id)
				again = true
		for id in state.keys():
			if is_active(id) and _goal_met(String(current_step(id).get("goal", ""))):
				_advance(id)
				again = true
	_checking = false
	changed.emit()


func _start(id: String) -> void:
	state[id] = {"step": 0, "count": 0, "done": false}
	var q := spec(id)
	if q.get("kind", "") == "main":
		if id != "arrival":  # the opening letter already says what chapter 1 is about
			EventBus.notify.emit("New chapter - %s" % q["title"])
	else:
		EventBus.notify.emit("Favour accepted: %s." % q["title"])
	SoundBank.play("chime", null, -8.0)


func _advance(id: String) -> void:
	var st: Dictionary = state[id]
	st["step"] += 1
	st["count"] = 0
	var steps: Array = spec(id).get("steps", [])
	if st["step"] >= steps.size():
		_complete(id)
	# (no message for the next step: the tracker in the corner updates and glows)


func _complete(id: String) -> void:
	state[id]["done"] = true
	var q := spec(id)
	var r: Dictionary = q.get("reward", {})
	if q.get("kind", "") == "main" and chapter_scenes and id != "radio_sings":
		chapter_done.emit(id)  # a little cutscene says it instead (the finale has its own)
	elif q.get("kind", "") == "main":
		EventBus.big_title.emit(String(q["title"]), "Chapter %d complete" % int(q.get("chapter", 0)))
		if q.get("done", "") != "":
			EventBus.notify.emit(String(q["done"]))
	else:
		EventBus.achievement.emit(String(q["title"]), "Favour done", "achievement")
	_reward(r, String(q.get("giver", "")))


func _reward(r: Dictionary, giver: String) -> void:
	if r.has("coins"):
		Progress.add_coins(int(r["coins"]))
		EventBus.notify.emit("+%d coins" % int(r["coins"]))
	if r.has("hat") and not Progress.hats.has(r["hat"]):
		Progress.hats.append(r["hat"])
		EventBus.notify.emit("New hat: %s (bag -> Outfit)." % Progress.HATS[r["hat"]]["name"])
	if r.has("home"):
		var homes := get_tree().get_first_node_in_group("homes")
		if homes:
			homes.call("claim", String(r["home"]))
	if r.has("affinity") and giver != "":
		_npc_affinity(giver, float(r["affinity"]))
	for other in r.get("affinity_also", {}):
		_npc_affinity(String(other), float(r["affinity_also"][other]))
	if r.has("flag"):
		set_flag(String(r["flag"]))
	if r.has("revival"):
		add_revival(int(r["revival"]))


func _npc_affinity(npc_id: String, amount: float) -> void:
	for n in get_tree().get_nodes_in_group("npc"):
		if (n as NPC).profile.id == npc_id:
			(n as NPC).change_affinity(amount)


func add_revival(n: int) -> void:
	var before := stage()
	revival += n
	EventBus.notify.emit("Town spirit +%d" % n)
	if stage() > before:
		var s: Dictionary = defs["stages"][stage()]
		EventBus.big_title.emit("Fernhollow is %s" % s["name"], String(s["blurb"]))
		SoundBank.play("chime", null, -2.0, 0.8)
		stage_changed.emit(stage())
	check()
	changed.emit()  # the tracker shows the spirit count between chapters


# --- Conversation hooks ------------------------------------------------------------

## What this villager has to say for every quest waiting on talking to them
## (each of those goals is ticked off), or "" if nothing.
func talk_line(npc_id: String) -> String:
	var lines: Array = []
	for id in _ordered_active():
		var step := current_step(id)
		if String(step.get("goal", "")) == "talk:" + npc_id:
			lines.append(String(step.get("line", "")))
			_advance(id)
	if lines.is_empty():
		return ""
	check()
	return "\n\n".join(lines.filter(func(l: String) -> bool: return l != ""))


## Favours this villager could ask you for right now.
func available_favours(npc: NPC) -> Array:
	var out: Array = []
	for id in defs["favours"]:
		var f: Dictionary = defs["favours"][id]
		if f["giver"] != npc.profile.id or state.has(id):
			continue
		if npc.player_affinity >= float(f.get("friend", 0.0)) and meets(String(f.get("requires", ""))):
			out.append(id)
	return out


func accept_favour(id: String) -> void:
	if state.has(id):
		return
	_start(id)
	check()


## Active favours this villager gave you.
func favours_from(npc_id: String) -> Array:
	var out: Array = []
	for id in state:
		if is_favour(id) and is_active(id) and spec(id)["giver"] == npc_id:
			out.append(id)
	return out


## Does this villager have something to say to you? (shows a "!" over their head)
func has_news_for(npc: NPC) -> bool:
	for id in _ordered_active():
		if String(current_step(id).get("goal", "")) == "talk:" + npc.profile.id:
			return true
	return npc.memory["met"] and not available_favours(npc).is_empty()


## Would this villager take this item for a quest or job?
func wants(npc_id: String, item_id: String) -> bool:
	return _give_target(npc_id, item_id) != "" or (npc_id == "rowan" and bakery_wants(item_id))


func _give_target(npc_id: String, item_id: String) -> String:
	var prefix := "give:%s:%s" % [npc_id, item_id]
	for id in _ordered_active():
		var g := String(current_step(id).get("goal", ""))
		if g == prefix or g.begins_with(prefix + ":"):
			return id
	for job_id in jobs["taken"]:
		var g := String(_job(job_id).get("goal", ""))
		if g == prefix or g.begins_with(prefix + ":"):
			return "job:" + job_id
	return ""


## The player handed `item_id` to a villager. Returns what they say, or "" if
## it wasn't for anything.
func on_give(npc_id: String, item_id: String) -> String:
	var target := _give_target(npc_id, item_id)
	if target == "":
		return _bakery_give(item_id) if npc_id == "rowan" and bakery_wants(item_id) else ""
	if target.begins_with("job:"):
		var job_id := target.substr(4)
		var j := _job(job_id)
		var need := _count_of(String(j["goal"]))
		jobs["taken"][job_id] += 1
		if jobs["taken"][job_id] < need:
			return "That's %d of %d. Lovely." % [jobs["taken"][job_id], need]
		jobs["taken"].erase(job_id)
		(jobs["done"] as Array).append(job_id)
		var pay := int(j["pay"])
		if has_project("post_office"):
			pay += 2
		Progress.add_coins(pay)
		EventBus.notify.emit("Odd job done: %s. +%d coins" % [j["text"], pay])
		if (jobs["done"] as Array).size() == 1:
			add_revival(1)  # only the day's first job lifts the town (no grinding spirit out of errands)
		return ["Perfect, that's just what I needed. Here's your pay.", "You're a lifesaver. Here you go.", "Spot on. Pleasure doing business."][randi() % 3]
	var st: Dictionary = state[target]
	var need2 := _count_of(String(current_step(target)["goal"]))
	st["count"] += 1
	if st["count"] < need2:
		changed.emit()
		return "That's %d of %d. Thank you!" % [st["count"], need2]
	var last: bool = st["step"] >= (spec(target)["steps"] as Array).size() - 1
	_advance(target)
	check()
	return String(spec(target).get("thanks", "")) if last and spec(target).get("thanks", "") != "" else "Oh, thank you!"


func _count_of(goal: String) -> int:
	var p := goal.split(":")
	return int(p[3]) if p.size() > 3 else 1


func _ordered_active() -> Array:
	var ids: Array = []
	for id in state:
		if is_active(id):
			ids.append(id)
	return ids


# --- "What now?" ------------------------------------------------------------------

## One concrete, useful thing to do right now (shown under the objective), or "".
## Ordered by what's most worth the player's time: money waiting, crops ready,
## something affordable, a way to earn.
func suggestion() -> String:
	if not is_done("arrival"):
		return ""
	if TimeManager.is_between(21.0, 5.0):
		return "It's late. Sleep in your bed at Hollow Farm to wake up fresh tomorrow (sleeping saves the game)."
	if int(stall.get("takings", 0)) > 0:
		return "Your stall in the square has %d coins waiting." % int(stall["takings"])
	if has_project("museum") and int(museum.get("takings", 0)) >= 10:
		return "The museum's donation box has %d coins in it." % int(museum["takings"])
	if has_project("farm_fields"):
		var ready := 0
		var empty := 0
		for i in plot_count():
			match plot_state(i):
				"ready": ready += 1
				"empty": empty += 1
		if ready > 0:
			return "%d farm bed%s ready to harvest at Hollow Farm." % [ready, "" if ready == 1 else "s"]
		if upgrades.has("orchard"):
			var ripe := 0
			for i in orchard_trees().size():
				if tree_state(i) == "ready":
					ripe += 1
			if ripe > 0:
				return "%d fruit tree%s ready to pick in your orchard." % [ripe, " is" if ripe == 1 else "s are"]
		if empty > 0 and TimeManager.get_hours() < 20.0:
			return "%d empty farm bed%s - plant seeds from Mabel's shop." % [empty, "" if empty == 1 else "s"]
	if has_project("produce_stall") and (stall["stock"] as Array).is_empty():
		var food := 0
		for it in Progress.bag:
			if STALL_FOOD.has(String(it["id"])):
				food += 1
		if food > 0:
			return "Stock your stall with the %d bits of food in your bag (it sells overnight)." % food
	if flags.has("bakery_open") and not bakery_order()["done"] and TimeManager.get_hours() < 15.0:
		for id in bakery_order()["need"]:
			if bakery_wants(id) and Progress.bag_count(id) > 0:
				return "Rowan's bakery is buying %s today at double price - you've got some." % Progress.item_display_name(id).to_lower()
	if flags.has("silas_home") and not flags.has("boat_owned") and Progress.coins >= TheBay.BOAT_PRICE:
		return "Silas sells rowboats at the boatshed in Brindle Cove (%d coins). The bay's yours to explore." % TheBay.BOAT_PRICE
	if flags.has("dot_home"):
		for n in get_tree().get_nodes_in_group("npc"):
			var dot := n as NPC
			if dot.profile.id == "dot" and dot.active and not dot.memory["met"]:
				return "Someone's moved into the old bus depot by the stop. Go and say hello."
	if is_fair_day() and can_enter_fair():
		return "%s today! Enter a pumpkin or a dish at the table in the square." % fair_name()
	if has_project("post_office") and delivery_day != TimeManager.day and TimeManager.get_hours() < 18.0:
		return "Today's post round is waiting at the parcel rack by the post office."
	for pid in defs["projects"]:
		if can_fund(pid) and Progress.coins >= int(project_spec(pid)["cost"]):
			return "You can afford '%s' - fund it at the Town Board." % project_spec(pid)["name"]
	for uid in defs["upgrades"]:
		if can_buy_upgrade(uid) and Progress.coins >= int(upgrade_spec(uid)["cost"]) + 20:
			return "You can afford the %s upgrade (Town Board, Your Business)." % upgrade_spec(uid)["name"]
	for n in get_tree().get_nodes_in_group("npc"):
		var npc := n as NPC
		if npc.active and npc.memory["met"] and not available_favours(npc).is_empty():
			return "%s looks like they could use a hand - look for the !" % DialogueBank.first_name(npc)
	if (jobs.get("taken", {}) as Dictionary).is_empty() and (jobs.get("done", []) as Array).size() < JOBS_PER_DAY:
		return "Need coins? Take an odd job from the Town Board in the square."
	if flags.has("the_end"):
		return "The story's told. The Town Board's 'Everything' tab lists what's left to find."
	return ""


# --- Ashby's Bakery: Rowan's daily order ---------------------------------------------

var bakery: Dictionary = {}  ## {day, need: {item: n}, got: {item: n}, done}
var boat: Dictionary = {}    ## where your rowboat is moored: {pos: [x, z], rot}


## Today's order (rolled fresh each morning): two of carrots / apples / pumpkins.
func bakery_order() -> Dictionary:
	if int(bakery.get("day", -1)) != TimeManager.day:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(TimeManager.day * 31337)
		var pool := ["carrot", "apple"]
		if has_project("farm_fields"):
			pool.append("pumpkin")
			# Rowan bakes with the seasons: whatever's growing well right now.
			for crop in defs["crops"]:
				var cs: Dictionary = defs["crops"][crop]
				if String(cs.get("best_season", "")) == TimeManager.season_name() and not pool.has(String(cs["item"])):
					pool.append(String(cs["item"]))
		if upgrades.has("orchard"):
			for tree in orchard_trees():
				if (tree["seasons"] as Array).has(TimeManager.season_name()) and not pool.has(String(tree["fruit"])):
					pool.append(String(tree["fruit"]))
		pool.shuffle()
		var need := {}
		for id in pool.slice(0, 2):
			need[id] = rng.randi_range(1, 2) if id == "pumpkin" else rng.randi_range(2, 4)
		bakery = {"day": TimeManager.day, "need": need, "got": {}, "done": false}
	return bakery


func bakery_wants(item_id: String) -> bool:
	if not flags.has("bakery_open"):
		return false
	var o := bakery_order()
	return not o["done"] and (o["need"] as Dictionary).has(item_id) and int(o["got"].get(item_id, 0)) < int(o["need"][item_id])


## Rowan pays twice the shop price (plus a bit) for each thing on the order.
func bakery_pay(item_id: String) -> int:
	return Progress.sell_price(item_id) * 2 + 2


func _bakery_give(item_id: String) -> String:
	var o := bakery_order()
	o["got"][item_id] = int(o["got"].get(item_id, 0)) + 1
	var pay := bakery_pay(item_id)
	Progress.add_coins(pay)
	var left := 0
	for id in o["need"]:
		left += int(o["need"][id]) - int(o["got"].get(id, 0))
	if left <= 0:
		o["done"] = true
		Progress.add_coins(10)
		EventBus.notify.emit("Rowan's order filled! +%d coins, and a 10 coin thank-you." % pay)
		add_revival(1)
		changed.emit()
		return "That's the whole order! You're a lifesaver. Here - and take a bun. Take two."
	EventBus.notify.emit("Rowan's order: +%d coins (%d more to go)." % [pay, left])
	changed.emit()
	return ["Perfect, that's going straight in the oven.", "Ooh, these are lovely. Thank you!", "Yes! Exactly what I needed."][randi() % 3]


func bakery_text() -> String:
	var o := bakery_order()
	if o["done"]:
		return "TODAY'S ORDER - FILLED!\n\nThank you! Come back tomorrow.\n- Rowan"
	var lines: Array = ["Local veg wanted - I pay double what the shop does:", ""]
	for id in o["need"]:
		lines.append("   %s:  %d of %d   (%d coins each)" % [Progress.item_display_name(id), int(o["got"].get(id, 0)), int(o["need"][id]), bakery_pay(id)])
	lines.append("")
	lines.append("Hand them to me in person (I'm here 5 till 3). Bonus for a full order!\n- Rowan")
	return "\n".join(lines)


# --- Odd jobs -------------------------------------------------------------------

func _job(job_id: String) -> Dictionary:
	for j in defs["jobs"]:
		if j["id"] == job_id:
			return j
	return {}


## Today's offers on the notice board (rolled fresh each day).
func todays_jobs() -> Array:
	if int(jobs["day"]) != TimeManager.day:
		_roll_jobs()
	return jobs["offers"]


func _roll_jobs() -> void:
	jobs["day"] = TimeManager.day
	jobs["taken"] = {}
	jobs["done"] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(TimeManager.day * 7919)
	var pool: Array = []
	for j in defs["jobs"]:
		if meets(String(j.get("requires", ""))):
			pool.append(j["id"])
	var offers: Array = []
	while offers.size() < JOBS_PER_DAY and not pool.is_empty():
		offers.append(pool.pop_at(rng.randi() % pool.size()))
	jobs["offers"] = offers


func take_job(job_id: String) -> void:
	if not jobs["taken"].has(job_id) and not (jobs["done"] as Array).has(job_id):
		jobs["taken"][job_id] = 0
		EventBus.notify.emit("Odd job taken: %s." % _job(job_id)["text"])
		changed.emit()


func job_text(job_id: String) -> String:
	return String(_job(job_id).get("text", ""))


func job_pay(job_id: String) -> int:
	return int(_job(job_id).get("pay", 0)) + (2 if has_project("post_office") else 0)


# --- Projects -------------------------------------------------------------------

func project_spec(id: String) -> Dictionary:
	return defs["projects"][id]


func can_fund(id: String) -> bool:
	var p: Dictionary = defs["projects"][id]
	return not projects.has(id) and meets(String(p.get("requires", "")))


func fund(id: String) -> bool:
	if not can_fund(id) or not Progress.spend(int(project_spec(id)["cost"])):
		return false
	projects[id] = TimeManager.day
	EventBus.big_title.emit(String(project_spec(id)["name"]), "Funded")
	EventBus.notify.emit(String(project_spec(id)["done"]))
	EventBus.player_deed.emit("project", {"target": String(project_spec(id)["name"])}, Vector3.ZERO)
	project_funded.emit(id)
	add_revival(int(project_spec(id)["revival"]))
	return true


# --- Farm beds ------------------------------------------------------------------

func crop_spec(crop: String) -> Dictionary:
	return defs["crops"].get(crop, defs["crops"]["carrot"])


## How many farm beds you have.
func plot_count() -> int:
	return PLOTS_MAX if upgrades.has("more_beds") else PLOTS_BASE


func grow_days(crop: String) -> int:
	var winter := 1 if TimeManager.season() == 3 and not crop_spec(crop).get("hardy", false) else 0  # most things are slower in the cold
	return maxi(1, int(crop_spec(crop)["days"]) + winter - (1 if upgrades.has("sprinklers") else 0))


## "empty", "growing" or "ready".
func plot_state(i: int) -> String:
	var planted := int(plots[i]["planted"])
	if planted < 0:
		return "empty"
	return "ready" if TimeManager.day - planted >= grow_days(String(plots[i]["crop"])) else "growing"


func plant(i: int, crop := "carrot") -> void:
	plots[i]["planted"] = TimeManager.day
	plots[i]["crop"] = crop
	changed.emit()


## Clears the bed. Returns [item id, how many].
func harvest(i: int) -> Array:
	var spec := crop_spec(String(plots[i]["crop"]))
	plots[i]["planted"] = -1
	var n := int(spec["yield"]) + (1 if Progress.level("foraging") >= 3 else 0) + (1 if upgrades.has("sprinklers") else 0)
	if String(spec.get("best_season", "")) == TimeManager.season_name():
		n += 1  # in season: a bumper crop
	changed.emit()
	return [String(spec["item"]), n]


# --- The orchard (upgrade "orchard") ---------------------------------------------

const ORCHARD_SETTLE := 3  ## days before young trees first fruit
const ORCHARD_REST := 2    ## days between pickings


func orchard_trees() -> Array:
	return defs.get("orchard_trees", [])


## "young", "bare" (out of season), "resting" (picked lately) or "ready".
func tree_state(i: int) -> String:
	if orchard.is_empty() or TimeManager.day - int(orchard.get("planted", 0)) < ORCHARD_SETTLE:
		return "young"
	var spec: Dictionary = orchard_trees()[i]
	if not (spec["seasons"] as Array).has(TimeManager.season_name()):
		return "bare"
	var picked := int((orchard.get("picked", {}) as Dictionary).get(str(i), -99))
	return "ready" if TimeManager.day - picked >= ORCHARD_REST else "resting"


## Pick a tree. Returns [item id, how many] ([] if nothing to pick).
func pick_tree(i: int) -> Array:
	if tree_state(i) != "ready":
		return []
	if not orchard.has("picked"):
		orchard["picked"] = {}
	orchard["picked"][str(i)] = TimeManager.day
	changed.emit()
	return [String(orchard_trees()[i]["fruit"]), 3 + (1 if Progress.level("foraging") >= 3 else 0)]


# --- Your stall and daily demand ------------------------------------------------

const STALL_FOOD := ["apple", "baked_apple", "carrot", "bread", "fish", "cooked_fish", "pumpkin", "carrot_soup", "fish_supper", "apple_crumble", "pumpkin_pie", "berries", "bramble_pie", "mushrooms", "mushroom_soup", "strawberries", "potato", "leek", "strawberry_tart", "leek_potato_soup", "cherries", "pear", "plum", "orchard_jam"]
const DEMAND_POOL := ["carrot", "pumpkin", "apple", "fish", "bread", "carrot_soup", "apple_crumble", "fish_supper", "pumpkin_pie", "strawberry_tart", "leek_potato_soup"]


func stall_capacity() -> int:
	return 20 if upgrades.has("stall_big") else 8


## What folk are after today (sells at double on your stall). Same all day.
func demand_today() -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(TimeManager.day * 104729)
	return DEMAND_POOL[rng.randi() % DEMAND_POOL.size()]


## Stall price: half as much again as Mabel pays (more with a sign), double for today's demand.
func stall_price(item_id: String, item_name: String) -> int:
	var mult := 1.8 if upgrades.has("stall_sign") else 1.5
	if item_id == demand_today():
		mult *= 2.0
	return maxi(2, int(ceil(Progress.sell_price(item_id, item_name) * mult)))


func _new_day() -> void:
	if TimeManager.day > 1 and (TimeManager.day - 1) % TimeManager.SEASON_DAYS == 0:
		var blurbs := ["Blossom on the hedges, lambs somewhere, mud everywhere.", "Long golden evenings. The lake is warm enough to regret.", "The woods turn to gold and copper. Pumpkin weather.", "Frost on the fences. Breath in the air. Everything slows down."]
		EventBus.big_title.emit(TimeManager.season_name(), blurbs[TimeManager.season()])
	# Your stall sold what it had overnight (priced at the day it was stocked).
	var sold := 0
	for it in stall["stock"]:
		sold += int(it.get("price", stall_price(String(it["id"]), String(it.get("name", "")))))
	if sold > 0:
		stall["takings"] = int(stall["takings"]) + sold
		stall["stock"] = []
		EventBus.notify.emit("Your market stall sold out overnight: %d coins waiting for you." % sold)
	if has_project("museum"):
		var visitors := 3 + FernhollowExtras.exhibit_count()
		museum["takings"] = int(museum.get("takings", 0)) + visitors
		for set_id in ["flowers", "postcards", "stones"]:
			if DiscoveryManager.collected_count(set_id) >= (DiscoveryManager.COLLECTIONS[set_id]["items"] as Dictionary).size() and not flags.has("museum_full_" + set_id):
				flags["museum_full_" + set_id] = true
				EventBus.notify.emit("The museum's %s display is complete. Visitors are coming from over the pass to see it!" % String(DiscoveryManager.COLLECTIONS[set_id]["title"]).to_lower())
				add_revival(2)
	if has_project("produce_stall"):
		EventBus.notify.emit("Wanted today at the market: %s (double price on your stall)." % Progress.item_display_name(demand_today()).to_lower())
	check()


# --- Business upgrades ------------------------------------------------------------

func upgrade_spec(id: String) -> Dictionary:
	return defs["upgrades"][id]


func can_buy_upgrade(id: String) -> bool:
	return not upgrades.has(id) and meets(String(upgrade_spec(id).get("requires", "")))


func buy_upgrade(id: String) -> bool:
	if not can_buy_upgrade(id) or not Progress.spend(int(upgrade_spec(id)["cost"])):
		return false
	upgrades[id] = true
	if id == "orchard":
		orchard = {"planted": TimeManager.day, "picked": {}}
	EventBus.big_title.emit(String(upgrade_spec(id)["name"]), "Your business grows")
	upgrade_bought.emit(id)
	add_revival(2)
	return true


# --- Post rounds (after the post office reopens) ----------------------------------

const COVE_FOLK := ["ada", "nell", "wendell"]


func round_size() -> int:
	return 5 if upgrades.has("parcel_bag") else 3


## Hand out today's parcels (once a day). Returns the villager ids, or [] if already taken.
func take_round(villager_ids: Array) -> Array:
	if delivery_day == TimeManager.day or villager_ids.is_empty():
		return []
	delivery_day = TimeManager.day
	deliveries.clear()
	var pool := villager_ids.duplicate()
	pool.shuffle()
	for id in pool.slice(0, mini(round_size(), pool.size())):
		var far: bool = COVE_FOLK.has(id)
		deliveries[id] = 6 + (6 if far else 0) + (3 if far and upgrades.has("parcel_bag") else 0)
	changed.emit()
	return deliveries.keys()


## Is this parcel addressed to this villager (and still owed)?
func parcel_for(npc_id: String, parcel_name: String, first_name: String) -> bool:
	return deliveries.has(npc_id) and parcel_name == "Parcel for " + first_name


func deliver(npc_id: String) -> String:
	if not deliveries.has(npc_id):
		return ""
	var pay := int(deliveries[npc_id])
	deliveries.erase(npc_id)
	Progress.add_coins(pay)
	EventBus.notify.emit("Parcel delivered. +%d coins%s" % [pay, "" if not deliveries.is_empty() else " - round finished!"])
	if deliveries.is_empty():
		add_revival(1)
		DiscoveryManager.find_secret("postie")
	changed.emit()
	return ["Ooh, post! For me! Thank you, love.", "A parcel? I wasn't expecting anything. How exciting!", "Delivered by hand. Very professional.", "Is it... ticking? No. Good. Thank you!"][randi() % 4]


# --- The Harvest Fair (every 7th day) ----------------------------------------------

## Each season's fair has its own name (it's held on the last day of the season).
func fair_name() -> String:
	return ["Blossom Fair", "Midsummer Fair", "Harvest Fair", "Frost Fair"][TimeManager.season()]


func is_fair_day(day := -1) -> bool:
	return (TimeManager.day if day < 0 else day) % FAIR_EVERY == 0


## How good an entry is: a dish by its value, a pumpkin by luck and care.
func fair_score(item_id: String) -> int:
	var base := Progress.sell_price(item_id)
	if item_id == "pumpkin":
		base = 8 + randi() % 6 + (3 if upgrades.has("sprinklers") else 0)
	return base + Progress.level("cooking") + randi() % 4


func can_enter_fair() -> bool:
	return is_fair_day() and int(fair.get("day", -1)) != TimeManager.day and TimeManager.get_hours() < 16.0


func enter_fair(item_id: String, item_name: String) -> int:
	var score := fair_score(item_id)
	fair = {"day": TimeManager.day, "item": item_id, "name": item_name, "score": score, "judged": false}
	changed.emit()
	return score


## At 4 PM on a fair day: the judges decide. Returns the result text ("" if nothing to judge).
func judge_fair() -> String:
	if int(fair.get("day", -1)) != TimeManager.day or fair.get("judged", true):
		return ""
	fair["judged"] = true
	var rivals: Dictionary = defs.get("fair_rivals", {})
	var place := 1
	var best_rival := ""
	var best_score := 0
	for r in rivals:
		var s := int(rivals[r]) + randi() % 6
		if s > int(fair["score"]):
			place += 1
		if s > best_score:
			best_score = s
			best_rival = String(r)
	var prize: int = [0, 40, 20, 10][mini(place, 3)] if place <= 3 else 0
	var text := ""
	if place == 1:
		text = "The judges have spoken: your %s wins FIRST PRIZE at the %s! +%d coins and a rosette." % [String(fair["name"]).to_lower(), fair_name(), prize]
		add_revival(3)
		DiscoveryManager.find_secret("harvest_fair")  # unlocks the Prize Boater
		EventBus.achievement.emit("First prize!", "%s at the %s" % [String(fair["name"]), fair_name()], "achievement")
		EventBus.player_deed.emit("fair", {}, Vector3.ZERO)
	elif prize > 0:
		text = fair_name() + " results: your %s came %s! +%d coins. (%s won, and won't stop talking about it.)" % [String(fair["name"]).to_lower(), ["", "first", "second", "third"][place], prize, best_rival.capitalize()]
		add_revival(1)
	else:
		text = fair_name() + " results: no rosette this time. %s won with something enormous. There's always next week." % best_rival.capitalize()
	if prize > 0:
		Progress.add_coins(prize)
	changed.emit()
	return text


# --- Saving ---------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"state": state.duplicate(true), "flags": flags.keys(), "revival": revival,
		"projects": projects.duplicate(), "jobs": jobs.duplicate(true), "stall": stall.duplicate(true), "plots": plots.duplicate(true),
		"upgrades": upgrades.keys(), "deliveries": deliveries.duplicate(), "delivery_day": delivery_day, "fair": fair.duplicate(), "museum": museum.duplicate(), "bakery": bakery.duplicate(true), "boat": boat.duplicate(true), "orchard": orchard.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	reset()
	for id in d.get("state", {}):
		var s: Dictionary = d["state"][id]
		state[id] = {"step": int(s.get("step", 0)), "count": int(s.get("count", 0)), "done": bool(s.get("done", false))}
	for f in d.get("flags", []):
		flags[f] = true
	revival = int(d.get("revival", 0))
	for p in d.get("projects", {}):
		projects[p] = int(d["projects"][p])
	if d.has("jobs"):
		jobs = d["jobs"]
		var taken := {}
		for k in jobs.get("taken", {}):
			taken[k] = int(jobs["taken"][k])
		jobs["taken"] = taken
	if d.has("stall"):
		stall = d["stall"]
	var saved_plots: Array = d.get("plots", [])
	for i in mini(saved_plots.size(), plots.size()):
		plots[i]["planted"] = int(saved_plots[i].get("planted", -1))
		plots[i]["crop"] = String(saved_plots[i].get("crop", "carrot"))
	for u in d.get("upgrades", []):
		upgrades[u] = true
	for k in d.get("deliveries", {}):
		deliveries[k] = int(d["deliveries"][k])
	delivery_day = int(d.get("delivery_day", -1))
	fair = d.get("fair", {"day": -1})
	museum = {"takings": int((d.get("museum", {}) as Dictionary).get("takings", 0))}
	bakery = (d.get("bakery", {}) as Dictionary).duplicate(true)
	boat = (d.get("boat", {}) as Dictionary).duplicate(true)
	orchard = (d.get("orchard", {}) as Dictionary).duplicate(true)
	changed.emit()