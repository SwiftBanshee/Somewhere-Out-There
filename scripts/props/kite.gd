extends RigidBody3D
## A paper kite from Mabel's. Hold it outdoors and press F to let it climb on the wind; F again
## (or letting go of it) reels it back in. The higher the ground, the higher it flies.

const HILLTOP := Vector3(-88, 18, 40)   ## Lookout Hill's standing stones

var flying := false
var _player: Player
var _kite: MeshInstance3D
var _line: MeshInstance3D
var _t := 0.0
var _climb := 0.0   ## 0 -> 1 as it rises after launch
var _aloft := 0.0   ## seconds flown this time (for the secret)

@onready var carry: Carryable = $Carryable
@onready var mesh: Node3D = $Mesh


func on_use(player: Player) -> void:
	if flying:
		_land("You reel the kite back in, hand over hand.")
		return
	var space := get_world_3d().direct_space_state
	var from := player.global_position + Vector3(0, 1.6, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, 14, 0), 1)
	if not space.intersect_ray(q).is_empty():
		EventBus.notify.emit("No sky to fly it in here. Try somewhere open.")
		return
	_player = player
	flying = true
	_climb = 0.0
	_aloft = 0.0
	mesh.visible = false
	_kite = MeshInstance3D.new()
	_kite.mesh = _kite_mesh()
	_kite.scale = Vector3.ONE * 1.8
	_kite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_tree().current_scene.add_child(_kite)
	_line = MeshInstance3D.new()
	_line.mesh = ImmediateMesh.new()
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.albedo_color = Color(0.95, 0.95, 0.9, 1)
	_line.material_override = lm
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_tree().current_scene.add_child(_line)
	SoundBank.play("whoosh", global_position, -4.0, 0.8)
	EventBus.notify.emit("The wind snatches the kite out of your hands and up it goes.")


## How high it rides: a little on the flat, a lot from a hilltop.
func _height() -> float:
	return 6.0 + clampf(_player.global_position.y - 2.0, 0.0, 16.0) * 0.6


func _process(delta: float) -> void:
	if not flying:
		return
	if not carry.is_carried() or _player == null or not is_instance_valid(_kite):
		_land("The kite string slips away and the kite tumbles down. You gather it up.")
		return
	_t += delta
	_aloft += delta
	_climb = minf(1.0, _climb + delta * 0.35)
	# The wind swings slowly round the compass over the day.
	var wa := TimeManager.day * 1.3 + _t * 0.02
	var wind := Vector3(cos(wa), 0, sin(wa))
	var gust := 1.0 + (0.6 if Weather.is_raining() else 0.25) * sin(_t * 1.7) * sin(_t * 0.6)
	var h := _height() * _climb
	var side := wind.cross(Vector3.UP)
	var to := _player.global_position + wind * (4.0 + h * 0.55) + Vector3(0, 1.5 + h, 0) \
		+ side * sin(_t * 0.9) * 1.6 * gust + Vector3(0, sin(_t * 1.3) * 0.6 * gust, 0)
	_kite.global_position = _kite.global_position.lerp(to, minf(1.0, delta * 3.0)) if _climb > 0.05 else global_position
	_kite.look_at(_kite.global_position + wind, Vector3.UP)
	_kite.rotate_object_local(Vector3.FORWARD, sin(_t * 2.1) * 0.35 * gust)
	_kite.rotate_object_local(Vector3.RIGHT, 0.75)  # face tipped down toward the flyer
	# A gently sagging string from your hand to the kite.
	var im := _line.mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	var a := global_position
	var b := _kite.global_position
	for i in 13:
		var f := i / 12.0
		im.surface_add_vertex(a.lerp(b, f) - Vector3(0, sin(f * PI) * 0.06 * a.distance_to(b), 0))
	im.surface_end()
	if _aloft > 6.0 and _player.global_position.distance_to(HILLTOP) < 16.0:
		DiscoveryManager.find_secret("high_flyer")


func _land(message: String) -> void:
	flying = false
	if message != "":
		EventBus.notify.emit(message)
	for n in [_kite, _line]:
		if n and is_instance_valid(n):
			n.queue_free()
	_kite = null
	_line = null
	mesh.visible = true


func _exit_tree() -> void:
	if flying:
		_land("")


## A diamond kite with a ribboned tail, facing -Z.
func _kite_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := Vector3(0, 0.55, 0)
	var bot := Vector3(0, -0.75, 0)
	var l := Vector3(-0.45, 0.05, 0)
	var r := Vector3(0.45, 0.05, 0)
	var c := Vector3(0, 0.05, 0.08)
	var cols := [Color(0.9, 0.25, 0.2), Color(0.98, 0.8, 0.25), Color(0.25, 0.55, 0.85), Color(0.98, 0.95, 0.88)]
	var tris := [[top, l, c], [top, c, r], [l, bot, c], [c, bot, r]]
	for i in tris.size():
		st.set_color(cols[i])
		for v in tris[i]:
			st.add_vertex(v)
	# Tail: a few little bows hanging below.
	for k in 4:
		var y := -0.95 - k * 0.32
		var x := sin(k * 1.4) * 0.08
		st.set_color(cols[k % 3])
		st.add_vertex(Vector3(x - 0.09, y + 0.05, 0))
		st.add_vertex(Vector3(x, y, 0))
		st.add_vertex(Vector3(x - 0.09, y - 0.05, 0))
		st.add_vertex(Vector3(x + 0.09, y + 0.05, 0))
		st.add_vertex(Vector3(x + 0.09, y - 0.05, 0))
		st.add_vertex(Vector3(x, y, 0))
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # (sunlit cloth, whichever side you see)
	st.set_material(m)
	return st.commit()
