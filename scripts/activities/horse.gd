class_name RideableHorse
extends AnimatableBody3D
## Clover, Hollow Farm's horse. E to climb on, E (aiming at nothing) to slide off.
## Walks, gallops with Shift, jumps with Space, won't go into deep water.
## Left alone she grazes where you got off; overnight she wanders home to the meadow.
## Uses the same mount slot as the bicycle (player.bike), with her own speeds.

# What the player's controller and visuals read from whatever they're riding:
var ride_kind := "horse"
var ride_speed := 8.5
var ride_sprint := 15.0
var can_jump := true
var wet_depth := 0.9
var wet_message := "Clover plants her hooves at the water's edge. You slide off."
var ride_hint := "[E] Get down    [Shift] Gallop    [Space] Jump"
var seat_lift := 1.17

var rider: Player = null
var horse_name := "Clover"
var home := Vector3.ZERO     ## middle of her meadow
var model: AnimalModel
var _interact: CallbackInteract
var _terrain: Terrain
var _target := Vector3.ZERO
var _wait := 2.0
var _speed := 0.0
var _rides := 0


func _ready() -> void:
	add_to_group("horse")
	sync_to_physics = false
	collision_layer = 8
	collision_mask = 0
	_terrain = get_tree().get_first_node_in_group("terrain") as Terrain
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.8, 1.6, 2.2)
	cs.shape = box
	cs.position.y = 1.0
	add_child(cs)
	model = AnimalModel.build("horse")
	if model:
		add_child(model)
	_interact = CallbackInteract.new()
	_interact.name = "Interact"
	_interact.display_name = horse_name
	_interact.prompt_fn = func() -> String: return "Ride %s" % horse_name
	_interact.use_fn = func(by: Node) -> void:
		if by is Player:
			mount(by as Player)
	add_child(_interact)
	_target = global_position
	TimeManager.day_changed.connect(func(_d: int) -> void:
		if rider == null and global_position.distance_to(home) > 12.0:
			_place(home))


func _place(p: Vector3) -> void:
	p.y = _terrain.sample_height(p.x, p.z) if _terrain else p.y
	global_position = p
	_target = p


func mount(p: Player) -> void:
	if rider or p.bike or p.state != Player.State.NORMAL:
		return
	if p.interactor.is_carrying() and p.interactor.carried_body().mass > 3.0:
		EventBus.notify.emit("%s eyes what you're carrying and decides no. Put it down first." % horse_name)
		return
	rider = p
	p.bike = self
	p.visual.riding = true
	collision_layer = 0
	_interact.enabled = false
	SoundBank.play("thud", global_position, -12.0, 1.4)
	_rides += 1
	if not DiscoveryManager.has_secret("saddle_up"):
		EventBus.notify.emit("Up you get! [Shift] to gallop, [Space] to jump, [E] to get down. %s knows the way home if you don't." % horse_name)
	DiscoveryManager.find_secret("saddle_up")


func dismount(message := "") -> void:
	if rider == null:
		return
	var p := rider
	rider = null
	p.bike = null
	p.visual.riding = false
	# Slide off to the side; Clover stays where she is.
	var side := p.visual.global_basis.x.normalized()
	var spot := p.global_position + side * 1.0
	if _terrain:
		spot.y = maxf(spot.y, _terrain.sample_height(spot.x, spot.z))
	p.global_position = spot + Vector3(0, 0.1, 0)
	collision_layer = 8
	_interact.enabled = true
	_target = global_position
	_wait = randf_range(4.0, 8.0)
	if message != "":
		EventBus.notify.emit(message)


func _physics_process(delta: float) -> void:
	if rider:
		rotation.y = rider.visual.global_rotation.y
		var pos := rider.global_position
		if rider.is_on_floor() and _terrain:
			pos.y = _terrain.sample_height(pos.x, pos.z)
		global_position = pos  # (the saddle sits right under the rider)
		if model:
			var hv := rider.get_horizontal_speed()
			if not rider.is_on_floor() and rider.velocity.y > 0.5:
				model.play_for("Gallop", 1.0, 0.1)
			else:
				model.drive(hv, 6.0)
		return
	# Left to herself: graze, amble a few steps, graze again.
	var flat := _target - global_position
	flat.y = 0.0
	if flat.length() < 0.3:
		_speed = 0.0
		_wait -= delta
		if model:
			model.play_for("Eating" if fmod(_wait, 7.0) > 2.5 else "Idle", 0.8)
		if _wait <= 0.0:
			var around := home if global_position.distance_to(home) < 14.0 else global_position
			var a := randf() * TAU
			_target = around + Vector3(cos(a), 0, sin(a)) * randf_range(1.5, 6.0)
			_wait = randf_range(6.0, 14.0)
		return
	_speed = move_toward(_speed, 1.1, delta * 1.5)
	var step := flat.normalized() * minf(_speed * delta, flat.length())
	var p := global_position + step
	p.y = _terrain.sample_height(p.x, p.z) if _terrain else p.y
	global_position = p
	rotation.y = lerp_angle(rotation.y, atan2(-step.x, -step.z), 1.0 - exp(-4.0 * delta))
	if model:
		model.drive(_speed, 3.0)
