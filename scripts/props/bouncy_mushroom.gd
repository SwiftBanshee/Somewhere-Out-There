extends StaticBody3D
## A giant springy mushroom. Jump on it.

@export var bounce_speed := 15.0

@onready var cap: Node3D = $Cap
@onready var bounce_area: Area3D = $BounceArea

var _tween: Tween


func _ready() -> void:
	bounce_area.body_entered.connect(_on_body_entered)
	_add_steps.call_deferred()  # (after the terrain has been built)


var _step_dir := Vector3.ZERO
var step_tops: Array[Vector3] = []  ## world centre of each toadstool step's top (lowest first)


## Which way the steps lead out from the stem (flat, world space): up the slope,
## where the ground is highest, so the climb is as short as it can be.
func step_dir() -> Vector3:
	if _step_dir != Vector3.ZERO:
		return _step_dir
	_step_dir = Vector3(sin(global_rotation.y + 0.7), 0, cos(global_rotation.y + 0.7))
	var terrain := get_tree().get_first_node_in_group("terrain") as Terrain
	if terrain:
		var best := -INF
		for k in 12:
			var d := Vector3(sin(k * TAU / 12.0), 0, cos(k * TAU / 12.0))
			var p := global_position + d * 3.0
			var h := terrain.sample_height(p.x, p.z)
			if h > best:
				best = h
				_step_dir = d
	return _step_dir


## Little toadstools beside the stem, each a hop higher than the last, so you
## can climb up onto the cap with an ordinary jump.
func _add_steps() -> void:
	var dir := global_basis.inverse() * step_dir()  # (in the mushroom's own space, for child positions)
	dir.y = 0.0
	dir = dir.normalized()
	var side := dir.cross(Vector3.UP).normalized()
	var stem_mat := (($Stem as MeshInstance3D).mesh as CylinderMesh).material
	var cap_mat := ((($Cap/CapMesh) as MeshInstance3D).mesh as SphereMesh).material
	# Three toadstools curling round the stem, each a hop above the last, the top one
	# just outside the cap's rim so you never bump your head on it.
	for s in [[4.0, -0.55, 0.85, 0.6], [3.5, 0.0, 1.65, 0.55], [3.0, 0.55, 2.4, 0.5]]:
		var dist: float = s[0]
		var ang: float = s[1]
		var top: float = s[2]
		var r: float = s[3]
		var at: Vector3 = (dir * cos(ang) + side * sin(ang)) * dist
		step_tops.append(to_global(at + Vector3(0, top, 0)))
		var stem := CylinderMesh.new()
		stem.top_radius = r * 0.45
		stem.bottom_radius = r * 0.55
		stem.height = top + 0.6  # (sunk 0.6 m, for slopes)
		stem.radial_segments = 7
		stem.material = stem_mat
		var smi := MeshInstance3D.new()
		smi.mesh = stem
		smi.position = at + Vector3(0, (top - 0.6) * 0.5 - 0.05, 0)
		add_child(smi)
		var capm := SphereMesh.new()
		capm.radius = r
		capm.height = r * 0.9
		capm.is_hemisphere = true
		capm.radial_segments = 9
		capm.rings = 2
		capm.material = cap_mat
		var cmi := MeshInstance3D.new()
		cmi.mesh = capm
		cmi.position = at + Vector3(0, top - 0.12, 0)
		add_child(cmi)
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = r
		cyl.height = top + 0.6
		cs.shape = cyl
		cs.position = at + Vector3(0, (top - 0.6) * 0.5, 0)
		add_child(cs)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		var p := body as Player
		if p.velocity.y > 1.0:
			return
		p.launch(Vector3(0, bounce_speed, 0))
		DiscoveryManager.find_secret("boing")
	elif body is RigidBody3D:
		var rb := body as RigidBody3D
		rb.linear_velocity.y = bounce_speed * 0.8
	else:
		return
	SoundBank.play("boing", global_position, 0.0, randf_range(0.9, 1.15))
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(cap, "scale", Vector3(1.25, 0.6, 1.25), 0.07)
	_tween.tween_property(cap, "scale", Vector3(0.9, 1.15, 0.9), 0.12)
	_tween.tween_property(cap, "scale", Vector3.ONE, 0.2)
