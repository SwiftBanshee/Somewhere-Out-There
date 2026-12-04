class_name CharacterModel
extends Node3D
## An imported, rigged and animated character body (Quaternius' CC0
## "Ultimate Animated Character Pack", see assets/CREDITS.md) driven by the
## player's movement: idle / walk / run, carrying, jumping, sitting, riding,
## swimming. The old code-built body stays hidden underneath and still
## provides footstep timing and where the head should look.
##
## Hats and the backpack are attached to the model's Head and Torso bones.

const BODIES := {
	"male": {"name": "Casual (A)", "scene": "res://assets/models/Casual_Male.gltf"},
	"female": {"name": "Casual (B)", "scene": "res://assets/models/Casual_Female.gltf"},
}
const MODEL_HEIGHT := 3.3    ## model units, measured from the files
const TARGET_HEIGHT := 1.9   ## metres, about the same as the old body
const LOOPING := ["Idle", "Walk", "Run", "Walk_Carry", "Run_Carry", "Victory"]
## Extra bodies from the same pack (same skeleton and animations) can be dropped
## into this folder as <Name>.gltf and used by name, e.g. "OldClassy_Female".
const EXTRA_DIR := "res://assets/models/characters/"


## The first body in a comma-separated wish list that exists ("OldClassy_Female,female").
static func resolve(wishes: String) -> String:
	for w in wishes.split(",", false):
		var id := w.strip_edges()
		if BODIES.has(id) or ResourceLoader.exists(EXTRA_DIR + id + ".gltf"):
			return id
	return ""

var anim: AnimationPlayer
var skeleton: Skeleton3D
var body_mesh: MeshInstance3D
var head_anchor: Node3D      ## upright, centred on the head (hats go here)
var torso_anchor: Node3D     ## centred on the back (the backpack goes here)
var head_turn: HeadTurn
var _current := ""
var _air := 0.0


func setup(body_id: String) -> bool:
	var spec: Dictionary = BODIES.get(body_id, {"scene": EXTRA_DIR + body_id + ".gltf"})
	if not ResourceLoader.exists(String(spec["scene"])):
		return false
	var model := (load(String(spec["scene"])) as PackedScene).instantiate() as Node3D
	model.name = "Model"
	add_child(model)
	var s := TARGET_HEIGHT / MODEL_HEIGHT
	model.scale = Vector3.ONE * s
	model.rotation.y = PI  # the model faces +Z; our characters face -Z
	anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	skeleton = model.find_child("Skeleton3D", true, false) as Skeleton3D
	body_mesh = model.find_child("Body", true, false) as MeshInstance3D
	if body_mesh == null:  # some pack bodies name their mesh differently
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).skin:
				body_mesh = mi
				break
	if anim == null or skeleton == null:
		return false
	for a in LOOPING:
		if anim.has_animation(a):
			anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	head_turn = HeadTurn.new()
	skeleton.add_child(head_turn)
	set_skin_color(Color(0.96, 0.78, 0.62))  # the files store skin as near-black
	head_anchor = _anchor("Head", _head_centre_in_model())
	torso_anchor = _anchor("Torso", Vector3(0.0, 1.45, -0.32))
	_play("Idle", 0.0)
	return true


## A point that rides along with a bone but stays upright, at a given spot
## (in the model's rest pose), for attaching hats and the backpack.
func _anchor(bone: String, rest_point: Vector3) -> Node3D:
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	skeleton.add_child(att)
	var anchor := Node3D.new()
	att.add_child(anchor)
	# The mesh is skinned with "bind poses" (how each bone sat when the body was
	# modelled). Using the bone's bind pose maps a point on the modelled mesh into
	# that bone's own space, so the anchor follows the bone exactly.
	var bind := _bind_pose(bone)
	anchor.transform = bind * Transform3D(Basis(Vector3.UP, PI), rest_point)
	return anchor


func _bind_pose(bone: String) -> Transform3D:
	var skin := body_mesh.skin if body_mesh else null
	if skin:
		var bi := skeleton.find_bone(bone)
		for i in skin.get_bind_count():
			if skin.get_bind_name(i) == bone or skin.get_bind_bone(i) == bi:
				return skin.get_bind_pose(i)
	return skeleton.get_bone_global_rest(skeleton.find_bone(bone)).affine_inverse()


## Find the middle of the head from the mesh itself (vertices above the neck).
func _head_centre_in_model() -> Vector3:
	# Where the neck is on the modelled mesh: the Head bone's bind pose, inverted.
	var neck_y := _bind_pose("Head").affine_inverse().origin.y
	var lo := Vector3(1e9, 1e9, 1e9)
	var hi := Vector3(-1e9, -1e9, -1e9)
	if body_mesh and body_mesh.mesh:
		for si in body_mesh.mesh.get_surface_count():
			var verts: PackedVector3Array = body_mesh.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
			for v in verts:
				if v.y > neck_y and absf(v.x) < 1.2:
					lo = lo.min(v)
					hi = hi.max(v)
	if lo.x > hi.x:
		return Vector3(0, neck_y + 0.6, 0)
	head_radius = (hi.x - lo.x) * 0.5
	head_top = hi.y
	return Vector3((lo.x + hi.x) * 0.5, (lo.y + hi.y) * 0.5, (lo.z + hi.z) * 0.5)


var head_radius := 0.6  ## model units (set from the mesh)
var head_top := 3.2


## Scale for things designed around the old head (radius 0.22 m).
func hat_scale() -> float:
	return head_radius * scale_factor() / 0.22


func scale_factor() -> float:
	return TARGET_HEIGHT / MODEL_HEIGHT


## An upright point in a hand (held props hang from it), in metres.
func hand_anchor(side: String) -> Node3D:
	var bone := "Fist.R" if side == "R" else "Fist.L"
	var a := _anchor(bone, _bind_pose(bone).affine_inverse().origin)
	var holder := Node3D.new()
	a.add_child(holder)
	holder.scale = Vector3.ONE / scale_factor()
	return holder


var _oneshot_until := 0.0


## Play an animation once (a flinch, a cheer), then go back to normal.
func play_once(name_: String, speed := 1.0) -> void:
	if anim == null or not anim.has_animation(name_):
		return
	anim.play(name_, 0.1)
	anim.speed_scale = speed
	_current = name_
	_oneshot_until = Time.get_ticks_msec() / 1000.0 + anim.get_animation(name_).length / speed * 0.9


func busy_with_oneshot() -> bool:
	return Time.get_ticks_msec() / 1000.0 < _oneshot_until


func set_shirt_color(col: Color) -> void:
	_recolour("Shirt", col)


func set_part_color(surface_name: String, col: Color) -> void:
	_recolour(surface_name, col)


func set_skin_color(col: Color) -> void:
	_recolour("Skin", col)


func _recolour(surface_name: String, col: Color) -> void:
	if body_mesh == null:
		return
	for i in body_mesh.mesh.get_surface_count():
		var mat := body_mesh.mesh.surface_get_material(i)
		if mat and mat.resource_name == surface_name:
			var m := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
			m.albedo_color = col
			body_mesh.set_surface_override_material(i, m)


func _play(name_: String, blend: float, speed := 1.0) -> void:
	if not anim.has_animation(name_):
		return
	if _current != name_:
		anim.play(name_, blend)
		_current = name_
	anim.speed_scale = speed


func _hold(name_: String, at_end: bool) -> void:
	if _current != name_:
		anim.play(name_, 0.15)
		_current = name_
	var length := anim.get_animation(name_).length
	anim.seek(length - 0.01 if at_end else 0.0, true)
	anim.speed_scale = 0.0


## Pick and pace the animation for what the character is doing.
func update(hv: float, on_floor: bool, sitting: bool, swimming: bool, carrying: bool, riding: bool, look_yaw: float, look_pitch: float, delta: float) -> void:
	head_turn.yaw = look_yaw
	head_turn.pitch = -look_pitch
	if busy_with_oneshot():
		return
	var model := get_node("Model") as Node3D
	model.rotation.x = lerpf(model.rotation.x, 0.0, 1.0 - exp(-8.0 * delta))
	if sitting or riding:
		_hold("SitDown", true)
		return
	if swimming:
		model.rotation.x = lerpf(model.rotation.x, -1.1, 1.0 - exp(-6.0 * delta))
		_play("Walk", 0.3, 0.7)
		return
	_air = 0.0 if on_floor else _air + delta
	if _air > 0.12:
		if _current != "Jump":
			_play("Jump", 0.1, 1.0)
		return
	if carrying:
		if hv < 0.3:
			_hold("Walk_Carry", false)
		elif hv > 5.5:
			_play("Run_Carry", 0.2, hv / 6.5)
		else:
			_play("Walk_Carry", 0.2, hv / 3.2)
		return
	if hv < 0.3:
		_play("Idle", 0.25, 1.0)
	elif hv > 5.5:
		_play("Run", 0.2, clampf(hv / 7.0, 0.7, 1.6))
	else:
		_play("Walk", 0.2, clampf(hv / 3.4, 0.5, 1.5))
