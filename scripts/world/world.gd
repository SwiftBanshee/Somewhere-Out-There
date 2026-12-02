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
	TimeManager.reset(8.0)
	TimeManager.running = true
	nature.build()
	_build_boundaries()
	var sp := spawn.global_position
	sp.y = terrain.sample_height(sp.x, sp.z) + 0.1
	player.spawn_at(sp, spawn.global_rotation.y)
	($NPCManager as NPCManager).start()
	($TownEvents as TownEvents).start()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	DevTools.on_world_ready(self)
	if DevTools.args.is_empty():
		await get_tree().create_timer(1.2).timeout
		EventBus.big_title.emit("Somewhere Out There", "The bus is gone. The road goes on. Have a look around.")


func _build_boundaries() -> void:
	var walls := StaticBody3D.new()
	walls.name = "WorldBoundary"
	walls.collision_layer = 1 | 4
	add_child(walls)
	var l := world_limit
	for side in [Vector3(l, 0, 0), Vector3(-l, 0, 0), Vector3(0, 0, l), Vector3(0, 0, -l)]:
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2, 300, l * 2.2) if side.x != 0 else Vector3(l * 2.2, 300, 2)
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
		zbox.size = Vector3(8, 300, l * 2.2) if side.x != 0 else Vector3(l * 2.2, 300, 8)
		zcs.shape = zbox
		zone.add_child(zcs)
		add_child(zone)
		zone.position = side - side.normalized() * 4.0
