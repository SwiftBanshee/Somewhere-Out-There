class_name Animal
extends AnimatableBody3D
## One wild (or not so wild) animal. Every species uses this same script;
## what makes a deer different from a cat is its entry in Species.DATA.
##
## Behaviour is a small state machine:
##   WANDER  potter around home, graze, look at the player
##   FLEE    bolt away from a running player or a crash
##   SEEK    walk to some food lying on the ground (or, for the fox, something to steal)
##   EAT     nibble it (trust goes up)
##   FOLLOW  tag along behind the player (new friends for a while, pets always)
##   STAY    a pet told to wait
##   SLEEP   asleep (visible and curled up, or hidden away in a burrow)
##   FLY     birds flying to a new spot
##   CARRY   the fox trotting home with something that isn't his
##   PERCH   sitting still on something (the owl's post, the player's head...)
##
## TRUST (0..1): food raises it, scaring the animal lowers it. Higher trust =
## lets you closer. At 1.0 the animal becomes your friend; adoptable ones can
## then be taken home as pets.

signal befriended(animal: Animal)

enum State { WANDER, FLEE, SEEK, EAT, FOLLOW, STAY, SLEEP, FLY, CARRY, PERCH }

@export var species := "rabbit"
@export var variant := ""            ## "fawn", "stag", "robin", "bluetit", "pudding"...
@export var animal_name := ""        ## Named animals: strays and pets.
@export var wander_radius := -1.0    ## -1 = the species default.
@export var adoptable := false
@export var owner_note := ""         ## Someone's pet already: shown when you try to adopt.
@export var thief := false           ## Steals small things left lying around (the fox).
@export var den := Vector3.ZERO      ## Where a thief stashes its loot / hides by day.

var spec: Dictionary
var state := State.WANDER
var trust := 0.0
var is_friend := false
var is_pet := false
var pet_following := false
var home := Vector3.ZERO
var flock: Array = []                ## Birds of a feather flee together.
var stolen_count := 0
var fetches := 0                 ## how many times a dog has brought something back
var _fetching := false           ## chasing / carrying something you threw (dogs)

var _target := Vector3.ZERO
var _wait := 0.0
var _timer := 0.0
var _think := 0.0
var _time := 0.0
var _speed := 0.0
var _terrain: Terrain
var _player: Player
var _visual: Node3D
var _head: Node3D
var _tail: Node3D
var _mouth: Node3D
var _legs: Array[Node3D] = []
var _wings: Array[Node3D] = []
var _food: Carryable = null
var _carried: RigidBody3D = null
var _fly_from := Vector3.ZERO
var _fly_to := Vector3.ZERO
var _fly_t := 0.0
var _fly_len := 1.0
var _perch_player := false
var _graze := 0.0
var _zzz: Label3D
var _ignore: Dictionary = {}         ## food it gave up on -> until (msec)
var _hidden := false
var _base_scale := Vector3.ONE
var _vanish := -1.0                  ## White stag fade-out timer.
var interact: AnimalInteract


func _ready() -> void:
	sync_to_physics = false
	collision_layer = 8
	collision_mask = 0
	spec = Species.get_spec(species)
	add_to_group("animals")
	_terrain = get_tree().get_first_node_in_group("terrain") as Terrain
	if wander_radius < 0.0:
		wander_radius = float(spec["wander"])
	_visual = get_node_or_null("Visual")
	if _visual == null:
		_visual = Species.build_visual(species, variant)
		add_child(_visual)
	_base_scale = _visual.scale
	var has_shape := false
	for c in get_children():
		if c is CollisionShape3D:
			has_shape = true
		elif c is Interactable:
			c.queue_free()  # old-style "Pet" components from the M1 critters
	if not has_shape:
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = float(spec["radius"])
		cs.shape = sh
		cs.position.y = sh.radius * (2.4 if species == "deer" or species == "stag" else 1.0)
		add_child(cs)
	_head = _visual.get_node_or_null("Head")
	_tail = _visual.get_node_or_null("Tail")
	_mouth = _visual.get_node_or_null("Head/Mouth")
	if _visual is AnimalModel:
		_mouth = (_visual as AnimalModel).mouth
	for n in ["LegFL", "LegBR", "LegFR", "LegBL"]:
		if _visual.has_node(n):
			_legs.append(_visual.get_node(n))
	for n in ["WingL", "WingR"]:
		if _visual.has_node(n):
			_wings.append(_visual.get_node(n))
	interact = AnimalInteract.new()
	interact.name = "AnimalInteract"
	add_child(interact)
	home = global_position
	if spec["habitat"] == "perch":
		state = State.PERCH
	if den == Vector3.ZERO:
		den = home
	_time = randf() * 10.0
	_think = randf()
	_target = home
	EventBus.physics_impact.connect(_on_impact)
	TimeManager.time_skipped.connect(_on_time_skipped)
	_settle.call_deferred()


func _settle() -> void:
	home.y = _ground_y(home, false)
	if species == "duck":
		home.y = _water_y()
	if spec["habitat"] != "perch":
		global_position = home
	_pick_target()


func display_name() -> String:
	if animal_name != "":
		return animal_name
	if variant == "fawn":
		return "Fawn"
	if variant == "stag":
		return "Stag"
	return String(spec["short"])


## "the Deer" / "Ginger"
func the_name() -> String:
	return animal_name if animal_name != "" else "the " + display_name()


func is_asleep() -> bool:
	return state == State.SLEEP


func is_hidden() -> bool:
	return _hidden


func likes(item_id: String) -> bool:
	return (spec["diet"] as Array).has(item_id)


# --- Main loop ------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_time += delta
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		if _player == null:
			return
	if _vanish >= 0.0:
		_process_vanish(delta)
		return
	var awake := _awake_now()
	if not awake and state != State.SLEEP and state != State.CARRY and not (is_pet and pet_following) and not _perch_player:
		_fall_asleep()
	elif awake and state == State.SLEEP:
		_wake_up()
	var pos := global_position
	var to_p := _player.global_position - pos
	to_p.y = 0.0
	var dist := to_p.length()
	if dist > 130.0 and not (is_pet and pet_following):
		return  # too far away to matter
	if state == State.SLEEP:
		_process_sleep(delta, dist, to_p)
		return
	_think -= delta
	var thinking := _think <= 0.0
	if thinking:
		_think = 0.5 + randf() * 0.5

	# A dog that likes you chases anything you throw.
	if thinking and species == "dog" and (is_friend or is_pet) and state in [State.WANDER, State.FOLLOW, State.STAY]:
		_look_for_throw()

	# Scared of the player?
	if state in [State.WANDER, State.SEEK, State.EAT, State.STAY] and dist < _threat_range():
		_start_flee(-to_p.normalized() if dist > 0.01 else Vector3.FORWARD)
	elif thinking and state in [State.WANDER, State.SEEK, State.EAT] and not is_pet:
		_react_to_others()

	_speed = 0.0
	match state:
		State.WANDER:
			_process_wander(delta, thinking)
		State.FLEE:
			_timer -= delta
			_speed = float(spec["run"])
			if _timer <= 0.0:
				state = State.WANDER
				_pick_target()
		State.SEEK:
			_process_seek(delta)
		State.EAT:
			_process_eat(delta)
		State.FOLLOW:
			_process_follow(delta, dist)
		State.STAY:
			_process_wander(delta, false)
		State.FLY:
			_process_fly(delta)
			return
		State.CARRY:
			_process_carry(delta, dist)
		State.PERCH:
			_process_perch(delta)
			return

	_move(delta, dist)
	_animate(delta, dist, to_p)


func _move(delta: float, dist: float) -> void:
	var pos := global_position
	var flat := _target - pos
	flat.y = 0.0
	if _speed > 0.0 and flat.length() > 0.15:
		var step := flat.normalized() * minf(_speed * delta, flat.length())
		pos += step
		rotation.y = lerp_angle(rotation.y, atan2(-step.x, -step.z), 1.0 - exp(-8.0 * delta))
	elif _speed > 0.0 and state == State.WANDER:
		_pick_target()
	if species == "duck":
		pos.y = _water_y() + sin(_time * 2.0) * 0.03
	else:
		pos.y = _ground_y(pos, dist < 30.0)
	global_position = pos


func _process_wander(delta: float, thinking: bool) -> void:
	if thinking and state == State.WANDER:
		if thief and _try_steal():
			return
		_look_for_food()
		if state != State.WANDER:
			return
	if _wait > 0.0:
		_wait -= delta
		_graze += delta
		return
	_speed = float(spec["speed"])
	# A villager is scattering bread: ducks paddle over as close as the water allows.
	if species == "duck" and Time.get_ticks_msec() < EventBus.duck_food_until:
		var food := EventBus.duck_food_point
		if Vector2(food.x - home.x, food.z - home.z).length() < 40.0:
			_target = _clamp_to_lake(food)
			_speed *= 1.5
			return
	if species == "frog":
		_speed *= 1.0 if fmod(_time, 1.6) < 0.45 else 0.0  # hop, pause, hop


func _process_seek(delta: float) -> void:
	_timer -= delta
	if _food == null or not is_instance_valid(_food) or _food.is_carried() or _timer <= 0.0:
		if _food and is_instance_valid(_food):
			_ignore[_food.get_instance_id()] = Time.get_ticks_msec() + 30000
			_food.get_body().remove_meta("claimed_by")
		_food = null
		state = State.FOLLOW if (_fetching and is_pet) else State.WANDER
		_fetching = false
		_pick_target()
		return
	var fp := _food.get_body().global_position
	_target = fp
	if species == "duck":
		_target = _clamp_to_lake(fp)
	_speed = float(spec["run"]) * 0.85 if _fetching else float(spec["speed"]) * (2.2 if species == "bird" else 1.6)
	var flat := Vector2(fp.x - global_position.x, fp.z - global_position.z)
	if flat.length() < float(spec["radius"]) + 0.45:
		if likes(_food.item_id):
			state = State.EAT
			_timer = 1.8
		else:
			_grab(_food)


func _process_eat(delta: float) -> void:
	_timer -= delta
	_graze += delta * 3.0
	if _food == null or not is_instance_valid(_food) or _food.is_carried():
		_food = null
		state = State.WANDER
		return
	if _timer <= 0.0:
		var id := _food.item_id
		var fav: bool = id == spec["fav"]
		var from_player := _food.get_body().has_meta("handled")  # only food YOU left builds trust
		_food.consume()
		_food = null
		SoundBank.play("munch", global_position, -8.0, randf_range(0.9, 1.2))
		var near := _player != null and _player.global_position.distance_to(global_position) < 20.0
		if from_player:
			if near and trust < 0.99:
				EventBus.notify.emit(_eat_line(false))
			add_trust(0.5 if fav else 0.34)
		state = State.WANDER
		_wait = randf_range(1.0, 3.0)


func _process_follow(delta: float, dist: float) -> void:
	if not is_pet:
		_timer -= delta
		if _timer <= 0.0:
			state = State.WANDER
			_pick_target()
			return
	if is_pet and dist > 45.0:
		_catch_up()
		return
	var gap := 1.8 + _pet_index() * 0.9
	if dist > gap:
		var away := (global_position - _player.global_position)
		away.y = 0.0
		_target = _player.global_position + away.normalized() * gap
		_speed = float(spec["run"]) * 0.8 if dist > 7.0 else float(spec["speed"]) * 1.8
	if _player.state == Player.State.SITTING and dist < 3.0:
		_speed = 0.0


func _process_carry(delta: float, dist: float) -> void:
	if _carried == null or not is_instance_valid(_carried) or _carried.get_parent() != _mouth:
		# The player snatched it back.
		_carried = null
		if _fetching:
			_fetching = false
			state = State.FOLLOW if is_pet else State.WANDER
			return
		_start_flee(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized())
		return
	if _fetching:
		# Fetch: bring it back and drop it at your feet.
		_target = _player.global_position
		_speed = float(spec["run"]) * 0.7
		if dist < 1.9:
			var item := Interactable.find_on(_carried) as Carryable
			var what := item.display_name.to_lower() if item else "it"
			var front := _player.global_position + (global_position - _player.global_position).normalized() * 0.9
			_drop_carried(Vector3(front.x, _player.global_position.y + 0.4, front.z))
			_fetching = false
			fetches += 1
			SoundBank.play(_voice(), global_position, -6.0, 1.1)
			EventBus.notify.emit(["%s drops the %s at your feet and looks up, tail going like a propeller. Again?",
				"%s brings back the %s, only slightly soggy. Again! Again!",
				"%s trots back with the %s, very pleased with everyone."][fetches % 3] % [the_name().capitalize(), what])
			add_trust(0.05)
			DiscoveryManager.find_secret("fetch")
			state = State.FOLLOW if is_pet else State.WANDER
		return
	if dist < 4.5:
		var item := Interactable.find_on(_carried) as Carryable
		var what := item.display_name if item else "it"
		_drop_carried(global_position + Vector3(0, 0.3, 0))
		EventBus.notify.emit("The fox drops the %s and bolts. Cheeky thing." % what.to_lower())
		add_trust(-0.1)
		_start_flee((global_position - _player.global_position).normalized())
		return
	_target = den
	_speed = float(spec["run"]) * 0.55
	var flat := Vector2(den.x - global_position.x, den.z - global_position.z)
	if flat.length() < 1.3:
		var a := randf() * TAU
		_drop_carried(den + Vector3(cos(a) * 0.9, 0.4, sin(a) * 0.9))
		stolen_count += 1
		state = State.WANDER
		_wait = 2.0


func _process_sleep(_delta: float, dist: float, to_p: Vector3) -> void:
	if _hidden:
		return
	if dist < _threat_range() * 0.8 and _player.get_horizontal_speed() > 5.5:
		_wake_up()
		_start_flee(-to_p.normalized() if dist > 0.01 else Vector3.FORWARD)


# --- Thinking -----------------------------------------------------------------

## How close the player can get before this animal runs.
func _threat_range() -> float:
	if is_pet or _perch_player or spec["habitat"] == "perch":
		return 0.0
	var r: float = spec["flee"]
	var spd := _player.get_horizontal_speed()
	var running := spd > 5.5 or (not _player.is_on_floor() and not _player.is_swimming())
	var f := 1.0 if running else (float(spec["walk_fear"]) if spd > 0.4 else float(spec["still_fear"]))
	if is_friend:
		f = 0.25 if running else 0.0
	r *= f * (1.0 - trust * 0.8)
	if _player_offers_food():
		r *= 0.6
	return r


## Who's afraid of whom.
const AFRAID_OF := {"rabbit": ["fox", "dog", "cat"], "squirrel": ["fox", "dog", "cat"], "bird": ["cat", "dog", "fox"], "duck": ["dog", "fox"], "deer": ["dog"], "frog": ["cat"]}


## Other animals and villagers: prey scatter from predators, shy animals keep
## clear of villagers, and dogs and foxes sometimes go and investigate prey.
func _react_to_others() -> void:
	var fears: Array = AFRAID_OF.get(species, [])
	for n in get_tree().get_nodes_in_group("animals"):
		var o := n as Animal
		if o == self or o._hidden:
			continue
		var d := o.global_position.distance_to(global_position)
		if fears.has(o.species) and d < 6.0 and o._speed > 0.0:
			_start_flee(global_position - o.global_position)
			return
		if state == State.WANDER and species in ["dog", "fox"] and not is_friend and d < 12.0 and AFRAID_OF.has(o.species) \
				and (AFRAID_OF[o.species] as Array).has(species) and randf() < 0.08:
			_target = o.global_position  # ooh, what's that?
			_wait = 0.0
	if fears.has("dog"):
		var biscuit := get_tree().get_first_node_in_group("dog") as Node3D
		if biscuit and biscuit.visible and biscuit.global_position.distance_to(global_position) < 6.0:
			_start_flee(global_position - biscuit.global_position)
			return
	var npc_r := float(spec["flee"]) * float(spec["walk_fear"]) * (1.0 - trust * 0.8)
	if npc_r < 0.6 or is_friend:
		return
	for n in get_tree().get_nodes_in_group("npc"):
		var npc := n as NPC
		if npc.active and not npc.hidden_indoors and npc.global_position.distance_to(global_position) < npc_r:
			_start_flee(global_position - npc.global_position)
			return


func _player_offers_food() -> bool:
	var it := _player.interactor
	return it.is_carrying() and likes(it.carried.item_id)


func _pick_target() -> void:
	var center := home
	var radius := wander_radius
	if state == State.STAY:
		radius = 2.5
	for attempt in 6:
		var a := randf() * TAU
		var t := center + Vector3(cos(a), 0, sin(a)) * randf_range(0.0, radius)
		if _target_ok(t):
			_target = t
			break
	_wait = randf_range(1.0, 4.0) if species != "frog" else randf_range(1.5, 5.0)
	if species == "deer" or species == "rabbit":
		_wait += randf_range(0.0, 3.0)  # grazing


func _target_ok(t: Vector3) -> bool:
	if absf(t.x) > 125.0 or absf(t.z) > 125.0:
		return false
	if _terrain == null:
		return true
	var ld := _terrain.lake_distance(t.x, t.z)
	if species == "duck":
		return ld < -1.5
	if species == "frog":
		return ld < 4.0 and ld > -1.0
	return ld > 0.8


func _start_flee(dir: Vector3) -> void:
	if spec["habitat"] == "perch":
		return
	if _food and is_instance_valid(_food):
		_food.get_body().remove_meta("claimed_by")
	_food = null
	if spec["habitat"] == "air":
		for b in ([self] + flock):
			if is_instance_valid(b) and (b as Animal).state != State.FLY and not (b as Animal)._hidden:
				(b as Animal).fly_away()
		return
	if state == State.SLEEP:
		_wake_up()
	state = State.FLEE
	_timer = randf_range(1.5, 2.6)
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = Vector3.FORWARD
	dir = dir.normalized()
	var reach := 6.0 if species == "duck" else 14.0
	for attempt in 8:
		var t := global_position + dir.rotated(Vector3.UP, randf_range(-0.5, 0.5) + attempt * 0.6 * (1 if attempt % 2 == 0 else -1)) * reach
		if _target_ok(t):
			_target = t
			return
	_target = home


## Something crashed nearby: bolt away from it.
func _on_impact(pos: Vector3, strength: float, source: Node) -> void:
	if _hidden or is_pet or spec["habitat"] == "perch" or _vanish >= 0.0:
		return
	if source != null and source == _carried:
		return
	var away := global_position - pos
	away.y = 0.0
	if away.length() > 10.0 or strength < 4.0:
		return
	if away.length() < 0.1:
		away = Vector3.FORWARD
	if not is_friend:
		add_trust(-0.08)
	_start_flee(away)
	if species == "duck":
		SoundBank.play("quack", global_position, -6.0, randf_range(1.0, 1.2))


## Something you threw in the last few seconds, small enough to carry, not too far:
## off we go. (Food it likes is eaten instead, as before.)
func _look_for_throw() -> void:
	var now := Time.get_ticks_msec()
	for body in get_tree().get_nodes_in_group("items"):
		var b := body as RigidBody3D
		if b == null or b.freeze or b.mass > 2.0 or not b.has_meta("thrown_at"):
			continue
		if now - int(b.get_meta("thrown_at")) > 5000 or b.global_position.distance_to(global_position) > 28.0:
			continue
		var c := Interactable.find_on(b) as Carryable
		if c == null or c.is_carried() or likes(c.item_id):
			continue
		b.remove_meta("thrown_at")  # (once per throw)
		_food = c
		_fetching = true
		state = State.SEEK
		_timer = 20.0
		_wait = 0.0
		SoundBank.play(_voice(), global_position, -8.0, 1.2)
		return


func _look_for_food() -> void:
	var diet: Array = spec["diet"]
	if diet.is_empty():
		return
	var sense := 30.0 if species == "duck" else 14.0
	var best: Carryable = null
	var best_d := sense
	var now := Time.get_ticks_msec()
	var here := global_position
	for body in get_tree().get_nodes_in_group("items"):
		var b := body as RigidBody3D
		if b == null or b.freeze and species != "rabbit":
			continue
		if b.global_position.distance_squared_to(here) >= best_d * best_d:
			continue  # (cheap test first: most of the world's objects are nowhere near)
		var c := Interactable.find_on(b) as Carryable
		if c == null or not diet.has(c.item_id) or c.is_carried():
			continue
		if int(_ignore.get(c.get_instance_id(), 0)) > now:
			continue
		if b.has_meta("claimed_by") and b.get_meta("claimed_by") != self and is_instance_valid(b.get_meta("claimed_by")):
			continue
		var d := b.global_position.distance_to(global_position)
		if d >= best_d:
			continue
		# Shy animals only come if you've stepped back from it.
		var gap := float(spec["flee"]) * 0.5 * (1.0 - trust)
		if not is_friend and b.global_position.distance_to(_player.global_position) < gap:
			continue
		best = c
		best_d = d
	if best:
		_food = best
		best.get_body().set_meta("claimed_by", self)
		state = State.SEEK
		_timer = 20.0
		_wait = 0.0


## The fox fancies anything small and shiny-ish that's lying about.
func _try_steal() -> bool:
	if _player.global_position.distance_to(global_position) < 8.0:
		return false
	for body in get_tree().get_nodes_in_group("items"):
		var b := body as RigidBody3D
		if b == null or b.freeze or b.mass > 2.5:
			continue
		if b.global_position.distance_squared_to(global_position) > 256.0:
			continue  # (cheap test first)
		var c := Interactable.find_on(b) as Carryable
		if c == null or c.is_carried() or c.item_id in ["fragment", "key_corner_house", "fishing_rod", "bucket", "bucket_water", "logbook", "parcel"]:
			continue  # (never anything the story or a job needs)
		if Vector2(b.global_position.x - den.x, b.global_position.z - den.z).length() < 3.5:
			continue  # already stashed
		if b.global_position.distance_to(global_position) > 16.0 or b.global_position.distance_to(_player.global_position) < 7.0:
			continue
		if b.has_meta("claimed_by") and is_instance_valid(b.get_meta("claimed_by")):
			continue
		_food = c
		b.set_meta("claimed_by", self)
		state = State.SEEK
		_timer = 25.0
		return true
	return false


func _grab(item: Carryable) -> void:
	var b := item.get_rigid_body()
	b.remove_meta("claimed_by")
	b.freeze = true
	b.reparent(_mouth if _mouth else self, false)
	b.position = Vector3.ZERO
	b.rotation = Vector3(0, PI / 2, 0)
	_carried = b
	_food = null
	state = State.CARRY
	SoundBank.play("pickup", global_position, -12.0, 0.8)
	if _fetching:
		return  # (no "it's stealing!" message: it's playing)
	if _player.global_position.distance_to(global_position) < 25.0:
		EventBus.notify.emit("A fox trots off with the %s in its mouth!" % item.display_name.to_lower())


func _drop_carried(at: Vector3) -> void:
	if _carried == null or not is_instance_valid(_carried):
		_carried = null
		return
	var b := _carried
	_carried = null
	b.reparent(get_tree().current_scene, true)
	b.global_position = at
	b.freeze = false
	b.linear_velocity = Vector3.ZERO


# --- Trust, friendship, pets ----------------------------------------------------------

func add_trust(amount: float) -> void:
	if amount > 0.0:
		amount *= 1.0 + 0.1 * (Progress.level("animals") - 1)  # Animal Friend skill
		if amount >= 0.3:
			Progress.add_xp("animals", 2)  # fed
	trust = clampf(trust + amount, 0.0, 1.0)
	if trust >= 0.999 and not is_friend:
		_become_friend()


func _become_friend() -> void:
	is_friend = true
	befriended.emit(self)
	SoundBank.play("chime", null, -12.0, 1.3)
	if adoptable:
		EventBus.notify.emit("%s winds around your ankles. %s'd like to come home with you. (Press E to adopt.)" % [the_name().capitalize(), "She" if species == "cat" else "He"])
	elif owner_note == "" and spec["habitat"] == "ground":
		EventBus.notify.emit("%s trusts you now. It tags along for a little while. ♥" % the_name().capitalize())
		start_tagging_along(60.0)
	else:
		EventBus.notify.emit("%s isn't scared of you any more. ♥" % the_name().capitalize())


func start_tagging_along(seconds: float) -> void:
	if spec["habitat"] in ["perch", "water", "air"]:
		return
	state = State.FOLLOW
	_timer = seconds


func adopt() -> void:
	is_pet = true
	is_friend = true
	trust = 1.0
	pet_following = true
	state = State.FOLLOW
	DiscoveryManager.find_secret("forever_home")
	EventBus.player_deed.emit("adopt", {"target": display_name()}, global_position)
	EventBus.notify.emit("%s is yours now! Press E to tell %s to wait somewhere, or to come along." % [display_name(), "her" if species == "cat" else "him"])
	SoundBank.play(_voice(), global_position, -4.0)


func toggle_follow() -> void:
	pet_following = not pet_following
	if pet_following:
		state = State.FOLLOW
		EventBus.notify.emit("%s trots after you." % display_name())
	else:
		state = State.STAY
		home = global_position
		_pick_target()
		EventBus.notify.emit("%s sits down. %s'll wait here." % [display_name(), "She" if species == "cat" else "He"])
	SoundBank.play(_voice(), global_position, -6.0)


func _pet_index() -> int:
	var i := 0
	for a in get_tree().get_nodes_in_group("animals"):
		if a == self:
			return i
		if (a as Animal).is_pet and (a as Animal).pet_following:
			i += 1
	return i


## Teleport to just behind the player (out of sight) when left far behind.
func _catch_up() -> void:
	var back := _player.camera_rig.get_flat_basis() * Vector3.BACK
	var p := _player.global_position + back * (3.0 + _pet_index()) + Vector3(randf_range(-1, 1), 0, 0)
	p.y = _ground_y(p, true)
	global_position = p


func _on_time_skipped(_minutes: float) -> void:
	if is_pet and pet_following and _player:
		_catch_up()


func _voice() -> String:
	match species:
		"cat":
			return "meow"
		"dog":
			return "bark"
		"duck":
			return "quack"
		"fox":
			return "yip"
		"frog":
			return "ribbit"
		"owl":
			return "hoot"
		"bird", "squirrel":
			return "chirp"
		"deer", "stag":
			return "snort"
	return "munch"


func _eat_line(from_hand: bool) -> String:
	var n := the_name().capitalize()
	if from_hand:
		return ["%s takes it gently from your hand. Soft nose, tickly whiskers." % n,
			"%s eats it right out of your hand!" % n][randi() % 2]
	if trust < 0.3:
		return "%s nibbles the food, eyeing you the whole time." % n
	return "%s finishes the food and looks at you. A little less nervous now." % n


# --- Sleep, birds, perching, vanishing --------------------------------------------------

func _awake_now() -> bool:
	if species == "bird" and Weather.rain > 0.5:
		return false  # birds shelter from the rain
	if species == "frog" and Weather.rain > 0.5:
		return true   # frogs LOVE the rain
	var hours: Array = spec["awake"]
	if hours.is_empty():
		if species == "deer":
			return not TimeManager.is_between(23.5, 4.5)
		return true
	return TimeManager.is_between(float(hours[0]), float(hours[1]))


func _fall_asleep() -> void:
	if _food and is_instance_valid(_food):
		_food.get_body().remove_meta("claimed_by")
	_food = null
	state = State.SLEEP
	if spec["hide_asleep"]:
		_set_hidden(true)
		global_position = den if den != Vector3.ZERO else home
	else:
		if _zzz == null:
			_zzz = Label3D.new()
			_zzz.text = "z z"
			_zzz.font_size = 48
			_zzz.pixel_size = 0.004
			_zzz.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			_zzz.modulate = Color(1, 1, 1, 0.75)
			add_child(_zzz)
		_zzz.position = Vector3(0.2, float(spec["radius"]) * 2.5 + 0.2, 0)
		_zzz.visible = true
		_visual.position.y = -_leg_length() * 0.75
		for l in _legs:
			l.rotation.x = 1.4
		if _head:
			_head.rotation = Vector3(0.35, 0.5, 0)


func _wake_up() -> void:
	state = State.PERCH if spec["habitat"] == "perch" else State.WANDER
	_set_hidden(false)
	if _zzz:
		_zzz.visible = false
	_visual.position.y = 0.0
	for l in _legs:
		l.rotation.x = 0.0
	if _head:
		_head.rotation = Vector3.ZERO
	if species != "duck" and spec["habitat"] != "perch":
		global_position = Vector3(home.x, _ground_y(home, false), home.z)
	_pick_target()


func _set_hidden(h: bool) -> void:
	_hidden = h
	visible = not h
	collision_layer = 0 if h else 8
	if interact:
		interact.enabled = not h


func _leg_length() -> float:
	if _legs.is_empty():
		return 0.0
	return (_legs[0] as Node3D).position.y * _visual.scale.y


## Birds: take off and fly to a new spot near home.
func fly_away(to := Vector3.INF) -> void:
	if state == State.SLEEP:
		_wake_up()
	_perch_player = false
	state = State.FLY
	_fly_from = global_position
	if to == Vector3.INF:
		var a := randf() * TAU
		to = home + Vector3(cos(a), 0, sin(a)) * randf_range(6.0, 22.0)
		to.y = _ground_y(to, false)
	_fly_to = to
	_fly_t = 0.0
	_fly_len = maxf(_fly_from.distance_to(_fly_to) / 7.0, 0.5)
	SoundBank.play("flutter", global_position, -10.0, randf_range(0.9, 1.2))


func _process_fly(delta: float) -> void:
	if _perch_player:
		_fly_to = _head_spot()
	_fly_t = minf(_fly_t + delta / _fly_len, 1.0)
	var p := _fly_from.lerp(_fly_to, _fly_t)
	p.y += sin(_fly_t * PI) * minf(_fly_from.distance_to(_fly_to) * 0.3, 6.0)
	var step := p - global_position
	if Vector2(step.x, step.z).length() > 0.001:
		rotation.y = atan2(-step.x, -step.z)
	global_position = p
	for i in _wings.size():
		(_wings[i] as Node3D).rotation.z = sin(_time * 40.0) * 0.9 * (1.0 if i == 0 else -1.0)
	_visual.position.y = 0.0
	if _fly_t >= 1.0:
		for w in _wings:
			(w as Node3D).rotation.z = 0.0
		if _perch_player:
			state = State.PERCH
			DiscoveryManager.find_secret("bird_perch")
			EventBus.notify.emit("A little bird lands on your head. Don't. Move.")
		else:
			home = home if home.distance_to(_fly_to) < 25.0 else _fly_to
			state = State.WANDER
			_pick_target()


func _head_spot() -> Vector3:
	return _player.global_position + Vector3(0, 1.93, 0)


## Fly over and sit on the player's head (they've been standing very still).
func perch_on_player() -> void:
	fly_away(_head_spot())
	_perch_player = true


func _process_perch(delta: float) -> void:
	if _perch_player:
		global_position = _head_spot()
		rotation.y = _player.visual.global_rotation.y
		if _player.get_horizontal_speed() > 0.6 or not _player.is_on_floor():
			_perch_player = false
			fly_away()
			EventBus.notify.emit("The bird flutters off your head. It was nice while it lasted.")
	if _head and _player:
		var to := _player.global_position - global_position
		var local := global_basis.inverse() * to
		var want := clampf(atan2(-local.x, -local.z), -2.6, 2.6) if to.length() < 12.0 and not _perch_player else sin(_time * 0.4) * 0.6
		if interact.spin_time > 0.0:
			interact.spin_time -= delta
			want = (1.0 - interact.spin_time / 1.6) * TAU
			_head.rotation.y = want
		else:
			_head.rotation.y = lerp_angle(_head.rotation.y, want, 1.0 - exp(-3.0 * delta))


## The white stag: walks off and fades away when you get close.
func vanish() -> void:
	if _vanish >= 0.0:
		return
	_vanish = 0.0
	SoundBank.play("chime", global_position, -6.0, 0.6)


func _process_vanish(delta: float) -> void:
	_vanish += delta
	var away := global_position - _player.global_position
	away.y = 0.0
	var p := global_position + away.normalized() * 2.0 * delta
	p.y = _ground_y(p, false)
	global_position = p
	rotation.y = atan2(-away.x, -away.z)
	var k := clampf(1.0 - _vanish / 2.5, 0.0, 1.0)
	_visual.scale = _base_scale * Vector3(k, 1.0 + (1.0 - k) * 0.5, k)
	for i in _legs.size():
		(_legs[i] as Node3D).rotation.x = sin(_time * 6.0 + i * PI) * 0.3
	if _vanish > 2.5:
		queue_free()


# --- Body language ---------------------------------------------------------------

func _animate(delta: float, dist: float, to_p: Vector3) -> void:
	if _visual is AnimalModel:
		# Imported body: its own walk / gallop / graze / rest clips.
		var am := _visual as AnimalModel
		_visual.position.y = 0.0
		if state == State.SLEEP:
			am.play_for("Rest", 0.6)
		elif state == State.EAT:
			am.play_for("Eating")
		elif _speed <= 0.0 and _graze > 0.0 and fmod(_graze, 5.0) < 3.0 and species in ["deer", "stag"]:
			am.play_for("Eating", 0.8)
		else:
			am.drive(maxf(_speed, 0.0), 3.0)
		return
	var moving := _speed > 0.0
	var hop: bool = spec["hop"]
	if hop:
		var freq := 14.0 if state == State.FLEE else 9.0
		var height := 0.22 if species == "rabbit" else (0.12 if species in ["frog", "squirrel"] else 0.05)
		_visual.position.y = absf(sin(_time * freq)) * height if moving else 0.0
	else:
		_visual.position.y = 0.0
		var phase := _time * (_speed * 5.0 + 2.0)
		for i in _legs.size():
			var l := _legs[i] as Node3D
			var target := sin(phase + (PI if i % 2 == 1 else 0.0)) * minf(_speed * 0.25, 0.7) if moving else 0.0
			l.rotation.x = lerpf(l.rotation.x, target, 1.0 - exp(-14.0 * delta))
	if _tail:
		var wag := 0.0
		match species:
			"dog":
				wag = sin(_time * (16.0 if is_friend or dist < 5.0 else 5.0)) * 0.6
			"fox":
				wag = sin(_time * 3.0) * 0.25
			"cat":
				wag = sin(_time * 1.5) * 0.35
			"deer":
				wag = sin(_time * 12.0) * 0.2 if state == State.FLEE else 0.0
			"squirrel":  # the nervous flick
				_tail.rotation.x = -0.35 * maxf(sin(_time * 7.0) - 0.6, 0.0) * 2.5
		_tail.rotation.y = wag
	if _head:
		var want := Vector3.ZERO
		if state == State.EAT or (not moving and _graze > 0.0 and fmod(_graze, 5.0) < 3.0 and species in ["deer", "rabbit", "squirrel"]):
			want.x = 0.9 if species == "deer" else 0.4
		elif dist < 9.0 and state != State.FLEE:
			var local := global_basis.inverse() * to_p
			want.y = clampf(atan2(-local.x, -local.z), -1.0, 1.0)
			want.x = -0.15
		_head.rotation = _head.rotation.lerp(want, 1.0 - exp(-5.0 * delta))
	if species == "bird" and not moving and state == State.WANDER and fmod(_time, 2.3) < 0.25 and _head:
		_head.rotation.x = 0.8  # peck


# --- Helpers -----------------------------------------------------------------------

func _ground_y(p: Vector3, precise: bool) -> float:
	var y := _terrain.sample_height(p.x, p.z) if _terrain else p.y
	if precise and is_inside_tree():
		var from := Vector3(p.x, maxf(p.y, y) + 0.6, p.z)
		var q := PhysicsRayQueryParameters3D.create(from, Vector3(p.x, y - 0.3, p.z), 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			y = maxf(y, (hit["position"] as Vector3).y)
	return y


func _water_y() -> float:
	return (_terrain.water_level if _terrain else 0.0) - 0.05


## Ducks: the nearest point that's still comfortably in the water.
func _clamp_to_lake(p: Vector3) -> Vector3:
	if _terrain == null or _terrain.lake_distance(p.x, p.z) < -1.0:
		return p
	for lk in _terrain.lakes:
		var c := Vector3(lk.x, p.y, lk.y)
		var d := p - c
		d.y = 0.0
		if d.length() < lk.z + 20.0:
			return c + d.normalized() * (lk.z - 1.0)
	return home
