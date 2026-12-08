class_name Exploration
extends Node3D
## Milestone 7: things to find.
##   - Collectibles: pressed flowers, old postcards, strange stones (data below)
##   - New hidden places: the Fairy Ring, R.'s Lookout (with the telescope), the scorched clearing
##   - Extra story notes at the farm and the cabin
##   - THE MYSTERY, CHAPTER TWO: after the beacon, collect the five strange stones, look through
##     R.'s telescope at night, and it shows you where the answer landed. Open the pod.
##
## TO ADD A COLLECTIBLE: add its name to DiscoveryManager.COLLECTIONS and a line to
## FLOWERS / POSTCARDS / STONES here. Positions are world x/z (height comes from
## the ground) unless "local" names a building to place it inside.

const NOTE := preload("res://scenes/props/note.tscn")
const BENCH := preload("res://scenes/props/bench.tscn")
const SIGN := preload("res://scenes/props/sign_post.tscn")
const ZONE_SCRIPT := preload("res://scripts/world/discovery_zone.gd")

const FAIRY_RING := Vector3(-94, 0, -32)
const LOOKOUT := Vector3(72, 0, -15)
const LANDING := Vector3(93, 0, -92)

const FLOWERS := [
	{"id": "bluebell", "at": Vector3(12, 0, -58), "petal": Color(0.42, 0.48, 0.95), "middle": Color(0.85, 0.85, 1.0)},
	{"id": "moonpetal", "at": Vector3(-76, 0, 54), "petal": Color(0.8, 0.95, 1.0), "middle": Color(0.5, 1.0, 0.95), "night_only": true},
	{"id": "water_lily", "at": Vector3(-61, 0, -83), "petal": Color(1.0, 0.82, 0.9), "middle": Color(1.0, 0.85, 0.3), "water": true},
	{"id": "mountain_star", "at": Vector3(76, 0, -11.5), "petal": Color(0.97, 0.97, 0.94), "middle": Color(1.0, 0.85, 0.3)},
	{"id": "poppy", "at": Vector3(106, 0, 52), "petal": Color(0.9, 0.15, 0.1), "middle": Color(0.1, 0.08, 0.08)},
	{"id": "ghost_orchid", "local": "Locations/HiddenCave", "at": Vector3(-2.2, 0.0, -3.6), "petal": Color(0.92, 0.96, 1.0), "middle": Color(0.6, 0.95, 1.0)},
]

const POSTCARDS := [
	{"id": "pc_dot", "at": Vector3(17.3, 0, 91.8), "pic": Color(0.95, 0.6, 0.35),
		"text": "A painted sunset over Fernhollow.\n\n\"Arrived on the last bus. The driver wouldn't take my money. Said I'd 'already paid'. Odd man. Lovely town. Think I'll stay a while.\n- Dot, 1962\""},
	{"id": "pc_j", "local": "Locations/ForestCabin", "at": Vector3(0.0, 0.22, -2.1), "pic": Color(0.4, 0.45, 0.6),
		"text": "A picture of the stones on Lookout Hill.\n\n\"R. - I know you don't want visitors. I'm leaving this anyway. The lights were over my house too, last night. Low. Slow. Like they were looking for someone.\nWrite back. Please.\n- J.\""},
	{"id": "pc_m", "local": "Locations/HollowFarm/Farmhouse", "at": Vector3(0.5, 0.22, -2.6), "pic": Color(0.9, 0.9, 0.85),
		"text": "A cartoon cow saying MOO FROM THE CITY.\n\n\"Dear Grandpa,\nThe city is loud. I miss the farm. I miss the hum at night - isn't that silly? Nobody here believes me about the hum.\nLove, little M.\""},
	{"id": "pc_bus", "local": "Locations/HollowFarm/Barn", "at": Vector3(3.8, 0.22, -3.0), "pic": Color(0.95, 0.8, 0.2),
		"text": "Not really a postcard. An official form, folded small.\n\n\"INSPECTOR'S REPORT: Route 0 bus located in Hollow Farm barn. No driver. Engine still warm. Odometer reads zero. Destination board reads SOMEWHERE OUT THERE.\nAction taken: closed the barn door and went home.\""},
	{"id": "pc_sam", "at": Vector3(-22.6, 0, -108.0), "pic": Color(0.35, 0.6, 0.35),
		"text": "\"Greetings from Ember Campsite!\" (A cheerful tent and a marshmallow.)\n\n\"Mum - camping is great. Saw a shooting star that went UP. Toby says that's normal round here. Toby says a lot of things.\n- Sam\""},
	{"id": "pc_ines", "at": Vector3(-38.0, 1.175, -52.9), "fixed_y": true, "pic": Color(0.2, 0.3, 0.55),
		"text": "A watercolour of the lake at night. There are two moons in the sky, one painted very faintly.\n\n\"They told me I'd added a second moon by mistake. I didn't.\n- Ines, 1979\""},
]

const STONES := [
	{"id": "stone_ring", "at": FAIRY_RING},
	{"id": "stone_perch", "at": LOOKOUT + Vector3(-1.5, 0.13, -1.4)},
	{"id": "stone_lake", "at": Vector3(-40, 0, -56)},
	{"id": "stone_den", "at": Vector3(28.3, 0.85, -79.4)},
	{"id": "stone_summit", "at": Vector3(-91.5, 0, 44.5)},
]

## Extra notes that fill in the farm's and the cabin's stories.
const STORY_NOTES := [
	{"local": "Locations/ForestCabin", "at": Vector3(-0.9, 0.21, 1.7), "title": "A hand-drawn star chart",
		"text": "Dozens of dots joined by pencil lines. One small cluster is circled again and again, labelled THEM.\n\nIn the corner, an arrow points off the page:\n\"Best view: past the cave, keep climbing. Built a perch. Telescope stays pointed where it is!!\""},
	{"local": "Locations/HollowFarm/Farmhouse", "at": Vector3(-2.0, 1.03, -2.0), "title": "A kitchen calendar",
		"text": "A calendar, stopped on an October a long time ago.\n\nEvery night of the last week has a little pencil drawing in it: a light, over a hill.\nThe last square just says: GONE TO SEE. BACK SOON."},
	{"local": "Locations/HollowFarm/Barn", "at": Vector3(-3.5, 0.21, 2.8), "title": "A child's drawing",
		"text": "Crayon on paper: a big yellow bus, flying above the hills, with lots of little smiling faces in the windows.\n\nSigned: M, age 7. \"For Grandpa so he believes me.\""},
]

const POD_LETTER := "The pod's seam glows brighter, then it opens like a flower. Inside, wrapped in something softer than cloth, is a letter in handwriting you know by now.\n\n\"Hello again, whoever you are.\n\nIf you're reading this, you found the stones, you sent the signal, and you looked up. Thank you.\n\nThey aren't invaders. They aren't even visitors, really. They're more like... a bus. They come round every so often, for anyone who's ready to go a little further.\n\nI went. I'm fine. Better than fine. The stars are very close from here.\n\nThey left this so the valley would remember them. Keep it safe. Keep the stones warm. One day they'll come round again - you'll know, because the radio will start to sing.\n\n- R.\n\nP.S. The cabin's yours. Water the window box.\"\n\nThe pod hums quietly. High above, a light blinks once. Goodbye, or see you soon."

var revealed := false   ## The telescope has shown where the answer landed.
var pod_open := false
var fairy_night := -1   ## The night the fairy ring last took an hour from you.

var _terrain: Terrain
var _world: Node
var _mush_mat: StandardMaterial3D
var _pod_mat: StandardMaterial3D
var _beam: MeshInstance3D
var _viewing := false


func _ready() -> void:
	add_to_group("exploration")


func start() -> void:
	_world = get_parent()
	_terrain = get_tree().get_first_node_in_group("terrain") as Terrain
	_build_fairy_ring()
	_build_lookout()
	_build_landing_site()
	for f in FLOWERS:
		_place_flower(f)
	for p in POSTCARDS:
		_place_postcard(p)
	for s in STONES:
		_place_stone(s)
	for n in STORY_NOTES:
		var note := NOTE.instantiate()
		note.set("title", n["title"])
		note.set("text", n["text"])
		add_child(note)
		(note as Node3D).global_position = _resolve(n)
		(note as Node3D).rotation.y = randf() * TAU


func _process(_delta: float) -> void:
	var night := TimeManager.is_night()
	if _mush_mat:
		_mush_mat.emission_energy_multiplier = (0.9 + 0.3 * sin(Time.get_ticks_msec() * 0.002)) if night else 0.0
	if _pod_mat:
		var e := 0.0
		if revealed and not pod_open:
			e = 1.5 + sin(Time.get_ticks_msec() * 0.003)
		elif pod_open:
			e = 0.6
		_pod_mat.emission_energy_multiplier = e
	if _beam:
		_beam.visible = revealed and not pod_open and night


# --- Helpers ----------------------------------------------------------------------

func _ground(x: float, z: float) -> float:
	return _terrain.sample_height(x, z)


## World position for a data entry: inside a building ("local"), floating, fixed, or on the ground.
func _resolve(d: Dictionary) -> Vector3:
	var at: Vector3 = d["at"]
	if d.has("local"):
		return (_world.get_node(String(d["local"])) as Node3D).to_global(at)
	if d.get("water", false):
		return Vector3(at.x, _terrain.water_level + 0.02, at.z)
	if d.get("fixed_y", false):
		return at
	return Vector3(at.x, _ground(at.x, at.z) + at.y, at.z)


func _glow_material(col: Color, emission: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = col
	m.roughness = 0.8
	m.emission_enabled = true
	m.emission = emission
	m.emission_energy_multiplier = 0.3
	return m


func _collectible_body(at: Vector3, kit: MeshKit, mat: StandardMaterial3D, radius: float) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 8   # aimable, but doesn't block walking
	b.collision_mask = 0
	add_child(b)
	b.global_position = at
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = kit.commit()
	mi.material_override = mat
	b.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = radius
	cs.shape = sh
	cs.position.y = radius * 0.6
	b.add_child(cs)
	return b


func _add_collectible(b: StaticBody3D, set_id: String, item_id: String, display: String) -> Collectible:
	var c := Collectible.new()
	c.set_id = set_id
	c.item_id = item_id
	c.display_name = display
	b.add_child(c)
	return c


func _place_flower(f: Dictionary) -> void:
	var kit := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(f["id"])
	var petal: Color = f["petal"]
	var stem := Color(0.3, 0.55, 0.25)
	var top := 0.32
	if f.get("water", false):
		top = 0.04
		kit.cylinder(Vector3.ZERO, 0.32, 0.32, 0.02, 10, Color(0.25, 0.5, 0.25))  # lily pad
	else:
		kit.cylinder(Vector3.ZERO, 0.015, 0.012, top, 5, stem)
		kit.box(Vector3(0.05, 0.1, 0), Vector3(0.1, 0.01, 0.04), stem, Basis(Vector3.BACK, 0.4))
	for i in 6:
		var a := TAU * i / 6.0
		var dir := Vector3(cos(a), 0, sin(a))
		kit.box(Vector3(0, top + 0.02, 0) + dir * 0.06, Vector3(0.09, 0.012, 0.05), petal, Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.25))
	kit.blob(Vector3(0, top + 0.035, 0), Vector3(0.03, 0.025, 0.03), f["middle"], rng, 0.05)
	var b := _collectible_body(_resolve(f), kit, _glow_material(Color.WHITE, petal.lightened(0.3)), 0.3)
	b.scale = Vector3.ONE * 1.4
	var c := _add_collectible(b, "flowers", f["id"], DiscoveryManager.COLLECTIONS["flowers"]["items"][f["id"]])
	c.night_only = f.get("night_only", false)


func _place_postcard(p: Dictionary) -> void:
	var kit := MeshKit.new()
	kit.box(Vector3(0, 0.005, 0), Vector3(0.2, 0.008, 0.14), Color(0.95, 0.92, 0.82))
	kit.box(Vector3(0, 0.011, -0.02), Vector3(0.17, 0.004, 0.08), p["pic"])
	kit.box(Vector3(0.05, 0.011, 0.045), Vector3(0.06, 0.004, 0.025), Color(0.5, 0.45, 0.4))
	var b := _collectible_body(_resolve(p), kit, _glow_material(Color.WHITE, Color(1.0, 0.95, 0.8)), 0.22)
	b.rotation.y = hash(p["id"]) % 628 / 100.0
	var c := _add_collectible(b, "postcards", p["id"], "Old Postcard")
	c.reading_title = "Old Postcard: " + String(DiscoveryManager.COLLECTIONS["postcards"]["items"][p["id"]])
	c.reading_text = p["text"]


func _place_stone(s: Dictionary) -> void:
	var kit := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(s["id"])
	kit.blob(Vector3(0, 0.06, 0), Vector3(0.09, 0.06, 0.07), Color(0.55, 0.7, 0.78), rng, 0.2)
	var m := _glow_material(Color.WHITE, Color(0.35, 1.0, 0.9))
	var b := _collectible_body(_resolve(s), kit, m, 0.25)
	var c := _add_collectible(b, "stones", s["id"], "Strange Stone")
	c.night_glow = true


func _static(at: Vector3, kit: MeshKit, node_name: String, mat: Material = null) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = node_name
	b.collision_layer = 1
	add_child(b)
	b.global_position = at
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit()
	if mat:
		mi.material_override = mat
	b.add_child(mi)
	return b


func _box_shape(b: CollisionObject3D, size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = pos
	b.add_child(cs)


func _zone(at: Vector3, radius: float, location_id: String, title: String, subtitle: String, secret := "") -> void:
	var z := Area3D.new()
	z.set_script(ZONE_SCRIPT)
	z.set("location_id", location_id)
	z.set("title", title)
	z.set("subtitle", subtitle)
	z.set("secret_id", secret)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = radius
	cs.shape = sh
	z.add_child(cs)
	add_child(z)
	z.global_position = at
	z.name = "Zone_" + location_id


# --- The Fairy Ring -------------------------------------------------------------

func _build_fairy_ring() -> void:
	var at := FAIRY_RING
	at.y = _ground(at.x, at.z)
	var kit := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	for i in 13:
		var a := TAU * i / 13.0 + rng.randf_range(-0.1, 0.1)
		var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(2.8, 3.2)
		var h := rng.randf_range(0.12, 0.26)
		kit.cylinder(p, 0.03, 0.025, h, 5, Color(0.92, 0.9, 0.82))
		kit.blob(p + Vector3(0, h, 0), Vector3(0.1, 0.05, 0.1) * rng.randf_range(0.8, 1.3), Color(0.95, 0.85, 0.65), rng, 0.08)
	_mush_mat = _glow_material(Color.WHITE, Color(0.55, 1.0, 0.85))
	_mush_mat.emission_energy_multiplier = 0.0
	var mi := MeshInstance3D.new()
	mi.name = "FairyRing"
	mi.mesh = kit.commit()
	mi.material_override = _mush_mat
	add_child(mi)
	mi.global_position = at
	_zone(at, 10.0, "fairy_ring", "The Fairy Ring", "the mushrooms are listening")
	var trig := Area3D.new()
	trig.name = "FairyCenter"
	trig.collision_layer = 16
	trig.collision_mask = 2
	trig.monitorable = false
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.6
	cs.shape = sh
	trig.add_child(cs)
	add_child(trig)
	trig.global_position = at + Vector3(0, 0.8, 0)
	trig.body_entered.connect(func(body: Node3D) -> void:
		if body.is_in_group("player"):
			step_into_ring())


## At night the ring takes an hour from you. Everyone knows that.
func step_into_ring() -> void:
	if not TimeManager.is_between(21.0, 4.0) or fairy_night == TimeManager.day:
		return
	fairy_night = TimeManager.day
	SoundBank.play("chime", null, -4.0, 0.7)
	EventBus.fade_transition.emit(func() -> void:
		TimeManager.advance(60.0)
		DiscoveryManager.find_secret("fairy_ring")
		EventBus.notify.emit("You blink. The moon has moved. Where did that hour go?"))


# --- R.'s Lookout -----------------------------------------------------------------

func _build_lookout() -> void:
	var at := LOOKOUT
	at.y = _ground(at.x, at.z)
	var wood := Color(0.55, 0.4, 0.27)
	var kit := MeshKit.new()
	kit.box(Vector3(0, 0.06, 0), Vector3(4.0, 0.12, 4.0), wood)
	for i in 5:
		kit.box(Vector3(-1.6 + i * 0.8, 0.125, 0), Vector3(0.04, 0.01, 4.0), wood.darkened(0.25))
	var deck := _static(at, kit, "LookoutDeck")
	_box_shape(deck, Vector3(4.0, 0.12, 4.0), Vector3(0, 0.06, 0))
	# The telescope, on its tripod, pointed north-east and up.
	var tk := MeshKit.new()
	var brass := Color(0.78, 0.62, 0.3)
	for i in 3:
		var a := TAU * i / 3.0
		tk.cylinder(Vector3(cos(a) * 0.35, 0.12, sin(a) * 0.35), 0.025, 0.02, 1.25, 4, Color(0.3, 0.22, 0.15), Basis(Vector3(sin(a), 0, -cos(a)), 0.28))
	var aim := Basis(Vector3.UP, deg_to_rad(-135.0)) * Basis(Vector3.RIGHT, -1.05)
	tk.box(Vector3(0, 1.32, 0), Vector3(0.16, 0.16, 0.16), Color(0.3, 0.22, 0.15))
	tk.cylinder(Vector3(0, 1.4, 0) + aim * Vector3(0, -0.55, 0), 0.1, 0.14, 1.5, 10, brass, aim)
	tk.cylinder(Vector3(0, 1.4, 0) + aim * Vector3(0, 0.9, 0), 0.155, 0.155, 0.08, 10, brass.darkened(0.3), aim)
	tk.cylinder(Vector3(0, 1.4, 0) + aim * Vector3(0, -0.7, 0), 0.04, 0.04, 0.16, 6, Color(0.2, 0.2, 0.2), aim)
	var scope := _static(at + Vector3(0.8, 0.12, -1.0), tk, "Telescope")
	_box_shape(scope, Vector3(0.6, 1.8, 0.6), Vector3(0, 0.9, 0))
	var it := Interactable.new()
	it.display_name = "Telescope"
	it.action_text = "Look through the"
	scope.add_child(it)
	it.interacted.connect(func(_by: Node) -> void: use_telescope())
	var bench := BENCH.instantiate() as Node3D
	add_child(bench)
	bench.global_position = at + Vector3(-0.9, 0.12, 1.1)
	bench.rotation.y = deg_to_rad(-135.0)
	var signpost := SIGN.instantiate()
	signpost.set("label_text", "R.'s Lookout")
	signpost.set("title", "A hand-painted sign")
	signpost.set("text", "R.'S LOOKOUT\nPrivate observatory (sort of).\n\nPlease do not adjust the telescope. It is pointed exactly where it needs to be.\n\nBring the blue stones. You'll see.\n- R.")
	add_child(signpost)
	(signpost as Node3D).global_position = Vector3(at.x - 2.6, _ground(at.x - 2.6, at.z + 2.4), at.z + 2.4)
	_zone(at + Vector3(0, 1, 0), 8.0, "rs_lookout", "R.'s Lookout", "someone watched the sky from here", "observatory")


## Look through R.'s telescope. With the beacon lit and all five stones, it
## shows you where the answer came down.
func use_telescope() -> void:
	if _viewing:
		return
	if not TimeManager.is_night():
		EventBus.notify.emit("You can see the whole valley from here: the farm, the town, the lake. The telescope is aimed at an empty patch of sky to the north-east. Come back after dark.")
		return
	var stones := DiscoveryManager.collected_count("stones")
	var beacon := DiscoveryManager.has_secret("beacon")
	var reveal := beacon and stones >= 5 and not revealed
	var target := Vector3(LANDING.x, 70.0, LANDING.z)
	await _sky_view(target, reveal, beacon)
	var text := ""
	if revealed and not reveal:
		text = "The light is still there, hanging over the scorched clearing in the north-east woods. Waiting for you."
	elif reveal:
		text = "The light hangs over the north-east woods. The stones in your pocket grow warm and start to hum, all five together.\n\nThe light answers: it blinks, slowly, and a thin beam drops from it, down into the trees. To a clearing, burned black a long time ago.\n\nWhatever answered the beacon came down there."
	elif not beacon:
		text = "Stars. So many stars. And one empty patch of sky, exactly where the telescope is pointing, as if something ought to be there and isn't. Not yet."
	else:
		text = "There it is: a soft light, hanging motionless over the north-east woods. The strange stones in your pocket hum faintly. You have %d of 5.\n\nIt feels like it's waiting for the rest of them." % stones
	EventBus.show_reading.emit("Through the telescope", text)
	if reveal:
		revealed = true
		DiscoveryManager.discover_location("landing_seen", "Something Landed", "look for the beam in the north-east woods")


func _sky_view(target: Vector3, reveal: bool, beacon: bool) -> void:
	_viewing = true
	EventBus.input_locked = true
	var player := get_tree().get_first_node_in_group("player") as Player
	var cam := Camera3D.new()
	cam.far = 1200.0
	cam.fov = 28.0
	add_child(cam)
	var eye := LOOKOUT
	eye.y = _ground(eye.x, eye.z) + 1.6
	cam.global_position = eye
	cam.look_at(target)
	cam.make_current()
	var orb: MeshInstance3D = null
	if beacon:
		orb = MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 2.0
		s.height = 4.0
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.7, 1.0, 0.95)
		s.material = m
		orb.mesh = s
		add_child(orb)
		orb.global_position = target
	SoundBank.play("swell", null, -10.0, 1.2)
	await get_tree().create_timer(2.5).timeout
	if reveal:
		revealed = true  # the beam appears
		_beam.visible = true
		SoundBank.play("bell", null, -6.0, 1.6)
		await get_tree().create_timer(2.0).timeout
	if orb:
		orb.queue_free()
	cam.queue_free()
	if player:
		player.camera_rig.camera.make_current()
	EventBus.input_locked = false
	_viewing = false


# --- The scorched clearing / landing site --------------------------------------------

func _build_landing_site() -> void:
	var at := LANDING
	at.y = _ground(at.x, at.z)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var kit := MeshKit.new()
	kit.cylinder(Vector3(0, -0.02, 0), 7.5, 7.0, 0.07, 18, Color(0.17, 0.15, 0.13))
	kit.cylinder(Vector3(0, 0.0, 0), 3.5, 3.2, 0.08, 14, Color(0.1, 0.09, 0.09))
	for i in 11:
		var a := TAU * i / 11.0 + rng.randf_range(-0.15, 0.15)
		var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(7.2, 8.2)
		kit.box(p + Vector3(0, 0.25, 0), Vector3(rng.randf_range(0.6, 1.2), rng.randf_range(0.4, 0.9), rng.randf_range(0.5, 1.0)), Color(0.38, 0.35, 0.33), Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.5))
	for i in 5:
		var a2 := rng.randf() * TAU
		var p2 := Vector3(cos(a2), 0, sin(a2)) * rng.randf_range(9.0, 11.0)
		kit.cylinder(p2, 0.3, 0.22, rng.randf_range(0.6, 1.6), 6, Color(0.12, 0.1, 0.09))
	var ground := _static(at, kit, "ScorchedClearing")
	# The pod.
	var pk := MeshKit.new()
	pk.blob(Vector3(0, 0.55, 0), Vector3(0.85, 1.25, 0.85), Color(0.78, 0.82, 0.86), rng, 0.02, true)
	var pod := _static(at + Vector3(0.4, -0.1, -0.3), pk, "Pod")
	pod.rotation = Vector3(0.25, 0.6, 0.15)
	_box_shape(pod, Vector3(1.6, 2.0, 1.6), Vector3(0, 0.6, 0))
	var sk := MeshKit.new()
	sk.cylinder(Vector3(0, 0.95, 0), 0.82, 0.82, 0.05, 16, Color(0.3, 0.9, 0.85))
	_pod_mat = _glow_material(Color.WHITE, Color(0.35, 1.0, 0.9))
	_pod_mat.emission_energy_multiplier = 0.0
	var seam := MeshInstance3D.new()
	seam.mesh = sk.commit()
	seam.material_override = _pod_mat
	pod.add_child(seam)
	var it := Interactable.new()
	it.display_name = "Strange Pod"
	it.action_text = "Touch the"
	pod.add_child(it)
	it.interacted.connect(func(_by: Node) -> void: touch_pod())
	# The beam from the sky, once the telescope has shown you.
	_beam = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.2
	cyl.bottom_radius = 0.4
	cyl.height = 200.0
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.albedo_color = Color(0.5, 1.0, 0.95, 0.35)
	cyl.material = bm
	_beam.mesh = cyl
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	_beam.global_position = at + Vector3(0, 100.0, 0)
	_beam.visible = false
	# Discovery: what you call the place depends on what you know.
	var z := Area3D.new()
	z.collision_layer = 16
	z.collision_mask = 2
	z.monitorable = false
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 12.0
	cs.shape = sh
	z.add_child(cs)
	add_child(z)
	z.global_position = at
	z.body_entered.connect(func(body: Node3D) -> void:
		if not body.is_in_group("player"):
			return
		if revealed:
			DiscoveryManager.discover_location("landing_site", "The Landing Site", "whatever answered came down here")
		else:
			DiscoveryManager.discover_location("scorched_clearing", "Scorched Clearing", "something burned here, a long time ago"))


func touch_pod() -> void:
	if pod_open:
		EventBus.notify.emit("The pod hums, warm as a cat in the sun. It's empty now, except for a faint smell of rain.")
		return
	if not revealed:
		EventBus.notify.emit("A smooth, egg-shaped thing, half buried in the ash. It's cold, and your hand slides off it as if it isn't quite there.")
		return
	pod_open = true
	SoundBank.play("bell", global_position, -2.0, 1.2)
	EventBus.show_reading.emit("Inside the pod", POD_LETTER)
	DiscoveryManager.find_secret("landing")
	DiscoveryManager.discover_location("landing_site", "The Landing Site", "whatever answered came down here")
	get_tree().create_timer(1.0).timeout.connect(func() -> void:
		EventBus.big_title.emit("Chapter Two: Return Address", "to be continued..."))
