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
	if _roast_t >= 0.0:
		_finish_roast()  # (E while roasting pulls the marshmallow out)
		return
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
	elif item.item_id == "marshmallow" and _roast_t < 0.0:
		item.consume()
		_start_roast()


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


# --- Toasting marshmallows ------------------------------------------------------------
# Hold one in the flames (E with it in your hands), then E again to pull it out.
# White -> golden -> brown -> on fire. Golden is 3.2-4.4 seconds in.

const GOLDEN := Vector2(3.2, 4.4)
const ALIGHT := 7.0

var _roast_t := -1.0          ## seconds it's been in the fire (-1 = not roasting)
var _roast: Node3D            ## the stick and marshmallow you're holding in
var _roast_mat: StandardMaterial3D
var _cue := 0


func _start_roast() -> void:
	_roast_t = 0.0
	_cue = 0
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var toward := (player.global_position - global_position) if player else Vector3.BACK
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.01 else Vector3.BACK
	_roast = Node3D.new()
	add_child(_roast)
	_roast.global_position = global_position + toward * 0.45 + Vector3(0, 0.55, 0)
	_roast.look_at(_roast.global_position + toward, Vector3.UP)  # stick points back at you
	var stick := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.008
	sm.bottom_radius = 0.01
	sm.height = 0.7
	sm.radial_segments = 5
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.32, 0.22, 0.14)
	sm.material = wood
	stick.mesh = sm
	stick.rotation.x = PI * 0.5
	stick.position.z = -0.25
	_roast.add_child(stick)
	var m := MeshInstance3D.new()
	var mm := CylinderMesh.new()
	mm.top_radius = 0.03
	mm.bottom_radius = 0.03
	mm.height = 0.055
	mm.radial_segments = 8
	_roast_mat = StandardMaterial3D.new()
	_roast_mat.albedo_color = Color(0.98, 0.96, 0.92)
	mm.material = _roast_mat
	m.mesh = mm
	m.rotation.x = PI * 0.5
	m.position.z = 0.12
	_roast.add_child(m)
	interact.action_text = "Pull out the marshmallow"
	SoundBank.play("static", global_position, -16.0, 2.0)
	EventBus.notify.emit("You hold the marshmallow over the flames. Turn it slowly... [E] to pull it out.")


func _update_roast(delta: float) -> void:
	if _roast_t < 0.0:
		return
	_roast_t += delta
	var c: Color
	if _roast_t < GOLDEN.x:
		c = Color(0.98, 0.96, 0.92).lerp(Color(0.95, 0.82, 0.55), _roast_t / GOLDEN.x)
	elif _roast_t < GOLDEN.y:
		c = Color(0.92, 0.7, 0.35)
	elif _roast_t < ALIGHT:
		c = Color(0.92, 0.7, 0.35).lerp(Color(0.3, 0.17, 0.08), (_roast_t - GOLDEN.y) / (ALIGHT - GOLDEN.y))
	else:
		c = Color(0.08, 0.06, 0.05)
	_roast_mat.albedo_color = c
	if _cue == 0 and _roast_t >= GOLDEN.x:
		_cue = 1
		SoundBank.play("plip", global_position, -12.0, 1.5)  # a soft sizzle: it's golden now
	if _cue == 1 and _roast_t >= ALIGHT:
		_cue = 2
		_roast_mat.emission_enabled = true
		_roast_mat.emission = Color(1.0, 0.45, 0.1)
		_roast_mat.emission_energy_multiplier = 2.5
		SoundBank.play("whoosh", global_position, -10.0, 1.6)
		EventBus.notify.emit("It's on fire! Quick - [E]!")
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if _roast_t > ALIGHT + 3.0 or not lit or (player and player.global_position.distance_to(global_position) > 5.0):
		_finish_roast()  # wandered off, the fire went out, or left it far too long


func _finish_roast() -> void:
	var t := _roast_t
	_roast_t = -1.0
	if _roast:
		_roast.queue_free()
		_roast = null
	interact.action_text = "Put out" if lit else "Light"
	var line := ""
	if t < 1.5:
		line = "Still cold in the middle. You eat it anyway. It tastes of patience you didn't have."
	elif t < GOLDEN.x:
		line = "Warm and squidgy, barely coloured. Nice. Could have gone longer."
	elif t < GOLDEN.y:
		line = "Golden brown all over, gooey in the middle. Perfect. You close your eyes for a second."
		DiscoveryManager.find_secret("golden_brown")
	elif t < ALIGHT:
		line = "Dark and caramelly, crisp outside. Some people swear this is the best way."
	else:
		line = "A small charcoal briquette on a stick. You blow it out and eat it. Crunchy."
	Progress.add_xp("cooking", 1)
	SoundBank.play("munch", global_position, -8.0)
	EventBus.notify.emit(line)


func _process(delta: float) -> void:
	_update_roast(delta)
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
