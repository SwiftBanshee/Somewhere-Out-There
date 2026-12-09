class_name Wildlife
extends Node3D
## Puts the valley's animals in place and keeps track of the player's
## relationship with them: the field guide (species spotted), animal friends
## and pets. Also owns a few wildlife "places": the fox den, the owl's post,
## the farm's carrot patch, plus the white stag that appears at dawn.
##
## TO ADD ANIMALS: add a line to SPAWNS: [species, x, z, extra settings].
## (Rabbits and ducks from Milestone 1 are still placed in world.tscn.)

const ANIMAL_SCRIPT := preload("res://scripts/wildlife/animal.gd")
const CARROT := preload("res://scenes/props/carrot.tscn")
const BREAD := preload("res://scenes/props/bread.tscn")
const BOOT := preload("res://scenes/props/boot.tscn")

const FOX_DEN := Vector3(28, 0, -80)
const OWL_POST := Vector3(-10.5, 0, -111)
const CARROT_PATCH := Vector3(86.5, 0, 24.0)
## Where loaves turn up each morning (market stall, lake bench).
const BREAD_SPOTS := [Vector3(-7.3, 3.12, 21.35), Vector3(-6.95, 3.12, 21.6), Vector3(-30.5, 1.6, -45.5)]
const STAG_SPOTS := [Vector3(2, 0, -78), Vector3(46, 0, -74), Vector3(-72, 0, -38)]

const SPAWNS := [
	# Deer: a herd on the western meadow hill, two does in the northern woods.
	["deer", -62, -14, {"variant": "stag"}], ["deer", -58, -10, {}], ["deer", -59, -5, {"variant": "fawn"}], ["deer", -66, -8, {}],
	["deer", 24, -70, {}], ["deer", 27, -74, {}],
	# Foxes. The northern one has a den full of other people's things.
	["fox", 31, -76, {"thief": true, "den": FOX_DEN}], ["fox", 108, 58, {}],
	# Songbird flocks: town square, farm, Lookout Hill, campsite, lakeshore.
	["flock", 8, 25, {"variants": ["", "", "robin", "", "bluetit"]}],
	["flock", 78, 47, {"variants": ["robin", "", "", "robin"]}],
	["flock", -78, 33, {"variants": ["bluetit", "bluetit", ""]}],
	["flock", -12, -95, {"variants": ["", "robin", "", ""]}],
	["flock", -27, -57, {"variants": ["", "bluetit", ""]}],
	# Cats and a stray dog.
	["cat", -8.5, 9.5, {"variant": "pudding", "animal_name": "Pudding", "wander_radius": 3.0,
		"owner_note": "Pudding belongs to Mabel. Pudding makes sure you know this by ignoring you completely."}],
	["cat", 89, 37, {"animal_name": "Ginger", "adoptable": true}],
	["dog", -25, -97, {"animal_name": "Scruff", "adoptable": true}],
	# A couple more rabbits out by the farm.
	["rabbit_extra", 78, 39, {}], ["rabbit_extra", 104, 62, {}],
]

const SQUIRRELS := [Vector2(36, -62), Vector2(54, -78), Vector2(-72, -60), Vector2(-70, 22)]  ## north woods, cabin, west of the lake, below Lookout Hill
const FROG_ANGLES := [100.0, 140.0, 175.0, 205.0, 250.0, 300.0, 335.0]

var suppress_restock := false   ## True while a save is being loaded (its items are restored instead).
var seen: Dictionary = {}        ## species id -> true
var friends: Array = []          ## display names of befriended animals
var stag_seen := false

var _terrain: Terrain
var _player: Player
var _check := 0.0
var _still_time := 0.0
var _stag: Animal = null
var _stag_day := -1
var _owl: Animal


func _ready() -> void:
	add_to_group("wildlife")


## Called by World once the terrain exists.
func start() -> void:
	_terrain = get_tree().get_first_node_in_group("terrain") as Terrain
	for s in SPAWNS:
		var id: String = s[0]
		var p := Vector3(float(s[1]), 0, float(s[2]))
		var opts: Dictionary = s[3]
		match id:
			"flock":
				var flock: Array = []
				var variants: Array = opts["variants"]
				for i in variants.size():
					var a := randf() * TAU
					flock.append(spawn("bird", p + Vector3(cos(a), 0, sin(a)) * randf_range(0.5, 3.0), {"variant": variants[i]}))
				for b in flock:
					(b as Animal).flock = flock.filter(func(o: Animal) -> bool: return o != b)
			"rabbit_extra":
				var r := (load("res://scenes/props/rabbit.tscn") as PackedScene).instantiate() as Animal
				r.name = "RabbitExtra%d" % get_child_count()  # stable name, so saves can find it
				r.position = Vector3(p.x, _terrain.sample_height(p.x, p.z), p.z)
				add_child(r)
				r.befriended.connect(_on_befriended)
			_:
				spawn(id, p, opts)
	for deg in FROG_ANGLES:
		var lk: Vector4 = _terrain.lakes[0]
		var a := deg_to_rad(deg)
		spawn("frog", Vector3(lk.x + cos(a) * (lk.z + 1.2), 0, lk.y + sin(a) * (lk.z + 1.2)), {})
	_build_owl_post()
	_build_den()
	_build_carrot_patch()
	# Red squirrels in the woods (spawned last: animal names count up, and saves match by name).
	for sq in SQUIRRELS:
		spawn("squirrel", Vector3(sq.x, 0, sq.y), {})
	restock()
	for a in get_tree().get_nodes_in_group("animals"):
		if not (a as Animal).befriended.is_connected(_on_befriended):
			(a as Animal).befriended.connect(_on_befriended)
	TimeManager.day_changed.connect(func(_d: int) -> void: restock())


func spawn(species: String, at: Vector3, opts: Dictionary) -> Animal:
	var a := AnimatableBody3D.new() as Node
	a.set_script(ANIMAL_SCRIPT)
	var animal := a as Animal
	animal.species = species
	for k in opts:
		if k in animal:
			animal.set(k, opts[k])
	animal.name = (String(opts.get("animal_name", "")) if opts.has("animal_name") else species.capitalize()) + str(get_child_count())
	at.y = _terrain.sample_height(at.x, at.z) if _terrain else at.y
	animal.position = at
	add_child(animal)
	animal.befriended.connect(_on_befriended)
	return animal


func _on_befriended(a: Animal) -> void:
	friends.append(a.display_name() if a.animal_name == "" else a.animal_name)


func pets() -> Array:
	return get_tree().get_nodes_in_group("animals").filter(func(a: Animal) -> bool: return a.is_pet)


# --- Per-frame checks ---------------------------------------------------------------

func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		if _player == null:
			return
	_update_stillness(delta)
	_check -= delta
	if _check > 0.0:
		return
	_check = 0.5
	_spot_animals()
	_update_stag()


## Field guide: an animal counts as "spotted" when it's close and in front of the camera.
func _spot_animals() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var fwd := -cam.global_basis.z
	for n in get_tree().get_nodes_in_group("animals"):
		var a := n as Animal
		if a.species == "frog" and not a.is_hidden() and not TimeManager.is_night() and Weather.is_raining() \
				and _can_see(cam, fwd, a.global_position, 15.0):
			DiscoveryManager.find_secret("frog_weather")
		if a.is_hidden() or seen.has(a.species) or not Species.GUIDE.has(a.species):
			continue
		if _can_see(cam, fwd, a.global_position + Vector3(0, 0.3, 0), 20.0):
			spot(a.species)
	var biscuit := get_tree().get_first_node_in_group("dog") as Node3D
	if biscuit and not seen.has("dog") and biscuit.visible and _can_see(cam, fwd, biscuit.global_position, 20.0):
		spot("dog")


func _can_see(cam: Camera3D, fwd: Vector3, p: Vector3, max_d: float) -> bool:
	var to := p - cam.global_position
	return to.length() < max_d and fwd.dot(to.normalized()) > 0.6


func spot(species: String) -> void:
	if seen.has(species):
		return
	seen[species] = true
	var count := 0
	for s in Species.GUIDE:
		if seen.has(s):
			count += 1
	EventBus.notify.emit("Field guide: %s spotted  (%d / %d)" % [Species.get_spec(species)["name"], count, Species.GUIDE.size()])
	if count >= Species.GUIDE.size():
		DiscoveryManager.find_secret("zoologist")


## Stand still near some birds for a while and one comes to sit on your head.
func _update_stillness(delta: float) -> void:
	var still := _player.velocity.length() < 0.1 and _player.state == Player.State.NORMAL and not _player.interactor.is_carrying()
	_still_time = _still_time + delta if still else 0.0
	if _still_time < 12.0:
		return
	_still_time = -30.0  # don't try again straight away
	if not TimeManager.is_between(6.0, 20.0):
		return
	for n in get_tree().get_nodes_in_group("animals"):
		var a := n as Animal
		if a.species == "bird" and a.state == Animal.State.WANDER and not a.is_hidden() and a.global_position.distance_to(_player.global_position) < 8.0:
			a.perch_on_player()
			return


## The white stag walks the northern woods at first light. Once you've seen
## it, it only comes back now and then.
func _update_stag() -> void:
	var dawn := TimeManager.is_between(4.5, 6.75)
	if dawn and _stag == null and _stag_day != TimeManager.day:
		_stag_day = TimeManager.day
		if not stag_seen or randf() < 0.33:
			spawn_stag(STAG_SPOTS[randi() % STAG_SPOTS.size()])
	if _stag and is_instance_valid(_stag):
		var d := _stag.global_position.distance_to(_player.global_position)
		if d < 16.0:
			if not stag_seen:
				stag_seen = true
				EventBus.notify.emit("A white stag. It looks right at you... and then it simply isn't there.")
				DiscoveryManager.find_secret("white_stag")
				EventBus.player_deed.emit("stag", {}, Vector3.ZERO)
			_stag.vanish()
			_stag = null
		elif not dawn:
			_stag.queue_free()
			_stag = null


func spawn_stag(at: Vector3) -> Animal:
	_stag = spawn("stag", at, {})
	return _stag


# --- Places -----------------------------------------------------------------------

func _static_body(at: Vector3, node_name: String) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = node_name
	b.collision_layer = 1
	b.position = at
	add_child(b)
	return b


func _add_shape(b: CollisionObject3D, shape: Shape3D, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = pos
	b.add_child(cs)


func _build_owl_post() -> void:
	var at := OWL_POST
	at.y = _terrain.sample_height(at.x, at.z)
	var body := _static_body(at, "OwlTree")
	var kit := MeshKit.new()
	var bark := Color(0.36, 0.3, 0.25)
	kit.cylinder(Vector3(0, -0.3, 0), 0.32, 0.2, 3.6, 7, bark)
	kit.cylinder(Vector3(0, 1.9, 0), 0.08, 0.03, 1.3, 5, bark, Basis(Vector3.BACK, 0.9))
	kit.cylinder(Vector3(0, 2.6, 0), 0.07, 0.02, 1.0, 5, bark, Basis(Vector3.BACK, -1.0))
	kit.box(Vector3(0, 3.32, 0), Vector3(0.5, 0.06, 0.5), bark.darkened(0.2))
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit()
	body.add_child(mi)
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.3
	cyl.height = 3.6
	_add_shape(body, cyl, Vector3(0, 1.5, 0))
	_owl = spawn("owl", Vector3.ZERO, {})
	_owl.global_position = at + Vector3(0, 3.35, 0)
	_owl.home = _owl.global_position
	_owl.den = _owl.global_position
	_owl.rotation.y = randf() * TAU


func _build_den() -> void:
	var at := FOX_DEN
	at.y = _terrain.sample_height(at.x, at.z)
	var body := _static_body(at, "FoxDen")
	var kit := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	kit.blob(Vector3(0, 0.1, 0.4), Vector3(1.4, 0.7, 1.1), Color(0.42, 0.33, 0.22), rng, 0.15, true)
	kit.blob(Vector3(0, 0.25, -0.45), Vector3(0.38, 0.32, 0.25), Color(0.08, 0.06, 0.05), rng, 0.05)
	for i in 4:
		kit.blob(Vector3(rng.randf_range(-1.3, 1.3), 0.2, rng.randf_range(0.0, 1.2)), Vector3(0.25, 0.2, 0.25), Color(0.5, 0.5, 0.48), rng, 0.2)
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit()
	body.add_child(mi)
	var sph := SphereShape3D.new()
	sph.radius = 0.9
	_add_shape(body, sph, Vector3(0, -0.2, 0.5))
	var it := Interactable.new()
	it.display_name = "Fox Den"
	it.action_text = "Peek into the"
	it.secret_id = "fox_den"
	body.add_child(it)
	it.interacted.connect(func(_by: Node) -> void:
		EventBus.notify.emit("A fox den. Scattered around the entrance: a jumble of things that definitely belonged to other people."))
	# Something the fox found earlier.
	var boot := BOOT.instantiate() as Node3D
	boot.position = at + Vector3(0.9, 0.4, -0.9)
	add_child(boot)


func _build_carrot_patch() -> void:
	var at := CARROT_PATCH
	at.y = _terrain.sample_height(at.x, at.z)
	var kit := MeshKit.new()
	var soil := Color(0.36, 0.25, 0.16)
	for row in 3:
		kit.box(Vector3(0, 0.03, (row - 1) * 0.7), Vector3(3.2, 0.12, 0.45), soil)
	var mi := MeshInstance3D.new()
	mi.name = "CarrotPatch"
	mi.mesh = kit.commit()
	mi.position = at
	add_child(mi)


## Each morning: carrots regrow in the patch, fresh bread at the stall and by the lake.
func restock() -> void:
	if suppress_restock:
		return
	var have: Array = []
	for b in get_tree().get_nodes_in_group("items"):
		var c := Interactable.find_on(b) as Carryable
		if c and (c.item_id == "carrot" or c.item_id == "bread"):
			have.append(b)
	var base := CARROT_PATCH
	base.y = _terrain.sample_height(base.x, base.z)
	var slot := 0
	for row in 3:
		for col in 2:
			var p := base + Vector3((col - 0.5) * 1.6 + (row % 2) * 0.4, 0.1, (row - 1) * 0.7)
			slot += 1
			if not _occupied(have, p, 0.4):
				var c2 := CARROT.instantiate() as RigidBody3D
				c2.position = p  # planted: tip in the soil, leaves up
				c2.freeze = true
				add_child(c2)
	for spot in BREAD_SPOTS:
		if not _occupied(have, spot, 0.6):
			var br := BREAD.instantiate() as Node3D
			br.position = spot
			add_child(br)


func _occupied(items: Array, p: Vector3, r: float) -> bool:
	for b in items:
		if is_instance_valid(b) and Vector2((b as Node3D).global_position.x - p.x, (b as Node3D).global_position.z - p.z).length() < r:
			return true
	return false
