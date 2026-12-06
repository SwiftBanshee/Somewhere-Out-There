class_name Rowboat
extends AnimatableBody3D
## A little rowboat for the bay (Silas sells it). Sit in it (E), then:
##   W / S  row forwards / backwards       A / D  turn
##   Space  step ashore (when you're beside a beach, the jetty or the island)
##   F      fish over the side (with a rod in your bag, once you've stopped)
## It bobs on the swell, won't run aground, and remembers where you left it.
## Well out in the bay the water is deep, and a couple of fish live only there.

const MAX_SPEED := 4.2
const SPRINT_SPEED := 6.0
const TURN := 1.1

var seat: Seat
var owned := false
var _speed := 0.0
var _oars: Array[Node3D] = []
const OARLOCK_Y := 0.68
const OARLOCK_Z := 0.55
const BENCH := Vector3(0, 0.43, 0.25)   ## top of the imported boat's rowing bench
var _stroke := 0.0
var _t := 0.0
var _heading := 0.0
var _bumped := 0.0


func _ready() -> void:
	add_to_group("rowboat")
	sync_to_physics = false
	collision_layer = 8
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.5, 0.8, 3.8)
	cs.shape = box
	cs.position.y = 0.3
	add_child(cs)
	var hull := Color(0.72, 0.32, 0.22)
	var wood := Color(0.6, 0.44, 0.28)
	var kit := MeshKit.new()
	kit.box(Vector3(0, 0.1, 0.2), Vector3(1.4, 0.5, 3.0), hull)
	kit.box(Vector3(0, 0.12, -1.55), Vector3(0.95, 0.46, 0.5), hull)
	kit.box(Vector3(0, 0.15, -1.95), Vector3(0.45, 0.4, 0.35), hull)
	kit.box(Vector3(0, 0.38, 0.0), Vector3(1.25, 0.05, 3.2), wood)  # floor boards
	kit.box(Vector3(0, 0.5, 0.25), Vector3(1.3, 0.08, 0.35), wood)   # the rowing bench
	kit.box(Vector3(0, 0.5, 1.45), Vector3(1.3, 0.08, 0.3), wood)    # stern seat
	kit.box(Vector3(-0.72, 0.38, 0.2), Vector3(0.08, 0.1, 3.0), Color(0.95, 0.92, 0.85))
	kit.box(Vector3(0.72, 0.38, 0.2), Vector3(0.08, 0.1, 3.0), Color(0.95, 0.92, 0.85))
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit()
	add_child(mi)
	# The imported rowboat, if its file is there; the oars stay ours (they row).
	var oar_x := 0.72
	var model := VehicleModel.build("Boat.fbx", 3.6, false, 0.0, {})
	if model:
		mi.visible = false
		add_child(model)
		model.position.y = -0.18  # sit down in the water a little
		oar_x = 0.85
	for side in [-1.0, 1.0]:
		# Oarlock on the gunwale just behind the bench; the handle reaches in over your lap.
		var pivot := Node3D.new()
		pivot.position = Vector3(side * oar_x, OARLOCK_Y if model else 0.5, OARLOCK_Z)
		add_child(pivot)
		var ok := MeshKit.new()
		ok.box(Vector3(side * 0.675, 0, 0), Vector3(2.45, 0.05, 0.05), wood)
		ok.box(Vector3(side * -0.45, 0, 0), Vector3(0.2, 0.065, 0.065), wood.darkened(0.3))  # grip
		ok.box(Vector3(side * 1.75, -0.05, 0), Vector3(0.4, 0.04, 0.16), wood)
		var om := MeshInstance3D.new()
		om.mesh = ok.commit()
		pivot.add_child(om)
		pivot.rotation.z = -side * 0.35  # blades down in the water
		_oars.append(pivot)
	seat = Seat.new()
	seat.name = "Seat"
	seat.display_name = "Rowboat"
	seat.action_text = "Get in the"
	seat.sit_offset = Vector3(0, 0.62, 0.25)
	add_child(seat)
	_heading = rotation.y
	set_owned(owned)


func set_owned(on: bool) -> void:
	owned = on
	if seat:
		seat.enabled = on


func is_rowing(p: Node) -> bool:
	return seat.occupant == p


## Called every frame by the player while they sit in the boat.
func row(p: Player, delta: float) -> void:
	var input := p.get_move_input()
	var max_speed := SPRINT_SPEED if Input.is_action_pressed("sprint") else MAX_SPEED
	_speed = lerpf(_speed, -input.y * max_speed, 1.0 - exp(-1.6 * delta))
	_heading -= input.x * TURN * delta * (0.4 + 0.6 * clampf(absf(_speed) / MAX_SPEED + absf(input.x) * 0.5, 0.0, 1.0))
	var fwd := Vector3(-sin(_heading), 0, -cos(_heading))
	var step := fwd * _speed * delta
	# Don't run aground: look ahead past the bow.
	var terrain := get_tree().get_first_node_in_group("terrain") as Terrain
	var ahead := global_position + step + fwd * signf(_speed) * 2.2
	_bumped -= delta
	var blocked := terrain != null and terrain.sample_height(ahead.x, ahead.z) > -0.45
	if not blocked and absf(_speed) > 0.05:  # islands, jetties, rocks: anything solid near the waterline
		var q := PhysicsRayQueryParameters3D.create(ahead + Vector3(0, 4, 0), ahead + Vector3(0, -0.4, 0), 1)
		blocked = not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	if blocked:
		if absf(_speed) > 1.0 and _bumped <= 0.0:
			SoundBank.play("thud", global_position, -6.0, 0.7)
			_bumped = 1.0
		_speed = 0.0
		step = Vector3.ZERO
	global_position += step
	_stroke += delta * (2.0 + absf(_speed) * 1.2) if absf(input.y) > 0.1 else 0.0
	for k in _oars.size():
		var side := -1.0 if k == 0 else 1.0
		_oars[k].rotation.y = sin(_stroke) * 0.55 * signf(_speed + 0.001) * side
		_oars[k].rotation.z = -side * (0.35 + 0.15 * cos(_stroke))  # dip on the pull, lift on the way back
	if absf(input.y) > 0.1 and fmod(_stroke, TAU) < delta * 4.0:
		SoundBank.play("splash", global_position, -18.0, 1.4)
	if Input.is_action_just_pressed("jump") and not EventBus.input_locked:
		step_ashore(p)
	if Input.is_action_just_pressed("use_item") and not EventBus.input_locked:
		fish_action(p)
	_fish_tick(p, delta, absf(input.y) > 0.1)


# --- Fishing over the side ------------------------------------------------------------

const DEEP_BELOW := -4.0  ## sea floor deeper than this counts as deep water

var fishing := 0  ## 0 nothing, 1 line in the water, 2 something's biting
var _fish_timer := 0.0
var _bobber: MeshInstance3D
var _cast_at := Vector3.ZERO


func can_fish() -> bool:
	return Progress.bag_count("fishing_rod") > 0


## F in the boat: cast, reel in empty, or strike when something bites.
func fish_action(p: Player) -> void:
	match fishing:
		0:
			if not can_fish():
				EventBus.notify.emit("You'd need a fishing rod. Bring one in your bag (pick it up, then Q).")
			elif absf(_speed) > 0.8:
				EventBus.notify.emit("Stop rowing first, or you'll tangle the line in the oars.")
			else:
				_cast()
		1:
			_stop_fishing("Nothing on the hook yet.")
		2:
			_land(p)


func _cast() -> void:
	var right := Vector3(cos(_heading), 0, -sin(_heading))
	_cast_at = global_position + right * 3.2
	_cast_at.y = 0.03
	_bobber = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.08
	s.height = 0.16
	s.radial_segments = 8
	s.rings = 4
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.2, 0.15)
	s.material = m
	_bobber.mesh = s
	get_tree().current_scene.add_child(_bobber)
	_bobber.global_position = _cast_at
	_show_rod(true)
	SoundBank.play("whoosh", global_position, -6.0, 1.2)
	SoundBank.play("plip", _cast_at, -6.0)
	fishing = 1
	_fish_timer = randf_range(3.0, 8.0) * (1.0 - 0.12 * (Progress.level("fishing") - 1)) * (0.7 if Weather.is_raining() else 1.0)
	if is_deep(_cast_at):
		EventBus.notify.emit("Deep water out here. Who knows what's down there.")


func is_deep(at: Vector3) -> bool:
	var terrain := get_tree().get_first_node_in_group("terrain") as Terrain
	return terrain != null and terrain.sample_height(at.x, at.z) < DEEP_BELOW


func _fish_tick(_p: Player, delta: float, rowing: bool) -> void:
	if fishing == 0:
		return
	if rowing:
		_stop_fishing("You reel in to row.")
		return
	_fish_timer -= delta
	var dip := sin(_t * 2.0) * 0.02
	if fishing == 1 and _fish_timer <= 0.0:
		fishing = 2
		_fish_timer = 1.5
		SoundBank.play("plip", _cast_at, 0.0, 0.8)
		EventBus.notify.emit("Something's biting! Press F!")
	elif fishing == 2:
		dip = -0.08 + sin(_t * 30.0) * 0.04
		if _fish_timer <= 0.0:
			_stop_fishing("It got away...")
			return
	if _bobber:
		_bobber.global_position = _cast_at + Vector3(0, dip, 0)
		_draw_line(dip)


# The rod sticks out over the right-hand side while you fish, with a line to the float.
var _rod: Node3D
var _line: MeshInstance3D


func _show_rod(on: bool) -> void:
	if on and _rod == null:
		_rod = Node3D.new()
		_rod.position = Vector3(0.6, 0.75, 0.05)
		_rod.rotation = Vector3(0.0, 0.0, -0.75)  # leaning out over the water
		var k := MeshKit.new()
		k.box(Vector3(0, 1.1, 0), Vector3(0.04, 2.2, 0.04), Color(0.35, 0.25, 0.15))
		k.box(Vector3(0, 0.25, 0.05), Vector3(0.1, 0.1, 0.1), Color(0.2, 0.2, 0.22))  # the reel
		var mi := MeshInstance3D.new()
		mi.mesh = k.commit()
		_rod.add_child(mi)
		add_child(_rod)
		_line = MeshInstance3D.new()
		_line.mesh = ImmediateMesh.new()
		var lm := StandardMaterial3D.new()
		lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lm.albedo_color = Color(0.92, 0.92, 0.9)
		_line.material_override = lm
		_line.top_level = true
		add_child(_line)
	elif not on and _rod:
		_rod.queue_free()
		_line.queue_free()
		_rod = null
		_line = null


func _draw_line(dip: float) -> void:
	if _line == null:
		return
	var tip := _rod.to_global(Vector3(0, 2.2, 0))
	var end := _cast_at + Vector3(0, dip + 0.05, 0)
	var im := _line.mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in 9:  # a gentle sag
		var k := i / 8.0
		im.surface_add_vertex(tip.lerp(end, k) + Vector3(0, -sin(k * PI) * 0.35, 0))
	im.surface_end()


## Haul it in: the fish goes straight in your bag (no deck to flop about on).
func _land(_p: Player) -> void:
	var deep := is_deep(_cast_at)
	var fish_name := Progress.pick_fish("sea", TimeManager.is_night(), deep)
	var spec: Dictionary = Progress.FISH[fish_name]
	var kg := randf_range(float(spec["kg"][0]), float(spec["kg"][1]))
	Progress.add_xp("fishing", 4 if deep else 3)
	var result := Progress.log_fish(fish_name, kg)
	var extra := "  New to your fish log!" if result == "new" else ("  A new personal best!" if result == "record" else "")
	if Progress.bag_full():
		EventBus.notify.emit("You caught a %s (%.2f kg)!%s Your bag's full, so back it goes." % [fish_name, kg, extra])
	else:
		Progress.add_to_bag("fish", fish_name)
		EventBus.notify.emit("You caught a %s (%.2f kg)! Into the bag.%s" % [fish_name, kg, extra])
	DiscoveryManager.find_secret("angler")
	if spec.get("deep", false):
		DiscoveryManager.find_secret("deep_water")
	EventBus.player_deed.emit("fish", {}, _cast_at)
	SoundBank.play("splash", _cast_at, -2.0, 1.2)
	last_catch = fish_name
	_stop_fishing("")


var last_catch := ""  ## for tests


func _stop_fishing(message: String) -> void:
	if message != "":
		EventBus.notify.emit(message)
	if _bobber and is_instance_valid(_bobber):
		_bobber.queue_free()
	_bobber = null
	_show_rod(false)
	fishing = 0


## Put the rower on the nearest dry footing (beach, jetty, island) close by.
func step_ashore(p: Player) -> bool:
	var space := get_world_3d().direct_space_state
	for r in [2.2, 3.0, 4.0, 5.0]:
		for k in 16:
			var a := TAU * k / 16.0
			var probe := global_position + Vector3(cos(a) * r, 0, sin(a) * r)
			var q := PhysicsRayQueryParameters3D.create(probe + Vector3(0, 6, 0), probe + Vector3(0, -6, 0), 1)
			var hit := space.intersect_ray(q)
			if not hit.is_empty() and (hit["position"] as Vector3).y > 0.3 and (hit["normal"] as Vector3).y > 0.6:
				p.stand_up()
				p.global_position = (hit["position"] as Vector3) + Vector3(0, 0.2, 0)
				_speed = 0.0
				remember()
				return true
	EventBus.notify.emit("Row a bit closer to the shore, the jetty or the island first.")
	return false


func _physics_process(delta: float) -> void:
	_t += delta
	if fishing != 0 and seat.occupant == null:
		_stop_fishing("")  # stood up or stepped ashore with a line out
	rotation = Vector3(sin(_t * 1.3) * 0.03, _heading, sin(_t * 0.9 + 1.0) * 0.04)
	global_position.y = 0.05 + sin(_t * 1.6) * 0.06


## Where it's moored, for saving.
func remember() -> void:
	Story.boat = {"pos": [global_position.x, global_position.z], "rot": _heading}


func place(pos: Vector2, heading: float) -> void:
	global_position = Vector3(pos.x, 0.05, pos.y)
	_heading = heading
	rotation.y = heading
	_speed = 0.0


## For the rower's pose: on the bench facing the stern, hands on the oar grips
## (so they row when the oars do), feet braced on the floor, leaning with the stroke.
func rider_targets(_crank: float, _trot: float) -> Dictionary:
	if _oars.size() < 2 or seat.occupant == null:
		return {}
	var b := global_basis.orthonormalized()
	var facing := b.z  # rowers face backwards
	var seat_pt := to_global(BENCH) + Vector3(0, 0.07, 0)
	var hands: Array = []
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		hands.append(_oars[k].to_global(Vector3(side * -0.45, 0, 0)))
	if _rod and is_instance_valid(_rod):
		hands = [_rod.to_global(Vector3(0, 0.1, 0)), _rod.to_global(Vector3(0, 0.45, 0))]  # both hands on the rod
	var rock := cos(_stroke) if absf(_speed) > 0.1 else 0.0
	return {"seat": seat_pt,
		"feet": [seat_pt + facing * 0.55 + b.x * 0.15 + Vector3.DOWN * 0.3, seat_pt + facing * 0.55 - b.x * 0.15 + Vector3.DOWN * 0.3],
		"hands": hands,
		"knee": facing + Vector3.UP, "elbow": -facing + Vector3.DOWN * 0.3,
		"lean": (Vector3.UP + facing * 0.3 * rock).normalized()}
