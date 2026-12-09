class_name RideableHorse
extends AnimatableBody3D
## Clover, Hattie's horse, grazing on the Hollow Farm meadow. Pat her, offer her an
## apple, and once Hattie says yes (favour "Clover"): E to climb on, E to slide off.
## Walks, gallops with Shift, jumps with Space, won't go into deep water.
## Left alone she grazes where you got off; overnight she wanders home to the meadow.
## Uses the same mount slot as the bicycle (player.bike), with her own speeds.

# What the player's controller and visuals read from whatever they're riding:
var ride_kind := "horse"
var ride_speed := 8.5
var ride_sprint := 15.0
var can_jump := true
var jump_velocity := 5.8  ## a horse clears fences you couldn't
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
	_interact.prompt_fn = func() -> String: return _prompt()
	_interact.use_fn = func(by: Node) -> void:
		if by is Player:
			_use(by as Player)
	add_child(_interact)
	_target = global_position
	TimeManager.day_changed.connect(func(_d: int) -> void:
		if rider == null and global_position.distance_to(home) > 12.0:
			_place(home))


## Clover is Hattie's. You can ride her once Hattie says so (her favour "Clover"),
## or if you'd already ridden her in an older save.
func may_ride() -> bool:
	return Story.flags.has("clover_ok") or DiscoveryManager.has_secret("saddle_up")


func _holding_treat(p: Player) -> Carryable:
	if not p.interactor.is_carrying():
		return null
	var c := Interactable.find_on(p.interactor.carried_body()) as Carryable
	return c if c and c.item_id in ["apple", "carrot", "baked_apple"] else null


func _prompt() -> String:
	var treat := _holding_treat_name()
	if treat != "":
		return "Offer %s the %s" % [horse_name, treat]  # (a treat first, even once you may ride her)
	return "Ride %s" % horse_name if may_ride() else "Pat %s" % horse_name


func _holding_treat_name() -> String:
	var p := get_tree().get_first_node_in_group("player") as Player
	var c := _holding_treat(p) if p else null
	return c.display_name.to_lower() if c else ""


func _use(p: Player) -> void:
	var treat := _holding_treat(p)
	if treat == null and may_ride():
		mount(p)
		return
	if treat:
		var body := p.interactor.carried_body()
		p.interactor.drop()
		body.queue_free()
		SoundBank.play("munch", global_position, -8.0)
		if model:
			model.play_for("Eating", 1.5)
		if treat.item_id == "apple" or treat.item_id == "baked_apple":
			Story.set_flag("clover_apple")
			EventBus.notify.emit("%s takes the apple off your flat palm, very politely, and crunches it in your ear." % horse_name)
		else:
			EventBus.notify.emit("%s eats the carrot. Then looks at you as if to say: and the apple?" % horse_name)
		return
	if not Story.flags.has("clover_met"):
		Story.set_flag("clover_met")
		EventBus.notify.emit("%s lets you scratch her nose. A brass tag on her halter: 'CLOVER. If found wandering, return to Hattie, Fernhollow.' She's somebody's." % horse_name)
	else:
		EventBus.notify.emit(["%s leans her big warm head on your shoulder." % horse_name, "%s snorts into your hair. Affectionately, probably." % horse_name,
			"%s sniffs your hands hopefully. Apples, apparently, are the way to her heart." % horse_name][randi() % 3])
	SoundBank.play("snort", global_position, -10.0)


## Keep Progress up to date with where Clover is (for saving).
func remember() -> void:
	Progress.horse = {"pos": SaveGame.v(global_position), "rot": rotation.y, "ridden": rider != null}


## After loading: put her back where she was. If you saved in the saddle she
## stands beside you instead of underneath you.
func restore() -> void:
	if Progress.horse.is_empty():
		return
	var p := SaveGame.to_v(Progress.horse.get("pos"), global_position)
	rotation.y = float(Progress.horse.get("rot", rotation.y))
	if bool(Progress.horse.get("ridden", false)):
		p += global_basis.x * 1.6
	_place(p)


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


## Called by the rider's controller with the wanted ground velocity: the horse is
## much longer than the rider, so look ahead from her chest and slide along walls
## (and fences, trees, houses) instead of walking her head through them.
func clear_ahead(horiz: Vector3) -> Vector3:
	if horiz.length() < 0.1 or not is_inside_tree():
		return horiz
	var space := get_world_3d().direct_space_state
	var dir := horiz.normalized()
	var ex: Array[RID] = [get_rid()]
	if rider:
		ex.append(rider.get_rid())
	for h in [0.6, 1.2]:
		var from := global_position + Vector3(0, h, 0)
		var q := PhysicsRayQueryParameters3D.create(from, from + dir * 1.5, 1)
		q.exclude = ex
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var n: Vector3 = hit["normal"]
		n.y = 0.0
		if n.length() < 0.3:
			continue  # a slope underfoot, not a wall
		n = n.normalized()
		var into := horiz.dot(n)
		if into < 0.0:
			horiz -= n * into
	return horiz


func _physics_process(delta: float) -> void:
	if rider:
		rotation.y = rider.visual.global_rotation.y
		var pos := rider.global_position
		# Her saddle (on her back, behind the withers) right under the rider's hips.
		var hips := rider.visual.hips_world()
		var saddle := _bone("Torso2")
		if hips != Vector3.INF and saddle != Vector3.INF:
			var off := saddle - global_position
			pos = Vector3(hips.x - off.x, pos.y, hips.z - off.z)
		if rider.is_on_floor() and _terrain:
			pos.y = _terrain.sample_height(pos.x, pos.z)
		global_position = pos
		if model:
			var hv := rider.get_horizontal_speed()
			if not rider.is_on_floor() and rider.velocity.y > 0.5:
				model.play_for("Hop", 1.0, 0.1)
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


func _bone(bone: String) -> Vector3:
	if model == null or model.skeleton == null:
		return Vector3.INF
	var b := model.skeleton.find_bone(bone)
	if b < 0:
		return Vector3.INF
	return model.skeleton.global_transform * model.skeleton.get_bone_global_pose(b).origin


## For the rider's pose: sitting on her back, feet in the stirrups, hands on the reins
## just above her withers. Everything follows her bones, so you rock with her stride.
func rider_targets(_crank: float, _trot: float) -> Dictionary:
	var back := _bone("Torso2")
	var withers := _bone("Neck1")
	if back == Vector3.INF or withers == Vector3.INF:
		return {}
	var b := global_basis.orthonormalized()
	var fwd := -b.z
	var gallop := clampf(rider.get_horizontal_speed() / ride_sprint, 0.0, 1.0) if rider else 0.0
	var seat := back + Vector3.UP * 0.27 + fwd * 0.05
	var reins := withers + Vector3.UP * 0.3 + fwd * 0.05
	return {"seat": seat,
		"feet": [seat + b.x * 0.33 + Vector3.DOWN * 0.5 + fwd * 0.08, seat - b.x * 0.33 + Vector3.DOWN * 0.5 + fwd * 0.08],
		"hands": [reins + b.x * 0.1, reins - b.x * 0.1],
		"knee": fwd + Vector3.UP * 0.2, "elbow": -fwd + Vector3.DOWN,
		"lean": (Vector3.UP + fwd * (0.15 + gallop * 0.45)).normalized()}
