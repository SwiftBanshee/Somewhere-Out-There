class_name AnimalModel
extends Node3D
## An imported, animated animal body (Quaternius CC0 packs, see assets/CREDITS.md)
## used in place of the code-built one when its file is in assets/models/animals/.
## Animal and Dog drive it with play_for(): Idle / Walk / Gallop / Eating / resting.
## Forward is -Z like everything else; feet at y = 0.

const DIR := "res://assets/models/animals/"
## species -> file and how long the body should be (metres, nose to tail).
const MODELS := {
	"deer": {"file": "Deer.gltf", "length": 1.45},
	"stag": {"file": "Stag.gltf", "length": 1.7, "white": true},
	"fox": {"file": "Fox.gltf", "length": 0.95},
	"dog": {"file": "ShibaInu.gltf", "length": 0.9},
	"horse": {"file": "Horse.gltf", "length": 2.5},
	"sheep": {"file": "Sheep.fbx", "length": 1.15, "floor": true},
	"pig": {"file": "Pig.fbx", "length": 1.1},
}

var anim: AnimationPlayer
var skeleton: Skeleton3D
var mouth: Node3D     ## where carried things go (on the head bone)
var _current := ""
var _clips := {}      ## "Idle" -> actual clip name ("Armature|Idle" in some files)
var _waddle := 0.0    ## procedural walk for models without a Walk clip (0 = standing)
var _waddle_t := 0.0
var _body_y := INF


static func has_model(species: String) -> bool:
	return MODELS.has(species) and ResourceLoader.exists(DIR + String(MODELS[species]["file"]))


## A "Visual" node with the model in it, or null if the file isn't there.
static func build(species: String, variant := "") -> AnimalModel:
	if not has_model(species):
		return null
	var spec: Dictionary = MODELS[species]
	var scene := load(DIR + String(spec["file"])) as PackedScene
	if scene == null:
		return null
	var m := AnimalModel.new()
	m.name = "Visual"
	var body := scene.instantiate() as Node3D
	body.name = "Model"
	m.add_child(body)
	m._fit(body, float(spec["length"]) * (0.62 if variant == "fawn" else 1.0))
	if spec.get("floor", false):  # its reported bounds are off: the feet are at the origin already
		body.position.y = 0.0
	if spec.get("white", false):
		m._whiten(body)
	m.anim = body.find_child("AnimationPlayer", true, false) as AnimationPlayer
	m.skeleton = body.find_child("Skeleton3D", true, false) as Skeleton3D
	if m.anim:
		for a in m.anim.get_animation_list():
			var short := String(a).get_slice("|", String(a).get_slice_count("|") - 1)
			m._clips[short] = a
			if short in ["Idle", "Idle_2", "Walk", "Gallop", "Eating", "Idle_Headlow", "Idle_2_HeadLow"]:
				m.anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	m.mouth = Node3D.new()
	m.mouth.name = "Mouth"
	var head_bone := m._find_bone(["Head", "head"])
	if head_bone != "":
		var att := BoneAttachment3D.new()
		att.bone_name = head_bone
		m.skeleton.add_child(att)
		att.add_child(m.mouth)
		m.mouth.scale = Vector3.ONE / body.scale.x  # carried things keep their real size
	else:
		m.add_child(m.mouth)
		m.mouth.position = Vector3(0, 0.6, -float(spec["length"]) * 0.5)
	m.play_for("Idle", 1.0)
	return m


## Scale to the wanted length and turn to face -Z, measuring the mesh itself
## (the files differ: some lie along Z, some come in Blender's Z-up).
func _fit(body: Node3D, length: float) -> void:
	var box := _bounds(body)
	# (Skinned meshes report their bounds before the skeleton poses them, so a
	# file can look sideways here and still stand up fine: don't rotate.)
	var long_axis := maxf(box.size.z, box.size.y * 0.75)
	var s := length / maxf(long_axis, 0.001)
	body.scale = Vector3.ONE * s
	body.rotation.y = PI  # the packs face +Z; our animals face -Z
	box = _bounds(body)
	body.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)


func _bounds(body: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var xf := Transform3D.IDENTITY
		var n: Node = m
		while n != null and n != self:
			if n is Node3D:
				xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var bb := xf * m.mesh.get_aabb()
		out = bb if first else out.merge(bb)
		first = false
	return out


## The White Stag: everything pale, a faint glow, eyes stay dark.
func _whiten(body: Node3D) -> void:
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i) as BaseMaterial3D
			if src == null:
				continue
			var mat := src.duplicate() as BaseMaterial3D
			if src.albedo_color.get_luminance() > 0.12:
				mat.albedo_color = Color(0.95, 0.96, 1.0)
				mat.emission_enabled = true
				mat.emission = Color(0.75, 0.85, 1.0)
				mat.emission_energy_multiplier = 0.35
			m.set_surface_override_material(i, mat)


func _find_bone(names: Array) -> String:
	if skeleton == null:
		return ""
	for i in skeleton.get_bone_count():
		var b := skeleton.get_bone_name(i)
		for n in names:
			if b == n or b.begins_with(String(n) + "_") or b.ends_with("_" + String(n)) or b.to_lower() == String(n).to_lower():
				return b
	return ""


## Play the clip for what the animal is doing ("Idle", "Walk", "Gallop", "Eating", "Rest").
func play_for(what: String, speed := 1.0, blend := 0.25) -> void:
	if anim == null:
		return
	var clip := ""
	match what:
		"Rest":
			for c in ["Idle_Headlow", "Idle_2_HeadLow", "Idle_2", "Idle"]:
				if _clips.has(c):
					clip = _clips[c]
					break
		"Gallop":
			clip = _clips.get("Gallop", _clips.get("Walk", _clips.get("Idle", "")))
		"Walk":
			clip = _clips.get("Walk", _clips.get("Idle", ""))
		"Hop":
			clip = _clips.get("Jump", _clips.get("Gallop_Jump", _clips.get("Idle", "")))
		"Eating":
			clip = _clips.get("Eating", _clips.get("Idle", ""))
		_:
			clip = _clips.get("Idle", "")
	# The farm pack's sheep and pig have no walk: they waddle (see _process) instead of sliding.
	_waddle = speed * (1.8 if what == "Gallop" else 1.0) if what in ["Walk", "Gallop"] and not _clips.has("Walk") else 0.0
	if clip == "":
		return
	if clip != _current:
		anim.play(clip, blend)
		_current = clip
	anim.speed_scale = speed


## Drive from speed: still / walk / gallop, paced to how fast it's going.
func drive(speed: float, run_from := 3.2) -> void:
	if speed < 0.15:
		play_for("Idle")
	elif speed < run_from:
		play_for("Walk", clampf(speed / 1.3, 0.6, 1.8))
	else:
		play_for("Gallop", clampf(speed / 6.0, 0.7, 1.6))


func _process(delta: float) -> void:
	var body := get_node_or_null("Model") as Node3D
	if body == null:
		return
	if _body_y == INF:
		_body_y = body.position.y
	if _waddle <= 0.01 and absf(body.rotation.z) < 0.001 and absf(body.position.y - _body_y) < 0.001:
		return
	_waddle_t += delta * (6.0 + _waddle * 4.0) if _waddle > 0.01 else 0.0
	var step := sin(_waddle_t)
	var on := 1.0 if _waddle > 0.01 else 0.0
	# Little bouncy steps, rocking side to side.
	body.position.y = lerpf(body.position.y, _body_y + absf(step) * 0.05 * on, 1.0 - exp(-15.0 * delta))
	body.rotation.z = lerpf(body.rotation.z, step * 0.08 * on, 1.0 - exp(-15.0 * delta))
	body.rotation.x = lerpf(body.rotation.x, cos(_waddle_t * 2.0) * 0.03 * on, 1.0 - exp(-15.0 * delta))
