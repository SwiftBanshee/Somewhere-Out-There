class_name CharacterVisual
extends Node3D
## Procedural animation shared by the player and villagers, so we don't need
## any animation files yet: walking swings arms and legs, jumping stretches,
## landing squashes, and characters blink now and then.
##
## Expects this node layout (built by player.tscn, or by NPC code):
##   Rig/Head/EyeL, Rig/Head/EyeR, Rig/ArmL, Rig/ArmR, Rig/LegL, Rig/LegR

## Fired each time a foot touches the ground while walking/running.
signal footstep

@onready var rig: Node3D = $Rig
@onready var head: Node3D = $Rig/Head
@onready var arm_l: Node3D = $Rig/ArmL
@onready var arm_r: Node3D = $Rig/ArmR
@onready var leg_l: Node3D = $Rig/LegL
@onready var leg_r: Node3D = $Rig/LegR
@onready var eye_l: Node3D = $Rig/Head/EyeL
@onready var eye_r: Node3D = $Rig/Head/EyeR

var _phase := 0.0
var _squash := 0.0
var _squash_vel := 0.0
var _blink := 3.0
var _time := 0.0
var _head_base_y := 0.0
var riding := false  ## On a bicycle (set by Bicycle).
## Something to glance at (world position), or Vector3.INF for "look ahead".
var look_target := Vector3.INF


func _ready() -> void:
	_head_base_y = head.position.y


func face_direction(dir: Vector3, sharpness: float, delta: float) -> void:
	if Vector2(dir.x, dir.z).length_squared() < 0.0001:
		return
	var target := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target, 1.0 - exp(-sharpness * delta))


func set_facing(dir: Vector3) -> void:
	if Vector2(dir.x, dir.z).length_squared() < 0.0001:
		return
	rotation.y = atan2(-dir.x, -dir.z)


func on_jump() -> void:
	_squash_vel -= 2.2


func on_land(fall_speed: float) -> void:
	_squash_vel += clampf(-fall_speed * 0.3, 0.8, 4.5)


## Drives the whole body pose. `arms_forward` = carrying / holding something.
func animate_state(hv: float, max_speed: float, on_floor: bool, sitting: bool, swimming: bool, arms_forward: bool, delta: float) -> void:
	_time += delta
	var legs := Vector2.ZERO   # x = left leg, y = right leg (radians, + = forward)
	var arms := Vector2.ZERO
	var arm_spread := 0.06
	var lean := 0.0
	var bob := 0.0

	if riding:
		# On a bicycle: seat height, hands on the handlebars, pedalling.
		_phase += delta * hv * 1.4
		legs = Vector2(0.95 + sin(_phase) * 0.55, 0.95 - sin(_phase) * 0.55)
		arms = Vector2(1.1, 1.1)
		arm_spread = 0.12
		lean = -0.15
		bob = 0.45
	elif sitting:
		legs = Vector2(1.45, 1.45)
		arms = Vector2(0.35, 0.35)
	elif swimming:
		_phase += delta * 8.0
		legs = Vector2(sin(_phase) * 0.5, -sin(_phase) * 0.5) + Vector2(-0.3, -0.3)
		arms = Vector2(1.6 + sin(_phase * 0.5) * 0.9, 1.6 - sin(_phase * 0.5) * 0.9)
		arm_spread = 0.5
		lean = -0.6
	elif on_floor:
		var ratio := clampf(hv / maxf(max_speed, 0.1), 0.0, 1.0)
		var before := floori(_phase / PI)
		_phase += delta * hv * 2.3
		if floori(_phase / PI) != before and hv > 0.8:
			footstep.emit()
		var amp := clampf(hv / 3.5, 0.0, 1.0) * (0.7 + ratio * 0.35)
		legs = Vector2(sin(_phase), -sin(_phase)) * 0.8 * amp
		arms = Vector2(-sin(_phase), sin(_phase)) * 0.7 * amp
		bob = absf(sin(_phase)) * 0.06 * amp
		lean = -ratio * 0.16
	else:
		legs = Vector2(0.6, -0.25)
		arms = Vector2(-0.4, -0.4)
		arm_spread = 0.7

	if arms_forward:
		arms = Vector2(1.35, 1.35)
		arm_spread = 0.15

	var k := 1.0 - exp(-16.0 * delta)
	leg_l.rotation.x = lerp_angle(leg_l.rotation.x, legs.x, k)
	leg_r.rotation.x = lerp_angle(leg_r.rotation.x, legs.y, k)
	arm_l.rotation.x = lerp_angle(arm_l.rotation.x, arms.x, k)
	arm_r.rotation.x = lerp_angle(arm_r.rotation.x, arms.y, k)
	arm_l.rotation.z = lerp_angle(arm_l.rotation.z, -arm_spread, k)
	arm_r.rotation.z = lerp_angle(arm_r.rotation.z, arm_spread, k)
	rig.rotation.x = lerp_angle(rig.rotation.x, lean, k * 0.5)
	rig.position.y = lerpf(rig.position.y, bob, k)
	head.position.y = _head_base_y + sin(_time * 2.2) * 0.008
	# Breathing: the chest rises and falls a little when standing still.
	var torso := rig.get_node_or_null("Torso") as Node3D
	if torso:
		var breathe := 1.0 + sin(_time * 1.7) * 0.018 * (1.0 - clampf(hv / 2.0, 0.0, 1.0))
		torso.scale = Vector3(1.0, breathe, 1.0 + (breathe - 1.0) * 0.6)
	# Glance at something interesting (within a comfortable neck turn).
	var want_yaw := 0.0
	var want_pitch := 0.0
	if look_target != Vector3.INF and not swimming:
		var local := rig.global_basis.inverse() * (look_target - head.global_position)
		var yaw := atan2(-local.x, -local.z)
		if absf(yaw) < 1.4:
			want_yaw = clampf(yaw, -1.0, 1.0)
			want_pitch = clampf(atan2(local.y, Vector2(local.x, local.z).length()), -0.5, 0.4)
	head.rotation.y = lerp_angle(head.rotation.y, want_yaw, 1.0 - exp(-6.0 * delta))
	head.rotation.x = lerp_angle(head.rotation.x, want_pitch, 1.0 - exp(-6.0 * delta))

	# Squash & stretch spring.
	var accel := -_squash * 140.0 - _squash_vel * 11.0
	_squash_vel += accel * delta
	_squash = clampf(_squash + _squash_vel * delta, -0.25, 0.3)
	rig.scale = Vector3(1.0 + _squash * 0.5, 1.0 - _squash, 1.0 + _squash * 0.5)

	# Blinking.
	_blink -= delta
	var eye_scale := 1.0
	if _blink < 0.0:
		eye_scale = 0.15
		if _blink < -0.12:
			_blink = randf_range(2.0, 5.5)
	eye_l.scale.y = eye_scale
	eye_r.scale.y = eye_scale
