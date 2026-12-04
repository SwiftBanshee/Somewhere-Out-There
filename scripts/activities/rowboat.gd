class_name Rowboat
extends AnimatableBody3D
## A little rowboat for the bay (Silas sells it). Sit in it (E), then:
##   W / S  row forwards / backwards       A / D  turn
##   Space  step ashore (when you're beside a beach, the jetty or the island)
## It bobs on the swell, won't run aground, and remembers where you left it.

const MAX_SPEED := 4.2
const SPRINT_SPEED := 6.0
const TURN := 1.1

var seat: Seat
var owned := false
var _speed := 0.0
var _oars: Array[Node3D] = []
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
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(side * 0.72, 0.5, 0.25)
		add_child(pivot)
		var ok := MeshKit.new()
		ok.box(Vector3(side * 0.9, 0, 0), Vector3(1.9, 0.05, 0.05), wood)
		ok.box(Vector3(side * 1.75, -0.05, 0), Vector3(0.4, 0.04, 0.16), wood)
		var om := MeshInstance3D.new()
		om.mesh = ok.commit()
		pivot.add_child(om)
		pivot.rotation.z = side * 0.35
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
		_oars[k].rotation.z = side * (0.35 + 0.15 * cos(_stroke))
	if absf(input.y) > 0.1 and fmod(_stroke, TAU) < delta * 4.0:
		SoundBank.play("splash", global_position, -18.0, 1.4)
	if Input.is_action_just_pressed("jump") and not EventBus.input_locked:
		step_ashore(p)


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
	rotation = Vector3(sin(_t * 1.3) * 0.03, _heading, sin(_t * 0.9 + 1.0) * 0.04)
	global_position.y = 0.05 + sin(_t * 1.6) * 0.06


## Where it's moored, for saving.
func remember() -> void:
	Story.boat = {"pos": [global_position.x, global_position.z], "rot": _heading}


func place(pos: Vector2, heading: float) -> void:
	global_position = Vector3(pos.x, 0.05, pos.y)
	_heading = heading
	rotation.y = heading
