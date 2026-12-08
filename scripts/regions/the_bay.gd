class_name TheBay
extends Node3D
## Brindle Cove's bay, opened up once Fernhollow is Thriving:
##   - the old boatshed by the beach, where Silas Penhallow comes home and sells
##     you a rowboat (moored at the end of the jetty)
##   - Gull Rock, a little island out in the bay, with Agnes Strand's hidden
##     workshop: where the lighthouse lamp was really built

const NPC_SCENE := preload("res://scenes/npc/npc.tscn")
const NOTE := preload("res://scenes/props/note.tscn")
const BED := preload("res://scenes/props/bed.tscn")
const TABLE := preload("res://scenes/props/table.tscn")
const ZONE_SCRIPT := preload("res://scripts/world/discovery_zone.gd")

const SHED_POS := Vector2(322, 36)
const BOAT_HOME := Vector2(350.5, 13.0)
const ISLAND := Vector3(378, 0, -28)  # out in the bay, inside the cove's valley (mountains rise past x=390)
const BOAT_PRICE := 90
## Agnes's three low walls: [centre, size] in the workshop's space.
const WORKSHOP_WALLS := [[Vector3(0, 0.55, -2.0), Vector3(4.2, 1.1, 0.3)], [Vector3(-2.0, 0.45, 0), Vector3(0.3, 0.9, 4.0)], [Vector3(2.0, 0.35, 0.8), Vector3(0.3, 0.7, 2.4)]]

var shed: Building
var silas: NPC
var boat: Rowboat
var _world: Node
var _terrain: Terrain


func _y(x: float, z: float) -> float:
	return _terrain.sample_height(x, z)


func build(world: Node) -> void:
	_world = world
	_terrain = world.get_node("Terrain") as Terrain
	var root := Node3D.new()
	root.name = "TheBay"
	world.get_node("Locations").add_child(root)
	_build_shed(root)
	_build_island(root)
	boat = Rowboat.new()
	boat.name = "Rowboat"
	root.add_child(boat)
	boat.place(BOAT_HOME, -PI * 0.5)
	Story.stage_changed.connect(func(_s: int) -> void: sync(true))


# --- The boatshed and Silas -------------------------------------------------------

func _build_shed(root: Node3D) -> void:
	shed = Building.new()
	shed.name = "Boatshed"
	shed.size = Vector3(7, 3.4, 6)
	shed.wall_color = Color(0.45, 0.55, 0.6)
	shed.roof_color = Color(0.3, 0.3, 0.32)
	shed.door_color = Color(0.7, 0.35, 0.2)
	shed.abandoned = true
	shed.chimney = false
	shed.sign_text = "BOATS"
	shed.door_locked = true
	shed.locked_message = "PENHALLOW & SON, BOATBUILDERS. The paint is peeling. Through a crack: an upturned hull, a lot of dust, and a calendar from 2004."
	root.add_child(shed)
	shed.global_position = Vector3(SHED_POS.x, _y(SHED_POS.x, SHED_POS.y), SHED_POS.y)
	shed.rotation.y = PI * 0.5  # door faces the sea
	var bed := BED.instantiate() as Node3D
	shed.add_child(bed)
	bed.position = Vector3(-2.4, 0.2, -1.4)
	bed.rotation.y = PI * 0.5
	var bench := TABLE.instantiate() as Node3D
	shed.add_child(bench)
	bench.position = Vector3(1.8, 0.2, -1.8)
	var work := POI.new()
	work.kind = "work_boatshed"
	work.area = "cove"
	shed.add_child(work)
	work.position = Vector3(1.8, 0.2, -0.8)
	work.rotation.y = PI
	# An upturned hull on trestles inside.
	var kit := MeshKit.new()
	kit.box(Vector3(-0.2, 0.9, 0.6), Vector3(1.4, 0.5, 3.4), Color(0.4, 0.55, 0.7), Basis(Vector3.UP, 0.1))
	kit.box(Vector3(-0.2, 0.4, -0.6), Vector3(1.8, 0.5, 0.15), Color(0.5, 0.38, 0.25))
	kit.box(Vector3(-0.2, 0.4, 1.8), Vector3(1.8, 0.5, 0.15), Color(0.5, 0.38, 0.25))
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit()
	shed.add_child(mi)
	# The FOR SALE board by the door, where you buy the rowboat.
	var board := StaticBody3D.new()
	board.name = "BoatSign"
	root.add_child(board)
	var at := shed.get_door_outside() + shed.global_basis.x.normalized() * 2.2
	board.global_position = Vector3(at.x, _y(at.x, at.z), at.z)
	board.rotation.y = shed.rotation.y
	var bk := MeshKit.new()
	bk.box(Vector3(0, 0.6, 0), Vector3(0.1, 1.2, 0.1), Color(0.45, 0.32, 0.2))
	bk.box(Vector3(0, 1.25, 0), Vector3(1.0, 0.6, 0.06), Color(0.95, 0.92, 0.85))
	var bmi := MeshInstance3D.new()
	bmi.mesh = bk.commit()
	board.add_child(bmi)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.0, 1.6, 0.3)
	cs.shape = bx
	cs.position.y = 0.8
	board.add_child(cs)
	var ci := CallbackInteract.new()
	ci.name = "Interact"
	ci.display_name = "Boat Sign"
	ci.prompt_fn = func() -> String:
		if not Story.flags.has("silas_home"):
			return ""
		return "Buy the rowboat (%d coins)" % BOAT_PRICE if not Story.flags.has("boat_owned") else ""
	ci.use_fn = func(_by: Node) -> void: buy_boat()
	board.add_child(ci)
	silas = NPC_SCENE.instantiate() as NPC
	silas.name = "Silas"
	silas.profile = load("res://data/npcs/silas.tres") as NPCProfile
	_world.get_node("Villagers").add_child(silas)
	silas.global_position = shed.get_door_outside()


func buy_boat() -> bool:
	if Story.flags.has("boat_owned"):
		return false
	if not Progress.spend(BOAT_PRICE):
		EventBus.notify.emit("The rowboat is %d coins. Silas doesn't do credit. Silas barely does conversation." % BOAT_PRICE)
		return false
	Story.flags["boat_owned"] = true
	boat.set_owned(true)
	boat.remember()
	EventBus.achievement.emit("A Boat of Your Own", "She's moored at the end of the jetty", "achievement")
	EventBus.notify.emit("Get in with E. W/S to row, A/D to turn, Space to step ashore. Silas says: 'Bring her back in one piece. Or two, I can fix two.'")
	Story.changed.emit()
	return true


## Called after loading and when the town's spirit rises: Silas comes home at Thriving.
func sync(announce := false) -> void:
	boat.visible = Story.stage() >= 3 or Story.flags.has("silas_home")
	boat.set_owned(Story.flags.has("boat_owned"))
	if not Story.boat.is_empty() and not boat.is_rowing(get_tree().get_first_node_in_group("player")):
		var p: Array = Story.boat["pos"]
		boat.place(Vector2(float(p[0]), float(p[1])), float(Story.boat["rot"]))
	if Story.stage() >= 3 and not Story.flags.has("silas_home"):
		Story.flags["silas_home"] = true
		if announce:
			EventBus.big_title.emit("Penhallow & Son", "the boatshed in Brindle Cove has its doors open again")
			EventBus.notify.emit("Word from over the pass: Nell's cousin Silas has sailed home and reopened the old boatshed.")
	if Story.flags.has("silas_home"):
		if shed.abandoned:
			shed.abandoned = false
			shed.door_locked = false
			shed.sign_text = "PENHALLOW & SON"
			await get_tree().process_frame
			if shed.get_door():
				shed.get_door().locked = false
		if not silas.active:
			silas.set_active(true)
			var m := _world.get_node_or_null("NPCManager") as NPCManager
			if silas.brain and m and m.ready_done:
				silas.brain.replan(true)
	else:
		silas.set_active(false)


# --- Gull Rock and Agnes's workshop ------------------------------------------------

func _build_island(root: Node3D) -> void:
	var island := StaticBody3D.new()
	island.name = "GullRock"
	root.add_child(island)
	island.global_position = ISLAND
	var rng := RandomNumberGenerator.new()
	rng.seed = 1958
	var kit := MeshKit.new()
	kit.blob(Vector3(0, -1.2, 0), Vector3(13.0, 2.7, 10.5), Color(0.86, 0.78, 0.58), rng, 0.05)   # sand: a wide beach all round
	kit.blob(Vector3(-1.0, -0.9, 0.5), Vector3(9.5, 3.0, 7.5), Color(0.4, 0.58, 0.3), rng, 0.1)  # grass
	kit.blob(Vector3(6.5, 0.4, -4.0), Vector3(2.6, 2.4, 2.2), Color(0.55, 0.55, 0.52), rng, 0.25)  # rocks
	kit.blob(Vector3(-7.0, 0.0, 4.5), Vector3(2.0, 1.6, 1.8), Color(0.5, 0.5, 0.48), rng, 0.25)
	for p: Vector3 in [Vector3(4.6, 1.2, 3.2), Vector3(5.2, 1.0, -0.8), Vector3(-6.2, 1.0, -2.8), Vector3(2.4, 1.4, 4.6)]:  # a few wind-bent pines, clear of the workshop
		kit.cylinder(p - Vector3(0, 0.9, 0), 0.18, 0.12, 2.3, 6, Color(0.42, 0.29, 0.19))  # (rooted below the surface)
		kit.cylinder(p + Vector3(0, 1.0, 0), 1.2, 0.0, 2.2, 7, Color(0.22, 0.42, 0.27), Basis(Vector3.FORWARD, 0.15))
	var mesh := kit.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	island.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	island.add_child(cs)
	# Agnes's workshop: four low stone walls, no roof, a bench of brass parts, a telescope pointing straight up.
	var shop := StaticBody3D.new()
	shop.name = "Workshop"
	island.add_child(shop)
	shop.position = Vector3(-1.5, 1.55, 0.0)
	var w := MeshKit.new()
	var stone := Color(0.62, 0.6, 0.55)
	# Each wall carries on 1.2 m down into the rock (a footing), so it never hangs over a dip in the island.
	const SINK := 1.2
	for wall in WORKSHOP_WALLS:
		w.box(wall[0] - Vector3(0, SINK * 0.5, 0), wall[1] + Vector3(0, SINK, 0), stone)
	w.box(Vector3(-0.6, 0.45, -1.3), Vector3(1.8, 0.08, 0.7), Color(0.5, 0.36, 0.24))  # workbench
	for x in [-1.4, 0.2]:
		w.box(Vector3(x, 0.22 - SINK * 0.5, -1.3), Vector3(0.08, 0.44 + SINK, 0.6), Color(0.5, 0.36, 0.24))
	for k in 5:  # brass lamp parts
		w.cylinder(Vector3(-1.2 + k * 0.28, 0.5, -1.3), 0.07, 0.05, 0.12, 8, Color(0.85, 0.65, 0.25))
	w.cylinder(Vector3(1.0, -SINK, -0.8), 0.05, 0.05, 1.0 + SINK, 5, Color(0.3, 0.3, 0.32))  # tripod
	w.cylinder(Vector3(1.0, 1.0, -0.8), 0.1, 0.07, 1.2, 8, Color(0.75, 0.6, 0.3), Basis(Vector3.RIGHT, 0.1))  # telescope, pointing up
	var wmi := MeshInstance3D.new()
	wmi.mesh = w.commit()
	shop.add_child(wmi)
	for wall in WORKSHOP_WALLS:
		var wc := CollisionShape3D.new()
		var wb := BoxShape3D.new()
		wb.size = wall[1]
		wc.shape = wb
		wc.position = wall[0]
		shop.add_child(wc)
	var bench_top := CollisionShape3D.new()  # the workbench is solid, so the notebook rests on it
	var bt := BoxShape3D.new()
	bt.size = Vector3(1.8, 0.08, 0.7)
	bench_top.shape = bt
	bench_top.position = Vector3(-0.6, 0.45, -1.3)
	shop.add_child(bench_top)
	var note := NOTE.instantiate() as Node3D
	shop.add_child(note)
	note.position = Vector3(-0.2, 0.5, -1.2)
	var r := note.get_node("Readable") as Readable
	r.display_name = "Agnes's Notebook"
	r.title = "A notebook, swollen with sea air"
	r.text = "AGNES STRAND - WORKSHOP, GULL ROCK. 1958.\n\nThey came down over the water last night. Eleven of them, and one closer than the rest. It did not speak. It drew. In the sand, very carefully: a lamp, and a lens shaped like a key with a hole through the middle. Then it waited, the way you wait for someone to finish their tea.\n\nI have built it. It does not turn out to sea. It turns UP. It is not for ships. It is for them - so they know where the kind people live.\n\nI am not telling the council. I am not telling anyone. If my grandson ever finds this: Wendell, love, keep the light on. They are polite, and they remember."
	r.secret_id = "agnes_workshop"
	var z := Area3D.new()
	z.set_script(ZONE_SCRIPT)
	z.set("location_id", "gull_rock")
	z.set("title", "Gull Rock")
	z.set("subtitle", "where the gulls can't get at it")
	var zc := CollisionShape3D.new()
	var zs := SphereShape3D.new()
	zs.radius = 11.0
	zc.shape = zs
	z.add_child(zc)
	island.add_child(z)
