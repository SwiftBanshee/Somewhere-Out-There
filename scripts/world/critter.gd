class_name Critter
extends AnimatableBody3D
## Simple ambient wildlife (a preview of the full animal system in Phase 6).
## Rabbits hop around and bolt if you run at them; walk calmly to get close.
## Ducks paddle around their lake.

enum Kind { RABBIT, DUCK }

@export var kind := Kind.RABBIT
@export var wander_radius := 12.0
@export var speed := 1.4
@export var flee_speed := 7.0
@export var scare_distance := 9.0

var _home := Vector3.ZERO
var _target := Vector3.ZERO
var _wait := 0.0
var _flee := 0.0
var _time := 0.0
var _terrain: Terrain
var _player: Player
var _visual: Node3D


func _ready() -> void:
	sync_to_physics = false
	_visual = get_node_or_null("Visual")
	_terrain = get_tree().get_first_node_in_group("terrain") as Terrain
	_home = global_position
	_time = randf() * 10.0
	_pick_target.call_deferred()
	EventBus.physics_impact.connect(_on_impact)


## Something crashed nearby: bolt away from it.
func _on_impact(pos: Vector3, strength: float, _source: Node) -> void:
	var away := global_position - pos
	away.y = 0.0
	var dist := away.length()
	if dist > 10.0 or strength < 4.0:
		return
	if away.length() < 0.1:
		away = Vector3.FORWARD
	_flee = randf_range(1.2, 2.2)
	_target = global_position + away.normalized() * (12.0 if kind == Kind.RABBIT else 6.0)
	if kind == Kind.DUCK:
		SoundBank.play("quack", global_position, -6.0, randf_range(1.0, 1.2))


func _pick_target() -> void:
	_home.y = global_position.y
	var a := randf() * TAU
	_target = _home + Vector3(cos(a), 0, sin(a)) * randf_range(0.0, wander_radius)
	_wait = randf_range(1.0, 4.0)


func _physics_process(delta: float) -> void:
	_time += delta
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		if _player == null:
			return
	var pos := global_position
	var to_player := _player.global_position - pos
	to_player.y = 0.0
	var dist := to_player.length()

	if kind == Kind.RABBIT:
		var running := _player.get_horizontal_speed() > 5.5 or not _player.is_on_floor()
		if dist < scare_distance and (running or dist < 1.2) and _flee <= 0.0:
			_flee = randf_range(1.5, 2.5)
			_target = pos - to_player.normalized() * 14.0
	var moving_speed := speed
	if _flee > 0.0:
		_flee -= delta
		moving_speed = flee_speed
	elif _wait > 0.0:
		_wait -= delta
		moving_speed = 0.0

	# Someone's scattering bread: ducks paddle over as close as the water allows.
	if kind == Kind.DUCK and Time.get_ticks_msec() < EventBus.duck_food_until:
		var food := EventBus.duck_food_point
		var to_food := Vector3(food.x - _home.x, 0, food.z - _home.z)
		if to_food.length() < 40.0:
			_target = _home + to_food.normalized() * minf(to_food.length(), 15.0)
			_wait = 0.0
			moving_speed = speed * 1.5

	var flat := _target - pos
	flat.y = 0.0
	if moving_speed > 0.0:
		if flat.length() < 0.3:
			_pick_target()
		else:
			var step := flat.normalized() * minf(moving_speed * delta, flat.length())
			pos += step
			rotation.y = lerp_angle(rotation.y, atan2(-step.x, -step.z), 1.0 - exp(-10.0 * delta))

	if kind == Kind.DUCK:
		pos.y = _terrain.water_level - 0.05 + sin(_time * 2.0) * 0.03 if _terrain else pos.y
		if _terrain and _terrain.lake_distance(pos.x, pos.z) > -3.0:
			_target = _home
	elif _terrain:
		pos.y = _terrain.sample_height(pos.x, pos.z)
	global_position = pos

	if _visual:
		var hopping := kind == Kind.RABBIT and moving_speed > 0.0
		_visual.position.y = absf(sin(_time * (14.0 if _flee > 0 else 9.0))) * 0.22 if hopping else 0.0
