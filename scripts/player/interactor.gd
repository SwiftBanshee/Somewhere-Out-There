class_name Interactor
extends Node
## Finds what the player is aiming at, shows the prompt, and handles
## picking up / carrying / dropping / throwing objects.

signal prompt_changed(text: String)
signal charge_changed(value: float)  ## 0..1 while charging a throw, -1 when hidden.

@export var reach := 3.2
@export var hold_strength := 14.0
@export var min_throw_speed := 5.0
@export var max_throw_speed := 19.0
@export var charge_time := 0.8

var player: Player
var focused: Interactable = null
var carried: Carryable = null

var _charging := false
var _charge := 0.0
var _prompt := ""
var _saved_damp := 0.0


func _ready() -> void:
	player = get_parent() as Player


func is_carrying() -> bool:
	return carried != null and is_instance_valid(carried) and is_instance_valid(carried.get_body())


func carried_body() -> RigidBody3D:
	return carried.get_rigid_body() if is_carrying() else null


func is_carrying_heavy() -> bool:
	return is_carrying() and carried_body().mass > 15.0


func _physics_process(delta: float) -> void:
	if carried != null and not is_carrying():
		_release()  # carried object was destroyed (e.g. thrown down a well)
	if is_carrying():
		_update_carry()
		focused = _scan_receiver() if is_carrying() and not EventBus.input_locked else null
	elif player.state == Player.State.NORMAL and not EventBus.input_locked:
		focused = _scan()
	else:
		focused = null
	if _charging:
		_charge = minf(_charge + delta / charge_time, 1.0)
		charge_changed.emit(_charge)
	_update_prompt()


func _raycast() -> Dictionary:
	var cam := player.camera_rig.camera
	var from := cam.global_position
	var to := from + player.camera_rig.get_aim_direction() * (player.camera_rig.spring.get_hit_length() + reach + 0.5)
	var exclude: Array[RID] = [player.get_rid()]
	if is_carrying():
		exclude.append(carried_body().get_rid())
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 | 4 | 8 | 32, exclude)
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return {}
	var hit_pos: Vector3 = hit["position"]
	if hit_pos.distance_to(player.global_position + Vector3(0, 1.0, 0)) > reach + 0.4:
		return {}
	return hit


func _scan() -> Interactable:
	var hit := _raycast()
	if hit.is_empty():
		return null
	var it := Interactable.find_on(hit["collider"])
	if it == null or not it.can_interact(player):
		return null
	return it


## While carrying: is the player aiming at something the item can be used on?
func _scan_receiver() -> Interactable:
	var hit := _raycast()
	if hit.is_empty():
		return null
	return Interactable.find_receiver(hit["collider"], carried)


func _update_prompt() -> void:
	var text := ""
	if EventBus.input_locked:
		text = ""
	elif player.state == Player.State.SITTING:
		text = "[E] Stand up"
	elif is_carrying() and focused:
		text = "[E] " + focused.get_item_prompt(carried) + "    [Hold Left Mouse] Throw"
	elif is_carrying():
		text = "[E] Drop    [Hold Left Mouse] Throw" if carried.throwable else "[E] Drop"
	elif focused:
		var p := focused.get_prompt(player)
		text = p if p.contains("too heavy") else "[E] " + p
	if text != _prompt:
		_prompt = text
		prompt_changed.emit(text)


func _unhandled_input(event: InputEvent) -> void:
	if EventBus.input_locked:
		return
	if event.is_action_pressed("interact"):
		if player.state == Player.State.SITTING:
			player.stand_up()
		elif is_carrying() and focused:
			focused.use_item(player, carried)
		elif is_carrying():
			drop()
		elif focused:
			focused.interact(player)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("throw") and is_carrying() and carried.throwable:
		_charging = true
		_charge = 0.0
	elif event.is_action_released("throw") and _charging:
		throw_carried(_charge)


# --- Carrying --------------------------------------------------------------

func pick_up(c: Carryable) -> void:
	if is_carrying() or c.is_carried():
		return
	var b := c.get_rigid_body()
	if b == null:
		return
	carried = c
	c.carrier = player
	b.add_collision_exception_with(player)
	player.add_collision_exception_with(b)
	_saved_damp = b.angular_damp
	b.angular_damp = 8.0
	b.sleeping = false
	c.picked_up.emit(player)
	SoundBank.play("pickup", null, -6.0)


func _update_carry() -> void:
	var b := carried_body()
	var aim := player.camera_rig.get_aim_direction()
	var flat := Vector3(aim.x, 0, aim.z).normalized()
	var target := player.global_position + Vector3(0, 1.15 + clampf(aim.y, -0.5, 0.8), 0) + flat * carried.hold_distance
	var to := target - b.global_position
	if to.length() > 2.8:
		drop()  # snagged on something
		return
	var v := player.velocity + to * hold_strength
	b.linear_velocity = v.limit_length(25.0)
	b.angular_velocity = b.angular_velocity.lerp(Vector3.ZERO, 0.2)


func drop() -> void:
	if is_carrying():
		carried_body().linear_velocity = player.velocity * 0.5
	_release()


func throw_carried(charge: float) -> void:
	if not is_carrying():
		_charging = false
		return
	var b := carried_body()
	var aim := (player.camera_rig.get_aim_direction() + Vector3(0, 0.15, 0)).normalized()
	var speed := lerpf(min_throw_speed, max_throw_speed, charge) * clampf(sqrt(6.0 / b.mass), 0.45, 1.4)
	b.linear_velocity = aim * speed + player.velocity * 0.4
	b.set_meta("thrown_at", Time.get_ticks_msec())  # villagers know who to blame
	b.angular_velocity = Vector3(randf_range(-4, 4), randf_range(-4, 4), randf_range(-4, 4))
	SoundBank.play("whoosh", b.global_position, -4.0, lerpf(0.8, 1.3, charge))
	_release()


func _release() -> void:
	var b: RigidBody3D = null
	if carried != null and is_instance_valid(carried):
		b = carried.get_rigid_body()
		carried.carrier = null
		carried.dropped.emit(player)
	carried = null
	_charging = false
	charge_changed.emit(-1.0)
	if b and is_instance_valid(b):
		b.angular_damp = _saved_damp
		# Re-enable collision with the player shortly after letting go.
		# (Store the id, not the object: the object might be destroyed meanwhile.)
		var body_id := b.get_instance_id()
		get_tree().create_timer(0.35).timeout.connect(func() -> void:
			var body := instance_from_id(body_id) as RigidBody3D
			if body and body != carried_body():
				body.remove_collision_exception_with(player)
				player.remove_collision_exception_with(body)
		)
