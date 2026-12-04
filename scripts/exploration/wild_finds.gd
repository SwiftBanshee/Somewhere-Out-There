class_name WildFinds
extends Node3D
## Small procedural discoveries: every new game, six of the little scenes below
## are dropped at random quiet spots out in the wilds (never on roads, in the
## lake, in towns or inside trees). Walk near one to "find" it.
##
## TO ADD ONE: add its id to KINDS, a title in TITLES, and a `_build_<id>()` function.

const KINDS := ["backpack", "old_camp", "picnic", "cairn", "birdhouse", "hollow_log", "lost_hat", "shrine"]
const TITLES := {
	"backpack": "a lost backpack", "old_camp": "an old campsite", "picnic": "an abandoned picnic",
	"cairn": "a hikers' cairn", "birdhouse": "a birdhouse on a post", "hollow_log": "a hollow log",
	"lost_hat": "a hat on a stump", "shrine": "a tiny wayside shrine",
}
const HOW_MANY := 6

const BACKPACK_NOTES := [
	"Hiking checklist:\nwater - yes\nmap - yes\nsnacks - yes\nsense of direction - ...",
	"If found, please return to: (the rest has run in the rain)",
	"Day 3. Followed the lights again. Lost the trail. Found a nice log to sit on, though. Will try again tomorrow.",
	"Shopping list: bread, eggs, more bread, something for the ducks (bread).",
]
const CAMP_NOTES := [
	"To whoever camps here next: the fire pit's good, the stars are better. Leave it nicer than you found it.",
	"Note to self: do NOT tell the town about the light that followed us home.",
	"We waited up all night. Nothing came. We'll come back next summer.\n- The Fernhollow Astronomy Club (2 members)",
]
const FOOD := ["res://scenes/props/apple.tscn", "res://scenes/props/bread.tscn", "res://scenes/props/carrot.tscn"]
const NOTE := preload("res://scenes/props/note.tscn")

var finds: Array = []       ## [{kind, title, position}]
var found: Dictionary = {}  ## kind -> true
var rng := RandomNumberGenerator.new()

var _terrain: Terrain
var _log_peeked := false


func _ready() -> void:
	add_to_group("wild_finds")


## Pick and place this playthrough's finds. Waits a physics frame first so the
## trees' colliders exist and can be avoided.
func start(seed_value: int) -> void:
	rng.seed = seed_value
	_terrain = get_tree().get_first_node_in_group("terrain") as Terrain
	await get_tree().physics_frame
	var kinds: Array = KINDS.duplicate()
	for i in range(kinds.size() - 1, 0, -1):  # shuffle with our own seeded rng
		var j := rng.randi_range(0, i)
		var tmp = kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = tmp
	for kind in kinds.slice(0, HOW_MANY):
		var spot := _find_spot()
		if spot == Vector3.INF:
			continue
		var root := Node3D.new()
		root.name = "Find_" + String(kind)
		add_child(root)
		root.global_position = spot
		root.rotation.y = rng.randf() * TAU
		call("_build_" + kind, root)
		_add_trigger(root, kind)
		finds.append({"kind": kind, "title": TITLES[kind], "position": spot})


func total() -> int:
	return finds.size()


func on_found(kind: String) -> void:
	if found.has(kind):
		return
	found[kind] = true
	EventBus.notify.emit("You stumbled on %s.  (Small finds: %d / %d)" % [TITLES[kind], found.size(), finds.size()])
	SoundBank.play("chime", null, -14.0, 1.5)
	Progress.add_xp("foraging", 2)
	var lv := Progress.level("foraging")
	if lv > 1:
		var coins := 2 * (lv - 1) + rng.randi_range(0, 2)
		Progress.add_coins(coins)
		EventBus.notify.emit("Your forager's eye spots a few coins tucked away nearby. (+%d coins)" % coins)
	if found.size() >= finds.size():
		DiscoveryManager.find_secret("wanderer")


# --- Placement ---------------------------------------------------------------------

func _find_spot() -> Vector3:
	var avoid: Array = [Vector2(28, -80), Vector2(-10.5, -111), Vector2(84.5, 29.4)]  # fox den, owl tree, carrots
	for f in finds:
		avoid.append(Vector2((f["position"] as Vector3).x, (f["position"] as Vector3).z))
	var space := get_world_3d().direct_space_state
	for attempt in 300:
		var x := rng.randf_range(-112.0, 112.0)
		var z := rng.randf_range(-112.0, 112.0)
		if _terrain.road_distance(x, z) < 10.0 or _terrain.trail_distance(x, z) < 4.0 or _terrain.lake_distance(x, z) < 7.0:
			continue
		var h := _terrain.sample_height(x, z)
		if h > 14.0:
			continue
		var slope := absf(_terrain.sample_height(x + 2, z) - _terrain.sample_height(x - 2, z)) + absf(_terrain.sample_height(x, z + 2) - _terrain.sample_height(x, z - 2))
		if slope > 1.4:
			continue
		var p := Vector2(x, z)
		var ok := true
		for pad in _terrain.flat_pads:
			if p.distance_to(Vector2(pad.x, pad.y)) < pad.z + 10.0:
				ok = false
				break
		for a in avoid:
			if p.distance_to(a) < 25.0:
				ok = false
				break
		if not ok:
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 1.8
		q.shape = sphere
		q.transform = Transform3D(Basis.IDENTITY, Vector3(x, h + 2.3, z))
		q.collision_mask = 1
		if not space.intersect_shape(q, 1).is_empty():
			continue  # a tree or a rock is in the way
		return Vector3(x, h, z)
	return Vector3.INF


func _add_trigger(root: Node3D, kind: String) -> void:
	var a := Area3D.new()
	a.collision_layer = 16
	a.collision_mask = 2
	a.monitorable = false
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 5.0
	cs.shape = sh
	a.add_child(cs)
	root.add_child(a)
	a.body_entered.connect(func(body: Node3D) -> void:
		if body.is_in_group("player"):
			on_found(kind))


# --- Building blocks -------------------------------------------------------------------

func _mesh_body(root: Node3D, kit: MeshKit, pos: Vector3, shape_size := Vector3.ZERO) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	root.add_child(b)
	b.position = pos
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit()
	b.add_child(mi)
	if shape_size != Vector3.ZERO:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = shape_size
		cs.shape = bs
		cs.position.y = shape_size.y * 0.5
		b.add_child(cs)
	return b


func _note(root: Node3D, pos: Vector3, title: String, text: String) -> void:
	var n := NOTE.instantiate()
	n.set("title", title)
	n.set("text", text)
	root.add_child(n)
	(n as Node3D).position = pos


func _item(root: Node3D, path: String, pos: Vector3) -> void:
	var b := (load(path) as PackedScene).instantiate() as Node3D
	root.add_child(b)
	b.position = pos


func _interact(body: Node3D, display: String, action: String, cb: Callable) -> void:
	var it := Interactable.new()
	it.display_name = display
	it.action_text = action
	body.add_child(it)
	it.interacted.connect(func(_by: Node) -> void: cb.call())


func _ground_y(root: Node3D, local: Vector3) -> float:
	var g := root.to_global(local)
	return _terrain.sample_height(g.x, g.z) - root.global_position.y


# --- The finds -----------------------------------------------------------------------

func _build_backpack(root: Node3D) -> void:
	var kit := MeshKit.new()
	var col: Color = [Color(0.75, 0.3, 0.2), Color(0.25, 0.45, 0.6), Color(0.4, 0.5, 0.25)][rng.randi() % 3]
	kit.box(Vector3(0, 0.3, 0), Vector3(0.45, 0.6, 0.28), col, Basis(Vector3.RIGHT, -0.25))
	kit.box(Vector3(0, 0.22, -0.18), Vector3(0.32, 0.25, 0.1), col.darkened(0.2), Basis(Vector3.RIGHT, -0.25))
	kit.box(Vector3(0, 0.62, 0.08), Vector3(0.46, 0.08, 0.3), col.darkened(0.3), Basis(Vector3.RIGHT, -0.25))
	_mesh_body(root, kit, Vector3.ZERO, Vector3(0.5, 0.65, 0.4))
	_note(root, Vector3(0.6, _ground_y(root, Vector3(0.6, 0, 0.2)) + 0.02, 0.2), "A note in the backpack", BACKPACK_NOTES[rng.randi() % BACKPACK_NOTES.size()])
	_item(root, FOOD[rng.randi() % FOOD.size()], Vector3(-0.5, 0.3, 0.1))


func _build_old_camp(root: Node3D) -> void:
	var kit := MeshKit.new()
	for i in 9:
		var a := TAU * i / 9.0
		kit.blob(Vector3(cos(a) * 0.75, 0.08, sin(a) * 0.75), Vector3(0.16, 0.12, 0.14), Color(0.45, 0.44, 0.42), rng, 0.2)
	kit.cylinder(Vector3(-0.3, 0.1, 0), 0.07, 0.07, 0.7, 6, Color(0.12, 0.1, 0.09), Basis(Vector3.BACK, PI / 2) * Basis(Vector3.RIGHT, 0.4))
	kit.cylinder(Vector3(0.3, 0.1, 0.1), 0.06, 0.06, 0.6, 6, Color(0.15, 0.12, 0.1), Basis(Vector3.BACK, PI / 2) * Basis(Vector3.RIGHT, -0.5))
	kit.cylinder(Vector3(0, 0, 0), 0.6, 0.6, 0.02, 10, Color(0.2, 0.18, 0.16))
	kit.cylinder(Vector3(0.95, 0.15, -1.6), 0.18, 0.18, 1.6, 7, Color(0.45, 0.33, 0.22), Basis(Vector3.BACK, PI / 2))
	kit.cylinder(Vector3(-1.1, 0, 0.9), 0.05, 0.05, 0.12, 8, Color(0.6, 0.6, 0.62))  # a tin can
	_mesh_body(root, kit, Vector3.ZERO)
	_note(root, Vector3(1.3, _ground_y(root, Vector3(1.3, 0, -1.0)) + 0.02, -1.0), "A note under a stone", CAMP_NOTES[rng.randi() % CAMP_NOTES.size()])


func _build_picnic(root: Node3D) -> void:
	var kit := MeshKit.new()
	for i in 4:
		for j in 4:
			var c := Color(0.85, 0.2, 0.2) if (i + j) % 2 == 0 else Color(0.95, 0.93, 0.88)
			kit.box(Vector3(-0.75 + i * 0.5, 0.01, -0.75 + j * 0.5), Vector3(0.5, 0.02, 0.5), c)
	kit.box(Vector3(0.4, 0.15, 0.3), Vector3(0.45, 0.26, 0.3), Color(0.65, 0.48, 0.28))
	kit.cylinder(Vector3(0.4, 0.28, 0.3), 0.012, 0.012, 0.42, 4, Color(0.5, 0.35, 0.2), Basis(Vector3.BACK, PI / 2))
	_mesh_body(root, kit, Vector3.ZERO)
	_item(root, FOOD[0], Vector3(-0.3, 0.2, -0.2))
	_item(root, FOOD[0], Vector3(-0.5, 0.2, 0.1))
	_item(root, FOOD[1], Vector3(0.0, 0.2, -0.5))


var _cairn_stones := 0


func _build_cairn(root: Node3D) -> void:
	var kit := MeshKit.new()
	var y := 0.0
	for i in 6:
		var r := 0.42 - i * 0.06
		kit.blob(Vector3(rng.randf_range(-0.04, 0.04), y + r * 0.5, rng.randf_range(-0.04, 0.04)), Vector3(r, r * 0.55, r * 0.9), Color(0.55, 0.54, 0.5).darkened(rng.randf() * 0.2), rng, 0.15)
		y += r * 0.95
	var b := _mesh_body(root, kit, Vector3.ZERO, Vector3(0.8, y, 0.8))
	_interact(b, "Cairn", "Add a stone to the", func() -> void:
		_cairn_stones += 1
		SoundBank.play("click", null, -6.0, 0.6)
		var lines := ["You add a stone. The cairn is a tiny bit taller. Somewhere, a hiker would be proud.",
			"Another stone. It wobbles, then holds.", "The cairn is now officially taller than it was. History is made."]
		EventBus.notify.emit(lines[mini(_cairn_stones - 1, lines.size() - 1)]))


func _build_birdhouse(root: Node3D) -> void:
	var kit := MeshKit.new()
	kit.box(Vector3(0, 0.8, 0), Vector3(0.09, 1.6, 0.09), Color(0.45, 0.33, 0.22))
	kit.box(Vector3(0, 1.8, 0), Vector3(0.32, 0.38, 0.3), Color(0.55, 0.75, 0.85))
	kit.prism(Vector3(0, 1.99, 0), 0.42, 0.38, 0.18, Color(0.75, 0.3, 0.25))
	kit.cylinder(Vector3(0, 1.85, -0.16), 0.05, 0.05, 0.01, 8, Color(0.08, 0.06, 0.05), Basis(Vector3.RIGHT, PI / 2))
	var b := _mesh_body(root, kit, Vector3.ZERO, Vector3(0.35, 2.2, 0.35))
	_interact(b, "Birdhouse", "Peek into the", func() -> void:
		if TimeManager.is_night():
			EventBus.notify.emit("Something inside goes 'peep', very sleepily. You let it be.")
		else:
			EventBus.notify.emit("Three tiny speckled eggs. You quietly back away."))


func _build_hollow_log(root: Node3D) -> void:
	var kit := MeshKit.new()
	var bark := Color(0.4, 0.3, 0.2)
	kit.cylinder(Vector3(-1.4, 0.38, 0), 0.38, 0.34, 2.8, 8, bark, Basis(Vector3.BACK, -PI / 2))
	kit.cylinder(Vector3(1.41, 0.38, 0), 0.26, 0.26, 0.02, 8, Color(0.08, 0.06, 0.05), Basis(Vector3.BACK, -PI / 2))
	kit.blob(Vector3(0.3, 0.75, 0.1), Vector3(0.2, 0.08, 0.15), Color(0.35, 0.55, 0.25), rng, 0.2)
	var b := _mesh_body(root, kit, Vector3.ZERO, Vector3(2.8, 0.75, 0.75))
	(b.get_child(1) as CollisionShape3D).position.x = 0.0
	_interact(b, "Hollow Log", "Peek into the", func() -> void:
		if _log_peeked:
			EventBus.notify.emit("Just moss and an indignant beetle now.")
			return
		_log_peeked = true
		if rng.randf() < 0.5:
			EventBus.notify.emit("A hedgehog! It looks at you. You look at it. It sneezes, very politely, and goes back to sleep.")
		else:
			EventBus.notify.emit("Somebody's stash! Something rolls out of the log.")
			_item(root, FOOD[rng.randi() % FOOD.size()], Vector3(1.9, 0.4, 0)))


func _build_lost_hat(root: Node3D) -> void:
	var kit := MeshKit.new()
	kit.cylinder(Vector3.ZERO, 0.38, 0.33, 0.5, 8, Color(0.42, 0.32, 0.22))
	kit.cylinder(Vector3(0, 0.5, 0), 0.32, 0.32, 0.01, 8, Color(0.6, 0.48, 0.32))
	var hat: Color = [Color(0.25, 0.3, 0.2), Color(0.5, 0.2, 0.2), Color(0.2, 0.22, 0.35)][rng.randi() % 3]
	kit.cylinder(Vector3(0, 0.51, 0), 0.3, 0.3, 0.02, 10, hat)
	kit.cylinder(Vector3(0, 0.53, 0), 0.17, 0.15, 0.16, 10, hat)
	var b := _mesh_body(root, kit, Vector3.ZERO, Vector3(0.7, 0.7, 0.7))
	_interact(b, "Hat", "Try on the", func() -> void:
		EventBus.notify.emit(["It doesn't fit. It belonged to someone with a much bigger head. Or a lot more hair.",
			"You try it on. You look very distinguished. Nobody sees. You put it back."][rng.randi() % 2]))


func _build_shrine(root: Node3D) -> void:
	var kit := MeshKit.new()
	var wood := Color(0.5, 0.36, 0.24)
	kit.box(Vector3(0, 0.45, 0), Vector3(0.1, 0.9, 0.1), wood)
	kit.box(Vector3(0, 0.98, 0), Vector3(0.45, 0.32, 0.3), wood.lightened(0.1))
	kit.prism(Vector3(0, 1.14, 0), 0.6, 0.42, 0.22, Color(0.3, 0.35, 0.28))
	kit.box(Vector3(0, 0.88, -0.1), Vector3(0.36, 0.02, 0.12), Color(0.85, 0.8, 0.7))
	kit.cylinder(Vector3(0.08, 0.89, -0.1), 0.02, 0.02, 0.07, 5, Color(0.95, 0.93, 0.85))
	kit.blob(Vector3(-0.08, 0.92, -0.1), Vector3(0.05, 0.04, 0.05), Color(0.9, 0.4, 0.6), rng, 0.2)
	var b := _mesh_body(root, kit, Vector3.ZERO, Vector3(0.5, 1.3, 0.4))
	var flame := OmniLight3D.new()
	flame.light_color = Color(1.0, 0.75, 0.4)
	flame.light_energy = 0.8
	flame.omni_range = 3.0
	flame.position = Vector3(0.08, 1.0, -0.1)
	b.add_child(flame)
	TimeManager.lights_changed.connect(func(on: bool) -> void: flame.visible = on)
	flame.visible = TimeManager.should_lights_be_on()
	_interact(b, "Wayside Shrine", "Look at the", func() -> void:
		EventBus.notify.emit("A tiny shrine with a candle and fresh flowers. Carved underneath: FOR THOSE WHO WENT UP. Somebody still tends it."))
