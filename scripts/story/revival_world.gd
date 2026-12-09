class_name RevivalWorld
extends Node3D
## The world side of the Story: the town board, the farm ledger, and what each
## funded project changes (farmhouse repairs, farm beds, your market stall,
## the post office, the cove lamps). Rebuilt from Story state after loading.

const NOTE := preload("res://scenes/props/note.tscn")
const BED := preload("res://scenes/props/bed.tscn")
const STALL := preload("res://scenes/props/market_stall.tscn")
const FLOWERS := preload("res://scenes/props/flower_box.tscn")
const LAMP := preload("res://scenes/props/lamp_post.tscn")

const PLOT_ORIGIN := Vector3(104.0, 0, 42.0)  ## south of the farm road, east of the barn (clear of every path)
const STALL_POS := Vector3(7.5, 0, 22.0)
const COVE_LAMPS := [Vector2(292, 11), Vector2(316, 11), Vector2(322, -16), Vector2(331, -32), Vector2(338, -44)]
## Flower boxes in a neat ring round the fountain (0, 15), on the diagonals, clear of the paths.
const SQUARE_FOUNTAIN := Vector2(0.0, 15.0)
const SQUARE_FLOWER_RING := 4.4
const FAIR_TABLE_POS := Vector3(-4.5, 0, 25.0)
const STOVE := Vector3(2.6, 0.2, 1.8)  ## in the farmhouse, local

var _world: Node
var _terrain: Terrain
var _plots: Array[Node3D] = []
var _applied: Dictionary = {}


func start(world: Node) -> void:
	_world = world
	_terrain = world.get_node("Terrain") as Terrain
	_build_board()
	_build_ledger()
	Story.project_funded.connect(_apply)
	Story.upgrade_bought.connect(_apply_upgrade)
	Story.changed.connect(_refresh_plots)
	Story.changed.connect(_refresh_trees)
	TimeManager.day_changed.connect(func(_d: int) -> void: _refresh_trees())
	_build_fair_table()
	TimeManager.hour_changed.connect(_on_hour)


## After loading (or at the start): make the world match the funded projects.
func apply_all() -> void:
	for id in Story.projects:
		_apply(id)
	for id in Story.upgrades:
		_apply_upgrade(id)
	var extras := _world.get_node_or_null("Extras") as FernhollowExtras
	if extras:
		extras.sync_bakery(false)  # (re)open Ashby's Bakery if the town was already Waking
	var bay := _world.get_node_or_null("Bay") as TheBay
	if bay:
		bay.sync(false)  # Silas, the boatshed and your boat
	var route := _world.get_node_or_null("RouteZero") as RouteZero
	if route:
		route.sync(false)  # Dot, the depot and the bus
	_on_hour(TimeManager.get_hour())


func _ground(x: float, z: float) -> Vector3:
	return Vector3(x, _terrain.sample_height(x, z), z)


func _callback(body: Node, display: String, prompt: Callable, use: Callable) -> CallbackInteract:
	var ci := CallbackInteract.new()
	ci.name = "Interact"
	ci.display_name = display
	ci.prompt_fn = prompt
	ci.use_fn = use
	body.add_child(ci)
	return ci


# --- The town board and the farm ledger -----------------------------------------

func _build_board() -> void:
	var board := _world.get_node_or_null("Locations/Fernhollow/NoticeBoard")
	if board == null:
		return
	var old := board.get_node_or_null("Readable") as Interactable
	if old:
		old.enabled = false
	_callback(board, "Town Board", func() -> String: return "Read the Town Board",
		func(_by: Node) -> void:
			var ui := _world.get_node_or_null("BoardUI")
			if ui:
				ui.call("open"))


func _build_ledger() -> void:
	var house := _world.get_node_or_null("Locations/HollowFarm/Farmhouse") as Node3D
	if house == null:
		return
	var note := NOTE.instantiate() as Node3D
	note.name = "FarmLedger"
	house.add_child(note)
	note.position = Vector3(1.0, 0.98, 1.0)  # on the seat of the old chair
	var r := note.get_node("Readable") as Readable
	r.display_name = "Farm Ledger"
	r.title = "Hollow Farm - Ledger"
	r.text = "The last pages are in two hands.\n\nH. HARROW: 'Rates unpaid three years. Council letter: \"managed decline\". Daughter wants me in the city. Leaving the key under the scarecrow's hat.'\n\nThen, in careful capitals: 'RATES PAID. - R.' Every year since. The last entry is a month old:\n\n'Kept it ready for you. The soil is good. The town is better than it thinks it is. Help it remember. - R.'"
	r.interacted.connect(func(_by: Node) -> void: Story.set_flag("farm_ledger"))
	# Your home has somewhere to sleep from the first night: Harrow's old bed (the repair
	# project swaps it for a proper one).
	if not Story.has_project("farm_repair"):
		var old := BED.instantiate() as Node3D
		old.name = "OldBed"
		house.add_child(old)
		old.position = Vector3(-2.8, 0.2, 1.2)
		old.rotation.y = PI * 0.5
		var b := Interactable.find_on(old)
		if b:
			b.display_name = "Old Bed"


# --- Projects -----------------------------------------------------------------------

func _apply(id: String) -> void:
	if _applied.has(id):
		return
	_applied[id] = true
	match id:
		"farm_repair": _repair_farm()
		"farm_fields": _build_plots()
		"produce_stall": _build_stall()
		"post_office":
			_open_post_office()
			_build_parcel_rack()
		"lighthouse": _light_cove()
		"square": _spruce_square()
		"museum":
			var extras := _world.get_node_or_null("Extras") as FernhollowExtras
			if extras:
				extras.open_museum()


func _repair_farm() -> void:
	var house := _world.get_node_or_null("Locations/HollowFarm/Farmhouse") as Building
	if house == null:
		return
	house.abandoned = false
	house.chimney = true
	var old := house.get_node_or_null("OldBed")
	if old:
		old.free()
	var bed := BED.instantiate() as Node3D
	bed.name = "YourBed"
	house.add_child(bed)
	bed.position = Vector3(-2.8, 0.2, 1.2)
	bed.rotation.y = PI * 0.5


func _spruce_square() -> void:
	for k in 4:
		var ang := PI * 0.25 + k * PI * 0.5
		var p := SQUARE_FOUNTAIN + Vector2(cos(ang), sin(ang)) * SQUARE_FLOWER_RING
		var f := FLOWERS.instantiate() as Node3D
		add_child(f)
		f.global_position = _ground(p.x, p.y)
		f.rotation.y = -ang + PI * 0.5  # long side facing the fountain
		if f is RigidBody3D:
			(f as RigidBody3D).freeze = true


func _open_post_office() -> void:
	var po := _world.get_node_or_null("Locations/Fernhollow/PostOffice") as Building
	if po == null:
		return
	po.open_hour = 9.0
	po.close_hour = 17.0
	po.closed_message = "POST - OPEN 9 till 5. (A new sign. Otis polished it.)"
	var d := po.get_door()
	if d:
		d.locked = false
		d.set("open_hour", 9.0)
		d.set("close_hour", 17.0)
		d.set("closed_message", po.closed_message)
	for l in po.find_children("*", "Label3D", true, false):
		if (l as Label3D).text == "POST":
			(l as Label3D).text = "POST - OPEN"


func _light_cove() -> void:
	for p: Vector2 in COVE_LAMPS:
		var lamp := LAMP.instantiate() as Node3D
		add_child(lamp)
		lamp.global_position = _ground(p.x, p.y)


# --- Business upgrades ----------------------------------------------------------

func _apply_upgrade(id: String) -> void:
	if _applied.has("up_" + id):
		return
	_applied["up_" + id] = true
	match id:
		"kitchen": _build_stove()
		"more_beds": _refresh_plots()
		"orchard": _build_orchard()


# --- The orchard -----------------------------------------------------------------

const ORCHARD_ROW := [Vector2(110.0, 15.0), Vector2(114.0, 15.5), Vector2(118.0, 16.5), Vector2(117.5, 21.0)]  ## north of the farm road, east of the farmhouse
var _trees: Array[Node3D] = []


func _build_orchard() -> void:
	var foliage := ShaderMaterial.new()
	foliage.shader = preload("res://assets/shaders/foliage.gdshader")
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var trees: Array = Story.orchard_trees()
	for i in mini(trees.size(), ORCHARD_ROW.size()):
		var spec: Dictionary = trees[i]
		var body := StaticBody3D.new()
		body.name = "FruitTree%d" % i
		add_child(body)
		body.global_position = _ground(ORCHARD_ROW[i].x, ORCHARD_ROW[i].y)
		body.rotation.y = rng.randf() * TAU
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.22
		cyl.height = 2.0
		cs.shape = cyl
		cs.position.y = 1.0
		body.add_child(cs)
		# A small, round fruit tree: short trunk, low wide crown (the crown follows the seasons).
		var k := MeshKit.new()
		k.cylinder(Vector3.ZERO, 0.17, 0.12, 1.5, 6, Color(0.4, 0.28, 0.18))
		k.blob(Vector3(0, 2.1, 0), Vector3(1.35, 1.0, 1.35), Color(0.34, 0.58, 0.27), rng, 0.12)
		k.blob(Vector3(0.55, 2.5, 0.2), Vector3(0.8, 0.7, 0.8), Color(0.38, 0.62, 0.3), rng, 0.12)
		var mesh := k.commit()
		var ring := MeshKit.new()  # a tended ring of dark soil round the trunk
		ring.cylinder(Vector3(0, -0.03, 0), 0.95, 0.9, 0.08, 10, Color(0.3, 0.2, 0.13))
		var ring_mi := MeshInstance3D.new()
		ring_mi.mesh = ring.commit()
		ring_mi.material_override = MeshKit.material()
		body.add_child(ring_mi)
		mesh.surface_set_material(0, foliage)
		var mi := MeshInstance3D.new()
		mi.name = "Crown"
		mi.mesh = mesh
		body.add_child(mi)
		var fruit := Node3D.new()
		fruit.name = "Fruit"
		body.add_child(fruit)
		var c: Array = spec.get("color", [0.8, 0.1, 0.1])
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color(float(c[0]), float(c[1]), float(c[2]))
		var sm := SphereMesh.new()
		sm.radius = 0.13
		sm.height = 0.26
		sm.radial_segments = 8
		sm.rings = 4
		sm.material = fm
		for f in 10:
			var a := TAU * f / 10.0 + rng.randf_range(-0.2, 0.2)
			var p := MeshInstance3D.new()
			p.mesh = sm
			var r := rng.randf_range(1.05, 1.25)
			p.position = Vector3(cos(a) * r, rng.randf_range(1.8, 2.4), sin(a) * r)
			fruit.add_child(p)
		var idx := i
		_callback(body, "%s Tree" % spec["name"], func() -> String: return _tree_prompt(idx), func(_by: Node) -> void: _pick_tree(idx))
		_trees.append(body)
	_refresh_trees()


func _tree_prompt(i: int) -> String:
	var tree_name := String(Story.orchard_trees()[i]["name"]).to_lower()
	match Story.tree_state(i):
		"ready": return "Pick %s" % Progress.item_display_name(String(Story.orchard_trees()[i]["fruit"])).to_lower() + ("s" if not String(Story.orchard_trees()[i]["fruit"]).ends_with("s") else "")
		"young": return "Young %s tree (settling in)" % tree_name
		"bare": return "%s tree (fruits in %s)" % [tree_name.capitalize(), " and ".join(Story.orchard_trees()[i]["seasons"]).to_lower()]
	return "%s tree (more fruit soon)" % tree_name.capitalize()


func _pick_tree(i: int) -> void:
	var got := Story.pick_tree(i)
	if got.is_empty():
		EventBus.notify.emit(_tree_prompt(i).capitalize() + ".")
		return
	var item_id := String(got[0])
	for k in int(got[1]):
		if Progress.bag_full():
			Progress.spawn_item(item_id, "", _world, _trees[i].global_position + Vector3(randf_range(-1.0, 1.0), 1.2, randf_range(-1.0, 1.0)))
		else:
			Progress.add_to_bag(item_id)
	Progress.add_xp("foraging", 1)
	SoundBank.play("pickup", _trees[i].global_position)
	EventBus.notify.emit("Picked %d %s%s." % [int(got[1]), Progress.item_display_name(item_id).to_lower(), "" if not Progress.bag_full() else " (bag's full, some are on the ground)"])


func _refresh_trees() -> void:
	for i in _trees.size():
		var fruit := _trees[i].get_node("Fruit") as Node3D
		var s := Story.tree_state(i)
		fruit.visible = s == "ready"
		(_trees[i].get_node("Crown") as Node3D).scale = Vector3.ONE * (0.7 if s == "young" else 1.0)  # (not the body: physics hates scaled bodies)


# --- Farm beds ------------------------------------------------------------------

func _plot_position(i: int) -> Vector3:
	var block := i / 6        # beds 6-11 are the south field, east of the first six
	var k := i % 6
	return _ground(PLOT_ORIGIN.x + block * 10.0 + (k % 3) * 3.0, PLOT_ORIGIN.z + (k / 3) * 3.0)


func _build_plots() -> void:
	var soil := StandardMaterial3D.new()
	soil.albedo_color = Color(0.3, 0.2, 0.13)
	soil.roughness = 1.0
	var frame := StandardMaterial3D.new()
	frame.albedo_color = Color(0.5, 0.36, 0.22)
	var leaf := StandardMaterial3D.new()
	leaf.albedo_color = Color(0.35, 0.62, 0.25)
	var orange := StandardMaterial3D.new()
	orange.albedo_color = Color(0.92, 0.5, 0.12)
	for i in Story.PLOTS_MAX:
		var body := StaticBody3D.new()
		body.name = "FarmBed%d" % i
		add_child(body)
		body.global_position = _plot_position(i)
		var cs := CollisionShape3D.new()
		cs.name = "CollisionShape3D"
		var box := BoxShape3D.new()
		box.size = Vector3(2.2, 0.4, 2.2)
		cs.shape = box
		cs.position.y = 0.2
		body.add_child(cs)
		var bm := BoxMesh.new()
		bm.size = Vector3(2.3, 0.3, 2.3)
		bm.material = frame
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.position.y = 0.12
		body.add_child(mi)
		var sm := BoxMesh.new()
		sm.size = Vector3(2.0, 0.1, 2.0)
		sm.material = soil
		var si := MeshInstance3D.new()
		si.mesh = sm
		si.position.y = 0.3
		body.add_child(si)
		# Carrot tops (little green cones) and pumpkins (green when young, orange when ripe).
		var tops := Node3D.new()
		tops.name = "Tops"
		body.add_child(tops)
		for k in 6:
			var c := CylinderMesh.new()
			c.top_radius = 0.0
			c.bottom_radius = 0.12
			c.height = 0.4
			c.radial_segments = 4
			c.material = leaf
			var t := MeshInstance3D.new()
			t.mesh = c
			t.position = Vector3(-0.6 + (k % 3) * 0.6, 0.5, -0.4 + (k / 3) * 0.8)
			tops.add_child(t)
		var pumpkins := Node3D.new()
		pumpkins.name = "Pumpkins"
		body.add_child(pumpkins)
		for k in 2:
			var s := SphereMesh.new()
			s.radius = 0.28
			s.height = 0.4
			s.radial_segments = 10
			s.rings = 5
			var p := MeshInstance3D.new()
			p.name = "P%d" % k
			p.mesh = s
			p.position = Vector3(-0.45 + k * 0.9, 0.5, 0.1 - k * 0.3)
			pumpkins.add_child(p)
		pumpkins.set_meta("leaf", leaf)
		pumpkins.set_meta("orange", orange)
		var idx := i
		_callback(body, "Farm Bed", func() -> String: return _plot_prompt(idx), func(by: Node) -> void: _use_plot(idx, by))
		_plots.append(body)
	_refresh_plots()


## Which seed you'd plant: the packet in your hands, else whichever seeds you have most of.
func _seed_choice(by: Node) -> String:
	var p := by as Player
	if p and p.interactor.is_carrying():
		var held: Carryable = p.interactor.carried
		if held and held.item_id.begins_with("seeds_"):
			return held.item_id.trim_prefix("seeds_")
	var best := ""
	var most := 0
	for crop in Story.defs["crops"]:
		var n := Progress.bag_count(String(Story.crop_spec(crop)["seed"]))
		if n > most:
			most = n
			best = String(crop)
	return best


func _plot_prompt(i: int) -> String:
	if i >= Story.plot_count():
		return ""
	var crop := String(Story.plots[i]["crop"])
	match Story.plot_state(i):
		"empty":
			var player := get_tree().get_first_node_in_group("player")
			var choice := _seed_choice(player)
			if choice == "":
				return "Plant carrots (2 coins)"
			return "Plant %s" % Story.crop_spec(choice)["name"]
		"growing":
			var left := Story.grow_days(crop) - (TimeManager.day - int(Story.plots[i]["planted"]))
			return "%s growing (%s)" % [String(Story.crop_spec(crop)["name"]).capitalize(), "ready tomorrow" if left <= 1 else "%d more nights" % left]
	return "Harvest %s" % Story.crop_spec(crop)["name"]


func _use_plot(i: int, by: Node) -> void:
	match Story.plot_state(i):
		"empty":
			var choice := _seed_choice(by)
			var p := by as Player
			var held: Carryable = p.interactor.carried if p and p.interactor.is_carrying() else null
			if choice != "" and held and held.item_id == "seeds_" + choice:
				held.consume()
			elif choice != "":
				Progress.take_from_bag("seeds_" + choice)
			elif Progress.spend(2):
				choice = "carrot"
			else:
				EventBus.notify.emit("You need seeds. Mabel sells them: carrots, potatoes, strawberries, leeks, pumpkins.")
				return
			Story.plant(i, choice)
			SoundBank.play("plip", _plots[i].global_position)
			EventBus.notify.emit("Planted %s. Ready in %d night%s." % [Story.crop_spec(choice)["name"], Story.grow_days(choice), "" if Story.grow_days(choice) == 1 else "s"])
		"growing":
			EventBus.notify.emit("Not yet. Patience is most of farming.")
		"ready":
			Story.set_flag("grew_" + String(Story.plots[i]["crop"]))  # (for the 100% list)
			var got := Story.harvest(i)
			var item_id := String(got[0])
			for k in int(got[1]):
				if Progress.bag_full():
					Progress.spawn_item(item_id, "", _world, _plots[i].global_position + Vector3(randf_range(-0.6, 0.6), 0.9, randf_range(-0.6, 0.6)))
				else:
					Progress.add_to_bag(item_id)
			Progress.add_xp("foraging", 1 + (1 if int(Story.crop_spec(String(Story.plots[i]["crop"]))["days"]) >= 2 else 0))
			if item_id == "pumpkin":
				DiscoveryManager.find_secret("green_thumb")
			SoundBank.play("pickup", _plots[i].global_position)
			EventBus.notify.emit("Harvested %d %s%s." % [int(got[1]), Story.crop_spec(String(Story.plots[i]["crop"]))["name"], "" if not Progress.bag_full() else " (bag's full, some are on the ground)"])


func _refresh_plots() -> void:
	for i in _plots.size():
		var on := i < Story.plot_count()
		_plots[i].visible = on
		(_plots[i].get_node("CollisionShape3D") as CollisionShape3D).disabled = not on
		var tops := _plots[i].get_node("Tops") as Node3D
		var pumpkins := _plots[i].get_node("Pumpkins") as Node3D
		var s := Story.plot_state(i)
		var crop := String(Story.plots[i]["crop"])
		var spec := Story.crop_spec(crop)
		# How a crop looks in the bed (story.json "look"): leafy "tops" or "round" fruit that colours as it ripens.
		var look := String(spec.get("look", "round" if crop == "pumpkin" else "tops"))
		tops.visible = s != "empty" and look == "tops"
		pumpkins.visible = s != "empty" and look == "round"
		tops.scale = Vector3.ONE * (1.0 if s == "ready" else 0.45)
		var size := float(spec.get("size", 1.0))
		pumpkins.scale = Vector3.ONE * (1.0 if s == "ready" else 0.5)
		for p in pumpkins.get_children():
			(p as Node3D).scale = Vector3.ONE * size  # (small fruit still sit on the soil)
		var top_mat: Material = _crop_mat(spec.get("top", []), null)
		for t in tops.get_children():
			(t as MeshInstance3D).material_override = top_mat
		var ripe: Material = _crop_mat(spec.get("ripe", []), pumpkins.get_meta("orange"))
		for p in pumpkins.get_children():
			(p as MeshInstance3D).material_override = ripe if s == "ready" else pumpkins.get_meta("leaf")


var _crop_mats := {}


## A plain material in a story.json colour ([r, g, b]); `fallback` when none is given.
func _crop_mat(rgb: Variant, fallback: Material) -> Material:
	if not rgb is Array or (rgb as Array).size() < 3:
		return fallback
	var key := str(rgb)
	if not _crop_mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(float(rgb[0]), float(rgb[1]), float(rgb[2]))
		_crop_mats[key] = m
	return _crop_mats[key]


# --- Your stall -------------------------------------------------------------------

func _build_stall() -> void:
	var stall := STALL.instantiate() as Node3D
	stall.name = "YourStall"
	add_child(stall)
	stall.global_position = _ground(STALL_POS.x, STALL_POS.z)
	stall.rotation.y = PI
	for c in stall.get_children():
		if c is Interactable:
			(c as Interactable).enabled = false
	var sign_label := Label3D.new()
	sign_label.name = "Sign"
	sign_label.text = "FRESH FROM HOLLOW FARM"
	sign_label.font_size = 48
	sign_label.outline_size = 8
	sign_label.pixel_size = 0.004
	sign_label.position = Vector3(0, 2.6, 0)
	sign_label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	stall.add_child(sign_label)
	_callback(stall, "Your Stall", _stall_prompt, func(_by: Node) -> void: _use_stall())


func _stall_prompt() -> String:
	if int(Story.stall["takings"]) > 0:
		return "Collect takings (%d coins)" % int(Story.stall["takings"])
	var stock := (Story.stall["stock"] as Array).size()
	return "Stock your stall (%d / %d)  -  wanted today: %s" % [stock, Story.stall_capacity(), Progress.item_display_name(Story.demand_today()).to_lower()]


func _use_stall() -> void:
	var takings := int(Story.stall["takings"])
	if takings > 0:
		Story.stall["takings"] = 0
		Progress.add_coins(takings)
		SoundBank.play("chime", null, -6.0)
		EventBus.notify.emit("You count out %d coins from the honesty tin." % takings)
		return
	var stock: Array = Story.stall["stock"]
	var moved := 0
	var i := Progress.bag.size() - 1
	while i >= 0 and stock.size() < Story.stall_capacity():
		var it: Dictionary = Progress.bag[i]
		if Story.STALL_FOOD.has(String(it["id"])):
			var e := Progress.remove_from_bag(i)
			e["price"] = Story.stall_price(String(e["id"]), String(e.get("name", "")))  # today's price, today's demand
			if e.get("bought", false):
				e["price"] = maxi(1, Progress.sell_price(String(e["id"]), String(e.get("name", ""))))  # shop goods sell on at cost
			stock.append(e)
			moved += 1
		i -= 1
	if moved == 0:
		EventBus.notify.emit("The stall's full." if stock.size() >= Story.stall_capacity() else "Nothing in your bag to sell here. Food sells: crops, apples, bread, fish - and home cooking sells best.")
	else:
		var worth := 0
		for it in stock:
			worth += int(it.get("price", 0))
		EventBus.notify.emit("Stall stocked: %d / %d, worth about %d coins. It'll sell overnight." % [stock.size(), Story.stall_capacity(), worth])
	Story.changed.emit()


# --- The farmhouse kitchen ---------------------------------------------------------

func _build_stove() -> void:
	var house := _world.get_node_or_null("Locations/HollowFarm/Farmhouse") as Node3D
	if house == null:
		return
	var body := StaticBody3D.new()
	body.name = "Stove"
	house.add_child(body)
	body.position = STOVE
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 0.9, 0.7)
	cs.shape = box
	cs.position.y = 0.45
	body.add_child(cs)
	var kit := MeshKit.new()
	kit.box(Vector3(0, 0.45, 0), Vector3(1.0, 0.9, 0.7), Color(0.2, 0.22, 0.25))
	kit.box(Vector3(0, 0.92, 0), Vector3(1.05, 0.05, 0.75), Color(0.12, 0.12, 0.14))
	kit.box(Vector3(0, 0.45, 0.36), Vector3(0.6, 0.4, 0.02), Color(0.35, 0.36, 0.4))
	kit.cylinder(Vector3(-0.22, 0.95, 0), 0.16, 0.14, 0.16, 8, Color(0.55, 0.3, 0.2))
	kit.cylinder(Vector3(0.25, 0.95, 0.05), 0.12, 0.12, 0.08, 8, Color(0.3, 0.3, 0.32))
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit()
	body.add_child(mi)
	_callback(body, "Stove", func() -> String: return "Cook at the stove", func(_by: Node) -> void:
		var ui := _world.get_node_or_null("KitchenUI")
		if ui:
			ui.call("open"))


# --- Post rounds ----------------------------------------------------------------------

func _build_parcel_rack() -> void:
	var po := _world.get_node_or_null("Locations/Fernhollow/PostOffice") as Building
	if po == null or get_node_or_null("ParcelRack"):
		return
	var body := StaticBody3D.new()
	body.name = "ParcelRack"
	add_child(body)
	var at := po.get_door_outside() + po.global_basis.x.normalized() * 2.3
	body.global_position = _ground(at.x, at.z)
	body.rotation.y = po.rotation.y
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.2, 1.1, 0.6)
	cs.shape = box
	cs.position.y = 0.55
	body.add_child(cs)
	var kit := MeshKit.new()
	kit.box(Vector3(0, 0.55, 0), Vector3(1.2, 1.1, 0.6), Color(0.2, 0.35, 0.6))
	for k in 3:
		kit.box(Vector3(-0.35 + k * 0.35, 1.2, 0), Vector3(0.28, 0.18, 0.3), Color(0.72, 0.55, 0.36))
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit()
	body.add_child(mi)
	_callback(body, "Parcel Rack", func() -> String:
		return "Take today's post round (%d parcels)" % Story.round_size() if Story.delivery_day != TimeManager.day else "", _take_round)


func _take_round(_by: Node) -> void:
	var m := _world.get_node("NPCManager") as NPCManager
	var ids: Array = []
	for n in m.npcs:
		if n.profile.id != "visitor" and n.active and n.memory["met"]:
			ids.append(n.profile.id)
	if ids.size() < Story.round_size():
		for n in m.npcs:
			if n.profile.id != "visitor" and n.active and not ids.has(n.profile.id):
				ids.append(n.profile.id)
	var round := Story.take_round(ids)
	var names: Array = []
	for id in round:
		for n in m.npcs:
			if n.profile.id == id:
				var first := DialogueBank.first_name(n)
				names.append(first)
				if Progress.bag_full():
					Progress.spawn_item("parcel", "Parcel for " + first, _world, (get_node("ParcelRack") as Node3D).global_position + Vector3(0, 1.4, 0))
				else:
					Progress.add_to_bag("parcel", "Parcel for " + first)
	SoundBank.play("paper", null, -4.0)
	EventBus.notify.emit("Today's round: parcels for %s. Hand each one over in person." % ", ".join(names))


# --- The Harvest Fair ----------------------------------------------------------------

## A judging table in the square that takes entries on fair days.
class FairEntry extends Interactable:
	func can_interact(_by: Node) -> bool:
		return Story.is_fair_day()

	func get_prompt(_by: Node) -> String:
		if int(Story.fair.get("day", -1)) == TimeManager.day:
			return "Your %s is entered (judging at 4 PM)" % String(Story.fair["name"]).to_lower()
		return Story.fair_name() + ": carry a pumpkin or a home-cooked dish here to enter"

	func accepts_item(item: Carryable) -> bool:
		return Story.can_enter_fair() and (item.item_id == "pumpkin" or Progress.RECIPES.has(item.item_id))

	func get_item_prompt(item: Carryable) -> String:
		return "Enter your %s in the %s" % [item.display_name.to_lower(), Story.fair_name()]

	func use_item(_by: Node, item: Carryable) -> void:
		Story.enter_fair(item.item_id, item.display_name)
		EventBus.notify.emit("Entered! The judges (Mabel, with a clipboard) will decide at 4 PM.")
		item.consume()


func _build_fair_table() -> void:
	var body := StaticBody3D.new()
	body.name = "FairTable"
	add_child(body)
	body.global_position = _ground(FAIR_TABLE_POS.x, FAIR_TABLE_POS.z)
	var cs := CollisionShape3D.new()
	cs.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = Vector3(2.2, 0.9, 0.9)
	cs.shape = box
	cs.position.y = 0.45
	body.add_child(cs)
	var kit := MeshKit.new()
	kit.box(Vector3(0, 0.82, 0), Vector3(2.2, 0.08, 0.9), Color(0.95, 0.93, 0.88))
	kit.box(Vector3(0, 0.55, 0.44), Vector3(2.2, 0.5, 0.02), Color(0.25, 0.4, 0.8))
	for x in [-1.0, 1.0]:
		kit.box(Vector3(x, 0.4, 0), Vector3(0.08, 0.8, 0.8), Color(0.45, 0.32, 0.2))
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit()
	body.add_child(mi)
	var label := Label3D.new()
	label.name = "Label"
	label.text = "FAIR\nENTRIES HERE"
	label.font_size = 40
	label.outline_size = 8
	label.pixel_size = 0.004
	label.position = Vector3(0, 1.5, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	body.add_child(label)
	var fe := FairEntry.new()
	fe.name = "Interact"
	fe.display_name = "Fair Table"
	body.add_child(fe)
	body.set_meta("fair_table", true)


func _on_hour(h: int) -> void:
	var table := get_node_or_null("FairTable") as Node3D
	if table:
		var on := Story.is_fair_day() and h >= 7 and h < 19
		table.visible = on
		(table.get_node("Label") as Label3D).text = Story.fair_name().to_upper() + "\nENTRIES HERE"
		(table.get_node("CollisionShape3D") as CollisionShape3D).disabled = not on
	if h == 16 and Story.is_fair_day():
		var result := Story.judge_fair()
		var cs := _world.get_node_or_null("Cutscene") as Cutscene
		var pl := _world.get_node_or_null("Player") as Node3D
		if result != "" and cs and Story.chapter_scenes and pl and pl.global_position.distance_to(FAIR_TABLE_POS) < 140.0:
			cs.fair_text = result  # you're in town: watch the judges at the table
			cs.queue("fair")
		elif result != "":
			EventBus.big_title.emit(Story.fair_name(), "The results are in")
			EventBus.notify.emit(result)
		elif DiscoveryManager.locations.has("fernhollow"):
			EventBus.notify.emit(Story.fair_name() + " results: Hattie won Best Marrow. Again. Gerald is demanding a recount.")