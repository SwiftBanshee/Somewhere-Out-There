class_name FernhollowExtras
extends Node3D
## Milestone 16 places around Fernhollow, built before the nature scatter so
## trees keep clear of them:
##   - the old Reading Room, which becomes the Fernhollow Museum (town project):
##     collections go on display, visitors leave donations, plaques tell the
##     valley's history, and Theodora Vale moves in as curator
##   - the Signal Hut, a council survey post hidden on the south-west hill
##   - Beryl's Garden, Gerald's late wife's overgrown garden in the western woods

const NOTE := preload("res://scenes/props/note.tscn")
const TABLE := preload("res://scenes/props/table.tscn")
const BED := preload("res://scenes/props/bed.tscn")
const CHAIR := preload("res://scenes/props/chair.tscn")
const BENCH := preload("res://scenes/props/bench.tscn")
const RADIO := preload("res://scenes/props/radio.tscn")
const LOGBOOK := preload("res://scenes/props/logbook.tscn")
const NPC_SCENE := preload("res://scenes/npc/npc.tscn")
const ZONE_SCRIPT := preload("res://scripts/world/discovery_zone.gd")

const MUSEUM_POS := Vector2(-27, -6)
const HUT := Vector2(-40, 95)
const GARDEN := Vector2(-48, 3)

const PLAQUES := [
	[Vector3(-3.0, 0.98, -2.2), "Plaque: The Reading Room", "FERNHOLLOW READING ROOM, 1911 - 1998\n\nBuilt by the valley's farmers 'so that a person might sit somewhere warm and think'. Closed by the district council in 1998, the year after the bank. The books were sent to the city. Nobody asked for them back. Somebody is asking now."],
	[Vector3(0.6, 0.98, -2.6), "Plaque: Hollow Farm", "HOLLOW FARM AND THE HARROWS\n\nFive generations of Harrows farmed the east fields. Old Mrs Harrow, the first, kept a diary in which, between turnip prices, she notes 'the polite lights' each autumn of 1958. The last Harrow left in 2019. The rates were paid every year after that by someone signing only 'R.'"],
	[Vector3(3.0, 0.98, -2.2), "Plaque: The Lamp That Turns Up", "THE BRINDLE COVE LIGHT\n\nBuilt 1958 by Agnes Strand, the keeper's grandmother, from plans 'that came to her'. Every lighthouse in the country turns out to sea. Hers turns, very slowly, towards the sky. The council once sent an engineer to fix it. He went home and became a poet."],
]

var museum: Building
var teddy: NPC
var _world: Node
var _terrain: Terrain
var _exhibits: Node3D


func _y(x: float, z: float) -> float:
	return _terrain.sample_height(x, z)


func build(world: Node) -> void:
	_world = world
	_terrain = world.get_node("Terrain") as Terrain
	_build_museum()
	_build_bakery()
	_build_signal_hut()
	_build_garden()
	Story.stage_changed.connect(func(_s: int) -> void: sync_bakery(true))


# --- The bakery (Rowan moves in once the town is Waking) ------------------------------

const BAKERY_POS := Vector2(29, 27)
const SHOP_COUNTER := preload("res://scenes/props/shop_counter.tscn")
const SHELF := preload("res://scenes/props/shelf.tscn")
var bakery: Building
var rowan: NPC


func _build_bakery() -> void:
	bakery = Building.new()
	bakery.name = "Bakery"
	bakery.size = Vector3(7, 3.2, 6)
	bakery.wall_color = Color(0.95, 0.86, 0.72)
	bakery.roof_color = Color(0.55, 0.28, 0.2)
	bakery.door_color = Color(0.3, 0.45, 0.35)
	bakery.abandoned = true
	bakery.sign_text = "TO LET"
	bakery.door_locked = true
	bakery.locked_message = "An empty shop. A faded card in the window: TO LET - ENQUIRE AT THE POST OFFICE. (Maybe someone will want it, if the town looks alive enough.)"
	_world.get_node("Locations/Fernhollow").add_child(bakery)
	bakery.global_position = Vector3(BAKERY_POS.x, _y(BAKERY_POS.x, BAKERY_POS.y), BAKERY_POS.y)
	bakery.rotation.y = PI  # door faces the street
	var counter := SHOP_COUNTER.instantiate() as Node3D
	counter.name = "Counter"
	bakery.add_child(counter)
	counter.position = Vector3(0.6, 0.2, -0.6)
	var shelf := SHELF.instantiate() as Node3D
	bakery.add_child(shelf)
	shelf.position = Vector3(0.6, 0.2, -2.6)
	var bed := BED.instantiate() as Node3D
	bakery.add_child(bed)
	bed.position = Vector3(-2.4, 0.2, -1.4)
	bed.rotation.y = PI * 0.5
	var work := POI.new()
	work.kind = "work_bakery"
	bakery.add_child(work)
	work.position = Vector3(0.6, 0.2, -1.5)
	work.rotation.y = PI
	# Loaves on the counter, once it's open.
	var loaves := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for k in 7:
		loaves.blob(Vector3(-0.2 + (k % 4) * 0.32, 1.22, -0.75 + (k / 4) * 0.25), Vector3(0.14, 0.08, 0.1), Color(0.78, 0.52, 0.25).darkened(rng.randf() * 0.2), rng, 0.15)
	for k in 6:
		loaves.blob(Vector3(0.0 + (k % 3) * 0.4, 1.35 + (k / 3) * 0.45, -2.55), Vector3(0.15, 0.09, 0.1), Color(0.8, 0.55, 0.28).darkened(rng.randf() * 0.25), rng, 0.15)
	var lm := MeshInstance3D.new()
	lm.name = "Loaves"
	lm.mesh = loaves.commit()
	lm.visible = false
	bakery.add_child(lm)
	# The order board on the counter.
	var ci := CallbackInteract.new()
	ci.name = "OrderBoard"
	ci.display_name = "Order Board"
	ci.prompt_fn = func() -> String:
		return "Read Rowan's order board" if Story.flags.has("bakery_open") else ""
	ci.use_fn = func(_by: Node) -> void:
		EventBus.show_reading.emit("Ashby's Bakery - Today's Order", Story.bakery_text())
	counter.add_child(ci)
	rowan = NPC_SCENE.instantiate() as NPC
	rowan.name = "Rowan"
	rowan.profile = load("res://data/npcs/rowan.tres") as NPCProfile
	_world.get_node("Villagers").add_child(rowan)
	rowan.global_position = bakery.get_door_outside()


## Open the bakery if the town is ready for it. `announce` = it's happening now (not a load).
func sync_bakery(announce := false) -> void:
	if Story.flags.has("bakery_open") or Story.stage() >= 2:
		if not Story.flags.has("bakery_open"):
			Story.flags["bakery_open"] = true
			if announce:
				EventBus.big_title.emit("Ashby's Bakery", "someone new has moved to Fernhollow")
				EventBus.notify.emit("A van full of baking tins pulled up by the old shop on the square. Someone's moving in!")
		_open_bakery()
	elif rowan:
		rowan.set_active(false)


func _open_bakery() -> void:
	if not bakery.abandoned:
		return
	bakery.abandoned = false
	bakery.sign_text = "ASHBY'S BAKERY"
	bakery.door_locked = false
	bakery.open_hour = 6.0
	bakery.close_hour = 16.0
	bakery.closed_message = "ASHBY'S BAKERY - open 6 till 4. Through the window, a lot of flour and a very tired young man asleep on a sack of it."
	(bakery.get_node("Loaves") as Node3D).visible = true
	await get_tree().process_frame
	var d := bakery.get_door()
	if d:
		d.locked = false
		d.set("open_hour", 6.0)
		d.set("close_hour", 16.0)
		d.set("closed_message", bakery.closed_message)
	var shop := POI.new()
	shop.kind = "shop"
	shop.area = "town"
	bakery.add_child(shop)
	shop.position = Vector3(0.6, 0.2, 1.2)
	var m := _world.get_node_or_null("NPCManager") as NPCManager
	if m and m.ready_done:
		m.pois.append(shop)
	if rowan and not rowan.active:
		rowan.set_active(true)
		if rowan.brain and m and m.ready_done:
			rowan.brain.replan(true)


# --- The museum ------------------------------------------------------------------

func _build_museum() -> void:
	museum = Building.new()
	museum.name = "Museum"
	museum.size = Vector3(10, 3.6, 8)
	museum.wall_color = Color(0.86, 0.8, 0.7)
	museum.roof_color = Color(0.32, 0.34, 0.4)
	museum.door_color = Color(0.35, 0.25, 0.4)
	museum.abandoned = true
	museum.chimney = false
	museum.sign_text = "READING ROOM"
	museum.door_locked = true
	museum.locked_message = "Boarded up. A brass plaque: FERNHOLLOW READING ROOM, EST. 1911. Below it, newer: CLOSED BY ORDER, 1998. (The Town Board takes funding for projects...)"
	_world.get_node("Locations/Fernhollow").add_child(museum)
	museum.global_position = Vector3(MUSEUM_POS.x, _y(MUSEUM_POS.x, MUSEUM_POS.y), MUSEUM_POS.y)
	museum.rotation.y = PI * 0.5  # the door faces east, towards the square
	for t in [Vector3(-3.0, 0.2, -2.6), Vector3(0.6, 0.2, -3.0), Vector3(3.0, 0.2, -2.6), Vector3(3.6, 0.2, 1.4)]:
		var table := TABLE.instantiate() as Node3D
		museum.add_child(table)
		table.position = t
	var bed := BED.instantiate() as Node3D
	museum.add_child(bed)
	bed.position = Vector3(-4.0, 0.2, 1.2)
	bed.rotation.y = PI * 0.5
	var chair := CHAIR.instantiate() as Node3D
	museum.add_child(chair)
	chair.position = Vector3(3.6, 0.25, 2.3)
	chair.rotation.y = PI
	for p in PLAQUES:
		var n := _note(museum, p[0], p[1], p[2])
		n.name = "Plaque"
	var log_board := _note(museum, Vector3(3.3, 0.98, 1.2), "The Fish Register", "")
	log_board.name = "FishRegister"
	# Display board for postcards, Juniper's paintings of the lights, and a rug.
	var deco := MeshKit.new()
	deco.box(Vector3(0.6, 1.35, -3.42), Vector3(1.5, 0.9, 0.06), Color(0.55, 0.42, 0.3))
	var paintings := [[Vector3(-3.0, 2.0, -3.68), Color(0.08, 0.1, 0.25)], [Vector3(3.0, 2.0, -3.68), Color(0.12, 0.08, 0.22)], [Vector3(-4.68, 2.0, -1.0), Color(0.1, 0.14, 0.3)]]
	var prng := RandomNumberGenerator.new()
	prng.seed = 77
	for pt in paintings:
		var c: Vector3 = pt[0]
		var side_wall := absf(c.x) > 4.4
		var frame_size := Vector3(0.08, 0.9, 1.3) if side_wall else Vector3(1.3, 0.9, 0.08)
		var canvas_size := Vector3(0.09, 0.75, 1.15) if side_wall else Vector3(1.15, 0.75, 0.09)
		deco.box(c, frame_size, Color(0.6, 0.48, 0.25))
		deco.box(c + (Vector3(0.01, 0, 0) if side_wall else Vector3(0, 0, 0.01)), canvas_size, pt[1])
		for k in 11:  # eleven lights, always eleven
			var off := Vector3(0, prng.randf_range(-0.25, 0.3), prng.randf_range(-0.5, 0.5)) if side_wall else Vector3(prng.randf_range(-0.5, 0.5), prng.randf_range(-0.25, 0.3), 0)
			deco.box(c + off + (Vector3(0.06, 0, 0) if side_wall else Vector3(0, 0, 0.06)), Vector3(0.05, 0.05, 0.05), Color(1.0, 0.9, 0.55))
		deco.box(c + Vector3(0, -0.28, 0) + (Vector3(0.05, 0, 0) if side_wall else Vector3(0, 0, 0.05)), Vector3(0.06, 0.14, 1.1) if side_wall else Vector3(1.1, 0.14, 0.06), Color(0.15, 0.25, 0.15))  # the hill
	deco.box(Vector3(0.0, 0.21, 0.2), Vector3(4.0, 0.02, 2.6), Color(0.55, 0.2, 0.22))
	deco.box(Vector3(0.0, 0.215, 0.2), Vector3(3.6, 0.02, 2.2), Color(0.75, 0.55, 0.3))
	var deco_mi := MeshInstance3D.new()
	deco_mi.mesh = deco.commit()
	museum.add_child(deco_mi)
	_note(museum, Vector3(-4.3, 0.24, -0.2), "Plaque: The Paintings", "'LIGHTS OVER LOOKOUT HILL', I - III\nJuniper Hale, oil on board, on loan from the artist.\n\nThere are eleven lights in every one. The artist says this is not a choice.")
	_exhibits = Node3D.new()
	_exhibits.name = "Exhibits"
	museum.add_child(_exhibits)
	# Where the curator works and lives.
	var work := POI.new()
	work.kind = "work_museum"
	museum.add_child(work)
	work.position = Vector3(3.6, 0.2, 2.0)
	work.rotation.y = PI
	# The donation box by the door.
	var box := StaticBody3D.new()
	box.name = "DonationBox"
	museum.add_child(box)
	box.position = Vector3(2.4, 0.2, 2.9)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.45, 1.0, 0.45)
	cs.shape = bs
	cs.position.y = 0.5
	box.add_child(cs)
	var kit := MeshKit.new()
	kit.box(Vector3(0, 0.4, 0), Vector3(0.3, 0.8, 0.3), Color(0.4, 0.28, 0.2))
	kit.box(Vector3(0, 0.95, 0), Vector3(0.42, 0.3, 0.42), Color(0.85, 0.75, 0.3))
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit()
	box.add_child(mi)
	var ci := CallbackInteract.new()
	ci.name = "Interact"
	ci.display_name = "Donation Box"
	ci.prompt_fn = func() -> String:
		return "Empty the donation box (%d coins)" % int(Story.museum.get("takings", 0)) if Story.has_project("museum") else ""
	ci.use_fn = func(_by: Node) -> void:
		var n := int(Story.museum.get("takings", 0))
		Story.museum["takings"] = 0
		if n > 0:
			Progress.add_coins(n)
			SoundBank.play("chime", null, -6.0)
		EventBus.notify.emit("%d coins from visitors. A note in the box: 'LOVELY. MORE STONES PLEASE.'" % n if n > 0 else "Empty. Visitors come by during the day; check back tomorrow.")
	box.add_child(ci)
	# The curator, who only arrives once the museum opens.
	teddy = NPC_SCENE.instantiate() as NPC
	teddy.name = "Teddy"
	teddy.profile = load("res://data/npcs/teddy.tres") as NPCProfile
	_world.get_node("Villagers").add_child(teddy)
	teddy.global_position = museum.get_door_outside()
	DiscoveryManager.item_collected.connect(func(_s: String, _i: String) -> void: refresh_exhibits())
	Progress.changed.connect(_refresh_fish_register)


func _note(parent: Node3D, pos: Vector3, title: String, text: String) -> Node3D:
	var n := NOTE.instantiate() as Node3D
	parent.add_child(n)
	n.position = pos
	var r := n.get_node("Readable") as Readable
	r.display_name = title.split(":")[0]
	r.title = title
	r.text = text
	return n


## Called by the world once villagers exist: keep the curator away until the museum opens.
func after_villagers() -> void:
	if not Story.has_project("museum"):
		teddy.set_active(false)
	if not Story.flags.has("bakery_open"):
		rowan.set_active(false)


func open_museum() -> void:
	museum.abandoned = false
	museum.sign_text = "MUSEUM"
	museum.door_locked = false
	museum.open_hour = 9.0
	museum.close_hour = 18.0
	museum.closed_message = "FERNHOLLOW MUSEUM - open 9 till 6. (Through the window: a very tidy desk, and a small woman glaring at a crooked plaque.)"
	await get_tree().process_frame  # the building rebuilds its door; update the new one
	var d := museum.get_door()
	if d:
		d.locked = false
		d.set("open_hour", 9.0)
		d.set("close_hour", 18.0)
		d.set("closed_message", museum.closed_message)
	# Visitors can wander in to look round.
	var look := POI.new()
	look.kind = "shop"
	look.area = "town"
	museum.add_child(look)
	look.position = Vector3(0, 0.2, -1.4)
	var m := _world.get_node_or_null("NPCManager") as NPCManager
	if m and m.ready_done:
		m.pois.append(look)
	if teddy and not teddy.active:
		teddy.set_active(true)
		if teddy.brain and m and m.ready_done:
			teddy.brain.replan(true)
	refresh_exhibits()
	_refresh_fish_register()


## Display everything you've collected: flowers on the left, postcards in the
## middle, strange stones on the right, and the survey logbook once Teddy has it.
func refresh_exhibits() -> void:
	if _exhibits == null or not Story.has_project("museum"):
		return
	for c in _exhibits.get_children():
		c.queue_free()
	var kit := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var flower_cols := [Color(0.4, 0.5, 0.95), Color(0.85, 0.9, 1.0), Color(1, 0.95, 0.85), Color(0.95, 0.85, 0.3), Color(0.95, 0.25, 0.2), Color(0.85, 0.75, 1.0)]
	var i := 0
	for item_id in DiscoveryManager.COLLECTIONS["flowers"]["items"]:
		if DiscoveryManager.has_item("flowers", item_id):
			var p := Vector3(-3.6 + (i % 3) * 0.55, 1.05, -2.8 + (i / 3) * 0.4)
			kit.cylinder(p, 0.06, 0.05, 0.1, 6, Color(0.6, 0.45, 0.3))
			kit.blob(p + Vector3(0, 0.12, 0), Vector3(0.07, 0.05, 0.07), flower_cols[i % flower_cols.size()], rng, 0.1)
		i += 1
	i = 0
	for item_id in DiscoveryManager.COLLECTIONS["postcards"]["items"]:
		if DiscoveryManager.has_item("postcards", item_id):
			var pc := Vector3(0.2 + (i % 3) * 0.4, 1.1 + (i / 3) * 0.32, -3.35)
			kit.box(pc, Vector3(0.3, 0.2, 0.02), Color.from_hsv(i / 6.0, 0.35, 0.95))  # pinned up on the display board
			kit.box(pc + Vector3(0, 0.03, 0.012), Vector3(0.22, 0.08, 0.005), Color.from_hsv(i / 6.0, 0.55, 0.7))
		i += 1
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit()
	_exhibits.add_child(mi)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.4, 0.9, 0.85)
	glow.emission_enabled = true
	glow.emission = Color(0.3, 1.0, 0.9)
	glow.emission_energy_multiplier = 1.2
	i = 0
	for item_id in DiscoveryManager.COLLECTIONS["stones"]["items"]:
		if DiscoveryManager.has_item("stones", item_id):
			var s := SphereMesh.new()
			s.radius = 0.07
			s.height = 0.11
			s.radial_segments = 6
			s.rings = 3
			s.material = glow
			var st := MeshInstance3D.new()
			st.mesh = s
			st.position = Vector3(2.5 + (i % 3) * 0.45, 1.04, -2.8 + (i / 3) * 0.4)
			_exhibits.add_child(st)
		i += 1
	if Story.flags.has("lantern_exhibit"):
		_note(_exhibits, Vector3(0.6, 0.98, -2.2), "Exhibit: Project Lantern", "PROJECT LANTERN, 1977 - donated by T. Vale\n\nThe survey logbook from Post 7 on the south-west hill. It records eleven lights over Lookout Hill, the council's decision that 'if nobody lives here, nobody sees anything', and the junior surveyor who signed the report.\n\nShe has written underneath, in pencil: 'They were wrong. So was I. The valley was never dying. It was being emptied. Not any more.'")


func _refresh_fish_register() -> void:
	if museum == null:
		return
	var r := museum.get_node_or_null("FishRegister/Readable") as Readable
	if r == null:
		return
	var lines: Array = ["THE FERNHOLLOW & BRINDLE COVE FISH REGISTER", "(kept by the curator from your catches)", ""]
	for species in Progress.fish_log:
		lines.append("%s - best %.2f kg" % [species, float(Progress.fish_log[species]["best"])])
	if Progress.fish_log.is_empty():
		lines.append("No entries yet. The curator is tapping her pen.")
	r.text = "\n".join(lines)


## How many things are on display (drives the daily donations).
static func exhibit_count() -> int:
	var n := 0
	for set_id in ["flowers", "postcards", "stones"]:
		n += DiscoveryManager.collected_count(set_id)
	n += Progress.fish_log.size() / 2
	if Story.flags.has("lantern_exhibit"):
		n += 5
	return n


# --- The Signal Hut ---------------------------------------------------------------

func _build_signal_hut() -> void:
	var root := Node3D.new()
	root.name = "SignalHut"
	_world.get_node("Locations").add_child(root)
	var hut := Building.new()
	hut.name = "Hut"
	hut.size = Vector3(4.5, 2.6, 4)
	hut.wall_color = Color(0.62, 0.66, 0.6)
	hut.roof_color = Color(0.28, 0.3, 0.3)
	hut.door_color = Color(0.45, 0.5, 0.45)
	hut.abandoned = true
	hut.chimney = false
	hut.interior_light = false
	hut.door_locked = false
	hut.sign_text = "VDC POST 7"
	root.add_child(hut)
	hut.global_position = Vector3(HUT.x, _y(HUT.x, HUT.y), HUT.y)
	hut.rotation.y = PI * 0.5  # facing east, back towards the road
	var desk := TABLE.instantiate() as Node3D
	hut.add_child(desk)
	desk.position = Vector3(1.1, 0.2, -1.0)
	var radio := RADIO.instantiate() as Node3D
	hut.add_child(radio)
	radio.position = Vector3(1.4, 0.97, -1.15)
	var survey_map := _note(hut, Vector3(0.8, 0.98, -0.8), "The Survey Map", "A map of the valley, pinned all over. Red pins on Lookout Hill, the lake, the north-east woods. A blue pin on Hollow Farm labelled HARROW - COOPERATIVE. A black pin on the town square labelled SCHOOL - CLOSE FIRST.\n\nIn the corner: PROJECT LANTERN. OBSERVE. DO NOT ENGAGE. REDUCE POPULATION BY ATTRITION.")
	survey_map.name = "Map"
	var roster := _note(hut, Vector3(-1.4, 0.24, 1.2), "Duty Roster, 1977", "DUTY ROSTER - OCT 1977\nNights: T. Vale (junior)\nDays: nobody wanted days.\n\nScrawled underneath: 'Teddy - the hum is louder on Thursdays. Bring a flask. - H.'")
	roster.name = "Roster"
	(roster.get_node("Readable") as Readable).secret_id = "signal_hut"
	var book := LOGBOOK.instantiate() as Node3D
	book.name = "Logbook"
	hut.add_child(book)
	book.position = Vector3(1.0, 1.05, -1.2)
	# The radio mast.
	var mast := StaticBody3D.new()
	mast.name = "Mast"
	root.add_child(mast)
	mast.global_position = hut.global_position + Vector3(0, 0, -3.2)
	var kit := MeshKit.new()
	kit.cylinder(Vector3.ZERO, 0.08, 0.05, 9.0, 5, Color(0.5, 0.5, 0.52))
	for k in 4:
		kit.box(Vector3(0, 2.0 + k * 2.0, 0), Vector3(1.4 - k * 0.25, 0.05, 0.05), Color(0.5, 0.5, 0.52))
	kit.box(Vector3(0.3, 8.6, 0), Vector3(0.7, 0.04, 0.04), Color(0.7, 0.2, 0.2), Basis(Vector3.FORWARD, 0.6))  # snapped and hanging
	var mmi := MeshInstance3D.new()
	mmi.mesh = kit.commit()
	mast.add_child(mmi)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.15
	cyl.height = 9.0
	cs.shape = cyl
	cs.position.y = 4.5
	mast.add_child(cs)
	_zone(root, Vector3(HUT.x, _y(HUT.x, HUT.y), HUT.y), 9.0, "signal_hut", "The Signal Hut", "valley district council - authorised personnel only")


# --- Beryl's Garden -----------------------------------------------------------------

func _build_garden() -> void:
	var root := StaticBody3D.new()
	root.name = "BerylsGarden"
	_world.get_node("Locations").add_child(root)
	var at := Vector3(GARDEN.x, _y(GARDEN.x, GARDEN.y), GARDEN.y)
	root.global_position = at
	root.rotation.y = deg_to_rad(-82.0)  # turn the arch's gap to face the trail in from the hill path
	root.add_to_group("scatter_blocker")
	root.set_meta("blocker_radius", 7.5)
	var kit := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1949
	# A low, tumbledown stone wall in a ring, with a gap for the path (towards the north-east).
	for k in 44:
		var a := TAU * k / 48.0
		var p := Vector3(cos(a) * 5.5, 0.0, sin(a) * 5.5)
		var h := rng.randf_range(0.2, 0.55)
		var stone := Color(0.5, 0.52, 0.46).darkened(rng.randf() * 0.2)
		kit.box(p + Vector3(0, h * 0.5, 0), Vector3(0.5, h, 0.4), stone, Basis(Vector3.UP, -a + rng.randf_range(-0.2, 0.2)))
		if rng.randf() < 0.5:  # moss and ivy creeping over the top
			kit.blob(p + Vector3(0, h + 0.03, 0), Vector3(0.22, 0.07, 0.18), Color(0.28, 0.45, 0.22), rng, 0.2)
	# The rose arch over the gap.
	var arch := Vector3(cos(TAU * 22.5 / 24.0) * 5.5, 0, sin(TAU * 22.5 / 24.0) * 5.5)
	var side := Vector3(-arch.z, 0, arch.x).normalized() * 0.8
	for s in [-1.0, 1.0]:
		kit.box(arch + side * s + Vector3(0, 1.1, 0), Vector3(0.12, 2.2, 0.12), Color(0.45, 0.32, 0.2))
	kit.box(arch + Vector3(0, 2.25, 0), Vector3(0.3, 0.12, 1.9), Color(0.45, 0.32, 0.2), Basis(Vector3.UP, atan2(arch.x, arch.z)))
	for k in 14:
		var t := rng.randf_range(-1.0, 1.0)
		kit.blob(arch + side * t + Vector3(0, rng.randf_range(1.0, 2.4), 0), Vector3(0.18, 0.15, 0.18), [Color(0.85, 0.25, 0.35), Color(0.95, 0.6, 0.7), Color(0.3, 0.5, 0.25)][k % 3], rng, 0.2)
	# Overgrown beds, still flowering after all these years.
	for k in 140:
		var r := sqrt(rng.randf()) * 4.6
		var a := rng.randf() * TAU
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if p.distance_to(Vector3(0, 0, 0)) < 1.6:
			continue  # keep the middle clear for the birdbath
		kit.blob(p + Vector3(0, 0.12, 0), Vector3(0.2, 0.14, 0.2), Color(0.26, 0.48, 0.22), rng, 0.25)  # leafy clump
		kit.blob(p + Vector3(0, 0.3, 0), Vector3(0.12, 0.08, 0.12), [Color(0.95, 0.85, 0.3), Color(0.75, 0.5, 0.9), Color(0.98, 0.98, 0.95), Color(0.95, 0.45, 0.4)][k % 4], rng, 0.1)
	# The birdbath, and an empty little plinth. NORMAN, it says. He used to stand here.
	kit.cylinder(Vector3(0, 0, 0), 0.25, 0.18, 0.8, 8, Color(0.75, 0.74, 0.7))
	kit.cylinder(Vector3(0, 0.8, 0), 0.55, 0.45, 0.15, 10, Color(0.75, 0.74, 0.7))
	kit.cylinder(Vector3(0, 0.88, 0), 0.45, 0.45, 0.04, 10, Color(0.45, 0.6, 0.7))
	kit.box(Vector3(1.8, 0.15, 0.8), Vector3(0.4, 0.3, 0.4), Color(0.7, 0.7, 0.66))
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit()
	root.add_child(mi)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.5
	cyl.height = 1.0
	cs.shape = cyl
	cs.position.y = 0.5
	root.add_child(cs)
	var bench := BENCH.instantiate() as Node3D
	root.add_child(bench)
	bench.position = Vector3(-2.6, 0, -1.6)
	bench.rotation.y = 0.9
	var plaque := _note(root, Vector3(1.8, 0.31, 0.8), "Norman's Plinth", "A little brass plate on the plinth:\n\nBERYL'S GARDEN\n'Everybody needs something they're allowed to be bad at.'\n\nAnd, scratched underneath, much smaller: NORMAN - GONE WALKABOUT.")
	(plaque.get_node("Readable") as Readable).secret_id = "beryls_garden"
	_zone(root, at, 7.0, "beryls_garden", "Beryl's Garden", "somebody loved this place")


func _zone(parent: Node, at: Vector3, radius: float, location_id: String, title: String, subtitle: String) -> void:
	var z := Area3D.new()
	z.set_script(ZONE_SCRIPT)
	z.set("location_id", location_id)
	z.set("title", title)
	z.set("subtitle", subtitle)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = radius
	cs.shape = sh
	z.add_child(cs)
	parent.add_child(z)
	z.global_position = at
	z.name = "Zone_" + location_id
