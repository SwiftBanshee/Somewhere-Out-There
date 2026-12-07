class_name PlayerVisual
extends CharacterVisual
## The player's body. Either an imported animated character (CharacterModel,
## chosen in the bag's Outfit tab) or the original code-built "Classic" body.
## The code-built rig always runs (hidden when a model is used): it provides
## footstep timing and where the head looks.

var model: CharacterModel = null
var body_id := "classic"
var _hat: MeshInstance3D
var _pompom: MeshInstance3D
var _backpack: MeshInstance3D
var _homes: Dictionary = {}  ## node -> [original parent, original transform]
var _last_stroke := 0.0  ## swim stroke phase last frame (for the splash on each stroke)
var _skate_t := 0.0      ## skating rhythm (side-to-side sway)


func _ready() -> void:
	super()
	_hat = get_node("Rig/Head/Hat")
	_pompom = get_node("Rig/Head/PomPom")
	_backpack = get_node("Rig/Backpack")
	for n in [_hat, _pompom, _backpack]:
		_homes[n] = [n.get_parent(), n.transform]


func hat_mesh() -> MeshInstance3D:
	return _hat


func pompom_mesh() -> MeshInstance3D:
	return _pompom


## Switch body: "classic", or one of CharacterModel.BODIES.
func set_body(id: String) -> void:
	if id == body_id and (model != null or id == "classic"):
		return
	if model:
		_put_back_accessories()
		model.queue_free()
		model = null
	body_id = id
	rig.visible = true
	if id == "classic":
		return
	var m := CharacterModel.new()
	m.name = "CharacterModel"
	add_child(m)
	if not m.setup(id):
		m.queue_free()
		body_id = "classic"
		return
	model = m
	rig.visible = false
	# Hat and pompom ride on the model's head, the backpack on its back.
	var hat_holder := Node3D.new()
	hat_holder.name = "HatHolder"
	m.head_anchor.add_child(hat_holder)
	hat_holder.scale = Vector3.ONE * (m.head_radius / 0.22)
	hat_holder.position.y = m.head_radius * 0.2  # sit a little higher, clear of the eyebrows
	for n in [_hat, _pompom]:
		n.reparent(hat_holder, false)
	if not m.own_hat_surfaces().is_empty():
		hat_holder.visible = false  # this outfit comes with its own hat
	var pack_holder := Node3D.new()
	pack_holder.name = "PackHolder"
	m.torso_anchor.add_child(pack_holder)
	pack_holder.scale = Vector3.ONE / m.scale_factor()
	_backpack.reparent(pack_holder, false)
	_backpack.position = Vector3.ZERO


func _put_back_accessories() -> void:
	for n in _homes:
		var home: Array = _homes[n]
		(n as Node3D).reparent(home[0], false)
		(n as Node3D).transform = home[1]


func set_jacket_color(col: Color, mat: Material) -> void:
	for path in ["Rig/Torso", "Rig/ArmL/Mesh", "Rig/ArmR/Mesh"]:
		var mi := get_node_or_null(path) as MeshInstance3D
		if mi:
			mi.material_override = mat
	if model:
		model.set_shirt_color(col)


func animate(player: Player, delta: float) -> void:
	# Look at whatever you're aiming at (an interactable).
	var f := player.interactor.focused
	if f and f.get_body():
		look_target = f.get_body().global_position + Vector3(0, 0.3, 0)
	else:
		look_target = Vector3.INF
	var hv := player.get_horizontal_speed()
	var glide := hv
	if player.skating:
		# On the ice: long slow pushes while you steer, a still glide when you let go.
		glide = hv * 0.4 if player.get_move_input().length() > 0.05 else 0.0
		_skate_t += delta * (1.0 + hv * 0.35)
	var sitting := player.state == Player.State.SITTING
	animate_state(glide, player.sprint_speed, player.is_on_floor(), sitting, player.is_swimming(), player.interactor.is_carrying(), delta)
	if model:
		# Lean into the glide and sway side to side with each push.
		var lean_x := clampf(hv * 0.035, 0.0, 0.28) if player.skating else 0.0
		var sway := sin(_skate_t * 2.6) * clampf(hv * 0.03, 0.0, 0.16) if player.skating else 0.0
		model.rotation.x = lerpf(model.rotation.x, -lean_x, 1.0 - exp(-6.0 * delta))
		model.rotation.z = lerpf(model.rotation.z, sway, 1.0 - exp(-6.0 * delta))
		model.ride_kind = String(player.bike.get("ride_kind")) if player.bike and player.bike.get("ride_kind") != null else "bike"
		model.update(glide, player.is_on_floor(), sitting, player.is_swimming(), player.interactor.is_carrying(),
			player.bike != null, head.rotation.y, head.rotation.x, delta, player.velocity.y)
		var lift := 0.48 if player.bike else (0.26 if sitting else 0.0)  # seat heights differ from the old body
		if player.bike and player.bike.get("seat_lift") != null:
			lift = float(player.bike.get("seat_lift")) + model.pose_tweaks.trot * 0.08  # up in the saddle, bobbing
		# Bike, horse, boat: hands and feet on the real pedals / reins / oars, hips on the seat.
		var mount: Node = player.bike
		if mount == null and sitting and player.seat and player.seat.get_body() and player.seat.get_body().has_method("rider_targets"):
			mount = player.seat.get_body()
		var ik: Dictionary = {}
		if mount and mount.has_method("rider_targets"):
			ik = mount.call("rider_targets", model.pose_tweaks.crank, model.pose_tweaks.trot)
		model.pose_tweaks.ik = ik
		if ik.has("seat"):
			var hips := model.bone_world("Hips")
			if hips != Vector3.INF:
				lift = model.position.y + ((ik["seat"] as Vector3).y - hips.y)
		if player.is_swimming() and hv > 0.6:
			lift = 1.05  # lying forward to swim: bring the body up to the surface
			# A soft splash as the arms sweep back on each stroke.
			var ph := model.pose_tweaks.phase
			if _last_stroke < 0.3 and ph >= 0.3:
				SoundBank.play("splash", player.global_position, -16.0, randf_range(1.2, 1.45))
			_last_stroke = ph
		model.position.y = lerpf(model.position.y, lift, 1.0 - exp(-(25.0 if ik.has("seat") else 10.0) * delta))


## The rider's hips in the world (bike and horse put their saddle right under them).
func hips_world() -> Vector3:
	return model.bone_world("Hips") if model else Vector3.INF
