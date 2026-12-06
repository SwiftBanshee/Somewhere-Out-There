class_name RegionStreamer
extends Node
## Keeps the world light as it grows: places far from the player "sleep".
## A sleeping place isn't drawn and its scripts and physics pause; it wakes
## up, exactly as it was, when you come back within range. (Villagers, animals
## and the terrain itself are always awake - they have their own cheap far-away modes.)
##
## TO ADD A REGION: add [node path, centre x, centre z, radius] to REGIONS.

const REGIONS := [
	["Locations/Fernhollow", 0.0, 15.0, 55.0],
	["Locations/HollowFarm", 92.0, 34.0, 25.0],
	["Locations/Lake", -42.0, -58.0, 35.0],
	["Locations/Campsite", -18.0, -104.0, 15.0],
	["Locations/LookoutHill", -86.0, 40.0, 15.0],
	["Locations/ForestCabin", 61.0, -69.0, 10.0],
	["Locations/HiddenCave", 74.0, -36.0, 10.0],
	["Locations/BusStop", 15.0, 90.0, 10.0],
	["Locations/BrindleCove", 310.0, -10.0, 75.0],
	["Locations/TheBay", 355.0, 0.0, 50.0],
]
const WAKE_RANGE := 190.0   ## wake when you're this close to a region's edge
const SLEEP_RANGE := 230.0  ## ...and sleep again past this (a gap stops flickering)

var asleep: Dictionary = {}  ## path -> true
var _player: Node3D
var _timer := 0.0
var _world: Node


func start(world: Node) -> void:
	_world = world
	_player = world.get_node("Player")


func _process(delta: float) -> void:
	if _player == null:
		return
	var m := _world.get_node_or_null("NPCManager") as NPCManager
	if m and not m.ready_done:
		return  # let the villagers map out their routes with everything awake
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.5
	update_now()


func update_now() -> void:
	var at := _player.global_position
	var cam := get_viewport().get_camera_3d()
	if cam and cam.name == "CutsceneCamera":
		at = cam.global_position  # a cutscene looking somewhere far: wake what it sees
	var p := Vector2(at.x, at.z)
	for r in REGIONS:
		var node := _world.get_node_or_null(String(r[0])) as Node3D
		if node == null:
			continue
		var d := p.distance_to(Vector2(r[1], r[2])) - float(r[3])
		var sleeping := asleep.has(r[0])
		if sleeping and d < WAKE_RANGE:
			_set_awake(node, true)
			asleep.erase(r[0])
		elif not sleeping and d > SLEEP_RANGE:
			_set_awake(node, false)
			asleep[r[0]] = true


func _set_awake(node: Node3D, awake: bool) -> void:
	node.visible = awake
	node.process_mode = Node.PROCESS_MODE_INHERIT if awake else Node.PROCESS_MODE_DISABLED


## Wake everything (before saving or loading, so nothing is missed).
func wake_all() -> void:
	for path in asleep.keys():
		var node := _world.get_node_or_null(String(path)) as Node3D
		if node:
			_set_awake(node, true)
	asleep.clear()
