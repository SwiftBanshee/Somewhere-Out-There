class_name Breakable
extends Node
## Makes a RigidBody3D break into pieces when it hits something hard enough
## (thrown, dropped from a height, or hit by something fast).
## Add as a child of the RigidBody3D, next to its Carryable.

@export var break_speed := 6.5
@export var shard_color := Color(0.75, 0.42, 0.28)
@export var shard_count := 7
## Optional: something that falls out when it breaks (a note, an apple...).
@export var drop_scene: PackedScene
@export_multiline var break_message := ""

var _last_velocity := Vector3.ZERO
var _broken := false


func _ready() -> void:
	var b := get_parent() as RigidBody3D
	b.contact_monitor = true
	b.max_contacts_reported = maxi(b.max_contacts_reported, 3)
	b.body_entered.connect(_on_body_entered)


func _physics_process(_delta: float) -> void:
	var b := get_parent() as RigidBody3D
	if b and not b.freeze:
		_last_velocity = b.linear_velocity


func _on_body_entered(other: Node) -> void:
	if _broken:
		return
	var b := get_parent() as RigidBody3D
	var c := Interactable.find_on(b) as Carryable
	if c and c.is_carried():
		return
	var speed := _last_velocity.length()
	if other is RigidBody3D:
		speed = maxf(speed, (other as RigidBody3D).linear_velocity.length())
	if speed >= break_speed:
		smash()


func smash() -> void:
	if _broken:
		return
	_broken = true
	var b := get_parent() as RigidBody3D
	var pos := b.global_position
	var scene := get_tree().current_scene
	var mat := StandardMaterial3D.new()
	mat.albedo_color = shard_color
	for i in shard_count:
		var shard := RigidBody3D.new()
		shard.collision_layer = 0
		shard.collision_mask = 1
		shard.mass = 0.1
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		var s := Vector3(randf_range(0.06, 0.16), randf_range(0.03, 0.08), randf_range(0.06, 0.14))
		box.size = s
		cs.shape = box
		shard.add_child(cs)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = s
		bm.material = mat
		mi.mesh = bm
		shard.add_child(mi)
		scene.add_child(shard)
		shard.global_position = pos + Vector3(randf_range(-0.15, 0.15), randf_range(0.0, 0.2), randf_range(-0.15, 0.15))
		shard.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		shard.linear_velocity = Vector3(randf_range(-2.5, 2.5), randf_range(1.5, 4.0), randf_range(-2.5, 2.5))
		get_tree().create_timer(randf_range(3.0, 5.0)).timeout.connect(shard.queue_free)
	if drop_scene:
		var drop := drop_scene.instantiate() as Node3D
		scene.add_child(drop)
		drop.global_position = pos + Vector3(0, 0.25, 0)
	SoundBank.play("smash", pos, 0.0, randf_range(0.9, 1.15))
	EventBus.physics_impact.emit(pos, 8.0, b)
	if break_message != "":
		EventBus.notify.emit(break_message)
	DiscoveryManager.find_secret("oops")
	EventBus.player_deed.emit("smash", {}, pos)
	var c := Interactable.find_on(b) as Carryable
	if c and c.is_carried():
		c.consume()
	else:
		b.queue_free()
