class_name BrindleCove
extends Node
## Builds Brindle Cove, the seaside village over the eastern pass: houses,
## the Salty Kipper fish shop, the lighthouse, a jetty, boats, benches, the
## three villagers, the places they go, and walking routes along the roads.
##
## Everything is made in code from the lists below, so moving a house is just
## changing a number. Runs once, before nature is scattered (so no trees grow
## through the houses) and before the villager manager starts.

const BENCH := preload("res://scenes/props/bench.tscn")
const LAMP := preload("res://scenes/props/lamp_post.tscn")
const SIGN := preload("res://scenes/props/sign_post.tscn")
const DOCK := preload("res://scenes/props/dock.tscn")
const BED := preload("res://scenes/props/bed.tscn")
const TABLE := preload("res://scenes/props/table.tscn")
const ARMCHAIR := preload("res://scenes/props/armchair.tscn")
const SHELF := preload("res://scenes/props/shelf.tscn")
const COUNTER := preload("res://scenes/props/shop_counter.tscn")
const BARREL := preload("res://scenes/props/barrel.tscn")
const BUS_STOP := preload("res://scenes/props/bus_stop.tscn")
const NPC_SCENE := preload("res://scenes/npc/npc.tscn")
const ZONE_SCRIPT := preload("res://scripts/world/discovery_zone.gd")

const CENTER := Vector3(300, 0, 5)
const LIGHTHOUSE := Vector3(356, 0, -66)
const BUS_STOP_POS := Vector3(232, 0, 25)

## name, position (x, z), rotation (degrees), size, wall colour, settings
const HOUSES := [
	["CoveHarbourHouse", Vector2(284, -2), 0.0, Vector3(8, 3.2, 6), Color(0.88, 0.9, 0.92), {"sign_text": "HARBOUR MASTER", "roof_color": Color(0.2, 0.3, 0.45)}],
	["SaltyKipper", Vector2(306, -1), 0.0, Vector3(7, 3, 6), Color(0.62, 0.78, 0.85), {"sign_text": "THE SALTY KIPPER", "door_locked": false, "open_hour": 9.0, "close_hour": 17.0, "closed_message": "Closed. A sign: GONE HOME. BACK AT NINE. NO, THE FISH ARE NOT FRESHER AT NIGHT.", "roof_color": Color(0.85, 0.85, 0.8)}],
	["NellCottage", Vector2(283, 22), 180.0, Vector3(6, 2.8, 5), Color(0.96, 0.9, 0.78), {"roof_color": Color(0.55, 0.3, 0.25)}],
	["SeaviewCottage", Vector2(308, 22), 180.0, Vector3(6, 2.8, 5), Color(0.98, 0.95, 0.88), {"sign_text": "FOR SALE", "roof_color": Color(0.3, 0.45, 0.55), "locked_message": "Locked. A note on the door: 'Viewings by appointment. Ask at either shop.'"}],
	["KeeperHouse", Vector2(343, -55), -45.0, Vector3(6, 2.8, 5), Color(0.92, 0.92, 0.9), {"roof_color": Color(0.6, 0.15, 0.15)}],
]

## Furniture inside houses: house, scene, local position, rotation (degrees)
const FURNITURE := [
	["CoveHarbourHouse", "bed", Vector3(-2.6, 0.2, -1.6), 90.0], ["CoveHarbourHouse", "table", Vector3(2.0, 0.2, -1.3), 0.0],
	["CoveHarbourHouse", "armchair", Vector3(2.4, 0.2, 1.2), 180.0],
	["NellCottage", "bed", Vector3(-1.7, 0.2, -1.2), 90.0], ["NellCottage", "armchair", Vector3(1.8, 0.2, -1.2), 0.0],
	["KeeperHouse", "bed", Vector3(-1.7, 0.2, -1.2), 90.0], ["KeeperHouse", "table", Vector3(1.7, 0.2, -1.2), 0.0],
	["KeeperHouse", "armchair", Vector3(1.6, 0.2, 1.0), 180.0],
	["SaltyKipper", "counter", Vector3(-0.8, 0.2, -1.0), 0.0], ["SaltyKipper", "shelf", Vector3(0.0, 0.2, -2.6), 0.0],
	["SeaviewCottage", "bed", Vector3(-1.7, 0.2, -1.2), 90.0],
]

const VILLAGERS := [
	["Ada", "res://data/npcs/ada.tres", Vector3(320, 2.5, 6)],
	["Nell", "res://data/npcs/nell.tres", Vector3(300, 2.5, 4)],
	["Wendell", "res://data/npcs/wendell.tres", Vector3(338, 6, -50)],
]

var root: Node3D
var _world: Node
var _terrain: Terrain
var _boats: Array[Node3D] = []
var _beam: Node3D
var _lamp_mat: StandardMaterial3D
var _time := 0.0


func build(world: Node) -> void:
	_world = world
	_terrain = world.get_node("Terrain") as Terrain
	root = Node3D.new()
	root.name = "BrindleCove"
	world.get_node("Locations").add_child(root)
	for h in HOUSES:
		_house(h)
	for f in FURNITURE:
		_furniture(f)
	_lighthouse()
	_jetty_and_boats()
	_street_props()
	_places()
	_villagers()
	_waypoints()
	_zones()


func _y(x: float, z: float) -> float:
	return _terrain.sample_height(x, z)


func _at(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, _y(x, z) + lift, z)


# --- Buildings ----------------------------------------------------------------------

func _house(h: Array) -> void:
	var b := Building.new()
	b.name = h[0]
	var p: Vector2 = h[1]
	b.size = h[3]
	b.wall_color = h[4]
	for k in (h[5] as Dictionary):
		b.set(k, h[5][k])
	root.add_child(b)
	b.global_position = Vector3(p.x, _y(p.x, p.y), p.y)
	b.rotation.y = deg_to_rad(h[2])


func _furniture(f: Array) -> void:
	var house := root.get_node(String(f[0])) as Node3D
	var scene: PackedScene = {"bed": BED, "table": TABLE, "armchair": ARMCHAIR, "shelf": SHELF, "counter": COUNTER}[f[1]]
	var n := scene.instantiate() as Node3D
	n.position = f[2]
	n.rotation.y = deg_to_rad(f[3])
	house.add_child(n)
	if f[1] == "counter":
		n.name = "Counter"


func _lighthouse() -> void:
	var base := _at(LIGHTHOUSE.x, LIGHTHOUSE.z)
	var body := StaticBody3D.new()
	body.name = "Lighthouse"
	root.add_child(body)
	body.global_position = base
	var kit := MeshKit.new()
	var white := Color(0.95, 0.95, 0.93)
	var red := Color(0.78, 0.18, 0.16)
	kit.cylinder(Vector3(0, -1.0, 0), 3.0, 3.0, 1.4, 12, Color(0.5, 0.5, 0.48))
	for i in 5:
		kit.cylinder(Vector3(0, 0.4 + i * 3.0, 0), 2.4 - i * 0.22, 2.4 - (i + 1) * 0.22, 3.0, 12, red if i % 2 == 1 else white)
	kit.cylinder(Vector3(0, 15.4, 0), 2.1, 2.1, 0.25, 12, Color(0.25, 0.25, 0.27))
	kit.cylinder(Vector3(0, 17.6, 0), 0.4, 1.7, 1.4, 12, red)
	kit.box(Vector3(0, 1.3, 2.25), Vector3(1.1, 2.0, 0.3), Color(0.35, 0.25, 0.18))
	for i in 8:
		var a := TAU * i / 8.0
		kit.box(Vector3(cos(a) * 1.4, 16.6, sin(a) * 1.4), Vector3(0.1, 2.2, 0.1), Color(0.25, 0.25, 0.27))
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit()
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 2.4
	cyl.height = 18.0
	cs.shape = cyl
	cs.position.y = 9.0
	body.add_child(cs)
	# The lamp: glows at night and sweeps a beam round (and, Wendell insists, up).
	_lamp_mat = StandardMaterial3D.new()
	_lamp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lamp_mat.albedo_color = Color(1.0, 0.95, 0.75)
	var lamp := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.8
	s.height = 1.6
	s.material = _lamp_mat
	lamp.mesh = s
	lamp.position.y = 16.6
	body.add_child(lamp)
	_beam = Node3D.new()
	_beam.position.y = 16.6
	body.add_child(_beam)
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.5
	cm.bottom_radius = 5.0
	cm.height = 60.0
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.albedo_color = Color(1.0, 0.95, 0.7, 0.07)
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	cm.material = bm
	cone.mesh = cm
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cone.rotation.z = PI / 2
	cone.position.x = 30.0
	_beam.add_child(cone)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.92, 0.7)
	light.light_energy = 2.0
	light.omni_range = 20.0
	light.position.y = 16.6
	light.name = "LampLight"
	body.add_child(light)
	var door := Interactable.new()
	door.display_name = "Lighthouse Door"
	door.action_text = "Try the"
	body.add_child(door)
	door.interacted.connect(func(_by: Node) -> void:
		EventBus.notify.emit("Locked. Painted on the door, very small: KEEPER ONLY. THE LAMP IS NOT FOR SHIPS."))


func _jetty_and_boats() -> void:
	for i in 3:
		var d := DOCK.instantiate() as Node3D
		root.add_child(d)
		d.global_position = Vector3(324 + i * 9.5, 1.0, 10)
		d.rotation.y = -PI / 2
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for spot in [Vector3(344, 0, 20), Vector3(347, 0, -1), Vector3(366, 0, 28), Vector3(372, 0, -18)]:
		var kit := MeshKit.new()
		var hull: Color = [Color(0.25, 0.4, 0.6), Color(0.75, 0.3, 0.2), Color(0.95, 0.9, 0.8), Color(0.3, 0.5, 0.35)][rng.randi() % 4]
		kit.box(Vector3(0, 0.2, 0), Vector3(1.6, 0.6, 4.0), hull)
		kit.box(Vector3(0, 0.25, -2.25), Vector3(1.0, 0.55, 0.6), hull)
		kit.box(Vector3(0, 0.3, -2.65), Vector3(0.45, 0.45, 0.35), hull)
		kit.box(Vector3(0, 0.52, 0), Vector3(1.4, 0.06, 3.6), Color(0.55, 0.4, 0.27))
		kit.box(Vector3(0, 0.62, 0.6), Vector3(1.4, 0.12, 0.3), Color(0.5, 0.36, 0.24))
		if rng.randf() < 0.5:
			kit.cylinder(Vector3(0, 0.55, -0.6), 0.05, 0.04, 3.5, 5, Color(0.5, 0.38, 0.26))
		var mi := MeshInstance3D.new()
		mi.mesh = kit.commit()
		root.add_child(mi)
		mi.global_position = spot
		mi.rotation.y = rng.randf() * TAU
		mi.set_meta("phase", rng.randf() * TAU)
		_boats.append(mi)


func _street_props() -> void:
	for b in [[Vector3(301, 0, 5.5), 0.0], [Vector3(318, 0, 15), -90.0], [Vector3(290, 0, 15), 180.0], [Vector3(352, 0, -58), 45.0]]:
		var bench := BENCH.instantiate() as Node3D
		root.add_child(bench)
		var p: Vector3 = b[0]
		bench.global_position = _at(p.x, p.z)
		bench.rotation.y = deg_to_rad(b[1])
	for p in [Vector2(290, 6), Vector2(311, 6), Vector2(299, 29), Vector2(321, 13), Vector2(320, -36)]:
		var lamp := LAMP.instantiate() as Node3D
		root.add_child(lamp)
		lamp.global_position = _at(p.x, p.y)
	var welcome := SIGN.instantiate()
	welcome.set("label_text", "Brindle Cove")
	welcome.set("title", "A salt-faded signpost")
	welcome.set("text", "BRINDLE COVE - harbour, fish, lighthouse\nFERNHOLLOW - back over the pass, west\n\nSomeone has added underneath, in neat paint: THE LIGHT IS NOT FOR SHIPS.")
	root.add_child(welcome)
	(welcome as Node3D).global_position = _at(262, 16)
	var shelter := BUS_STOP.instantiate() as Node3D
	root.add_child(shelter)
	shelter.global_position = _at(BUS_STOP_POS.x, BUS_STOP_POS.z + 1.5)
	shelter.rotation.y = PI
	for p in [Vector2(312, 3), Vector2(312.8, 3.6), Vector2(279, 4)]:
		var barrel := BARREL.instantiate() as Node3D
		root.add_child(barrel)
		barrel.global_position = _at(p.x, p.y, 0.6)
	# Lobster pots and nets piled on the quay.
	var kit := MeshKit.new()
	for i in 5:
		var c := Vector3(319 + (i % 3) * 0.9, 0.3 + float(i / 3) * 0.55, -4 + (i % 2) * 0.3)
		kit.box(c, Vector3(0.8, 0.5, 0.6), Color(0.45, 0.35, 0.25))
		kit.box(c + Vector3(0, 0.26, 0), Vector3(0.6, 0.02, 0.4), Color(0.2, 0.3, 0.35))
	var pots := MeshInstance3D.new()
	pots.mesh = kit.commit()
	root.add_child(pots)
	pots.global_position = Vector3(0, _y(320, -4), 0)


## Places the villagers use: work spots, fishing spots, things to look at.
func _places() -> void:
	var specs := [
		["work_fishshop", "SaltyKipper", Vector3(-0.8, 0.2, -1.8), 180.0],
		["shop", "SaltyKipper", Vector3(1.2, 0.2, 1.0), 0.0],
		["work_harbour", "", Vector3(322, 0, 4), -90.0],
		["work_lighthouse", "", Vector3(LIGHTHOUSE.x - 1.5, 0, LIGHTHOUSE.z + 3.8), 0.0],
		["stargaze", "", Vector3(360, 0, -58), 45.0],
		["fish", "", Vector3(351.5, 1.15, 10.6), -90.0],
		["fish", "", Vector3(351.5, 1.15, 9.4), -90.0],
		["visit", "", Vector3(300, 0, -14), 0.0],
		["visit", "", Vector3(286, 0, 34), 0.0],
		["visit", "", Vector3(326, 0, -18), -90.0],
		["visit", "", Vector3(312, 0, 40), -90.0],
	]
	for s in specs:
		var poi := POI.new()
		poi.kind = s[0]
		poi.area = "cove"
		var pos: Vector3 = s[2]
		if s[1] != "":
			var house := root.get_node(String(s[1])) as Node3D
			house.add_child(poi)
			poi.position = pos
			poi.rotation.y = deg_to_rad(s[3])
		else:
			root.add_child(poi)
			poi.global_position = Vector3(pos.x, pos.y if pos.y > 0.5 else _y(pos.x, pos.z), pos.z)
			poi.rotation.y = deg_to_rad(s[3])


func _villagers() -> void:
	var villagers := _world.get_node("Villagers")
	for v in VILLAGERS:
		var npc := NPC_SCENE.instantiate() as NPC
		npc.name = v[0]
		npc.profile = load(String(v[1])) as NPCProfile
		villagers.add_child(npc)
		npc.global_position = v[2]


## Walking routes: markers every ~14 m along the pass and the cove's lanes,
## which the villager manager links into its route network.
func _waypoints() -> void:
	var manager := _world.get_node("NPCManager")
	var count := 0
	for road in _terrain.roads:
		if road[road.size() - 1].x < 90.0:
			continue  # only the new roads
		for i in range(road.size() - 1):
			var a: Vector2 = road[i]
			var b: Vector2 = road[i + 1]
			var steps := maxi(1, int(a.distance_to(b) / 14.0))
			for k in steps:
				var p := a.lerp(b, float(k) / steps)
				if p.x < 84.0:
					continue  # the farm end already has waypoints
				var m := Marker3D.new()
				m.name = "CoveWP%d" % count
				count += 1
				manager.add_child(m)
				m.global_position = Vector3(p.x, 0, p.y)
	# A few in the village itself, between the houses.
	for p in [Vector2(290, 12), Vector2(306, 12), Vector2(318, 8), Vector2(296, 30), Vector2(300, -14), Vector2(332, -46), Vector2(350, -60)]:
		var m2 := Marker3D.new()
		m2.name = "CoveWP%d" % count
		count += 1
		manager.add_child(m2)
		m2.global_position = Vector3(p.x, 0, p.y)


func _zones() -> void:
	_zone(Vector3(300, 2.5, 8), 32.0, "brindle_cove", "Brindle Cove", "salt, gulls, and a light that isn't for ships", "")
	_zone(_at(135, 28), 14.0, "eastern_pass", "The Eastern Pass", "the road keeps going", "over_the_hills")
	_zone(_at(LIGHTHOUSE.x, LIGHTHOUSE.z), 12.0, "lighthouse", "The Lighthouse", "the lamp turns the wrong way", "")


func _zone(at: Vector3, radius: float, id: String, title: String, subtitle: String, secret: String) -> void:
	var z := Area3D.new()
	z.set_script(ZONE_SCRIPT)
	z.set("location_id", id)
	z.set("title", title)
	z.set("subtitle", subtitle)
	z.set("secret_id", secret)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = radius
	cs.shape = sh
	z.add_child(cs)
	root.add_child(z)
	z.global_position = at


func _process(delta: float) -> void:
	_time += delta
	for b in _boats:
		var ph: float = b.get_meta("phase")
		b.position.y = sin(_time * 1.1 + ph) * 0.12
		b.rotation.z = sin(_time * 0.9 + ph) * 0.05
	var night := TimeManager.should_lights_be_on()
	if _beam:
		_beam.visible = night
		_beam.rotation.y += delta * 0.6
		# Wendell's lamp tilts its beam upwards once the beacon is lit.
		_beam.rotation.z = lerpf(_beam.rotation.z, 0.35 if DiscoveryManager.has_secret("beacon") else 0.0, delta * 0.2)
		var light := root.get_node_or_null("Lighthouse/LampLight") as OmniLight3D
		if light:
			light.visible = night
		_lamp_mat.albedo_color = Color(1.0, 0.95, 0.75) if night else Color(0.75, 0.73, 0.65)
