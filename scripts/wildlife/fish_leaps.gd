class_name FishLeaps
extends Node3D
## Every so often a fish jumps: a silver flick out of the lake (or the bay) near
## you, a little splash and a ring spreading on the water. More at dawn and dusk.
## Purely for show - nothing to catch here (that's what the rod is for).

const NEAR := 42.0          ## how far from you a fish may jump
const POOL := 3             ## fish meshes reused round-robin

var _terrain: Terrain
var _player: Node3D
var _wait := 6.0
var _fish: Array[MeshInstance3D] = []
var _rings: Array[MeshInstance3D] = []
var _next := 0
var leaps := 0  ## how many fish have jumped (for checks)


func start(terrain: Terrain, player: Node3D) -> void:
	_terrain = terrain
	_player = player
	if DevTools.args.has("leaps"):
		_wait = 0.5
	var body := SphereMesh.new()
	body.radius = 0.09
	body.height = 0.18
	body.radial_segments = 8
	body.rings = 4
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.36, 0.38, 0.26)  # olive-brown trout back
	skin.metallic = 0.25
	skin.roughness = 0.4
	body.material = skin
	var ring := TorusMesh.new()
	ring.inner_radius = 0.34
	ring.outer_radius = 0.5
	ring.rings = 24
	ring.ring_segments = 4
	var wet := StandardMaterial3D.new()
	wet.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.albedo_color = Color(0.9, 0.95, 1.0, 0.0)
	ring.material = wet
	for i in POOL:
		var f := MeshInstance3D.new()
		f.mesh = body
		f.scale = Vector3(0.8, 1.0, 2.6)  # long and thin, nose along -Z (a decent trout)
		f.visible = false
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(f)
		_fish.append(f)
		var r := MeshInstance3D.new()
		r.mesh = ring
		r.material_override = wet.duplicate()
		r.visible = false
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(r)
		_rings.append(r)
		var spray := CPUParticles3D.new()  # a little white burst where it breaks the surface
		spray.emitting = false
		spray.one_shot = true
		spray.amount = 14
		spray.lifetime = 0.6
		spray.explosiveness = 0.9
		spray.direction = Vector3.UP
		spray.spread = 35.0
		spray.initial_velocity_min = 1.2
		spray.initial_velocity_max = 2.2
		spray.gravity = Vector3(0, -9.8, 0)
		spray.scale_amount_min = 0.5
		spray.scale_amount_max = 1.0
		var drop := SphereMesh.new()
		drop.radius = 0.03
		drop.height = 0.06
		drop.radial_segments = 4
		drop.rings = 2
		var white := StandardMaterial3D.new()
		white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		white.albedo_color = Color(0.92, 0.96, 1.0)
		drop.material = white
		spray.mesh = drop
		add_child(spray)  # (not under the ring: that one scales up)
		r.set_meta("spray", spray)


func _process(delta: float) -> void:
	if _terrain == null or _player == null:
		return
	_wait -= delta * maxf(1.0, TimeManager.effective_speed() * 0.1)
	if _wait > 0.0:
		return
	var h := TimeManager.get_hours()
	var golden := (h > 5.5 and h < 8.5) or (h > 17.5 and h < 20.5)  # fish rise for the evening hatch
	_wait = randf_range(3.0, 7.0) if golden else randf_range(7.0, 16.0)
	if DevTools.args.has("leaps"):
		_wait = 0.35  # dev: a busy lake, for screenshots and checks
	var spot := _find_spot()
	if DevTools.args.has("leapat"):  # dev: --leapat=x,z (screenshots)
		var xz := String(DevTools.args["leapat"]).split(",")
		spot = Vector3(float(xz[0]) + randf_range(-1, 1), _terrain.water_level, float(xz[1]) + randf_range(-1, 1))
	if spot != Vector3.INF:
		leap(spot)


## A deep-water point near the player, or INF if none.
func _find_spot() -> Vector3:
	var p := _player.global_position
	if _terrain.lake_distance(p.x, p.z) > NEAR:
		return Vector3.INF
	for k in 8:
		var a := randf() * TAU
		var d := randf_range(6.0, NEAR)
		var x := p.x + cos(a) * d
		var z := p.z + sin(a) * d
		if _terrain.sample_height(x, z) < _terrain.water_level - 0.8:
			var ice := get_tree().get_first_node_in_group("frozen_lake") as FrozenLake
			if ice and ice.covers(Vector3(x, 0, z)):
				continue  # (not through the ice)
			return Vector3(x, _terrain.water_level, z)
	return Vector3.INF


func leap(at: Vector3) -> void:
	leaps += 1
	var f := _fish[_next]
	var r := _rings[_next]
	_next = (_next + 1) % POOL
	var dir := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	var length := randf_range(0.6, 1.3)
	var height := randf_range(0.35, 0.75)
	var secs := randf_range(0.55, 0.8)
	var from := at - dir * length * 0.5
	f.visible = true
	f.global_position = from
	f.look_at(from + dir, Vector3.UP)
	_ripple(r, from)
	SoundBank.play("splash", from, -20.0, randf_range(1.5, 1.9))
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		var pos := from + dir * length * k + Vector3.UP * height * 4.0 * k * (1.0 - k)
		f.global_position = pos
		f.look_at(pos + dir + Vector3.UP * height * 4.0 * (1.0 - 2.0 * k) / maxf(length, 0.1), Vector3.UP), 0.0, 1.0, secs)
	tw.tween_callback(func() -> void:
		f.visible = false
		_ripple(r, from + dir * length)
		SoundBank.play("splash", from + dir * length, -17.0, randf_range(1.3, 1.6)))


func _ripple(r: MeshInstance3D, at: Vector3) -> void:
	r.global_position = at + Vector3(0, 0.03, 0)
	r.scale = Vector3.ONE * 0.3
	r.visible = true
	var spray := r.get_meta("spray") as CPUParticles3D
	spray.global_position = at
	spray.restart()
	var m := r.material_override as StandardMaterial3D
	m.albedo_color.a = 0.75
	var tw := create_tween().set_parallel()
	tw.tween_property(r, "scale", Vector3(2.4, 1.0, 2.4), 1.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(m, "albedo_color:a", 0.0, 1.4)
	tw.chain().tween_callback(func() -> void: r.visible = false)
