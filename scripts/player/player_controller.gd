class_name Player
extends CharacterBody3D
## Third-person player: walking, sprinting, jumping, swimming, sitting.
##
## Input is read here; the camera lives in CameraRig, aiming/carrying lives in
## Interactor and the character's procedural animation lives in PlayerVisual.
## (Keeping input separate from the systems will help when co-op arrives.)

enum State { NORMAL, SITTING }

@export_group("Movement")
@export var walk_speed := 4.2
@export var sprint_speed := 7.8
@export var swim_speed := 3.0
@export var ground_accel := 12.0
@export var ground_decel := 14.0
@export var air_accel := 3.0
@export var jump_velocity := 4.7  ## about a 1.1 m hop (was 6.3: two metres, higher than your head)
@export var fall_gravity_multiplier := 1.6
@export var turn_speed := 12.0
@export var coyote_time := 0.12
@export var jump_buffer_time := 0.15
@export var push_force := 320.0

@onready var visual: PlayerVisual = $Visual
@onready var camera_rig: CameraRig = $CameraRig
@onready var interactor: Interactor = $Interactor
@onready var collision: CollisionShape3D = $CollisionShape3D

var state := State.NORMAL
var seat: Seat = null
## The Bicycle you're riding, or null.
var bike: Node3D = null
@export var bike_speed := 10.5
@export var bike_sprint_speed := 14.0
var spawn_position := Vector3.ZERO

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _coyote := 0.0
var _jump_buffer := 0.0
var _waters: Array[WaterVolume] = []
var _splash_cooldown := 0.0
## True while gliding about on the frozen lake (PlayerVisual leans into it).
var skating := false
var _ice: FrozenLake
var _skate_time := 0.0
var _fling := 0.0  ## seconds left of being thrown (no air braking)


func _ready() -> void:
	add_to_group("player")
	spawn_position = global_position
	visual.footstep.connect(_on_footstep)


## Picks a footstep sound based on what's underfoot.
func _on_footstep() -> void:
	var sound := "step_grass"
	if water_depth() > 0.15:
		sound = "step_water"
	else:
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.3, 0), global_position - Vector3(0, 0.4, 0), 1 | 4, [get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return
		var collider := hit["collider"] as Node
		if collider and collider.name == "TerrainBody":
			var terrain := collider.get_parent() as Terrain
			var x := global_position.x
			var z := global_position.z
			if terrain.road_distance_fast(x, z) < terrain.road_width or terrain.trail_distance_fast(x, z) < terrain.trail_width + 0.3:
				sound = "step_gravel"
			elif Weather.snow_cover > 0.4:
				sound = "step_snow"  # (cleared roads stay gravel)
		elif collider and collider.name != "Nature":
			sound = "step_wood"
	var vol := -27.0 if not is_sprinting() else -23.0
	SoundBank.play(sound, global_position, vol, randf_range(0.85, 1.15))


func spawn_at(pos: Vector3, yaw_radians: float) -> void:
	global_position = pos
	spawn_position = pos
	velocity = Vector3.ZERO
	visual.rotation.y = yaw_radians
	camera_rig.yaw = rad_to_deg(yaw_radians)
	camera_rig.snap_to_target()


var _tick_pos := Vector3.ZERO


func _physics_process(delta: float) -> void:
	if global_position.distance_to(_tick_pos) > 1.5:
		reset_physics_interpolation()  # moved by a teleport (sit, door, load...): jump there, don't slide
	_tick_pos = global_position
	_splash_cooldown -= delta
	match state:
		State.NORMAL:
			_process_movement(delta)
		State.SITTING:
			_process_sitting(delta)
	visual.animate(self, delta)
	if global_position.y < -40.0:
		respawn()


func get_move_input() -> Vector2:
	if EventBus.input_locked:
		return Vector2.ZERO
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back")


var _run_toggled := false


func is_sprinting() -> bool:
	var held := _run_toggled if Settings.toggle_run else Input.is_action_pressed("sprint")
	return held and get_move_input().length() > 0.1 and not EventBus.input_locked


func _unhandled_input(event: InputEvent) -> void:
	if Settings.toggle_run and event.is_action_pressed("sprint"):
		_run_toggled = not _run_toggled


func get_horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


# --- Water -----------------------------------------------------------------

func enter_water(w: WaterVolume) -> void:
	if not _waters.has(w):
		_waters.append(w)
	if _splash_cooldown <= 0.0 and velocity.length() > 2.0:
		SoundBank.play("splash", global_position, -2.0)
		_splash_cooldown = 1.0


func exit_water(w: WaterVolume) -> void:
	_waters.erase(w)


func water_depth() -> float:
	var depth := 0.0
	for w in _waters:
		if is_instance_valid(w):
			depth = maxf(depth, w.get_surface_y() - global_position.y)
	return depth


func is_swimming() -> bool:
	return water_depth() > 1.15


# --- Movement --------------------------------------------------------------

func _process_movement(delta: float) -> void:
	var input := get_move_input()
	var dir := camera_rig.get_flat_basis() * Vector3(input.x, 0, input.y)
	var depth := water_depth()
	var swimming := depth > 1.15

	var speed := sprint_speed if is_sprinting() else walk_speed
	if Progress.is_well_rested():
		speed *= 1.1  # a good night's sleep: a spring in your step until evening
	if bike:
		# Whatever you're riding (bicycle, horse) can set its own speeds and water limit.
		var wet_at: float = bike.get("wet_depth") if bike.get("wet_depth") != null else 0.5
		if depth > wet_at:
			bike.call("dismount", String(bike.get("wet_message")) if bike.get("wet_message") != null else "You hop off before the bicycle gets its wheels wet.")
		elif bike.get("ride_speed") != null:
			speed = float(bike.get("ride_sprint")) if is_sprinting() else float(bike.get("ride_speed"))
		else:
			speed = bike_sprint_speed if is_sprinting() else bike_speed
	if swimming:
		speed = swim_speed
	elif depth > 0.4:
		speed *= 0.65  # wading
	if interactor.is_carrying_heavy():
		speed *= 0.75

	var horiz := Vector3(velocity.x, 0, velocity.z)
	var target := dir * speed
	var accel := ground_accel if is_on_floor() or swimming else air_accel
	if input.length() < 0.05 and is_on_floor():
		accel = ground_decel
	skating = false
	if is_on_floor() and bike == null:
		if _ice == null:
			_ice = get_tree().get_first_node_in_group("frozen_lake") as FrozenLake
		skating = _ice != null and _ice.on_ice(global_position)
	if skating:
		# Out on the ice: slow to get going, slower to stop, and a bit quicker once you're gliding.
		target *= 1.2
		accel = 1.6 if input.length() > 0.05 else 0.45
		_skate_time += delta
		if _skate_time > 6.0 and horiz.length() > 4.0:
			DiscoveryManager.find_secret("on_thin_ice")
	else:
		_skate_time = 0.0
	_fling = maxf(_fling - delta, 0.0)
	if _fling > 0.0 and input.length() < 0.05:
		pass  # flying: keep the momentum
	else:
		horiz = horiz.lerp(target, 1.0 - exp(-accel * delta))
	if bike and bike.has_method("clear_ahead"):
		horiz = bike.clear_ahead(horiz)  # long mounts (a horse) keep their nose out of walls
	velocity.x = horiz.x
	velocity.z = horiz.z

	# Jump timing helpers make jumping feel responsive.
	if is_on_floor():
		_coyote = coyote_time
	else:
		_coyote -= delta
	if Input.is_action_just_pressed("jump") and not EventBus.input_locked:
		_jump_buffer = jump_buffer_time
	else:
		_jump_buffer -= delta

	if swimming:
		var float_y := _waters[0].get_surface_y() - 1.3 if not _waters.is_empty() else global_position.y
		var rise := clampf((float_y - global_position.y) * 3.0, -2.5, 2.5)
		velocity.y = lerpf(velocity.y, rise, 1.0 - exp(-4.0 * delta))
		if _jump_buffer > 0.0:
			velocity.y = 4.5  # kick up / climb out onto the shore
			_jump_buffer = 0.0
	else:
		if not is_on_floor():
			var g := _gravity * (fall_gravity_multiplier if velocity.y < 0.0 else 1.0)
			velocity.y -= g * delta
		if _jump_buffer > 0.0 and _coyote > 0.0 and (bike == null or bike.get("can_jump") == true):
			velocity.y = float(bike.get("jump_velocity")) if bike and bike.get("jump_velocity") != null else jump_velocity
			_jump_buffer = 0.0
			_coyote = 0.0
			visual.on_jump()

	var was_on_floor := is_on_floor()
	var fall_speed := velocity.y
	move_and_slide()
	if is_on_floor() and not was_on_floor and fall_speed < -4.0:
		visual.on_land(fall_speed)
		_on_footstep()  # feet hit the ground: the surface's own sound
		if fall_speed < -9.0:
			SoundBank.play("thud", global_position, -10.0, 1.3)

	_push_rigid_bodies(delta)

	# Carrying something: keep facing where you look (walk sideways/backwards rather than
	# turning your back on what's in your hands).
	if interactor.is_carrying():
		visual.face_direction(camera_rig.get_flat_basis() * Vector3.FORWARD, turn_speed * (1.0 if horiz.length() > 0.3 else 0.5), delta)
	elif horiz.length() > 0.3:
		visual.face_direction(horiz, turn_speed, delta)


## Characters don't push physics objects by default; do it by hand so the
## player can shove crates, balls and barrels around.
func _push_rigid_bodies(delta: float) -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var b := c.get_collider() as RigidBody3D
		if b == null or b == interactor.carried_body():
			continue
		var dir := -c.get_normal()
		dir.y = 0.0
		if dir.length_squared() < 0.01:
			continue
		dir = dir.normalized()
		var my_speed := maxf(get_horizontal_speed(), 1.0)
		var deficit := my_speed - b.linear_velocity.dot(dir)
		if deficit > 0.0:
			var impulse := minf(deficit * b.mass * 0.6, push_force * delta)
			b.apply_impulse(dir * impulse, c.get_position() - b.global_position)


## Throws the player upward (bouncy mushrooms etc).
func launch(v: Vector3) -> void:
	velocity.y = v.y
	velocity.x += v.x
	velocity.z += v.z
	_coyote = 0.0
	# A real throw (a rope swing, a hot campfire): for a moment the air doesn't brake you,
	# so you actually go somewhere. Steering still works.
	_fling = 0.9 if Vector2(v.x, v.z).length() > 3.0 else 0.0
	visual.on_jump()


func respawn() -> void:
	if state == State.SITTING:
		stand_up()
	global_position = spawn_position + Vector3(0, 1, 0)
	velocity = Vector3.ZERO
	EventBus.notify.emit("You find yourself back at the bus stop. Odd.")


# --- Sitting ---------------------------------------------------------------

func sit(s: Seat) -> void:
	if state == State.SITTING:
		return
	if interactor.is_carrying():
		var c := interactor.carried
		# Getting into the boat with a rod: take it along (in the bag) to fish over the side.
		if s.get_body() is Rowboat and c.item_id == "fishing_rod" and Progress.put_in_bag(c):
			EventBus.notify.emit("You stow the rod in the boat. Stop rowing and press F to fish.")
		else:
			interactor.drop()
	state = State.SITTING
	seat = s
	s.on_sat(self)
	velocity = Vector3.ZERO
	collision.disabled = true
	var t := s.get_sit_transform()
	var fwd := t.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	global_position = t.origin - Vector3(0, 0.74, 0) - fwd * 0.08
	visual.set_facing(fwd)


func stand_up() -> void:
	if state != State.SITTING or seat == null:
		state = State.NORMAL
		return
	var t := seat.get_sit_transform()
	var fwd := t.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	global_position = t.origin + fwd * 0.85 - Vector3(0, 0.3, 0)
	seat.on_stood(self)
	seat = null
	state = State.NORMAL
	collision.disabled = false


func _process_sitting(delta: float) -> void:
	if seat and seat.get_body() is Rowboat:
		# In the rowboat: the boat rows, and we ride along on its bench.
		var boat := seat.get_body() as Rowboat
		boat.row(self, delta)
		if state == State.SITTING:
			var t := seat.get_sit_transform()
			var fwd := t.basis.z
			fwd.y = 0.0
			global_position = t.origin - Vector3(0, 0.74, 0) - fwd.normalized() * 0.08
			visual.set_facing(fwd)
		return
	if EventBus.input_locked:
		return
	if get_move_input().length() > 0.5 or Input.is_action_just_pressed("jump"):
		stand_up()
