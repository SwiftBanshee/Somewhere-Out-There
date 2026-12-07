class_name FrozenLake
extends Node3D
## Winter freezes Whispering Lake: a sheet of ice you can walk out on and skate
## across (the player slides - see Player.on_ice), fish through, and the ducks
## head somewhere warmer until spring. Everything goes back when it thaws.

const ICE_TOP := 0.06        ## above the water level
const THICK := 0.3

var frozen := false
var hold := false  ## tests: keep whatever state was set by hand
var _terrain: Terrain
var _lake: Vector4
var _body: StaticBody3D
var _water_mesh: Node3D
var _check := 0.0
var _age := 0.0


func start(terrain: Terrain) -> void:
	add_to_group("frozen_lake")
	_terrain = terrain
	_lake = terrain.lakes[0]
	for n in terrain.find_children("Lake*", "MeshInstance3D", true, false):
		var p := (n as Node3D).global_position
		if Vector2(p.x - _lake.x, p.z - _lake.y).length() < 1.0:
			_water_mesh = n as Node3D  # (the sea is called "Lake" too: pick ours by position)
	_body = StaticBody3D.new()
	_body.name = "Ice"
	_body.collision_layer = 1
	_body.physics_material_override = PhysicsMaterial.new()
	_body.physics_material_override.friction = 0.05  # thrown things slide too
	add_child(_body)
	_body.position = Vector3(_lake.x, terrain.water_level + ICE_TOP - THICK * 0.5, _lake.y)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = _lake.z + 1.5
	cyl.height = THICK
	cs.shape = cyl
	_body.add_child(cs)
	var mi := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = _lake.z + 1.5
	disc.bottom_radius = _lake.z + 1.5
	disc.height = THICK
	disc.radial_segments = 48
	var ice := StandardMaterial3D.new()
	ice.albedo_color = Color(0.78, 0.88, 0.95)
	ice.roughness = 0.08
	ice.metallic_specular = 0.9
	ice.rim_enabled = true
	ice.rim = 0.4
	disc.material = ice
	mi.mesh = disc
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(mi)
	# A few pale cracks and snowy drifts so it doesn't look like a plate.
	var marks := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 26:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * _lake.z * 0.9
		var p := Vector3(cos(a) * d, THICK * 0.5 + 0.005, sin(a) * d)
		if i < 18:
			marks.box(p, Vector3(rng.randf_range(1.5, 4.5), 0.004, 0.05), Color(0.95, 0.98, 1.0), Basis(Vector3.UP, rng.randf() * PI))
		else:
			marks.box(p, Vector3(rng.randf_range(2.0, 5.0), 0.02, rng.randf_range(0.8, 1.8)), Color(0.96, 0.97, 0.99), Basis(Vector3.UP, rng.randf() * PI))
	var mm := MeshInstance3D.new()
	mm.mesh = marks.commit()
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(mm)
	_set_frozen(_should_freeze(), true)


func _should_freeze() -> bool:
	return TimeManager.season() == 3 or DevTools.args.has("ice")


func _process(delta: float) -> void:
	_check -= delta
	if _check > 0.0:
		return
	_check = 1.0
	_age += 1.0
	_lift_out()
	if hold:
		return
	var want := _should_freeze()
	if want != frozen:
		_set_frozen(want, _age < 4.0)  # (no announcement for a save loading into winter)


func _set_frozen(on: bool, quiet: bool) -> void:
	frozen = on
	_body.visible = on
	(_body.get_child(0) as CollisionShape3D).set_deferred("disabled", not on)
	if _water_mesh:
		_water_mesh.visible = not on
	for a in get_tree().get_nodes_in_group("animals"):
		if (a as Animal).species == "duck" and not (a as Animal).is_pet:
			(a as Node3D).visible = not on  # off somewhere warmer
			(a as Node).process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	_lift_out()
	if not quiet:
		EventBus.notify.emit("Whispering Lake has frozen over. The ducks have gone somewhere sensible." if on
			else "The ice on Whispering Lake has gone. So, apparently, has winter. The ducks are back and loud about it.")


## Nobody gets frozen in: anyone in the water when it freezes ends up standing on top.
func _lift_out() -> void:
	if not frozen:
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p and p.bike == null and covers(p.global_position) and p.global_position.y < top_y() - 0.1:
		p.global_position.y = top_y() + 0.05
		p.velocity = Vector3.ZERO


## Is this point out on the ice (and is there ice)?
func on_ice(p: Vector3) -> bool:
	return frozen and Vector2(p.x - _lake.x, p.z - _lake.y).length() < _lake.z + 1.0 \
		and absf(p.y - (_terrain.water_level + ICE_TOP)) < 0.6


## Is this spot on (or at the shore of) the frozen lake? For villagers deciding
## whether fishing or feeding the ducks there makes any sense today.
func near(p: Vector3, margin := 8.0) -> bool:
	# (Asks the season itself, not `frozen`: villagers plan the moment a save sets the
	# date, before the ice has had its once-a-second look at the calendar.)
	var iced := frozen if hold else (frozen or _should_freeze())
	return iced and Vector2(p.x - _lake.x, p.z - _lake.y).length() < _lake.z + margin


func covers(p: Vector3) -> bool:
	return frozen and Vector2(p.x - _lake.x, p.z - _lake.y).length() < _lake.z + 1.5


func top_y() -> float:
	return _terrain.water_level + ICE_TOP
