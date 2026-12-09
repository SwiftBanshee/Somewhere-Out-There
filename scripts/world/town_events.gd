class_name TownEvents
extends Node3D
## Plans something happening in Fernhollow each day and runs it:
##   market    - Market Day: bunting, everybody pops by the stall and shop
##   lost_dog  - Biscuit has wandered off; Otis & Hattie search; find him!
##   power_cut - the lights go out at 8 PM; the fuse box lever fixes it
##   festival  - Lantern Night: lanterns, music, the whole town dances
##   fair      - every 7th day: the Harvest Fair (entries at the judging table, results at 4 PM)
##   visitor   - (after the beacon) a stranger waits on Lookout Hill at night
## The first few days follow a set order so new players see each event;
## after that, events come round on a cycle plus a bit of chance.

signal events_changed

const INFO := {
	"market": {"title": "Market Day", "text": "MARKET DAY today! Fresh apples at Hattie's stall, bargains at the store (everything's free, it's the honour system)."},
	"lost_dog": {"title": "Lost Dog", "text": "LOST: Biscuit, small brown dog, very friendly, answers to 'Biscuit' or 'Dinner'. Last seen heading out of town. Please bring him home! - Otis & Hattie"},
	"power_cut": {"title": "Power Works", "text": "NOTICE: the electricity board says 'possible interruptions this evening'. If the lights go out, the fuse box is beside the post office."},
	"festival": {"title": "Lantern Night", "text": "LANTERN NIGHT tonight! Lanterns, music and dancing in the square from 7 PM. Everyone welcome. Even Gerald."},
	"fair": {"title": "Harvest Fair", "text": "HARVEST FAIR today! Bring your best pumpkin or home cooking to the judging table in the square before 4 PM. Rosette for the winner. (Hattie has won Best Marrow nine years running. Beat her.)"},
	"visitor": {"title": "", "text": ""},
}

@export var dog_path: NodePath
@export var visitor_path: NodePath
@export var notice_path: NodePath
@export var square_center := Vector3(0, 2, 15)
@export var lost_dog_spots: Array[Vector3] = [Vector3(-60, 0, -40), Vector3(80, 0, 55), Vector3(-15, 0, -112), Vector3(-75, 0, 28), Vector3(35, 0, -85)]

var active: Dictionary = {}    ## event name -> true (planned for today)
var resolved: Dictionary = {}  ## event name -> true (dealt with today)
var _planned_day := -1
var _announced_day := -1
var _notice_base := ""
var _bunting: Node3D
var _lanterns: Node3D
var _music: AudioStreamPlayer3D
var _festival_secret_check := 0.0


func _ready() -> void:
	add_to_group("town_events")
	var notice := get_node_or_null(notice_path) as Readable
	if notice:
		_notice_base = notice.text  # before any "TODAY -" lines get added on top
	_build_decorations()
	TimeManager.hour_changed.connect(func(_h: int) -> void: _update())
	Story.project_funded.connect(func(_id: String) -> void: _update())


## Called by the World once villagers are ready.
func start() -> void:
	var notice := get_node_or_null(notice_path) as Readable
	if notice and _notice_base == "":
		_notice_base = notice.text
	plan_day(TimeManager.day)
	_update()


func is_active(event_name: String) -> bool:
	return active.has(event_name) and not resolved.has(event_name)


func resolve(event_name: String) -> void:
	resolved[event_name] = true
	if event_name == "power_cut":
		_set_power(true)
	events_changed.emit()


# --- Planning ----------------------------------------------------------------

func plan_day(day: int) -> void:
	_planned_day = day
	active.clear()
	resolved.clear()
	if DevTools.args.has("event"):
		for e in String(DevTools.args["event"]).split(","):
			active[e] = true
	else:
		match day:
			1: active["market"] = true
			2: active["lost_dog"] = true
			3: active["power_cut"] = true
			4: active["festival"] = true
			_:
				if day % 7 == 4:
					active["festival"] = true
				elif day % 3 == 1:
					active["market"] = true
				if randf() < 0.25:
					active["lost_dog"] = true
				if randf() < 0.2 and not active.has("festival"):
					active["power_cut"] = true
		if Story.is_fair_day(day):
			active["fair"] = true
			active.erase("market")
		if Story.flags.has("festival_next"):  # the town celebrates the night you stayed
			Story.flags.erase("festival_next")
			active["festival"] = true
		if Story.is_active("good_boy"):
			active["lost_dog"] = true  # Otis asked you to find him: Biscuit stays lost until you do
		if DiscoveryManager.has_secret("beacon") and (randf() < 0.5 or not DiscoveryManager.has_secret("visitor")):
			active["visitor"] = true
	var dog := get_node_or_null(dog_path) as Dog
	if dog:
		if active.has("lost_dog") and dog.state == Dog.State.LOST:
			pass  # still out there from yesterday: same spot, so the search can carry on
		elif active.has("lost_dog"):
			var spot: Vector3 = lost_dog_spots[randi() % lost_dog_spots.size()]
			var terrain := get_tree().get_first_node_in_group("terrain") as Terrain
			spot.y = terrain.sample_height(spot.x, spot.z) if terrain else spot.y
			dog.get_lost(spot)
		elif dog.state == Dog.State.LOST:
			dog.go_home()
	_update_notice()
	events_changed.emit()


func _update_notice() -> void:
	var notice := get_node_or_null(notice_path) as Readable
	if notice == null:
		return
	var today := ""
	for e in active:
		if INFO[e]["text"] != "":
			today += "TODAY - " + String(INFO[e]["text"]).replace("HARVEST FAIR", Story.fair_name().to_upper()) + "\n\n"
	notice.text = today + _notice_base


# --- Hourly ------------------------------------------------------------------

func _update() -> void:
	var h := TimeManager.get_hour()
	if TimeManager.day != _planned_day and h >= 6:
		plan_day(TimeManager.day)
		_set_power(true)
	if h >= 7 and _announced_day != TimeManager.day:
		_announced_day = TimeManager.day
		var titles: Array = []
		for e in active:
			if INFO[e]["title"] != "":
				titles.append(Story.fair_name() if e == "fair" else INFO[e]["title"])
		if not titles.is_empty() and TimeManager.day > 1:  # day 1: the player has enough to take in
			EventBus.notify.emit("Today in Fernhollow: %s. (Details on the notice board.)" % ", ".join(titles))
	var spruced := Story.has_project("square")  # the town paid for bunting and lights all year round
	_bunting.visible = spruced or ((is_active("market") or is_active("fair")) and h >= 7 and h < 20)
	var festival_on := is_active("festival") and h >= 19
	_lanterns.visible = festival_on or (spruced and TimeManager.should_lights_be_on() and EventBus.power_on)
	if festival_on and not _music.playing:
		_music.play()
	elif not festival_on and _music.playing:
		_music.stop()
	if is_active("power_cut") and h >= 20 and EventBus.power_on:
		_set_power(false)
		EventBus.notify.emit("The lights flicker... and die. All over town. A power cut!")
	var visitor := get_node_or_null(visitor_path) as NPC
	if visitor:
		var should := is_active("visitor") and (h >= 21 or h < 4)
		if should != visitor.active:
			visitor.set_active(should)
			if should and visitor.brain:
				visitor.brain.replan(true)


func _process(delta: float) -> void:
	# Lantern Night secret: be in the square while the lanterns are lit.
	if _lanterns and _lanterns.visible and is_active("festival") and not DiscoveryManager.has_secret("festival"):
		_festival_secret_check += delta
		if _festival_secret_check > 1.0:
			_festival_secret_check = 0.0
			var p := get_tree().get_first_node_in_group("player") as Node3D
			if p and p.global_position.distance_to(square_center) < 15.0:
				DiscoveryManager.find_secret("festival")
				EventBus.notify.emit("Lanterns sway overhead and the whole town is dancing. Even Gerald is tapping a foot.")


func _set_power(on: bool) -> void:
	if EventBus.power_on == on:
		return
	EventBus.power_on = on
	EventBus.power_changed.emit(on)


## The fuse box lever (a Switch) points here.
func on_switch(_on: bool) -> void:
	if not EventBus.power_on:
		resolve("power_cut")
		EventBus.notify.emit("You flip the big switch. CLUNK. The whole town lights back up, and somewhere a cheer goes up.")
		EventBus.player_deed.emit("power", {}, global_position)
		DiscoveryManager.find_secret("electrician")
	else:
		EventBus.notify.emit("The fuse box hums contentedly. The power's fine.")


## Extra activity options today's events give a villager right now.
func extra_options(npc: NPC) -> Array:
	var out: Array = []
	if npc.profile.id == "visitor":
		return out
	if Vector2(npc.global_position.x, npc.global_position.z).length() > 160.0:
		return out  # Fernhollow's events are too far away for folk over the pass
	var h := TimeManager.get_hours()
	var busy := false
	var block_opts: Array = npc.brain.blocks[npc.brain._block]["options"] if npc.brain._block >= 0 else []
	for o in block_opts:
		if o["name"] in ["work", "sleep", "deliver", "ring_bell"]:
			busy = true
	if busy:
		return out
	if is_active("festival") and h >= 19.0:
		out.append({"name": "festival", "area": "", "weight": 6.0})
	if (is_active("market") or is_active("fair")) and h >= 9.0 and h < 16.0:
		out.append({"name": "shop", "area": "town", "weight": 3.0})
	if is_active("lost_dog") and h >= 8.0 and h < 20.0 and npc.profile.id in ["otis", "hattie"]:
		out.append({"name": "search_dog", "area": "", "weight": 4.0})
	return out


# --- Decorations ---------------------------------------------------------------

func _build_decorations() -> void:
	var c := square_center
	var radius := 8.5
	var poles: Array[Vector3] = []
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		poles.append(c + Vector3(cos(a) * radius, 0, sin(a) * radius))
	var pole_kit := MeshKit.new()
	for p in poles:
		pole_kit.cylinder(p - global_position, 0.06, 0.05, 3.2, 5, Color(0.4, 0.28, 0.18))

	# Market bunting: little triangle flags on strings between the poles.
	var flags := MeshKit.new()
	var colors := [Color(0.9, 0.3, 0.3), Color(0.95, 0.8, 0.3), Color(0.35, 0.6, 0.9), Color(0.4, 0.75, 0.4), Color(0.95, 0.95, 0.9)]
	var k := 0
	for i in poles.size():
		var a := poles[i] + Vector3(0, 3.1, 0) - global_position
		var b := poles[(i + 1) % poles.size()] + Vector3(0, 3.1, 0) - global_position
		for s in 6:
			var t := (s + 0.5) / 6.0
			var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * 0.4, 0)
			var dir := (b - a).normalized() * 0.18
			var col: Color = colors[k % colors.size()]
			k += 1
			flags.tri_raw(p - dir, p + dir, p - Vector3(0, 0.35, 0), col, col, col, Vector3.FORWARD)
			flags.tri_raw(p + dir, p - dir, p - Vector3(0, 0.35, 0), col, col, col, Vector3.BACK)
	_bunting = Node3D.new()
	add_child(_bunting)
	var bm := MeshInstance3D.new()
	bm.mesh = flags.commit()
	_bunting.add_child(bm)
	var pm := MeshInstance3D.new()
	pm.mesh = pole_kit.commit()
	_bunting.add_child(pm)

	# Festival lanterns: glowing coloured balls along the same strings.
	_lanterns = Node3D.new()
	add_child(_lanterns)
	_lanterns.add_child(pm.duplicate())
	var lantern_cols := [Color(1.0, 0.55, 0.3), Color(1.0, 0.85, 0.4), Color(0.6, 0.85, 1.0), Color(1.0, 0.5, 0.7)]
	for i in poles.size():
		var a := poles[i] + Vector3(0, 3.0, 0) - global_position
		var b := poles[(i + 1) % poles.size()] + Vector3(0, 3.0, 0) - global_position
		for s in 4:
			var t := (s + 0.5) / 4.0
			var mi := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.16
			sm.height = 0.32
			sm.radial_segments = 8
			sm.rings = 4
			var m := StandardMaterial3D.new()
			var col: Color = lantern_cols[(i + s) % lantern_cols.size()]
			m.albedo_color = col
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = 3.0
			sm.material = m
			mi.mesh = sm
			mi.position = a.lerp(b, t) - Vector3(0, sin(t * PI) * 0.4, 0)
			_lanterns.add_child(mi)
	for i in 4:
		var l := OmniLight3D.new()
		var a2 := TAU * i / 4.0
		l.position = c - global_position + Vector3(cos(a2) * 6.0, 3.0, sin(a2) * 6.0)
		l.light_color = lantern_cols[i]
		l.light_energy = 1.5
		l.omni_range = 9.0
		_lanterns.add_child(l)
	_bunting.visible = false
	_lanterns.visible = false

	_music = AudioStreamPlayer3D.new()
	_music.stream = SoundBank.get_stream("festival_tune")
	_music.position = c - global_position + Vector3(0, 2.5, 0)
	_music.unit_size = 14.0
	_music.max_distance = 90.0
	_music.volume_db = -6.0
	add_child(_music)
