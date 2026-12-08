extends Node3D
## THE MYSTERY: once each night a strange light drifts across the sky above
## Lookout Hill. Stare straight at it for a few seconds and... something happens.

@export var center := Vector3(-88, 90, 40)
@export var radius := 70.0
@export var stare_seconds := 2.5

var _mesh: MeshInstance3D
var _start_hour := 23.0
var _active := false
var _stare := 0.0
var _seen_night := -1
var _fleeing := false


func _ready() -> void:
	add_to_group("sky_light")
	_mesh = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.6
	s.height = 3.2
	s.radial_segments = 8
	s.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.7, 1.0, 0.95)
	m.emission_enabled = true
	m.emission = Color(0.6, 1.0, 0.9)
	m.emission_energy_multiplier = 6.0
	s.material = m
	_mesh.mesh = s
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	_mesh.visible = false
	TimeManager.day_changed.connect(func(_d: int) -> void: _pick_time())
	_pick_time()


## Make the light appear right now (used by the stone beacon).
func summon() -> void:
	_start_hour = TimeManager.get_hours()
	_fleeing = false


func _pick_time() -> void:
	_start_hour = fposmod(randf_range(22.0, 27.0), 24.0)
	_fleeing = false


func _process(delta: float) -> void:
	var h := TimeManager.get_hours()
	var since := fposmod(h - _start_hour, 24.0)  # hours since it appeared
	var duration := 0.75
	_active = since < duration and TimeManager.is_night() and not _fleeing
	_mesh.visible = _active or _fleeing
	if _fleeing:
		_mesh.position += Vector3(0, 60, 0) * delta
		return
	if not _active:
		_stare = 0.0
		return
	var t := since / duration
	_mesh.position = center + Vector3(cos(t * PI) * radius, sin(t * TAU * 2.0) * 6.0, sin(t * PI) * radius * 0.4)
	_mesh.scale = Vector3.ONE * (0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.006))

	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var to_light := (_mesh.global_position - cam.global_position).normalized()
	if to_light.dot(-cam.global_basis.z) > 0.995:
		_stare += delta
		if _stare >= stare_seconds:
			_fleeing = true
			EventBus.notify.emit("For a moment the light seems to look back at you. Then it's gone.")
			SoundBank.play("swell", null, -6.0, 1.5)
			DiscoveryManager.find_secret("lights")
	else:
		_stare = maxf(_stare - delta, 0.0)
