extends Node3D
## Top-level world script: starts the clock, scatters nature, builds the
## invisible map edges and drops the player at the bus stop.

@export var world_limit := 136.0

@onready var terrain: Terrain = $Terrain
@onready var nature: Nature = $Nature
@onready var player: Player = $Player
@onready var spawn: Marker3D = $SpawnPoint

const ZONE_SCRIPT := preload("res://scripts/world/discovery_zone.gd")


func _ready() -> void:
	# Black until the world is built: otherwise the first frames show the half-built world
	# through your own eyes (from inside your head, before your body is hidden).
	var cover := CanvasLayer.new()
	cover.layer = 120
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.add_child(black)
	add_child(cover)
	get_tree().paused = false
	EventBus.input_locked = false
	DiscoveryManager.reset()
	Progress.reset()
	Story.reset()
	TimeManager.reset(8.0)
	Weather.reset()
	TimeManager.running = true
	var save := SaveGame.pending  # set by the title screen's Continue
	SaveGame.pending = {}
	($Cove as BrindleCove).build(self)  # before nature, so trees keep clear of the houses
	var extras := FernhollowExtras.new()
	extras.name = "Extras"
	add_child(extras)
	extras.build(self)
	var bay := TheBay.new()
	bay.name = "Bay"
	add_child(bay)
	bay.build(self)
	var route := RouteZero.new()
	route.name = "RouteZero"
	add_child(route)
	route.build(self)
	var cozy := CozySpots.new()
	cozy.name = "CozySpots"
	add_child(cozy)
	cozy.build(self)  # (before nature, so nothing grows through the bushes and the swing tree)
	nature.build()
	var forest := ForestAtmosphere.new()
	forest.name = "ForestAtmosphere"
	add_child(forest)
	forest.build(terrain, world_limit - 6.0)
	_build_boundaries()
	var sp := spawn.global_position
	sp.y = terrain.sample_height(sp.x, sp.z) + 0.1
	player.spawn_at(sp, spawn.global_rotation.y)
	($NPCManager as NPCManager).start()
	extras.after_villagers()
	bay.sync(false)
	route.sync(false)
	($TownEvents as TownEvents).start()
	($Wildlife as Wildlife).start()
	($Exploration as Exploration).start()
	($Homes as Homes).start()
	($Pastimes as Pastimes).start(self)
	var revival := RevivalWorld.new()
	revival.name = "Revival"
	add_child(revival)
	revival.start(self)
	var board: CanvasLayer = preload("res://scripts/ui/board_ui.gd").new()
	board.name = "BoardUI"
	add_child(board)
	var kitchen: CanvasLayer = preload("res://scripts/ui/kitchen_ui.gd").new()
	kitchen.name = "KitchenUI"
	add_child(kitchen)
	var finale := Finale.new()
	finale.name = "Finale"
	add_child(finale)
	add_child(FarmAnimals.new())  # (empty if the animal model files aren't there)
	var safety := ItemSafety.new()
	safety.name = "ItemSafety"
	add_child(safety)
	safety.start(self)
	var ice := FrozenLake.new()
	ice.name = "FrozenLake"
	add_child(ice)
	ice.start(terrain)
	var leaps := FishLeaps.new()
	leaps.name = "FishLeaps"
	add_child(leaps)
	leaps.start(terrain, player)
	_dress_old_bus()
	var epilogue := Epilogue.new()
	epilogue.name = "Epilogue"
	add_child(epilogue)
	# Small finds are different every playthrough (or fixed with --seed=N for testing).
	var seed_value := int(DevTools.args.get("seed", str(randi())))
	if not save.is_empty():
		seed_value = int((save.get("wild_finds", {}) as Dictionary).get("seed", seed_value))
	await ($WildFinds as WildFinds).start(seed_value)
	SaveGame.tag_items(self)
	if not save.is_empty():
		SaveGame.apply(self, save)
	revival.apply_all()
	cozy.refresh()  # (today's picked bushes and snowmen, from the save)
	($Regions as RegionStreamer).start(self)
	($WeatherView as WeatherView).start(self)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Story.begin(save.is_empty())
	DevTools.on_world_ready(self)
	var cutscene := Cutscene.new()
	cutscene.name = "Cutscene"
	add_child(cutscene)
	if ((DevTools.args.is_empty() or DevTools.args.has("asnew")) and save.is_empty()) or DevTools.args.has("intro"):
		cutscene.play_arrival()  # how you got here: the letter, the bus, the stop
	if (save.is_empty() and not Story.flags.has("trained") and (DevTools.args.is_empty() or DevTools.args.has("asnew"))) or DevTools.args.has("training"):
		var training := Training.new()
		training.name = "Training"
		add_child(training)  # walk, jump, first person: after the intro
	player.camera_rig.refresh_body()  # (the model's all there now: hide it again if you're in first person)
	player.camera_rig.snap_to_target()
	await get_tree().process_frame
	var lift := create_tween()
	lift.tween_property(black, "modulate:a", 0.0, 0.35)
	lift.tween_callback(cover.queue_free)
	if DevTools.args.has("reveal"):  # dev: --projects=square --reveal=square
		cutscene.play_reveal(String(DevTools.args["reveal"]))
	if DevTools.args.has("moment"):  # dev: --moment=chapter:decline | dot
		cutscene.play_moment(String(DevTools.args["moment"]))
	if DevTools.args.has("firstride"):  # dev: --flag=bus_runs --firstride
		($Pastimes as Pastimes).ride_bus("fernhollow", player)


func _build_boundaries() -> void:
	var walls := StaticBody3D.new()
	walls.name = "WorldBoundary"
	walls.collision_layer = 1 | 4
	add_child(walls)
	var l := world_limit
	var east := l + terrain.east_extent  # the map reaches further east, to Brindle Cove
	var mid_x := (east - l) * 0.5
	var width := east + l
	for side in [Vector3(east, 0, 0), Vector3(-l, 0, 0), Vector3(mid_x, 0, l), Vector3(mid_x, 0, -l)]:
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2, 300, l * 2.2) if absf(side.z) < 1.0 else Vector3(width * 1.05, 300, 2)
		cs.shape = box
		cs.position = side
		walls.add_child(cs)
		# A trigger just inside each wall for the "edge of the world" secret.
		var zone := Area3D.new()
		zone.set_script(ZONE_SCRIPT)
		zone.collision_layer = 16
		zone.collision_mask = 2
		zone.set("secret_id", "edge")
		zone.set("message", "The road goes on, but your feet decide: not yet.")
		var zcs := CollisionShape3D.new()
		var zbox := BoxShape3D.new()
		zbox.size = Vector3(8, 300, l * 2.2) if absf(side.z) < 1.0 else Vector3(width * 1.05, 300, 8)
		zcs.shape = zbox
		zone.add_child(zcs)
		add_child(zone)
		var inward := Vector3(-signf(side.x), 0, 0) if absf(side.z) < 1.0 else Vector3(0, 0, -signf(side.z))
		zone.position = side + inward * 4.0

## The bus in the barn: the imported bus body (Route 0 yellow), if its file is there.
func _dress_old_bus() -> void:
	var bus := get_node_or_null("Locations/HollowFarm/Barn/OldBus") as Node3D
	if bus == null:
		return
	# Two bare bulbs in the barn, either side of the bus, so you can see what's parked in there.
	for side in [-1.0, 1.0]:
		var bulb := OmniLight3D.new()
		bulb.name = "BarnBulb%d" % (1 if side < 0.0 else 2)
		bulb.light_color = Color(1.0, 0.85, 0.6)
		bulb.light_energy = 1.4
		bulb.omni_range = 7.5
		bus.get_parent().add_child(bulb)
		bulb.position = Vector3(0, 2.9, side * 2.6)
	var model := VehicleModel.build("Bus.fbx", 7.0, true, PI, {
		"Top": Color(0.93, 0.72, 0.2), "Bottom": Color(0.86, 0.6, 0.15), "Windows": Color(0.5, 0.66, 0.78),
		"Details": Color(0.24, 0.24, 0.27), "Bumper": Color(0.62, 0.62, 0.64), "Lights": Color(1.0, 0.9, 0.62),
		"Material": Color(0.1, 0.1, 0.11)})
	if model == null:
		return
	for n in ["Body", "Stripe", "Windows", "Windshield", "W1", "W2", "W3", "W4"]:
		var part := bus.get_node_or_null(n) as Node3D
		if part:
			part.visible = false
	bus.add_child(model)
