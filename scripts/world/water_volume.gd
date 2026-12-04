class_name WaterVolume
extends Area3D
## A body of water: floats physics objects and lets the player wade/swim.
## The water surface is `surface_offset` metres above this node's origin.

@export var surface_offset := 0.0
@export var buoyancy := 15.0
@export var drag := 2.2

var _bodies: Array[RigidBody3D] = []


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func get_surface_y() -> float:
	return global_position.y + surface_offset


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("fish"):
		var fc := Interactable.find_on(body) as Carryable
		if fc and not fc.is_carried():
			EventBus.notify.emit("The fish slips back into the water and swims off, grateful.")
			SoundBank.play("splash", body.global_position, -6.0, 1.4)
			body.queue_free()
			return
	if body is RigidBody3D:
		var rb := body as RigidBody3D
		var c := Interactable.find_on(rb)
		if c is Carryable and not (c as Carryable).floats:
			return
		_bodies.append(rb)
		if rb.linear_velocity.length() > 2.5:
			SoundBank.play("splash", rb.global_position, -4.0, randf_range(0.9, 1.2))
	elif body.has_method("enter_water"):
		body.enter_water(self)


func _on_body_exited(body: Node3D) -> void:
	if body is RigidBody3D:
		_bodies.erase(body)
	elif body.has_method("exit_water"):
		body.exit_water(self)


func _physics_process(delta: float) -> void:
	var surface := get_surface_y()
	for i in range(_bodies.size() - 1, -1, -1):
		var b := _bodies[i]
		if not is_instance_valid(b):
			_bodies.remove_at(i)
			continue
		if not b.is_inside_tree() or not b.can_process():
			continue  # asleep in a far-away region (see RegionStreamer)
		var depth := surface - b.global_position.y + 0.1
		if depth <= 0.0:
			continue
		var f := clampf(depth * 2.0, 0.0, 1.0)
		b.apply_central_force(Vector3.UP * buoyancy * b.mass * f)
		b.linear_velocity *= 1.0 - drag * delta * f
		b.angular_velocity *= 1.0 - drag * delta * f
