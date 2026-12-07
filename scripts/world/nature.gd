class_name Nature
extends Node3D
## Procedurally scatters trees, bushes, rocks, grass, flowers and mushrooms.
##
## Everything is drawn with MultiMesh (thousands of copies in one draw call)
## and split into chunks so far-away grass can be hidden cheaply. Trees and
## big rocks get collision through one lightweight physics body.
##
## It stays clear of roads, lakes, town/house clearings and anything in the
## "scatter_blocker" group (give such nodes a `blocker_radius` metadata value).

@export var terrain_path: NodePath = ^"../Terrain"
@export var scatter_seed := 99
@export var chunk_size := 50.0
@export var tree_spacing := 4.2
@export var grass_per_chunk := 650
@export var tree_view_distance := 280.0
@export var grass_view_distance := 70.0
@export var limit := 138.0

const GRASS_SHADER := preload("res://assets/shaders/grass.gdshader")
const FOLIAGE_SHADER := preload("res://assets/shaders/foliage.gdshader")

var _terrain: Terrain
var _rng := RandomNumberGenerator.new()
var _blockers: Array = []   # [Vector2 position, float radius]
var _meshes: Dictionary = {}
var _chunks: Dictionary = {}  # type -> { Vector2i chunk -> [transforms, colors] }
var _body := RID()
var _shapes: Array[RID] = []
var counts: Dictionary = {}
var _x_max := 138.0  ## Eastern edge of the scatter (the world is wider than it is tall).


func build() -> void:
	_terrain = get_node(terrain_path) as Terrain
	_x_max = limit + _terrain.east_extent
	_rng.seed = scatter_seed
	for n in get_tree().get_nodes_in_group("scatter_blocker"):
		if n is Node3D:
			var p := (n as Node3D).global_position
			_blockers.append([Vector2(p.x, p.z), float(n.get_meta("blocker_radius", 3.0))])
	_build_meshes()
	_body = PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(_body, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_space(_body, get_world_3d().space)
	PhysicsServer3D.body_set_collision_layer(_body, 1)
	PhysicsServer3D.body_set_collision_mask(_body, 0)
	PhysicsServer3D.body_attach_object_instance_id(_body, get_instance_id())
	_scatter_trees()
	_scatter_rocks()
	_scatter_bushes()
	_scatter_ground_cover()
	_create_multimeshes()


func _exit_tree() -> void:
	if _body.is_valid():
		PhysicsServer3D.free_rid(_body)
		_body = RID()
	for s in _shapes:
		PhysicsServer3D.free_rid(s)
	_shapes.clear()


# --- Placement rules -------------------------------------------------------

func _is_clear(x: float, z: float, road_margin: float, avoid_pads: bool, lake_margin: float) -> bool:
	if x < -limit or x > _x_max or absf(z) > limit:
		return false
	if _terrain.road_distance_fast(x, z) < _terrain.road_width + road_margin:
		return false
	if avoid_pads and _terrain.trail_distance_fast(x, z) < 1.8:
		return false
	if _terrain.lake_distance(x, z) < lake_margin:
		return false
	var p := Vector2(x, z)
	for b in _blockers:
		if p.distance_to(b[0]) < b[1]:
			return false
	if avoid_pads:
		for pad in _terrain.flat_pads:
			if p.distance_to(Vector2(pad.x, pad.y)) < pad.z + 2.0:
				return false
	return true


func _add(type: String, pos: Vector3, rot_y: float, scl: Vector3, color := Color.WHITE) -> void:
	if not _chunks.has(type):
		_chunks[type] = {}
	var key := Vector2i(floori(pos.x / chunk_size), floori(pos.z / chunk_size))
	var bucket: Dictionary = _chunks[type]
	if not bucket.has(key):
		bucket[key] = [[], []]
	var b := Basis(Vector3.UP, rot_y).scaled(scl)
	bucket[key][0].append(Transform3D(b, pos))
	bucket[key][1].append(color)
	counts[type] = int(counts.get(type, 0)) + 1


func _add_collider(shape: RID, xform: Transform3D) -> void:
	PhysicsServer3D.body_add_shape(_body, shape, xform)


func _scatter_trees() -> void:
	var trunk := PhysicsServer3D.cylinder_shape_create()
	PhysicsServer3D.shape_set_data(trunk, {"radius": 0.32, "height": 4.0})
	_shapes.append(trunk)
	var x := -limit
	while x < _x_max:
		var z := -limit
		while z < limit:
			var px := x + _rng.randf_range(-1.8, 1.8)
			var pz := z + _rng.randf_range(-1.8, 1.8)
			z += tree_spacing
			if not _is_clear(px, pz, 2.5, true, 4.0):
				continue
			var h := _terrain.sample_height(px, pz)
			if h > 27.0:
				continue
			var density := _terrain.forest_density(px, pz)
			if h > 20.0:
				density *= 0.5
			if _rng.randf() > 0.02 + density * 0.85:
				continue
			var type := "oak"
			var r := _rng.randf()
			if h > 11.0 or (density > 0.5 and r < 0.6):
				type = "pine"
			elif _terrain.lake_distance(px, pz) < 25.0 and r < 0.6:
				type = "birch"
			elif r < 0.15:
				type = "birch"
			var s := _rng.randf_range(0.8, 1.35)
			var sy := s * _rng.randf_range(0.9, 1.25)
			var tint := Color(_rng.randf_range(0.88, 1.08), _rng.randf_range(0.9, 1.08), _rng.randf_range(0.85, 1.05))
			_add(type, Vector3(px, h - 0.15, pz), _rng.randf() * TAU, Vector3(s, sy, s), tint)
			_add_collider(trunk, Transform3D(Basis.IDENTITY, Vector3(px, h + 2.0, pz)))
		x += tree_spacing


func _scatter_rocks() -> void:
	var x := -limit
	while x < _x_max:
		var z := -limit
		while z < limit:
			var px := x + _rng.randf_range(-3.5, 3.5)
			var pz := z + _rng.randf_range(-3.5, 3.5)
			z += 8.0
			if not _is_clear(px, pz, 1.5, true, 1.0):
				continue
			var h := _terrain.sample_height(px, pz)
			var chance := 0.06 + (0.25 if h > 10.0 else 0.0)
			if _rng.randf() > chance:
				continue
			var s := _rng.randf_range(0.4, 1.0) if _rng.randf() < 0.7 else _rng.randf_range(1.2, 2.6)
			var type := "rock%d" % _rng.randi_range(0, 2)
			var g := _rng.randf_range(0.88, 1.1)
			# Seat it on the lowest ground under its footprint, so on steep mountainsides
			# the downhill edge doesn't hang in the air.
			var base := h
			for k in 4:
				var a := k * PI * 0.5
				base = minf(base, _terrain.sample_height(px + cos(a) * 0.85 * s, pz + sin(a) * 0.85 * s))
			_add(type, Vector3(px, base - 0.15 * s, pz), _rng.randf() * TAU, Vector3(s, s * _rng.randf_range(0.7, 1.2), s), Color(g, g, g))
			if s > 0.8:
				var sphere := PhysicsServer3D.sphere_shape_create()
				PhysicsServer3D.shape_set_data(sphere, 0.75 * s)
				_shapes.append(sphere)
				_add_collider(sphere, Transform3D(Basis.IDENTITY, Vector3(px, h - 0.2 * s, pz)))
		x += 8.0


func _scatter_bushes() -> void:
	var x := -limit
	while x < _x_max:
		var z := -limit
		while z < limit:
			var px := x + _rng.randf_range(-2.5, 2.5)
			var pz := z + _rng.randf_range(-2.5, 2.5)
			z += 6.0
			if not _is_clear(px, pz, 1.0, false, 2.0):
				continue
			var h := _terrain.sample_height(px, pz)
			if h > 22.0 or _rng.randf() > 0.08 + _terrain.forest_density(px, pz) * 0.25:
				continue
			var s := _rng.randf_range(0.7, 1.4)
			var tint := Color(_rng.randf_range(0.85, 1.1), _rng.randf_range(0.9, 1.1), _rng.randf_range(0.85, 1.0))
			_add("bush", Vector3(px, h - 0.1, pz), _rng.randf() * TAU, Vector3(s, s, s), tint)
		x += 6.0


func _scatter_ground_cover() -> void:
	var half_chunks := int(ceil(limit / chunk_size))
	for cx in range(-half_chunks, int(ceil(_x_max / chunk_size))):
		for cz in range(-half_chunks, half_chunks):
			for i in grass_per_chunk:
				var px := (cx + _rng.randf()) * chunk_size
				var pz := (cz + _rng.randf()) * chunk_size
				if not _is_clear(px, pz, -0.4, false, -1.0):
					continue
				var h := _terrain.sample_height(px, pz)
				if h < _terrain.water_level + 0.15 or h > 24.0:
					continue
				var forest := _terrain.forest_density(px, pz)
				var r := _rng.randf()
				if r < 0.035 and forest < 0.35:
					_add("flower%d" % _rng.randi_range(0, 3), Vector3(px, h, pz), _rng.randf() * TAU, Vector3.ONE * _rng.randf_range(0.8, 1.3))
				elif r < 0.045 and forest > 0.45:
					_add("mushroom", Vector3(px, h, pz), _rng.randf() * TAU, Vector3.ONE * _rng.randf_range(0.7, 1.4))
				elif _rng.randf() > forest * 0.6:
					var s := _rng.randf_range(0.7, 1.35)
					var tint := Color(_rng.randf_range(0.85, 1.1), _rng.randf_range(0.88, 1.08), _rng.randf_range(0.8, 1.0))
					_add("grass", Vector3(px, h - 0.02, pz), _rng.randf() * TAU, Vector3(s, s * _rng.randf_range(0.8, 1.3), s), tint)


# --- Meshes ----------------------------------------------------------------

func _build_meshes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var bark := Color(0.42, 0.29, 0.19)

	var k := MeshKit.new()
	k.cylinder(Vector3.ZERO, 0.2, 0.14, 1.4, 6, bark)
	k.cylinder(Vector3(0, 0.9, 0), 1.5, 0.0, 1.9, 7, Color(0.19, 0.4, 0.25))
	k.cylinder(Vector3(0, 2.0, 0), 1.18, 0.0, 1.7, 7, Color(0.21, 0.44, 0.27), Basis.IDENTITY, 0.4)
	k.cylinder(Vector3(0, 3.0, 0), 0.82, 0.0, 1.5, 7, Color(0.24, 0.48, 0.29), Basis.IDENTITY, 0.8)
	_meshes["pine"] = k.commit()

	k = MeshKit.new()
	k.cylinder(Vector3.ZERO, 0.26, 0.18, 2.2, 6, bark)
	k.blob(Vector3(0, 3.0, 0), Vector3(1.7, 1.35, 1.7), Color(0.33, 0.56, 0.26), rng, 0.12)
	k.blob(Vector3(0.75, 3.5, 0.3), Vector3(1.0, 0.9, 1.0), Color(0.37, 0.6, 0.28), rng, 0.12)
	k.blob(Vector3(-0.6, 3.3, -0.45), Vector3(1.1, 0.95, 1.1), Color(0.3, 0.52, 0.24), rng, 0.12)
	_meshes["oak"] = k.commit()

	k = MeshKit.new()
	k.cylinder(Vector3.ZERO, 0.13, 0.1, 3.3, 6, Color(0.9, 0.89, 0.84))
	for y in [0.8, 1.6, 2.4]:
		k.box(Vector3(0, y, 0), Vector3(0.27, 0.06, 0.27), Color(0.2, 0.2, 0.2))
	k.blob(Vector3(0, 3.5, 0), Vector3(0.95, 1.25, 0.95), Color(0.56, 0.7, 0.3), rng, 0.15)
	k.blob(Vector3(0.35, 2.8, 0.2), Vector3(0.7, 0.7, 0.7), Color(0.6, 0.72, 0.32), rng, 0.15)
	_meshes["birch"] = k.commit()

	k = MeshKit.new()
	k.blob(Vector3(0, 0.35, 0), Vector3(0.95, 0.65, 0.95), Color(0.28, 0.5, 0.24), rng, 0.15)
	k.blob(Vector3(0.5, 0.3, 0.3), Vector3(0.55, 0.45, 0.55), Color(0.31, 0.54, 0.26), rng, 0.15)
	_meshes["bush"] = k.commit()

	for i in 3:
		k = MeshKit.new()
		k.blob(Vector3(0, 0.25, 0), Vector3(1.0, 0.7, 0.9), Color(0.56, 0.55, 0.52), rng, 0.25)
		_meshes["rock%d" % i] = k.commit()

	# Grass tuft: a few blades, dark at the root, light at the tip.
	k = MeshKit.new()
	var root_c := Color(0.25, 0.44, 0.17)
	var tip_c := Color(0.6, 0.78, 0.34)
	for b in 5:
		var ang := TAU * b / 5.0 + rng.randf_range(-0.3, 0.3)
		var dir := Vector3(cos(ang), 0, sin(ang))
		var side := Vector3(-dir.z, 0, dir.x) * 0.045
		var base := dir * rng.randf_range(0.0, 0.12)
		var tip := base + dir * rng.randf_range(0.05, 0.15) + Vector3(0, rng.randf_range(0.3, 0.5), 0)
		k.tri_raw(base - side, base + side, tip, root_c, root_c, tip_c, Vector3.UP)
	var grass_mesh := k.commit()
	var grass_mat := ShaderMaterial.new()
	grass_mat.shader = GRASS_SHADER
	grass_mesh.surface_set_material(0, grass_mat)
	_meshes["grass"] = grass_mesh

	# Trees and bushes sway in the wind and glow when backlit (foliage shader).
	var tree_mat := ShaderMaterial.new()
	tree_mat.shader = FOLIAGE_SHADER
	var bush_mat := ShaderMaterial.new()
	bush_mat.shader = FOLIAGE_SHADER
	bush_mat.set_shader_parameter("stiff_height", 0.05)
	bush_mat.set_shader_parameter("sway", 0.06)
	var pine_mat := ShaderMaterial.new()
	pine_mat.shader = FOLIAGE_SHADER
	pine_mat.set_shader_parameter("deciduous", false)  # evergreens keep their needles
	(_meshes["pine"] as ArrayMesh).surface_set_material(0, pine_mat)
	for t in ["oak", "birch"]:
		(_meshes[t] as ArrayMesh).surface_set_material(0, tree_mat)
	(_meshes["bush"] as ArrayMesh).surface_set_material(0, bush_mat)

	var petals := [Color(0.98, 0.97, 0.92), Color(0.99, 0.84, 0.25), Color(0.9, 0.45, 0.6), Color(0.6, 0.5, 0.9)]
	for i in 4:
		k = MeshKit.new()
		k.box(Vector3(0, 0.14, 0), Vector3(0.025, 0.28, 0.025), Color(0.3, 0.5, 0.2))
		k.blob(Vector3(0, 0.3, 0), Vector3(0.07, 0.05, 0.07), petals[i], rng, 0.1)
		k.box(Vector3(0, 0.31, 0), Vector3(0.04, 0.04, 0.04), Color(0.95, 0.8, 0.2))
		_meshes["flower%d" % i] = k.commit()

	k = MeshKit.new()
	k.cylinder(Vector3.ZERO, 0.04, 0.035, 0.14, 5, Color(0.95, 0.93, 0.86))
	k.cylinder(Vector3(0, 0.12, 0), 0.11, 0.0, 0.09, 6, Color(0.84, 0.22, 0.18))
	_meshes["mushroom"] = k.commit()


func _create_multimeshes() -> void:
	for type in _chunks:
		var bucket: Dictionary = _chunks[type]
		var is_small: bool = type == "grass" or type.begins_with("flower") or type == "mushroom"
		for key in bucket:
			var xforms: Array = bucket[key][0]
			var cols: Array = bucket[key][1]
			var center := Vector3((key.x + 0.5) * chunk_size, 0, (key.y + 0.5) * chunk_size)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = _meshes[type]
			mm.instance_count = xforms.size()
			for i in xforms.size():
				var t: Transform3D = xforms[i]
				t.origin -= center
				mm.set_instance_transform(i, t)
				mm.set_instance_color(i, cols[i])
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "%s_%d_%d" % [type, key.x, key.y]
			mmi.multimesh = mm
			mmi.position = center
			if is_small:
				mmi.visibility_range_end = grass_view_distance
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif type == "bush" or type.begins_with("rock"):
				mmi.visibility_range_end = tree_view_distance * 0.75
			else:
				mmi.visibility_range_end = tree_view_distance
			add_child(mmi)
