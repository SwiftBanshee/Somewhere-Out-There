class_name Bicycle
extends AnimatableBody3D
## Your bicycle (Mabel sells one). E to hop on, E again (aiming at nothing) to
## hop off. Much faster than walking, especially over the pass. Can't jump,
## and it won't go into water. Its parking spot is remembered in saves.

var rider: Player = null
## The imported bike's size (it's built for grown-ups; ours have shorter legs).
const LENGTH := 1.45
const K := LENGTH / 2.1   ## scale from the file's measured 2.1 m
var _model: VehicleModel
var _front: Node3D
var _back: Node3D
var _interact: Interactable


func _ready() -> void:
	add_to_group("bicycle")
	sync_to_physics = false
	collision_layer = 8
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.4, 1.0, 1.7)
	cs.shape = box
	cs.position.y = 0.5
	add_child(cs)
	var frame := Color(0.2, 0.5, 0.65)
	var kit := MeshKit.new()
	kit.box(Vector3(0, 0.62, 0.0), Vector3(0.06, 0.06, 0.9), frame, Basis(Vector3.RIGHT, 0.1))
	kit.box(Vector3(0, 0.5, 0.25), Vector3(0.06, 0.55, 0.06), frame, Basis(Vector3.RIGHT, -0.35))
	kit.box(Vector3(0, 0.5, -0.45), Vector3(0.06, 0.6, 0.06), frame, Basis(Vector3.RIGHT, 0.3))
	kit.box(Vector3(0, 0.36, 0.35), Vector3(0.05, 0.05, 0.5), frame)
	kit.box(Vector3(0, 0.84, 0.32), Vector3(0.16, 0.06, 0.28), Color(0.15, 0.12, 0.1))  # seat
	kit.box(Vector3(0, 0.86, -0.55), Vector3(0.55, 0.05, 0.05), Color(0.2, 0.2, 0.22))  # handlebar
	kit.box(Vector3(0, 0.72, -0.62), Vector3(0.22, 0.14, 0.18), Color(0.65, 0.5, 0.3))  # basket
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit()
	add_child(mi)
	_front = _wheel(Vector3(0, 0.34, -0.62))
	_back = _wheel(Vector3(0, 0.34, 0.6))
	for c in get_children():
		if c is Node3D and not c is CollisionShape3D:
			(c as Node3D).scale = Vector3.ONE * 1.12
			(c as Node3D).position *= 1.12
	# The imported bike, if its file is there (same style as the people).
	var model := VehicleModel.build("Bicycle.fbx", LENGTH, false, 0.0, {
		"Bike": Color(0.2, 0.5, 0.65), "Handle": Color(0.18, 0.18, 0.2), "Wheel": Color(0.12, 0.12, 0.13),
		"Material.003": Color(0.32, 0.22, 0.15)})
	if model:
		for c in get_children():
			if c is Node3D and not c is CollisionShape3D:
				(c as Node3D).visible = false
		add_child(model)
		_model = model
		box.size = Vector3(0.35, 0.8, LENGTH * 0.9)
		cs.position.y = 0.4
		_front = model.pivot_for("FrontWheel")
		_back = model.pivot_for("BackWheel")
	_interact = Interactable.new()
	_interact.display_name = "Bicycle"
	_interact.action_text = "Ride the"
	add_child(_interact)
	_interact.interacted.connect(func(by: Node) -> void:
		if by is Player:
			mount(by as Player))


func _wheel(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	var kit := MeshKit.new()
	kit.cylinder(Vector3(-0.025, 0, 0), 0.34, 0.34, 0.05, 14, Color(0.12, 0.12, 0.12), Basis(Vector3.BACK, PI / 2))
	kit.box(Vector3.ZERO, Vector3(0.06, 0.6, 0.03), Color(0.7, 0.7, 0.72))
	kit.box(Vector3.ZERO, Vector3(0.06, 0.03, 0.6), Color(0.7, 0.7, 0.72))
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit()
	n.add_child(mi)
	return n


func mount(p: Player) -> void:
	if rider or p.bike or p.state != Player.State.NORMAL:
		return
	if p.interactor.is_carrying() and p.interactor.carried_body().mass > 3.0:
		EventBus.notify.emit("You can't ride while carrying something that big.")
		return
	rider = p
	p.bike = self
	p.visual.riding = true
	collision_layer = 0
	_interact.enabled = false
	SoundBank.play("click", global_position, -6.0, 0.8)
	if not DiscoveryManager.has_secret("pedal_power"):
		EventBus.notify.emit("Off you go! [Shift] pedals faster, [E] hops off.")
	DiscoveryManager.find_secret("pedal_power")


func dismount(message := "") -> void:
	if rider == null:
		return
	var p := rider
	rider = null
	p.bike = null
	p.visual.riding = false
	var side := p.visual.global_basis.x.normalized()
	var spot := p.global_position + side * 0.8
	var terrain := get_tree().get_first_node_in_group("terrain") as Terrain
	if terrain and terrain.sample_height(spot.x, spot.z) > spot.y - 1.0:
		spot.y = maxf(spot.y, terrain.sample_height(spot.x, spot.z))
	global_position = spot
	collision_layer = 8
	_interact.enabled = true
	remember()
	if message != "":
		EventBus.notify.emit(message)


## Keep Progress up to date with where the bike is parked (for saving).
func remember() -> void:
	Progress.bike = {"owned": true, "pos": [global_position.x, global_position.y, global_position.z], "rot": rotation.y}


func _physics_process(delta: float) -> void:
	if rider == null:
		return
	rotation.y = rider.visual.global_rotation.y
	# Saddle under the rider's hips (the saddle is towards the back of the bike).
	var hips := rider.visual.hips_world() if _model else Vector3.INF
	if hips != Vector3.INF:
		var saddle := global_basis * Vector3(0, 0, SADDLE.z * K)
		global_position = Vector3(hips.x - saddle.x, rider.global_position.y, hips.z - saddle.z)
	else:
		global_position = rider.global_position + global_basis.z.normalized() * -0.55
	var spin := rider.get_horizontal_speed() * delta / (0.34 * (K if _model else 1.12))
	_front.rotation.x -= spin
	_back.rotation.x -= spin


# Where things are on the imported bike (measured in the file, front = -Z, at 2.1 m long).
const SADDLE := Vector3(0, 1.01, 0.35)
const CRANK := Vector3(0, 0.33, 0.02)
const GRIP := Vector3(0.22, 1.11, -0.52)
const CRANK_R := 0.16


## For the rider's pose: hips on the saddle, feet on the pedals, hands on the grips.
func rider_targets(crank: float, _trot: float) -> Dictionary:
	if _model == null:
		return {}
	var b := global_basis.orthonormalized()
	var fwd := -b.z
	var c := to_global(CRANK * K)
	var r := CRANK_R * K
	var feet: Array = []
	for i in 2:
		var a := crank + PI * i
		feet.append(c + b.x * (0.1 if i == 0 else -0.1) + (fwd * cos(a) + Vector3.UP * sin(a)) * r)
	return {"seat": to_global(SADDLE * K) + Vector3(0, 0.06, 0),
		"feet": feet,
		"hands": [to_global(Vector3(GRIP.x, GRIP.y, GRIP.z) * K), to_global(Vector3(-GRIP.x, GRIP.y, GRIP.z) * K)],
		"knee": fwd + Vector3.UP * 0.3, "elbow": -fwd * 0.6 + Vector3.DOWN,
		"lean": (Vector3.UP + fwd * 0.22).normalized()}
