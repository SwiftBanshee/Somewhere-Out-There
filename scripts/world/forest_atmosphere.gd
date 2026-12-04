class_name ForestAtmosphere
extends Node3D
## Makes the woods feel like woods: slanting shafts of sunlight in the denser
## forest (one MultiMesh, one draw call) and specks of pollen and dust drifting
## around you by day when you're among the trees.

const SHAFT_SHADER := preload("res://assets/shaders/light_shaft.gdshader")
const GRID := 7.0
const MAX_SHAFTS := 110

var _terrain: Terrain
var _motes: GPUParticles3D
var _player: Node3D
var _check_t := 0.0


func build(terrain: Terrain, limit: float) -> void:
	_terrain = terrain
	_build_shafts(limit)
	_build_motes()


func _shaft_mesh() -> ArrayMesh:
	# Two crossed quads, 2.2 m wide and 10 m tall, so a shaft looks solid from any side.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ang in [0.0, PI * 0.5]:
		var side := Vector3(cos(ang), 0, sin(ang)) * 1.1
		var corners := [[-side, Vector2(0, 0)], [side, Vector2(1, 0)], [side + Vector3(0, 10, 0), Vector2(1, 1)], [-side + Vector3(0, 10, 0), Vector2(0, 1)]]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_uv(corners[i][1])
			st.add_vertex(corners[i][0])
	var mesh := st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = SHAFT_SHADER
	mesh.surface_set_material(0, mat)
	return mesh


func _build_shafts(limit: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var spots: Array[Vector3] = []
	var x := -limit
	while x < limit:
		var z := -limit
		while z < limit:
			var px := x + rng.randf_range(-2.5, 2.5)
			var pz := z + rng.randf_range(-2.5, 2.5)
			if _terrain.forest_density(px, pz) > 0.6 and rng.randf() < 0.3 and _terrain.road_distance(px, pz) > 6.0:
				spots.append(Vector3(px, _terrain.sample_height(px, pz) - 0.5, pz))
			z += GRID
		x += GRID
	spots.shuffle()
	spots.resize(mini(spots.size(), MAX_SHAFTS))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _shaft_mesh()
	mm.instance_count = spots.size()
	for i in spots.size():
		var s := rng.randf_range(0.7, 1.3)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(s, rng.randf_range(0.8, 1.2), s)), spots[i]))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "LightShafts"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-limit - 20, -20, -limit - 20), Vector3(limit * 2 + 40, 80, limit * 2 + 40))
	mmi.visible = not DevTools.args.has("noshafts")
	add_child(mmi)


func _build_motes() -> void:
	_motes = GPUParticles3D.new()
	_motes.name = "Motes"
	_motes.amount = 70
	_motes.lifetime = 9.0
	_motes.preprocess = 9.0
	_motes.visibility_aabb = AABB(Vector3(-14, -4, -14), Vector3(28, 12, 28))
	var ppm := ParticleProcessMaterial.new()
	ppm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	ppm.emission_box_extents = Vector3(12, 3, 12)
	ppm.direction = Vector3(0.3, 1, 0)
	ppm.spread = 180.0
	ppm.initial_velocity_min = 0.05
	ppm.initial_velocity_max = 0.2
	ppm.gravity = Vector3(0.05, -0.01, 0)
	ppm.turbulence_enabled = true
	ppm.turbulence_noise_strength = 0.4
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.3, Color(1, 1, 1, 1))
	fade.add_point(0.7, Color(1, 1, 1, 1))
	var ft := GradientTexture1D.new()
	ft.gradient = fade
	ppm.color_ramp = ft
	_motes.process_material = ppm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.035, 0.035)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1.0, 0.93, 0.7, 0.8)
	quad.material = m
	_motes.draw_pass_1 = quad
	_motes.emitting = false
	add_child(_motes)


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
		return
	_motes.global_position = _player.global_position + Vector3(0, 1.5, 0)
	_check_t -= delta
	if _check_t <= 0.0:
		_check_t = 1.0
		var p := _player.global_position
		var in_woods := _terrain.forest_density(p.x, p.z) > 0.4
		_motes.emitting = in_woods and not TimeManager.is_night() and Weather.rain < 0.2
