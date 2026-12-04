extends StaticBody3D
## Campfire: light it / put it out, throw firewood on it, don't stand in it.

@export var lit := true

@onready var light: OmniLight3D = $Light
@onready var flames: GPUParticles3D = $Flames
@onready var fuel_area: Area3D = $FuelArea
@onready var interact: Interactable = $Interactable

var _t := 0.0
var _boost := 0.0
var _ouch_cooldown := 0.0


func _ready() -> void:
	add_to_group("campfire")
	interact.interacted.connect(_on_interacted)
	fuel_area.body_entered.connect(_on_body_entered)
	_apply()


func _apply() -> void:
	flames.emitting = lit
	light.visible = lit
	interact.action_text = "Put out" if lit else "Light"


func _on_interacted(_by: Node) -> void:
	lit = not lit
	_apply()
	EventBus.notify.emit("The fire crackles to life." if lit else "You smother the fire. Smoke curls into the air.")


## Put the fire out (water poured on it).
func extinguish() -> void:
	if not lit:
		return
	lit = false
	_apply()
	SoundBank.play("splash", global_position, 0.0, 0.7)
	EventBus.notify.emit("HSSSSSS. A big cloud of steam. The fire is out.")
	DiscoveryManager.find_secret("fire_safety")


## ItemReceiver hooks: water puts the fire out, firewood feeds it, food cooks.
func can_receive(item: Carryable) -> bool:
	return item.item_id == "firewood" or lit


func on_item_used(_by: Node, item: Carryable, _receiver: ItemReceiver) -> void:
	if item.item_id == "bucket_water":
		item.become("bucket", "Bucket", "", "Water")
		extinguish()
	elif item.item_id == "apple":
		item.become("baked_apple", "Baked Apple")
		item.tint(Color(0.55, 0.25, 0.12))
		_cooked("You roast the apple over the flames. It smells like autumn.")
	elif item.item_id == "fish":
		item.become("cooked_fish", "Cooked " + item.display_name)
		item.tint(Color(0.7, 0.45, 0.25))
		_cooked("You cook the fish over the fire. Sizzle sizzle.")
	elif item.item_id == "firewood":
		_feed()
		item.consume()


func _cooked(message: String) -> void:
	Progress.add_xp("cooking", 3)
	_boost = 1.5
	SoundBank.play("static", global_position, -14.0, 1.6)
	EventBus.notify.emit(message)
	DiscoveryManager.find_secret("chef")


func _feed() -> void:
	var was_lit := lit
	lit = true
	_apply()
	_boost = 4.0
	EventBus.notify.emit("The fire roars happily." if was_lit else "The firewood catches. The fire crackles back to life.")
	DiscoveryManager.find_secret("bonfire")


func _process(delta: float) -> void:
	_t += delta
	_ouch_cooldown -= delta
	_boost = maxf(_boost - delta * 1.5, 0.0)
	light.light_energy = (2.0 + sin(_t * 13.0) * 0.25 + sin(_t * 7.3) * 0.2 + _boost) if lit else 0.0
	flames.speed_scale = 1.0 + _boost * 0.4


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		if lit and _ouch_cooldown <= 0.0:
			_ouch_cooldown = 2.0
			var away := body.global_position - global_position
			away.y = 0.0
			(body as Player).launch(away.normalized() * 4.0 + Vector3(0, 4.5, 0))
			EventBus.notify.emit("Ouch! Hot hot hot.")
		return
	if not body is RigidBody3D:
		return
	var c := Interactable.find_on(body) as Carryable
	if c == null or c.is_carried():
		return
	if body.is_in_group("firewood"):
		_feed()
		await get_tree().create_timer(0.4).timeout
		if is_instance_valid(body):
			body.queue_free()
	elif lit:
		(body as RigidBody3D).linear_velocity = Vector3(randf_range(-2, 2), 7, randf_range(-2, 2))
		EventBus.notify.emit("The fire spits the %s back out. It wants wood." % c.display_name.to_lower())
