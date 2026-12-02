class_name GroundSnap
extends Node3D
## Container that drops all its direct children onto the terrain when the
## game starts. Put roadside props, trees-you-placed-by-hand, markers etc.
## under one of these and you never have to worry about their height.
## A child's own Y position is treated as "height above the ground".

@export var height_offset := 0.0


func _ready() -> void:
	var terrain := get_tree().get_first_node_in_group("terrain") as Terrain
	if terrain == null:
		return
	for c in get_children():
		if c is Node3D:
			var n := c as Node3D
			var p := n.global_position
			p.y = terrain.sample_height(p.x, p.z) + height_offset + n.position.y
			n.global_position = p
