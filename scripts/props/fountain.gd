extends StaticBody3D
## Town fountain. Objects float in it. One particular duck is very happy here.

@onready var pool: WaterVolume = $Pool


func _ready() -> void:
	pool.body_entered.connect(_on_body_entered)


## Controlled by the fountain valve (a Switch).
func on_switch(on: bool) -> void:
	($Jet as GPUParticles3D).emitting = on


func on_item_used(_by: Node, item: Carryable, _receiver: ItemReceiver) -> void:
	item.become("bucket_water", "Bucket of Water", "Water")
	SoundBank.play("splash", global_position, -6.0, 1.3)
	EventBus.notify.emit("You scoop up some fountain water. It smells faintly of pennies.")


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("rubber_duck"):
		await get_tree().create_timer(0.8).timeout
		if is_instance_valid(body) and pool.overlaps_body(body):
			EventBus.notify.emit("The rubber duck bobs contentedly. It has found its purpose.")
			DiscoveryManager.find_secret("duck_home")
