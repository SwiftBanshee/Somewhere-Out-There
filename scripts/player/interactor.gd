class_name Interactor
extends Node
## Finds what the player is aiming at, shows the prompt, and handles
## everything to do with holding objects:
##   carry / drop / throw            (E, hold & release Left Mouse)
##   rotate / tip over while held    (R, G)
##   precise placing                 (hold Right Mouse, release to place)
##   use the held item               (F - cast a rod, pour a bucket...)
##   drag heavy furniture            (E on something too heavy to lift)

signal prompt_changed(text: String)
signal charge_changed(value: float)  ## 0..1 while charging a throw, -1 when hidden.

@export var reach := 3.2
@export var place_reach := 4.0
@export var hold_strength := 14.0
@export var min_throw_speed := 5.0
@export var max_throw_speed := 19.0
@export var charge_time := 0.8
@export var drag_strength := 9.0

var player: Player
var focused: Interactable = null
var carried: Carryable = null
var dragged: Carryable = null

var _charging := false
var _charge := 0.0
var _prompt := ""
var _saved_damp := 0.0
var _yaw_offset := 0.0   ## Held object's turn relative to the camera (R).
var _tilt := 0.0         ## Held object tipped on its side (G).
var _hold_radius := 0.2  ## Half the held thing's width (set on pick-up).
var _hold_centre_y := 0.0  ## Height of its middle above its origin.
var _placing := false
var _place_ok := false
var _place_pos := Vector3.ZERO


func _ready() -> void:
	player = get_parent() as Player


func is_carrying() -> bool:
	return carried != null and is_instance_valid(carried) and is_instance_valid(carried.get_body())


func is_dragging() -> bool:
	return dragged != null and is_instance_valid(dragged) and is_instance_valid(dragged.get_body())


func carried_body() -> RigidBody3D:
	return carried.get_rigid_body() if is_carrying() else null


func is_carrying_heavy() -> bool:
	return is_dragging() or (is_carrying() and carried_body().mass > 15.0)


func _physics_process(delta: float) -> void:
	if carried != null and not is_carrying():
		_release()  # carried object was destroyed (e.g. thrown down a well)
	if dragged != null and not is_dragging():
		stop_drag()
	if is_carrying():
		_update_carry(delta)
		focused = _scan_receiver() if is_carrying() and not EventBus.input_locked and not _placing else null
	elif is_dragging():
		_update_drag()
		focused = null
	elif player.state == Player.State.NORMAL and not EventBus.input_locked:
		focused = _scan()
	else:
		focused = null
	if _charging:
		_charge = minf(_charge + delta / charge_time, 1.0)
		charge_changed.emit(_charge)
	_update_prompt()


func _raycast(max_reach := -1.0) -> Dictionary:
	if max_reach < 0.0:
		max_reach = reach
	var cam := player.camera_rig.camera
	var from := cam.global_position
	var to := from + player.camera_rig.get_aim_direction() * (player.camera_rig.spring.get_hit_length() + max_reach + 0.5)
	var exclude: Array[RID] = [player.get_rid()]
	if is_carrying():
		exclude.append(carried_body().get_rid())
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 | 4 | 8 | 32, exclude)
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return {}
	var hit_pos: Vector3 = hit["position"]
	if hit_pos.distance_to(player.global_position + Vector3(0, 1.0, 0)) > max_reach + 0.4:
		return {}
	return hit


func _scan() -> Interactable:
	var hit := _raycast()
	if hit.is_empty():
		return null
	var it := Interactable.find_on(hit["collider"])
	if it == null or not it.can_interact(player):
		# A villager sitting down has no body to hit: aiming at them (or their bench) means them.
		var sitter := _seated_npc_near(hit["position"])
		return sitter
	return it


func _seated_npc_near(p: Vector3) -> Interactable:
	var best: Interactable = null
	var best_d := 0.9
	for n in get_tree().get_nodes_in_group("npc"):
		var npc := n as NPC
		if npc == null or npc.seat == null:
			continue
		var c := npc.global_position + Vector3(0, 0.9, 0)  # (seated: chest height)
		var d := Vector2(c.x - p.x, c.z - p.z).length() + absf(c.y - p.y) * 0.3
		if d < best_d:
			var it := Interactable.find_on(npc)
			if it and it.can_interact(player):
				best = it
				best_d = d
	return best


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
	elif player.state == Player.State.SITTING and player.seat and player.seat.get_body() is Rowboat:
		var boat := player.seat.get_body() as Rowboat
		match boat.fishing:
			1: text = "[F] Reel in     (wait for a bite...)"
			2: text = "[F] Strike!"
			_: text = "[W/S] Row   [A/D] Turn   [Space] Step ashore" + ("   [F] Fish" if boat.can_fish() else "")
	elif player.state == Player.State.SITTING:
		text = "[E] Stand up"
	elif player.bike and focused == null and not is_carrying():
		text = String(player.bike.get("ride_hint")) if player.bike.get("ride_hint") != null else "[E] Get off the bicycle    [Shift] Pedal faster"
	elif is_dragging():
		text = "[E] Let go of %s" % dragged.display_name
	elif is_carrying() and _placing:
		text = "[Release Right Mouse] Place here    [R] Turn  [G] Tip over" if _place_ok else "Can't place it there"
	elif is_carrying() and focused:
		text = "[E] " + focused.get_item_prompt(carried) + "    [Hold Left Mouse] Throw"
	elif is_carrying():
		text = "[E] Drop   [Hold LMB] Throw   [Hold RMB] Place   [R] Turn"
		if Progress.can_bag(carried):
			text += "   [Q] Bag it"
		if carried.get_body().has_method("on_use"):
			text = "[F] %s   " % carried.use_hint + text
	elif focused:
		text = "[E] " + focused.get_prompt(player)
	if text != _prompt:
		_prompt = text
		prompt_changed.emit(text)


func _unhandled_input(event: InputEvent) -> void:
	if EventBus.input_locked:
		return
	if event.is_action_pressed("interact"):
		if player.bike and focused == null and not is_carrying():
			player.bike.call("dismount", "")
		elif player.state == Player.State.SITTING:
			player.stand_up()
		elif is_dragging():
			stop_drag()
		elif is_carrying() and focused and not _placing:
			focused.use_item(player, carried)
		elif is_carrying():
			drop()
		elif focused:
			focused.interact(player)
		get_viewport().set_input_as_handled()
	elif not is_carrying():
		return
	elif event.is_action_pressed("pocket") and not _placing:
		var c := carried
		if not Progress.can_bag(c):
			EventBus.notify.emit("That won't fit in your bag.")
		elif Progress.bag_full():
			EventBus.notify.emit("Your bag is full. Sell something at Mabel's, or put something down.")
		else:
			var item_name := c.display_name
			if Progress.put_in_bag(c):
				EventBus.notify.emit("%s goes in your bag. (Press I to open it.)" % item_name)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("throw") and carried.throwable and not _placing:
		_charging = true
		_charge = 0.0
	elif event.is_action_released("throw") and _charging:
		throw_carried(_charge)
	elif event.is_action_pressed("place_item"):
		_placing = true
		_charging = false
		charge_changed.emit(-1.0)
	elif event.is_action_released("place_item") and _placing:
		_placing = false
		if _place_ok:
			place_carried(_place_pos)
	elif event.is_action_pressed("rotate_item"):
		_yaw_offset += PI / 4.0
		SoundBank.play("click", null, -14.0, 1.4)
	elif event.is_action_pressed("tilt_item"):
		_tilt = 0.0 if _tilt != 0.0 else PI / 2.0
		SoundBank.play("click", null, -14.0, 1.2)
	elif event.is_action_pressed("use_item"):
		var b := carried_body()
		if b.has_method("on_use"):
			b.on_use(player)
		get_viewport().set_input_as_handled()


# --- Carrying --------------------------------------------------------------

func pick_up(c: Carryable) -> void:
	if is_carrying() or c.is_carried():
		return
	var b := c.get_rigid_body()
	if b == null:
		return
	b.set_meta("handled", true)  # you've touched it (animals trust food you leave out)
	# Items stored in drawers/chests are frozen children of the container:
	# free them into the world when taken.
	if b.freeze:
		b.freeze = false
		var scene := get_tree().current_scene
		if b.get_parent() != scene:
			b.reparent(scene, true)
	carried = c
	c.carrier = player
	b.add_collision_exception_with(player)
	player.add_collision_exception_with(b)
	_saved_damp = b.angular_damp
	b.angular_damp = 8.0
	b.sleeping = false
	_yaw_offset = b.global_rotation.y - deg_to_rad(player.camera_rig.yaw)
	_yaw_offset = snappedf(_yaw_offset, PI / 4.0)
	_tilt = 0.0
	_measure_held(b)
	c.picked_up.emit(player)
	SoundBank.play("pickup", null, -6.0)


func _target_basis() -> Basis:
	return Basis(Vector3.UP, deg_to_rad(player.camera_rig.yaw) + _yaw_offset) * Basis(Vector3.RIGHT, _tilt)


func _update_carry(_delta: float) -> void:
	var b := carried_body()
	var target: Vector3
	if _placing:
		_update_place_target(b)
		target = _place_pos if _place_ok else _hold_point()
	else:
		target = _hold_point()
	var to := target - b.global_position
	if to.length() > (place_reach + 1.5 if _placing else 2.8):
		drop()  # snagged on something
		return
	var v := player.velocity + to * hold_strength
	b.linear_velocity = v.limit_length(25.0)
	_steer_rotation(b, _target_basis())


func _hold_point() -> Vector3:
	var rig := player.camera_rig
	var aim := rig.get_aim_direction()
	var flat := Vector3(aim.x, 0, aim.z).normalized()
	var b := carried_body()
	if rig.first_person:
		# Held out in front of you, low in the view (small things a little to the right, like
		# in your right hand; big things lower so you can still see past them).
		var cam := rig.camera.global_transform
		var small := _hold_radius < 0.25
		var down := 0.22 + _hold_radius * 1.1
		var p := cam.origin + aim * (0.5 + _hold_radius * 1.2) - cam.basis.y * down
		if small:
			p += cam.basis.x * 0.2
		return p - (b.global_basis * Vector3(0, _hold_centre_y, 0) if b else Vector3.ZERO)
	# Third person: in your hands, at the chest, just in front of the body. Looking up or
	# down only lifts or lowers it a little (it doesn't float off with the camera).
	var hands := player.global_position + Vector3(0, 1.0 + clampf(aim.y, -0.6, 0.6) * 0.25, 0) \
		+ flat * (0.32 + _hold_radius)
	return hands - (b.global_basis * Vector3(0, _hold_centre_y, 0) if b else Vector3.ZERO)


## How big the picked-up thing is (from its collision shapes): sets how far out it's held.
func _measure_held(b: RigidBody3D) -> void:
	var box := AABB()
	var any := false
	for c in b.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape:
			var cs := c as CollisionShape3D
			var aabb := cs.transform * cs.shape.get_debug_mesh().get_aabb()
			box = aabb if not any else box.merge(aabb)
			any = true
	if not any:
		_hold_radius = 0.2
		_hold_centre_y = 0.0
		return
	_hold_radius = clampf(maxf(box.size.x, box.size.z) * 0.5, 0.05, 0.9)
	_hold_centre_y = box.get_center().y


## Turns a physics body smoothly towards a target orientation.
func _steer_rotation(b: RigidBody3D, target: Basis) -> void:
	var cur := b.global_basis.orthonormalized().get_rotation_quaternion()
	var diff := target.get_rotation_quaternion() * cur.inverse()
	if diff.w < 0.0:
		diff = -diff
	var angle := 2.0 * acos(clampf(diff.w, -1.0, 1.0))
	var axis := Vector3(diff.x, diff.y, diff.z)
	if axis.length() < 0.0001 or angle < 0.001:
		b.angular_velocity = Vector3.ZERO
	else:
		b.angular_velocity = (axis.normalized() * angle * 10.0).limit_length(14.0)


## Where would the held object sit if placed where we're aiming?
func _update_place_target(b: RigidBody3D) -> void:
	var hit := _raycast(place_reach)
	_place_ok = false
	if hit.is_empty():
		return
	var n: Vector3 = hit["normal"]
	if n.y < 0.55:
		return  # walls and steep slopes: no
	var bottom := _lowest_point_offset(b, _target_basis())
	_place_pos = (hit["position"] as Vector3) + Vector3(0, -bottom + 0.015, 0)
	# Only if it actually fits there: putting it half inside a wall or another thing
	# makes the physics shove it out hard, and it goes flying.
	_place_ok = not _overlaps(b, Transform3D(_target_basis(), _place_pos + Vector3(0, 0.02, 0)))


## Would the body's shapes overlap anything solid at this transform?
func _overlaps(b: RigidBody3D, at: Transform3D) -> bool:
	var space := b.get_world_3d().direct_space_state
	for c in b.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape and not (c as CollisionShape3D).disabled:
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = (c as CollisionShape3D).shape
			q.transform = at * (c as CollisionShape3D).transform
			q.collision_mask = b.collision_mask
			q.exclude = [b.get_rid(), player.get_rid()]
			q.margin = 0.0  # (lifted 2 cm above the surface, so just resting on it doesn't count)
			if not space.intersect_shape(q, 1).is_empty():
				return true
	return false


## How far below its origin the body's collision shapes reach, when rotated by `basis`.
func _lowest_point_offset(b: RigidBody3D, basis: Basis) -> float:
	var lowest := 0.0
	var any := false
	for c in b.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape:
			var cs := c as CollisionShape3D
			var aabb := cs.shape.get_debug_mesh().get_aabb()
			for i in 8:
				var corner := aabb.get_endpoint(i)
				var y := (basis * (cs.transform * corner)).y
				if not any or y < lowest:
					lowest = y
					any = true
	return lowest


## Put the held object down exactly at `pos`, upright and still.
func place_carried(pos: Vector3) -> void:
	if not is_carrying():
		return
	var b := carried_body()
	b.global_transform = Transform3D(_target_basis(), pos)
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	SoundBank.play("thud", pos, -10.0, 1.4)
	_release()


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
	# A hard-thrown apple moves further than a wall is thick in one physics step:
	# sweep it, so it hits walls (and the ground) instead of passing through.
	b.continuous_cd = true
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
	_placing = false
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


# --- Dragging heavy things --------------------------------------------------

func start_drag(c: Carryable) -> void:
	if is_carrying() or is_dragging():
		return
	dragged = c
	c.carrier = player
	var b := c.get_rigid_body()
	b.sleeping = false
	_saved_damp = b.angular_damp
	b.angular_damp = 6.0
	SoundBank.play("door", b.global_position, -6.0, 0.6)


func _update_drag() -> void:
	var b := dragged.get_rigid_body()
	var aim := player.camera_rig.get_flat_basis() * Vector3.FORWARD
	var gap := dragged.hold_distance + 0.4
	var target := player.global_position + aim * gap
	var to := target - b.global_position
	to.y = 0.0
	if to.length() > 3.5:
		stop_drag()
		return
	var desired := to * drag_strength * 0.4 + Vector3(player.velocity.x, 0, player.velocity.z)
	var dv := desired - Vector3(b.linear_velocity.x, 0, b.linear_velocity.z)
	b.apply_central_impulse(dv * b.mass * 0.15)
	b.angular_velocity.x *= 0.5
	b.angular_velocity.z *= 0.5


func stop_drag() -> void:
	if dragged and is_instance_valid(dragged):
		dragged.carrier = null
		var b := dragged.get_rigid_body()
		if b:
			b.angular_damp = _saved_damp
	dragged = null
