extends RigidBody3D
## A bucket. Fill it at the well or fountain (E), pour it out with F.
## Pouring on a campfire puts it out. Pouring on a villager... they'll notice.

@onready var carry: Carryable = $Carryable


func on_use(player: Player) -> void:
	if carry.item_id != "bucket_water":
		EventBus.notify.emit("The bucket is empty. Fill it at the well or the fountain.")
		return
	var spot := player.global_position + player.camera_rig.get_flat_basis() * Vector3.FORWARD * 1.4
	_splash_effect(spot)
	carry.become("bucket", "Bucket", "", "Water")
	SoundBank.play("splash", spot, 0.0, 1.1)
	# Who or what got wet?
	for n in get_tree().get_nodes_in_group("npc"):
		var npc := n as NPC
		if npc.visible and npc.global_position.distance_to(spot) < 1.8:
			npc.get_soaked()
			return
	for fire in get_tree().get_nodes_in_group("campfire"):
		if (fire as Node3D).global_position.distance_to(spot) < 2.2 and fire.lit:
			fire.extinguish()
			return
	for box in get_tree().get_nodes_in_group("flower_box"):
		if (box as Node3D).global_position.distance_to(spot) < 1.6:
			EventBus.notify.emit("You water the flowers. They look positively delighted.")
			return
	EventBus.notify.emit("Splosh.")


func _splash_effect(pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 30
	p.lifetime = 0.8
	p.explosiveness = 0.9
	p.direction = Vector3.UP
	p.spread = 60.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 3.5
	var mesh := SphereMesh.new()
	mesh.radius = 0.04
	mesh.height = 0.08
	mesh.radial_segments = 4
	mesh.rings = 2
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.6, 0.85, 1.0)
	mesh.material = m
	p.mesh = mesh
	get_tree().current_scene.add_child(p)
	p.global_position = pos + Vector3(0, 0.8, 0)
	p.emitting = true
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)
