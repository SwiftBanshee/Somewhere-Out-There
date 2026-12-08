extends RefCounted
## --fairplay: plays the game the honest way (no free coins) to see how long the
## story takes and whether anything blocks it. Each day the bot chats with
## everyone, farms carrots, stocks the stall, does odd jobs it can supply,
## runs the post round, does the simple favours, and funds what it can afford.
## Prints FAIRPLAY: lines and a summary.

const ORDER := ["farm_repair", "farm_fields", "produce_stall", "square", "post_office", "museum", "lighthouse"]
const UPGRADES := ["stall_big", "kitchen", "stall_sign", "parcel_bag", "more_beds", "sprinklers"]
const BUYABLE := {"apple": 2, "bread": 3, "carrot": 2}

var tree: SceneTree
var world: Node
var player: Player
var manager: NPCManager
var revival: Node
var log_lines: Array = []
var job_income := 0
var stall_income := 0
var post_income := 0
var favour_income := 0
var spent_shop := 0
var sold_mabel := 0


func say(s: String) -> void:
	var line := "FAIRPLAY: day %d %s | %s" % [TimeManager.day, TimeManager.get_clock_text(), s]
	print(line)
	log_lines.append(line)


func run(t: SceneTree, w: Node, p: Player, max_days: int) -> void:
	tree = t
	world = w
	player = p
	manager = world.get_node("NPCManager") as NPCManager
	while not manager.ready_done:
		await tree.process_frame
	revival = world.get_node("Revival")
	say("start: %d coins, chapter 1 active %s" % [Progress.coins, Story.is_active("arrival")])
	# Day 1: walk in, meet Mabel, find the farm, read the ledger, read the notice, see Otis.
	DiscoveryManager.discover_location("fernhollow", "Fernhollow")
	_chat_all()
	DiscoveryManager.discover_location("farm", "Hollow Farm")
	(world.get_node("Locations/HollowFarm/Farmhouse/FarmLedger/Readable") as Readable).interact(player)
	EventBus.input_locked = false
	var board := world.get_node("BoardUI")
	board.call("open")
	board.call("close_window")
	_chat_all()
	say("chapter 1 done %s, farm owned %s, coins %d" % [Story.is_done("arrival"), Progress.owns("farm"), Progress.coins])
	var stage_seen := Story.stage()
	var done_seen: Dictionary = {}
	var ended := false
	for d in max_days:
		TimeManager.skip_to_hour(8.0)
		await tree.process_frame
		_morning()
		_chat_all()
		_favours()
		_lights()
		_jobs()
		_post()
		_fund()
		_stock_stall()
		for id in Story.defs["quests"]:
			if Story.is_done(id) and not done_seen.has(id):
				done_seen[id] = true
				say("CHAPTER DONE: %s" % Story.defs["quests"][id]["title"])
		if Story.stage() != stage_seen:
			stage_seen = Story.stage()
			say("STAGE -> %s (spirit %d)" % [Story.stage_name(), Story.revival])
		if Story.is_active("radio_sings") and (not DevTools.args.has("fairfull") or ORDER.all(func(x: String) -> bool: return Story.has_project(x))):
			ended = await _ending()
			if ended:
				break
		# Night: sleep through to tomorrow (stall sells overnight).
		TimeManager.advance(TimeManager.MINUTES_PER_DAY - 8.0 * 60.0 + 60.0)
		await tree.process_frame
		if d % 3 == 2:
			say("coins %d, spirit %d (%s), projects %s, upgrades %s" % [Progress.coins, Story.revival, Story.stage_name(), Story.projects.keys(), Story.upgrades.keys()])
			say("tracker: %s" % Story.between_chapters_text().replace("\n", " / "))
	say("SUMMARY: ended %s on day %d; spirit %d (%s); income jobs %d, stall %d, post %d, favours %d, sold to Mabel %d; shop spend %d; coins left %d" % [ended, TimeManager.day, Story.revival, Story.stage_name(), job_income, stall_income, post_income, favour_income, sold_mabel, spent_shop, Progress.coins])
	var missing: Array = []
	for id in Story.defs["favours"]:
		if not Story.is_done(id):
			missing.append(id)
	say("favours not done: %s" % [missing])
	for id in Story.defs["quests"]:
		if not Story.is_done(id):
			say("chapter not done: %s (step %s)" % [id, Story.current_step(id).get("goal", "-")])


func _npc(id: String) -> NPC:
	for n in manager.npcs:
		if n.profile.id == id:
			return n
	return null


func _chat_all() -> void:
	for n in manager.npcs:
		if not n.active or n.profile.id == "visitor":
			continue
		n.memory["met"] = true
		Story.talk_line(n.profile.id)
		n.end_talk()


func _morning() -> void:
	if int(Story.stall["takings"]) > 0:
		var c := Progress.coins
		revival.call("_use_stall")
		stall_income += Progress.coins - c
	if not Story.has_project("farm_fields"):
		return
	for i in Story.plot_count():
		if Story.plot_state(i) == "ready":
			revival.call("_use_plot", i, player)
		if Story.plot_state(i) == "empty" and Progress.spend(1):
			spent_shop += 1
			Progress.add_to_bag("seeds_carrot", "", true)
			revival.call("_use_plot", i, player)


func _buy(item: String) -> bool:
	if not BUYABLE.has(item) or Progress.bag_full() or not Progress.spend(int(BUYABLE[item])):
		return false
	spent_shop += int(BUYABLE[item])
	Progress.add_to_bag(item, "", true)
	return true


func _have(item: String, n: int) -> bool:
	while Progress.bag_count(item) < n:
		if not _buy(item):
			return false
	return true


func _give(npc_id: String, item: String, n: int) -> void:
	for k in n:
		Progress.take_from_bag(item)
		Story.on_give(npc_id, item)


func _favours() -> void:
	# Simple favours a player does on the first days: the gnome and boot are
	# lying about; carrots come from the farm or Mabel; letters are just talking.
	var easy := {"gnome": ["gerald", "gnome", 1], "lost_sole": ["toby", "boot", 1], "stall_stock": ["hattie", "carrot", 3]}
	for n in manager.npcs:
		for f in Story.available_favours(n):
			if easy.has(f) or f == "letters" or f == "good_boy":
				Story.accept_favour(f)
				say("favour accepted: %s (%s)" % [f, n.profile.id])
	for f in easy:
		if Story.is_active(f):
			var e: Array = easy[f]
			var c := Progress.coins
			if e[1] == "carrot" and not _have("carrot", int(e[2])):
				continue
			if e[1] != "carrot":
				Progress.add_to_bag(String(e[1]))
			_give(String(e[0]), String(e[1]), int(e[2]))
			favour_income += maxi(0, Progress.coins - c)
	if Story.is_active("good_boy"):
		DiscoveryManager.find_secret("good_boy")


func _lights() -> void:
	# Chapter 3: Juniper (done by chatting), the fragment and the beacon.
	if Story.is_active("lights") and TimeManager.day >= 2:
		DiscoveryManager.find_secret("fragment")
		DiscoveryManager.find_secret("beacon")


func _jobs() -> void:
	for job in Story.todays_jobs():
		var g := String(Story._job(job)["goal"]).split(":")
		var item := g[2]
		var n := int(g[3]) if g.size() > 3 else 1
		var c := Progress.coins
		if not _have(item, n):
			continue
		Story.take_job(job)
		_give(g[1], item, n)
		job_income += Progress.coins - c
		say("odd job %s: net %+d" % [job, Progress.coins - c])


func _post() -> void:
	if not Story.has_project("post_office") or Story.delivery_day == TimeManager.day:
		return
	revival.call("_take_round", player)
	var c := Progress.coins
	for id in Story.deliveries.keys():
		Progress.take_from_bag("parcel")
		Story.deliver(String(id))
	post_income += Progress.coins - c


func _fund() -> void:
	for pid in ORDER:
		if Story.can_fund(pid) and Story.fund(pid):
			say("FUNDED %s (%d left)" % [pid, Progress.coins])
	if Story.has_project("lighthouse") or Progress.coins > 200:
		for uid in UPGRADES:
			if Story.can_buy_upgrade(uid) and Story.buy_upgrade(uid):
				say("UPGRADE %s (%d left)" % [uid, Progress.coins])


func _stock_stall() -> void:
	if Story.has_project("produce_stall") and int(Story.stall["takings"]) == 0:
		revival.call("_use_stall")
	# Whatever crops are left over (keep a few for tomorrow's jobs) go to Mabel.
	while Progress.bag_count("carrot") > 4:
		Progress.take_from_bag("carrot")
		Progress.add_coins(Progress.sell_price("carrot"))
		sold_mabel += Progress.sell_price("carrot")


func _ending() -> bool:
	TimeManager.advance(fposmod(25.0 - TimeManager.get_hours(), 24.0) * 60.0)  # 1 AM
	await tree.process_frame
	var radio := world.get_node("Locations/ForestCabin/Radio")
	for c in radio.get_children():
		if c is Radio:
			(c as Radio).interact(player)
	EventBus.input_locked = false
	say("radio at 1 AM: sang %s, finale ready %s" % [Story.flags.has("radio_sang"), Finale.ready_now()])
	if not Finale.ready_now():
		return false
	var fin := world.get_node("Finale") as Finale
	fin.begin()
	fin._choose("stay")
	say("ENDING: chose to stay -> chapter 6 done %s" % Story.is_done("radio_sings"))
	return Story.is_done("radio_sings")
