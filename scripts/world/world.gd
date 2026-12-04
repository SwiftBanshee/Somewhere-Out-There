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
	# Small finds are different every playthrough (or fixed with --seed=N for testing).
	var seed_value := int(DevTools.args.get("seed", str(randi())))
	if not save.is_empty():
		seed_value = int((save.get("wild_finds", {}) as Dictionary).get("seed", seed_value))
	await ($WildFinds as WildFinds).start(seed_value)
	SaveGame.tag_items(self)
	if not save.is_empty():
		SaveGame.apply(self, save)
	revival.apply_all()
	($Regions as RegionStreamer).start(self)
	($WeatherView as WeatherView).start(self)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Story.begin(save.is_empty())
	DevTools.on_world_ready(self)
	if (DevTools.args.is_empty() or DevTools.args.has("asnew")) and save.is_empty():
		await get_tree().create_timer(1.2).timeout
		EventBus.big_title.emit("Somewhere Out There", "The bus is gone. The road goes on. Hollow Farm is somewhere ahead.")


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
