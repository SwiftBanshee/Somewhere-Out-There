extends StaticBody3D
## An old well. Drop things in. Don't jump in.

@onready var shaft: Area3D = $Shaft


func _ready() -> void:
	shaft.body_entered.connect(_on_body_entered)


## Called by the ItemReceiver child: fill a carried bucket.
func on_item_used(_by: Node, item: Carryable, _receiver: ItemReceiver) -> void:
	item.become("bucket_water", "Bucket of Water", "Water")
	SoundBank.play("splash", global_position, -6.0, 1.3)
	EventBus.notify.emit("You lower the bucket and haul it back up, full of cold, clear water.")


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		var p := body as Player
		p.velocity = Vector3.ZERO
		p.global_position = global_position + global_basis.z * 2.0 + Vector3(0, 0.3, 0)
		EventBus.notify.emit("You climb back out, damp and embarrassed. That was a bad idea.")
		SoundBank.play("splash", global_position, -2.0, 0.7)
		DiscoveryManager.find_secret("well_diver")
		return
	if not body is RigidBody3D:
		return
	var c := Interactable.find_on(body) as Carryable
	if c and c.is_carried():
		return
	var rb := body as RigidBody3D
	if rb.has_meta("well_returned") and Time.get_ticks_msec() - int(rb.get_meta("well_returned")) < 3000:
		return  # just spat out: don't swallow it again straight away
	var keep := c != null and not _ordinary(c.item_id)
	var layer := rb.collision_layer
	var mask := rb.collision_mask
	rb.freeze = true
	rb.collision_layer = 0
	rb.collision_mask = 0
	var tw := create_tween()
	tw.tween_property(rb, "global_position", rb.global_position - Vector3(0, 2.5, 0), 0.6).set_ease(Tween.EASE_IN)
	if keep:
		tw.tween_callback(func() -> void: rb.visible = false)
	else:
		tw.tween_callback(rb.queue_free)
	EventBus.notify.emit("It falls for a long, long time...")
	await get_tree().create_timer(2.6).timeout
	SoundBank.play("plip", global_position, -6.0)
	DiscoveryManager.find_secret("wishing_well")
	if not keep:
		EventBus.notify.emit("...plip.")
		return
	# Things that matter (keys, rods, quest things, furniture...) don't stay lost.
	await get_tree().create_timer(1.2).timeout
	if not is_instance_valid(rb):
		return
	SoundBank.play("splash", global_position, -4.0, 0.9)
	EventBus.notify.emit("...plip. Then a wet SPLOOSH, and the well spits it back out. Some things don't want to be lost.")
	rb.global_position = global_position + global_basis.z * 1.6 + Vector3(0, 0.8, 0)
	rb.visible = true
	rb.collision_layer = layer
	rb.collision_mask = mask
	rb.freeze = false
	rb.linear_velocity = global_basis.z * 2.0 + Vector3(0, 2.0, 0)
	rb.set_meta("well_returned", Time.get_ticks_msec())


## Food, fish, junk: fine to lose (there's more where that came from).
func _ordinary(item_id: String) -> bool:
	var spec: Dictionary = Progress.ITEMS.get(item_id, {})
	if spec.is_empty():
		return false  # not a shop/bag item: a one-off (gnome, furniture, quest thing)
	return int(spec.get("sell", 0)) > 0 or String(item_id).begins_with("seeds_")
