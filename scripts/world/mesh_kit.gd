class_name MeshKit
extends RefCounted
## Builds flat-shaded, vertex-coloured low-poly meshes in code.
##
## This is the backbone of the game's art style: every tree, rock and building
## is made of simple coloured shapes. Each triangle is automatically turned to
## face away from the shape's centre, so you never have to think about
## triangle winding order when adding new shapes.
##
## Usage:
##   var kit := MeshKit.new()
##   kit.box(Vector3(0, 1, 0), Vector3(2, 2, 2), Color.RED)
##   var mesh := kit.commit()

var verts := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()

static var _material: StandardMaterial3D


## Shared material for all MeshKit meshes (colour comes from the vertices).
static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.roughness = 0.92
	return _material


func is_empty() -> bool:
	return verts.is_empty()


## Adds one triangle, flipped if needed so it faces away from `center`.
func tri(a: Vector3, b: Vector3, c: Vector3, col: Color, center: Vector3) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-12:
		return
	n = n.normalized()
	if n.dot((a + b + c) / 3.0 - center) < 0.0:
		var tmp := b
		b = c
		c = tmp
		n = -n
	verts.append(a)
	verts.append(b)
	verts.append(c)
	for i in 3:
		normals.append(n)
		colors.append(col)


## Adds a triangle exactly as given, with per-vertex colours and a fixed normal.
func tri_raw(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, n: Vector3) -> void:
	verts.append(a)
	verts.append(b)
	verts.append(c)
	normals.append(n)
	normals.append(n)
	normals.append(n)
	colors.append(ca)
	colors.append(cb)
	colors.append(cc)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, center: Vector3) -> void:
	tri(a, b, c, col, center)
	tri(a, c, d, col, center)


func box(center: Vector3, size: Vector3, col: Color, basis := Basis.IDENTITY) -> void:
	var h := size * 0.5
	var p: Array[Vector3] = []
	for i in 8:
		var o := Vector3(h.x if (i & 1) else -h.x, h.y if (i & 2) else -h.y, h.z if (i & 4) else -h.z)
		p.append(center + basis * o)
	for f in [[0, 2, 6, 4], [1, 3, 7, 5], [0, 1, 5, 4], [2, 3, 7, 6], [0, 1, 3, 2], [4, 5, 7, 6]]:
		quad(p[f[0]], p[f[1]], p[f[2]], p[f[3]], col, center)


## Cylinder / cone / tapered column. Set r_top to 0 for a cone.
func cylinder(base: Vector3, r_bottom: float, r_top: float, height: float, segments: int, col: Color, basis := Basis.IDENTITY, angle_offset := 0.0) -> void:
	var center := base + basis * Vector3(0, height * 0.5, 0)
	var top_c := base + basis * Vector3(0, height, 0)
	var bottom: Array[Vector3] = []
	var top: Array[Vector3] = []
	for i in segments:
		var ang := TAU * i / segments + angle_offset
		var dir := Vector3(cos(ang), 0, sin(ang))
		bottom.append(base + basis * (dir * r_bottom))
		top.append(base + basis * (dir * r_top + Vector3(0, height, 0)))
	for i in segments:
		var j := (i + 1) % segments
		if r_top > 0.001:
			quad(bottom[i], bottom[j], top[j], top[i], col, center)
			tri(top_c, top[i], top[j], col, center)
		else:
			tri(bottom[i], bottom[j], top_c, col, center)
		tri(base, bottom[i], bottom[j], col, center)


## Gable roof shape: rectangle at the bottom, ridge along X at the top.
func prism(base: Vector3, width: float, depth: float, height: float, col: Color, basis := Basis.IDENTITY) -> void:
	var hw := width * 0.5
	var hd := depth * 0.5
	var a := base + basis * Vector3(-hw, 0, -hd)
	var b := base + basis * Vector3(hw, 0, -hd)
	var c := base + basis * Vector3(hw, 0, hd)
	var d := base + basis * Vector3(-hw, 0, hd)
	var e := base + basis * Vector3(-hw, height, 0)
	var f := base + basis * Vector3(hw, height, 0)
	var center := base + basis * Vector3(0, height * 0.33, 0)
	quad(a, b, c, d, col, center)
	quad(a, b, f, e, col, center)
	quad(d, c, f, e, col, center)
	tri(a, d, e, col, center)
	tri(b, c, f, col, center)


## Lumpy low-poly ball (foliage, bushes, rocks). `radius` is per-axis.
func blob(center: Vector3, radius: Vector3, col: Color, rng: RandomNumberGenerator, jitter := 0.15, subdivide := false) -> void:
	var t := (1.0 + sqrt(5.0)) / 2.0
	var pts: Array[Vector3] = [
		Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	var faces: Array = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4],
		[11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9],
		[4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	for i in pts.size():
		pts[i] = pts[i].normalized()
	if subdivide:
		var cache := {}
		var new_faces: Array = []
		for f in faces:
			var m: Array[int] = []
			for e in [[f[0], f[1]], [f[1], f[2]], [f[2], f[0]]]:
				var key := Vector2i(mini(e[0], e[1]), maxi(e[0], e[1]))
				if not cache.has(key):
					pts.append(((pts[e[0]] + pts[e[1]]) * 0.5).normalized())
					cache[key] = pts.size() - 1
				m.append(cache[key])
			new_faces.append([f[0], m[0], m[2]])
			new_faces.append([f[1], m[1], m[0]])
			new_faces.append([f[2], m[2], m[1]])
			new_faces.append([m[0], m[1], m[2]])
		faces = new_faces
	var world_pts: Array[Vector3] = []
	for p in pts:
		var s := 1.0 + rng.randf_range(-jitter, jitter)
		world_pts.append(center + Vector3(p.x * radius.x, p.y * radius.y, p.z * radius.z) * s)
	for f in faces:
		tri(world_pts[f[0]], world_pts[f[1]], world_pts[f[2]], col, center)


func commit() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if verts.is_empty():
		return mesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material())
	return mesh


## Small random brightness/hue variation so repeated shapes don't look cloned.
static func vary(col: Color, rng: RandomNumberGenerator, amount := 0.06) -> Color:
	var k := 1.0 + rng.randf_range(-amount, amount)
	return Color(col.r * k * rng.randf_range(0.97, 1.03), col.g * k, col.b * k * rng.randf_range(0.97, 1.03), col.a)
