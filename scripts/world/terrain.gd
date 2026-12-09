@tool
class_name Terrain
extends Node3D
## Generates the landscape from a hand-designed layout + noise.
##
## HYBRID DESIGN: the big features (flat areas for towns, hills, lakes, roads)
## are listed by hand in the Inspector below. Noise only adds natural
## bumpiness on top. Change a value and press "Rebuild Terrain" in the
## Inspector to see it in the editor.
##
## Vector4 meanings:  flat_pads -> (x, z, radius, height)
##                    hills     -> (x, z, radius, height)
##                    lakes     -> (x, z, radius, depth)

signal generated

const WATER_MATERIAL := preload("res://assets/materials/water.tres")
const WATER_SCRIPT := preload("res://scripts/world/water_volume.gd")

@export_tool_button("Rebuild Terrain", "Reload") var rebuild_action := build

@export_group("Shape")
@export var world_size := 300.0
@export var cell_size := 2.0
@export var noise_seed := 7
@export var base_height := 2.0
@export var rolling_height := 2.0
@export var detail_height := 0.5
@export var water_level := 0.0

@export_group("Border Mountains")
@export var border_start := 105.0
@export var border_height := 34.0
## How much further east than west the map reaches (room for Brindle Cove).
@export var east_extent := 320.0
## Flat-ish valleys (x, z, width, depth). Everywhere else rises into mountains,
## except where a road cuts a pass. The first is the original Fernhollow valley.
@export var valleys: Array[Rect2] = [
	Rect2(-105, -105, 210, 210),   # Fernhollow valley
	Rect2(165, -95, 225, 205),     # Brindle Cove valley, down to the sea
]

@export_group("Handcrafted Features")
@export var flat_pads: Array[Vector4] = [
	Vector4(0, 15, 40, 2.0),      # Fernhollow town
	Vector4(16, 90, 7, 2.0),      # Bus stop (start)
	Vector4(60, -68, 11, 2.5),    # Forest cabin
	Vector4(92, 32, 19, 2.0),     # Hollow Farm
	Vector4(112, 43.5, 10, 2.0),  # Hollow Farm's bed field (south of the farm road)
	Vector4(114, 18, 7, 2.1),     # Hollow Farm's orchard (north of the farm road)
	Vector4(-18, -104, 10, 2.0),  # Campsite
	Vector4(-88, 40, 8, 18.0),    # Lookout Hill summit
	Vector4(-34, -48, 6, 1.0),    # Lake dock
	Vector4(74, -36, 9, 4.5),     # Hidden cave
	Vector4(-94, -32, 7, 3.0),    # Fairy ring glade
	Vector4(72, -15, 5, 8.5),     # R.'s Lookout (observatory) on the cave hill
	Vector4(93, -92, 9, 2.6),     # Scorched clearing (the landing site)
	Vector4(295, 10, 22, 2.5),    # Brindle Cove village
	Vector4(350, -62, 12, 6.0),   # Lighthouse headland
	Vector4(232, 24, 6, 3.0),     # Brindle Cove bus stop
	Vector4(-40, 95, 6, 7.5),     # The Signal Hut, on the south-west hill
	Vector4(-48, 3, 7, 3.6),      # Beryl's Garden, in the western woods
	Vector4(322, 36, 6, 2.3),     # The boatshed on Brindle Cove's beach
	Vector4(27, 80, 5, 2.9),      # Route 0 depot (it sat on a slope: the ground came up through the floor)
]
@export var hills: Array[Vector4] = [
	Vector4(-88, 40, 34, 16),
	Vector4(72, -18, 28, 7),
	Vector4(32, 68, 22, 4),
	Vector4(-62, -8, 24, 5),
	Vector4(8, -95, 30, 6),
	Vector4(-40, 95, 30, 6),
]
@export var lakes: Array[Vector4] = [
	Vector4(-52, -72, 26, 4.0),   # Whispering Lake
	Vector4(400, 10, 70, 6.0),    # the sea at Brindle Cove (a round bay)
]
@export var roads: Array[PackedVector2Array] = [
	# south entrance -> town
	PackedVector2Array([Vector2(0, 150), Vector2(3, 120), Vector2(8, 96), Vector2(6, 75), Vector2(2, 55), Vector2(0, 35)]),
	# main street, cross street
	PackedVector2Array([Vector2(0, 35), Vector2(0, -5)]),
	PackedVector2Array([Vector2(-30, 15), Vector2(38, 15)]),
	# town -> lake
	PackedVector2Array([Vector2(0, -5), Vector2(-6, -18), Vector2(-18, -34), Vector2(-30, -45)]),
	# town -> forest cabin
	PackedVector2Array([Vector2(0, -5), Vector2(18, -22), Vector2(38, -42), Vector2(55, -60)]),
	# town -> farm
	PackedVector2Array([Vector2(38, 15), Vector2(60, 22), Vector2(80, 28)]),
	# trail up Lookout Hill
	PackedVector2Array([Vector2(-30, 15), Vector2(-50, 22), Vector2(-68, 32), Vector2(-82, 39)]),
	# lakeshore trail -> campsite
	PackedVector2Array([Vector2(-30, -45), Vector2(-22, -70), Vector2(-19, -95)]),
	# farm -> over the eastern pass -> Brindle Cove
	PackedVector2Array([Vector2(80, 28), Vector2(90, 34), Vector2(104, 35), Vector2(122, 31), Vector2(145, 26), Vector2(168, 21), Vector2(200, 17), Vector2(235, 15), Vector2(270, 12), Vector2(296, 10), Vector2(322, 10)]),
	# the cove's cross lane
	PackedVector2Array([Vector2(296, -28), Vector2(296, 10), Vector2(296, 42)]),
	# out to the lighthouse
	PackedVector2Array([Vector2(296, -28), Vector2(318, -38), Vector2(338, -52), Vector2(348, -58)]),
]
@export var road_width := 2.6
## Faint footpaths (narrow, not flattened, trees avoid them).
@export var trails: Array[PackedVector2Array] = [
	# Overgrown path behind the forest cabin to the hidden cave
	PackedVector2Array([Vector2(64, -60), Vector2(67, -53), Vector2(71, -45)]),
	# ...and on from the cave, up the hill to R.'s Lookout
	PackedVector2Array([Vector2(79, -29), Vector2(77, -22), Vector2(73, -18)]),
	# Along the north shore of the lake, west to the fairy ring
	PackedVector2Array([Vector2(-26, -40), Vector2(-46, -39), Vector2(-68, -37), Vector2(-88, -33)]),
	# Off the south road, west up the hill to the Signal Hut
	PackedVector2Array([Vector2(5, 101), Vector2(-10, 99), Vector2(-24, 97), Vector2(-35, 95)]),
	# Off the Lookout Hill trail, south into the woods to Beryl's Garden
	PackedVector2Array([Vector2(-41, 18), Vector2(-44, 11), Vector2(-46, 7)]),
]
@export var trail_width := 0.9

var _noise_broad: FastNoiseLite
var _noise_detail: FastNoiseLite
var _noise_color: FastNoiseLite
var _noise_forest: FastNoiseLite
var _noise_mountain: FastNoiseLite
var _segments: Array = []   # [a: Vector2, b: Vector2, bounds: Rect2]
var _grid_n := 0    ## points along X
var _grid_nz := 0   ## points along Z
var _x0 := 0.0
var _z0 := 0.0
var _heights := PackedFloat32Array()
var _road_d := PackedFloat32Array()
var _trail_d := PackedFloat32Array()
var _trail_segments: Array = []
var _built := false

# Mesh build buffers (members so helper functions can append to them).
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()


func _ready() -> void:
	add_to_group("terrain")
	build()


func _setup() -> void:
	_noise_broad = _make_noise(noise_seed, 0.006, 3)
	_noise_detail = _make_noise(noise_seed + 1, 0.045, 2)
	_noise_color = _make_noise(noise_seed + 2, 0.03, 2)
	_noise_forest = _make_noise(noise_seed + 3, 0.012, 3)
	_noise_mountain = _make_noise(noise_seed + 4, 0.02, 4)
	_segments.clear()
	for road in roads:
		for i in range(0, road.size() - 1):
			var a := road[i]
			var b := road[i + 1]
			var r := Rect2(a, Vector2.ZERO).expand(b).grow(30.0)
			_segments.append([a, b, r])
	_trail_segments.clear()
	for trail in trails:
		for i in range(0, trail.size() - 1):
			var r2 := Rect2(trail[i], Vector2.ZERO).expand(trail[i + 1]).grow(10.0)
			_trail_segments.append([trail[i], trail[i + 1], r2])


func _make_noise(s: int, freq: float, octaves: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = s
	n.frequency = freq
	n.fractal_octaves = octaves
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	return n


# --- Height function -------------------------------------------------------

func road_distance(x: float, z: float) -> float:
	if _noise_broad == null:
		_setup()
	var p := Vector2(x, z)
	var best := 1e9
	for s in _segments:
		var bounds: Rect2 = s[2]
		if not bounds.has_point(p):
			continue
		var d := Geometry2D.get_closest_point_to_segment(p, s[0], s[1]).distance_to(p)
		if d < best:
			best = d
	return best


func trail_distance(x: float, z: float) -> float:
	if _noise_broad == null:
		_setup()
	var p := Vector2(x, z)
	var best := 1e9
	for s in _trail_segments:
		var bounds: Rect2 = s[2]
		if bounds.has_point(p):
			best = minf(best, Geometry2D.get_closest_point_to_segment(p, s[0], s[1]).distance_to(p))
	return best


## Exact designed height at any point (slower than sample_height).
func height_at(x: float, z: float) -> float:
	return _height_core(x, z, road_distance(x, z))


func _height_core(x: float, z: float, rd: float) -> float:
	var road_w := 1.0 - smoothstep(road_width, road_width * 3.0, rd)
	var h := base_height + _noise_broad.get_noise_2d(x, z) * rolling_height * 1.6
	h += _noise_detail.get_noise_2d(x, z) * detail_height * (1.0 - road_w * 0.9)
	for hl in hills:
		var d2 := (x - hl.x) * (x - hl.x) + (z - hl.y) * (z - hl.y)
		h += hl.w * exp(-d2 / (hl.z * hl.z) * 2.5)
	for lk in lakes:
		var d := Vector2(x - lk.x, z - lk.y).length()
		if d < lk.z + 16.0:
			var lake_h := lerpf(-lk.w, water_level + 0.35, smoothstep(lk.z * 0.35, lk.z * 1.05, d))
			h = lerpf(h, lake_h, 1.0 - smoothstep(lk.z, lk.z + 16.0, d))
	for pad in flat_pads:
		var d := Vector2(x - pad.x, z - pad.y).length()
		if d < pad.z + 14.0:
			h = lerpf(h, pad.w, 1.0 - smoothstep(pad.z, pad.z + 14.0, d))
	var b := smoothstep(0.0, world_size * 0.5 - border_start, valley_distance(x, z))
	if b > 0.0:
		var valley := lerpf(0.12, 1.0, smoothstep(4.0, 22.0, rd))  # roads cut passes through mountains
		h += b * b * (border_height + _noise_mountain.get_noise_2d(x, z) * 16.0) * valley
	return h


## How far outside the nearest valley a point is (0 inside one). Drives the mountains.
func valley_distance(x: float, z: float) -> float:
	var best := 1e9
	for r in valleys:
		var dx := maxf(maxf(r.position.x - x, x - r.end.x), 0.0)
		var dz := maxf(maxf(r.position.y - z, z - r.end.y), 0.0)
		best = minf(best, maxf(dx, dz))
	return best


## 0..1 - how forested an area is. Shared with the Nature scatterer.
func forest_density(x: float, z: float) -> float:
	if _noise_forest == null:
		_setup()
	var f := smoothstep(0.42, 0.66, _noise_forest.get_noise_2d(x, z) * 0.5 + 0.5)
	f += (1.0 - smoothstep(-60.0, 20.0, z)) * 0.35   # the north is woodier
	f -= (1.0 - smoothstep(0.0, 60.0, Vector2(x, z - 20.0).length())) * 0.6  # open around town
	f -= (1.0 - smoothstep(0.0, 55.0, Vector2(x - 295.0, z - 10.0).length())) * 0.7  # open around the cove
	if x > 160.0:
		f -= (1.0 - smoothstep(0.0, 35.0, lake_distance(x, z))) * 0.5  # windswept near the sea
	return clampf(f, 0.0, 1.0)


## Which lake a point is in (index into `lakes`), or -1. 0 = Whispering Lake, 1 = the sea.
func lake_index(x: float, z: float) -> int:
	for i in lakes.size():
		var lk := lakes[i]
		if Vector2(x - lk.x, z - lk.y).length() < lk.z + 2.0:
			return i
	return -1


## Distance to the nearest lake's shoreline (negative = inside the lake).
func lake_distance(x: float, z: float) -> float:
	var best := 1e9
	for lk in lakes:
		best = minf(best, Vector2(x - lk.x, z - lk.y).length() - lk.z)
	return best


# --- Mesh generation -------------------------------------------------------

func build() -> void:
	_setup()
	for c in get_children():
		if c.has_meta("generated"):
			c.free()
	var n := int((world_size + east_extent) / cell_size) + 1
	var nz := int(world_size / cell_size) + 1
	_grid_n = n
	_grid_nz = nz
	_x0 = -world_size * 0.5
	_z0 = -world_size * 0.5
	_heights.resize(n * nz)
	_road_d.resize(n * nz)
	_trail_d.resize(n * nz)
	for iz in nz:
		for ix in n:
			var x := _x0 + ix * cell_size
			var z := _z0 + iz * cell_size
			var rd := road_distance(x, z)
			_road_d[iz * n + ix] = rd
			_trail_d[iz * n + ix] = trail_distance(x, z)
			_heights[iz * n + ix] = _height_core(x, z, rd)
	_built = true

	_v = PackedVector3Array()
	_n = PackedVector3Array()
	_c = PackedColorArray()
	for iz in nz - 1:
		for ix in n - 1:
			var x0 := _x0 + ix * cell_size
			var z0 := _z0 + iz * cell_size
			var a := Vector3(x0, _h(ix, iz), z0)
			var b := Vector3(x0 + cell_size, _h(ix + 1, iz), z0)
			var c := Vector3(x0, _h(ix, iz + 1), z0 + cell_size)
			var d := Vector3(x0 + cell_size, _h(ix + 1, iz + 1), z0 + cell_size)
			var r00 := _road_d[iz * n + ix]
			var r10 := _road_d[iz * n + ix + 1]
			var r01 := _road_d[(iz + 1) * n + ix]
			var r11 := _road_d[(iz + 1) * n + ix + 1]
			if (ix + iz) % 2 == 0:
				_emit_tri(a, b, c, (r00 + r10 + r01) / 3.0)
				_emit_tri(b, d, c, (r10 + r11 + r01) / 3.0)
			else:
				_emit_tri(a, b, d, (r00 + r10 + r11) / 3.0)
				_emit_tri(a, d, c, (r00 + r11 + r01) / 3.0)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _c
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := ShaderMaterial.new()  # vertex colours, plus seasonal grass and frost
	mat.shader = preload("res://assets/shaders/terrain.gdshader")
	mesh.surface_set_material(0, mat)

	var mi := MeshInstance3D.new()
	mi.name = "TerrainMesh"
	mi.mesh = mesh
	_add_generated(mi)

	if not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		body.name = "TerrainBody"
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(_v)
		cs.shape = shape
		body.add_child(cs)
		_add_generated(body)

	for lk in lakes:
		_make_water(lk)
	_v = PackedVector3Array()
	_n = PackedVector3Array()
	_c = PackedColorArray()
	generated.emit()


func _add_generated(node: Node) -> void:
	node.set_meta("generated", true)
	add_child(node)


func _h(ix: int, iz: int) -> float:
	return _heights[iz * _grid_n + ix]


func _emit_tri(a: Vector3, b: Vector3, c: Vector3, rd: float) -> void:
	var nrm := (c - a).cross(b - a).normalized()
	var col := _tri_color((a + b + c) / 3.0, nrm, rd)
	_v.append(a)
	_v.append(b)
	_v.append(c)
	for i in 3:
		_n.append(nrm)
		_c.append(col)


func _tri_color(p: Vector3, nrm: Vector3, rd: float) -> Color:
	var slope := 1.0 - nrm.y
	var cn := _noise_color.get_noise_2d(p.x, p.z) * 0.5 + 0.5
	var jitter := (fposmod(sin(p.x * 12.9898 + p.z * 78.233) * 43758.5453, 1.0) - 0.5) * 0.05
	var col: Color
	if p.y > 30.0 + cn * 6.0 and slope < 0.5:
		col = Color(0.93, 0.94, 0.96)
	elif slope > 0.42 or p.y > 23.0 + cn * 5.0:
		col = Color(0.52, 0.51, 0.49).lerp(Color(0.4, 0.4, 0.42), cn)
	elif rd < road_width + (cn - 0.5) * 0.8:
		col = Color(0.6, 0.47, 0.32).lerp(Color(0.52, 0.4, 0.27), cn)
	elif p.y < water_level - 0.25:
		col = Color(0.42, 0.4, 0.3)
	elif p.y < water_level + 0.6 and lake_distance(p.x, p.z) < 8.0:
		col = Color(0.86, 0.79, 0.57)
	else:
		var forest := forest_density(p.x, p.z)
		col = Color(0.5, 0.69, 0.32).lerp(Color(0.4, 0.6, 0.27), cn)
		col = col.lerp(Color(0.3, 0.45, 0.24), forest * 0.75)
		if cn > 0.72 and forest < 0.2:
			col = col.lerp(Color(0.68, 0.7, 0.38), (cn - 0.72) * 2.5)  # dry meadow patches
		if trail_distance(p.x, p.z) < trail_width + (cn - 0.5) * 0.7:
			col = col.lerp(Color(0.55, 0.47, 0.32), 0.5)
		if rd < road_width + 1.4:
			col = col.lerp(Color(0.56, 0.48, 0.32), 0.35)
		if p.y > 14.0:
			col = col.lerp(Color(0.45, 0.52, 0.36), smoothstep(14.0, 23.0, p.y))
	return Color(col.r + jitter, col.g + jitter, col.b + jitter * 0.6)


func _make_water(lk: Vector4) -> void:
	var size := (lk.z + 8.0) * 2.0
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	plane.subdivide_width = 40
	plane.subdivide_depth = 40
	plane.material = WATER_MATERIAL
	var mi := MeshInstance3D.new()
	mi.name = "Lake"
	mi.mesh = plane
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(lk.x, water_level, lk.y)
	_add_generated(mi)
	if Engine.is_editor_hint():
		return
	var area := Area3D.new()
	area.set_script(WATER_SCRIPT)
	area.name = "LakeWater"
	area.collision_layer = 16
	area.collision_mask = 2 | 4
	area.set("surface_offset", 4.5)
	area.position = Vector3(lk.x, water_level - 4.5, lk.y)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = lk.z * 0.97
	cyl.height = 10.0
	cs.shape = cyl
	area.add_child(cs)
	_add_generated(area)


# --- Fast queries (valid after build) --------------------------------------

## Height of the actual generated ground surface (matches the mesh exactly).
func sample_height(x: float, z: float) -> float:
	if not _built:
		return height_at(x, z)
	var fx := clampf((x - _x0) / cell_size, 0.0, _grid_n - 1.001)
	var fz := clampf((z - _z0) / cell_size, 0.0, _grid_nz - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var h00 := _h(ix, iz)
	var h10 := _h(ix + 1, iz)
	var h01 := _h(ix, iz + 1)
	var h11 := _h(ix + 1, iz + 1)
	if (ix + iz) % 2 == 0:
		if tx + tz <= 1.0:
			return h00 + (h10 - h00) * tx + (h01 - h00) * tz
		return h11 + (h01 - h11) * (1.0 - tx) + (h10 - h11) * (1.0 - tz)
	if tx >= tz:
		return h00 + (h10 - h00) * tx + (h11 - h10) * tz
	return h00 + (h01 - h00) * tz + (h11 - h01) * tx


## Approximate distance to the nearest road (grid lookup, very fast).
func road_distance_fast(x: float, z: float) -> float:
	if not _built:
		return road_distance(x, z)
	var ix := clampi(roundi((x - _x0) / cell_size), 0, _grid_n - 1)
	var iz := clampi(roundi((z - _z0) / cell_size), 0, _grid_nz - 1)
	return _road_d[iz * _grid_n + ix]


## Approximate distance to the nearest footpath (grid lookup).
func trail_distance_fast(x: float, z: float) -> float:
	if not _built:
		return trail_distance(x, z)
	var ix := clampi(roundi((x - _x0) / cell_size), 0, _grid_n - 1)
	var iz := clampi(roundi((z - _z0) / cell_size), 0, _grid_nz - 1)
	return _trail_d[iz * _grid_n + ix]
