class_name CameraRig
extends Node3D
## Third-person orbit camera: mouse/right-stick look, scroll-wheel zoom,
## collision with walls (via SpringArm3D) and smooth following.

@export var height := 1.55
@export var min_pitch := -75.0
@export var max_pitch := 55.0
@export var min_distance := 1.6
@export var max_distance := 9.0
@export var follow_sharpness := 20.0
@export var stick_speed := 160.0  ## Degrees per second for gamepad look.

@onready var pitch_node: Node3D = $Pitch
@onready var spring: SpringArm3D = $Pitch/SpringArm3D
@onready var camera: Camera3D = $Pitch/SpringArm3D/Camera3D

var yaw := 0.0    ## Degrees.
var pitch := -14.0  ## Degrees.
var _target_distance := 4.5
var _player: Player
var _focus: Node3D = null      ## Something to look at during conversations.
var _saved_distance := 4.5
## Looking through your own eyes (Settings.first_person; V or the scroll wheel switches).
var first_person := false
var _body_check := 0.0
var _eye_y := 0.0
var _talk_side := 1.0     ## Which shoulder the conversation camera looks over.
var _talk_close := false  ## Walled in during a conversation: face to face (eye view) instead.
var _talk_check := 0.0


func _ready() -> void:
	top_level = true
	# The view moves every rendered frame (smooth on any screen), following the player's
	# smoothed (interpolated) position; so the rig itself is not interpolated.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_player = get_parent() as Player
	spring.add_excluded_object(_player.get_rid())
	_target_distance = spring.spring_length
	_apply_settings()
	Settings.changed.connect(_apply_settings)
	snap_to_target()


func _apply_settings() -> void:
	camera.fov = Settings.fov
	if Settings.first_person != first_person:
		_set_first_person(Settings.first_person)


func _set_first_person(on: bool, remember := true) -> void:
	first_person = on
	if not on and _target_distance < 2.5:
		_target_distance = 3.2
	_body_check = 0.0
	_hide_body(on)
	if remember and Settings.first_person != on:
		Settings.set_value("first_person", on)


## Re-check which parts of you to hide (after your model, hat or clothes were rebuilt).
func refresh_body() -> void:
	_body_check = 0.0
	_hide_body(first_person and camera.current)


## In first person your own body only shows as a shadow (whatever's in your hands stays visible).
func _hide_body(hidden: bool) -> void:
	if _player == null or _player.visual == null:
		return
	var model := _player.visual.model
	for n in _player.visual.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		var body := model == null
		if model:
			var mi := gi as MeshInstance3D
			body = (mi != null and (mi.skin != null or mi.get_parent() == model.skeleton)) \
				or (model.head_anchor != null and model.head_anchor.is_ancestor_of(gi)) \
				or (model.torso_anchor != null and model.torso_anchor.is_ancestor_of(gi))
		if not gi.has_meta("_cast"):
			gi.set_meta("_cast", gi.cast_shadow)
		var normal: int = gi.get_meta("_cast")
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if (hidden and body) else normal as GeometryInstance3D.ShadowCastingSetting


## Where your eyes are: just in front of the head (follows you onto a horse, a bench or a boat).
func _eye_point() -> Vector3:
	var model := _player.visual.model if _player.visual else null
	if model and model.head_anchor and model.head_anchor.is_inside_tree():
		return model.head_anchor.get_global_transform_interpolated().origin + get_flat_basis() * Vector3(0, 0.06, -0.14)
	var p := _ppos() + Vector3(0, 1.62, 0)
	if _player.state == Player.State.SITTING:
		p.y -= 0.45
	return p


## The player's position as drawn this frame (between physics steps).
func _ppos() -> Vector3:
	return _player.get_global_transform_interpolated().origin


func set_distance(d: float) -> void:
	_target_distance = clampf(d, min_distance, max_distance)
	spring.spring_length = _target_distance


func snap_to_target() -> void:
	if _player:
		global_position = _player.global_position + Vector3(0, height, 0)
		if first_person:
			global_position = _eye_point()
			_eye_y = global_position.y


func _unhandled_input(event: InputEvent) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseButton and event.pressed and not get_tree().paused and not EventBus.input_locked:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if event.is_action_pressed("toggle_view") and not EventBus.input_locked:
		_set_first_person(not first_person)
		return
	if event is InputEventMouseMotion:
		var m := event as InputEventMouseMotion
		yaw -= m.relative.x * Settings.mouse_sensitivity
		var dy := m.relative.y * Settings.mouse_sensitivity
		pitch += dy if Settings.invert_y else -dy
		pitch = clampf(pitch, min_pitch, max_pitch)
	elif event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		# Scroll in past the closest view to step into first person; scroll out to step back.
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and not first_person:
			if _target_distance <= min_distance + 0.01:
				_set_first_person(true)
			_target_distance = clampf(_target_distance - 0.6, min_distance, max_distance)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if first_person:
				_set_first_person(false)
				_target_distance = 2.4
			else:
				_target_distance = clampf(_target_distance + 0.6, min_distance, max_distance)


## Room for the over-the-shoulder conversation camera on one side (s = 1 right, -1 left), in metres.
func _shoulder_room(s: float) -> float:
	var to := _focus.global_position - _player.global_position
	var y := atan2(-to.x, -to.z) + 0.5 * s
	var pivot := _player.global_position + Vector3(0, height, 0)
	var want := Basis(Vector3.UP, y) * Vector3(1.45 * s, 0.6, 3.3)
	var q := PhysicsRayQueryParameters3D.create(pivot, pivot + want, spring.collision_mask, [_player.get_rid()])
	if _focus is CollisionObject3D:
		q.exclude = [_player.get_rid(), (_focus as CollisionObject3D).get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return want.length() if hit.is_empty() else pivot.distance_to(hit["position"])


var _body_shown := false  ## (first person, but another camera is filming: show yourself)


func _process(delta: float) -> void:
	if _player == null:
		return
	if not camera.current:
		# A cutscene (or any other camera) is showing the scene: you should be in it.
		if first_person and not _body_shown:
			_hide_body(false)
			_player.visual.visible = true
			_body_shown = true
	if camera.current and _body_shown:
		_body_shown = false
		_body_check = 0.0  # back behind your own eyes: hide the body again
	if _focus and is_instance_valid(_focus) and not first_person:
		_talk_check -= delta
		if _talk_check <= 0.0:
			# Pick the shoulder with room; against walls on both sides, talk face to face instead.
			_talk_check = 0.3
			var right := _shoulder_room(1.0)
			var left := _shoulder_room(-1.0)
			if maxf(right, left) < 2.4:
				if not _talk_close:
					_talk_close = true
					_eye_y = _eye_point().y
			elif not _talk_close:
				_talk_side = 1.0 if right >= left - 0.3 else -1.0
	if first_person or _talk_close:
		_first_person_process(delta)
		return
	if _focus and is_instance_valid(_focus):
		# Over-the-shoulder view of whoever we're talking to.
		# Swing round a little so the player is at the left edge and the person you're
		# talking to stands clear in the middle, above the conversation box.
		var to := _focus.global_position - _player.global_position
		yaw = rad_to_deg(lerp_angle(deg_to_rad(yaw), atan2(-to.x, -to.z) + 0.5 * _talk_side, 1.0 - exp(-5.0 * delta)))
		# Tilt so their face sits in the upper third of the screen, clear of the conversation box.
		# (Measured from the pivot the camera swings round, not the camera itself: the
		# camera rises as it tilts down, which would feed back into the angle.)
		var head := _focus.global_position + Vector3(0, 1.15, 0)
		var pivot := pitch_node.global_position
		var flat := Vector2(head.x - pivot.x, head.z - pivot.z).length() + _target_distance
		var want := rad_to_deg(atan2(head.y - pivot.y, maxf(flat, 0.5))) - camera.fov * 0.28
		pitch = lerpf(pitch, clampf(want, min_pitch, max_pitch), 1.0 - exp(-5.0 * delta))
	spring.position.x = lerpf(spring.position.x, 1.45 * _talk_side if _focus else 0.0, 1.0 - exp(-6.0 * delta))
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick.length() > 0.05:
		yaw -= stick.x * stick_speed * delta
		pitch = clampf(pitch - stick.y * stick_speed * 0.7 * delta * (-1.0 if Settings.invert_y else 1.0), min_pitch, max_pitch)

	var target := _ppos() + Vector3(0, height, 0)
	if _player.state == Player.State.SITTING:
		target.y -= 0.35
	global_position = global_position.lerp(target, 1.0 - exp(-follow_sharpness * delta))
	rotation = Vector3(0, deg_to_rad(yaw), 0)
	pitch_node.rotation.x = deg_to_rad(pitch)
	spring.spring_length = lerpf(spring.spring_length, _target_distance, 1.0 - exp(-10.0 * delta))
	# Hide the character when the camera is pushed right up against it.
	# (In a conversation indoors the walls push the camera in: then step out of the shot entirely.)
	_player.visual.visible = spring.get_hit_length() > (1.7 if _focus else 0.75) or not camera.current


func _first_person_process(delta: float) -> void:
	if _focus and is_instance_valid(_focus):
		# Look the person you're talking to in the eye (their face just above the conversation box).
		var head := _focus.global_position + Vector3(0, 1.45, 0)
		var to := head - global_position
		yaw = rad_to_deg(lerp_angle(deg_to_rad(yaw), atan2(-to.x, -to.z), 1.0 - exp(-6.0 * delta)))
		var want := rad_to_deg(atan2(to.y, maxf(Vector2(to.x, to.z).length(), 0.3))) - camera.fov * 0.12
		pitch = lerpf(pitch, clampf(want, min_pitch, max_pitch), 1.0 - exp(-6.0 * delta))
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick.length() > 0.05:
		yaw -= stick.x * stick_speed * delta
		pitch = clampf(pitch - stick.y * stick_speed * 0.7 * delta * (-1.0 if Settings.invert_y else 1.0), min_pitch, max_pitch)
	var eye := _eye_point()
	# Follow sideways at once, but ease the height so footsteps don't jolt the view.
	if absf(eye.y - _eye_y) > 1.0:
		_eye_y = eye.y
	_eye_y = lerpf(_eye_y, eye.y, 1.0 - exp(-12.0 * delta))
	global_position = Vector3(eye.x, _eye_y, eye.z)
	rotation = Vector3(0, deg_to_rad(yaw), 0)
	pitch_node.rotation.x = deg_to_rad(pitch)
	spring.position.x = 0.0
	spring.spring_length = 0.0
	_player.visual.visible = true
	_body_check -= delta
	if _body_check <= 0.0:
		_body_check = 1.0  # (new hats, outfits and bodies get hidden too)
		_hide_body(camera.current)  # (another camera filming - a cutscene - should see you)


## Turn the camera towards something (or pass null to go back to normal).
func focus_on(target: Node3D) -> void:
	if target and _focus == null:
		_saved_distance = _target_distance
		_target_distance = 3.3
	elif target == null and _focus:
		_target_distance = _saved_distance
	if target == null and _talk_close:
		_talk_close = false
		if not first_person:
			_hide_body(false)
			snap_to_target()
	_talk_side = 1.0
	_talk_check = 0.0
	_focus = target


## Yaw-only rotation: used to turn stick/WASD input into world directions.
func get_flat_basis() -> Basis:
	return Basis(Vector3.UP, deg_to_rad(yaw))


func get_aim_direction() -> Vector3:
	return -camera.global_basis.z
