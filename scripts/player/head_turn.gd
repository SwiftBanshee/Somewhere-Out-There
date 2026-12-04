class_name HeadTurn
extends SkeletonModifier3D
## Turns the character's Head bone a little on top of whatever animation is
## playing, so they can glance at things (see CharacterVisual.look_target).

var yaw := 0.0
var pitch := 0.0


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var i := sk.find_bone("Head")
	if i < 0 or (absf(yaw) < 0.001 and absf(pitch) < 0.001):
		return
	var pose := sk.get_bone_global_pose(i)
	var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	pose.basis = turn * pose.basis
	sk.set_bone_global_pose(i, pose)
