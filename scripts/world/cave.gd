@tool
class_name Cave
extends Node3D
## A small walk-in cave: a rocky outcrop with an entrance tunnel (along +Z)
## and a domed chamber lit by glowing crystals. Built entirely in code, so
## change the numbers in the Inspector to reshape it.
## Put anything you want inside the chamber as children of this node.

@export var chamber_radius := 5.0:
	set(v):
		chamber_radius = v
		_queue_rebuild()
@export var tunnel_length := 4.0:
	set(v):
		tunnel_length = v
		_queue_rebuild()
@export var rock_color := Color(0.46, 0.44, 0.42):
	set(v):
		rock_color = v
		_queue_rebuild()
@export var crystal_color := Color(0.35, 0.95, 0.9):
	set(v):
		crystal_color = v
		_queue_rebuild()
@export var rock_seed := 3:
	set(v):
		rock_seed = v
		_queue_rebuild()

var _pending := false


func _ready() -> void:
	set_meta("blocker_radius", chamber_radius + tunnel_length + 2.0)
	add_to_group("scatter_blocker")
	_rebuild()


func _queue_rebuild() -> void:
	if not is_inside_tree() or _pending:
		return
	_pending = true
	_rebuild.call_deferred()


func _rebuild() -> void:
	_pending = false
	for c in get_children():
		if c.has_meta("generated"):
			c.free()
	var root := Node3D.new()
	root.name = "Generated"
	root.set_meta("generated", true)
	add_child(root)

	var rng := RandomNumberGenerator.new()
	rng.seed = rock_seed
	var r := chamber_radius
	var kit := MeshKit.new()
	var rocks: Array = []  # [center, radius] for collision

	# Chamber walls: a ring of boulders with a gap for the tunnel (+Z = angle 90).
	var step := 26.0
	var a := 0.0
	while a < 360.0:
		var gap := absf(wrapf(a - 90.0, -180.0, 180.0))
		if gap > 22.0:
			var dir := Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a)))
			var c := dir * (r + 1.3) + Vector3(0, 1.1, 0)
			_rock(kit, rng, c, Vector3(2.0, 2.4, 2.0), rocks)
			_rock(kit, rng, dir * (r + 1.0) + Vector3(0, 3.1, 0), Vector3(1.8, 1.4, 1.8), rocks)
		# A second, staggered ring further out plugs the gaps between boulders
		# (daylight used to peek through them).
		var b := a + step * 0.5
		if absf(wrapf(b - 90.0, -180.0, 180.0)) > 30.0:
			var dir2 := Vector3(cos(deg_to_rad(b)), 0, sin(deg_to_rad(b)))
			_rock(kit, rng, dir2 * (r + 2.5) + Vector3(0, 2.0, 0), Vector3(2.2, 3.4, 2.2), [])
		a += step
	# Tunnel walls and roof.
	var z := r + 0.8
	while z < r + tunnel_length + 0.5:
		for side in [-1.0, 1.0]:
			_rock(kit, rng, Vector3(side * 2.4, 1.1, z), Vector3(1.4, 2.0, 1.4), rocks)
			_rock(kit, rng, Vector3(side * 2.1, 3.2, z + 0.8), Vector3(1.3, 1.1, 1.3), [])  # where wall meets roof
		z += 1.6
	_rock(kit, rng, Vector3(0, 3.6, r + tunnel_length * 0.5), Vector3(2.8, 1.0, tunnel_length * 0.6 + 0.6), [])
	# Where the tunnel meets the chamber: cap the corners so no sky shows.
	_rock(kit, rng, Vector3(0, 3.9, r + 0.2), Vector3(3.6, 1.1, 1.6), [])
	for side in [-1.0, 1.0]:
		_rock(kit, rng, Vector3(side * 2.8, 3.4, r + 0.3), Vector3(1.7, 1.5, 1.7), [])
	# Dome over the chamber (seen from inside thanks to the two-sided material).
	kit.blob(Vector3(0, 4.6, 0), Vector3(r + 2.4, 1.5, r + 2.4), rock_color.darkened(0.08), rng, 0.06, true)
	# Moss and bushes on top / around the entrance to help hide it.
	kit.blob(Vector3(1.5, 6.0, -1.0), Vector3(3.0, 0.9, 2.6), Color(0.33, 0.5, 0.27), rng, 0.15)
	for side in [-1.0, 1.0]:
		kit.blob(Vector3(side * 3.6, 0.6, r + tunnel_length + 0.6), Vector3(1.4, 1.0, 1.2), Color(0.28, 0.48, 0.24), rng, 0.2)
	# Crystals poking out of the chamber walls.
	var glow := MeshKit.new()
	for i in 7:
		var ang := rng.randf_range(-150.0, 30.0)  # mostly on the back half
		var dir := Vector3(cos(deg_to_rad(ang)), 0, sin(deg_to_rad(ang)))
		var base := dir * (r - 0.3) + Vector3(0, rng.randf_range(0.0, 1.6), 0)
		var tilt := Basis(Vector3.UP.cross(dir).normalized(), rng.randf_range(-0.9, -0.4))
		glow.cylinder(base, rng.randf_range(0.12, 0.22), 0.0, rng.randf_range(0.6, 1.3), 5, Color.WHITE, tilt)

	var mat := MeshKit.material().duplicate() as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh := kit.commit()
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = "Rock"
	mi.mesh = mesh
	root.add_child(mi)

	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = crystal_color
	gmat.emission_enabled = true
	gmat.emission = crystal_color
	gmat.emission_energy_multiplier = 2.5
	var gmesh := glow.commit()
	gmesh.surface_set_material(0, gmat)
	var gmi := MeshInstance3D.new()
	gmi.name = "Crystals"
	gmi.mesh = gmesh
	gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(gmi)

	var light := OmniLight3D.new()
	light.light_color = crystal_color
	light.light_energy = 1.6
	light.omni_range = r * 1.8
	light.position = Vector3(0, 1.6, -r * 0.4)
	root.add_child(light)

	var body := StaticBody3D.new()
	body.name = "Collision"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	for rk in rocks:
		var cs := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = rk[1]
		cs.shape = sphere
		cs.position = rk[0]
		body.add_child(cs)
	var ceiling := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r + 2.0
	cyl.height = 1.2
	ceiling.shape = cyl
	ceiling.position = Vector3(0, 3.95, 0)
	body.add_child(ceiling)


func _rock(kit: MeshKit, rng: RandomNumberGenerator, c: Vector3, rad: Vector3, rocks: Array) -> void:
	var col := rock_color.lerp(rock_color.darkened(0.25), rng.randf())
	kit.blob(c, rad, col, rng, 0.18)
	rocks.append([c, minf(rad.x, rad.z) * 0.85])
