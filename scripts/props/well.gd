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
	rb.freeze = true
	rb.collision_layer = 0
	rb.collision_mask = 0
	var tw := create_tween()
	tw.tween_property(rb, "global_position", rb.global_position - Vector3(0, 2.5, 0), 0.6).set_ease(Tween.EASE_IN)
	tw.tween_callback(rb.queue_free)
	EventBus.notify.emit("It falls for a long, long time...")
	await get_tree().create_timer(2.6).timeout
	SoundBank.play("plip", global_position, -6.0)
	EventBus.notify.emit("...plip.")
	DiscoveryManager.find_secret("wishing_well")
