class_name ItemSafety
extends Node
## A safety net for loose objects. Something thrown hard enough can slip through
## the ground and fall forever: lost (a key or the strange fragment could stall the
## story) and still costing physics time. Every couple of seconds, anything far
## below the world is put back down near you.

const FLOOR := -25.0      ## deeper than any lake bed, cave or cellar
const EVERY := 2.0

var rescued := 0          ## how many objects it has caught (for checks)
var _player: Node3D
var _terrain: Terrain
var _t := 0.0


func start(world: Node) -> void:
	_player = world.get_node("Player") as Node3D
	_terrain = world.get_node("Terrain") as Terrain


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or _player == null:
		return
	_t = EVERY
	for n in get_tree().get_nodes_in_group("items"):
		var b := n as RigidBody3D
		if b == null or b.freeze or not b.is_inside_tree() or b.global_position.y > FLOOR:
			continue
		var at := _player.global_position + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8))
		at.y = _terrain.sample_height(at.x, at.z) + 0.6 if _terrain else _player.global_position.y + 0.6
		b.global_position = at
		b.linear_velocity = Vector3.ZERO
		b.angular_velocity = Vector3.ZERO
		rescued += 1
