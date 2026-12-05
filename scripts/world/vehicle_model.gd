class_name VehicleModel
extends Node3D
## An imported vehicle body (Quaternius CC0 packs, see assets/CREDITS.md) used in
## place of the code-built one when its file is in assets/models/vehicles/.
## The old FBX packs come in plain white, so each part is painted by material name.

const DIR := "res://assets/models/vehicles/"


static func has_file(file: String) -> bool:
	return ResourceLoader.exists(DIR + file)


## The model, scaled so it's `length` long along its forward axis, centred, wheels on y = 0.
##   along_x: the vehicle's length should run along X (like the barn bus) instead of Z
##   turn:    extra turn (radians) to point the front the right way
##   paint:   material name -> Color
static func build(file: String, length: float, along_x: bool, turn: float, paint: Dictionary) -> VehicleModel:
	if not has_file(file):
		return null
	var scene := load(DIR + file) as PackedScene
	if scene == null:
		return null
	var v := VehicleModel.new()
	v.name = "Model"
	var body := scene.instantiate() as Node3D
	v.add_child(body)
	body.rotation.y = turn
	var box := v._bounds()
	var s := length / maxf(box.size.x if along_x else box.size.z, 0.001)
	body.scale = Vector3.ONE * s
	box = v._bounds()
	body.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
	v._paint(paint)
	return v


func _bounds() -> AABB:
	var out := AABB()
	var first := true
	for mi in find_children("*", "MeshInstance3D", true, false):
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


func _paint(paint: Dictionary) -> void:
	for mi in find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i)
			if src == null or not paint.has(src.resource_name):
				continue
			var mat := StandardMaterial3D.new()
			mat.albedo_color = paint[src.resource_name]
			mat.roughness = 0.85
			if String(src.resource_name) in ["Windows", "Lights"]:
				mat.roughness = 0.2
				mat.metallic_specular = 0.8
			m.set_surface_override_material(i, mat)


## Put a part (a wheel) on a pivot at its own centre so it can spin about X.
func pivot_for(part_name: String) -> Node3D:
	var part := find_child(part_name, true, false) as MeshInstance3D
	if part == null:
		return null
	var local_centre := _centre_in_self(part)
	var piv := Node3D.new()
	piv.name = part_name + "Pivot"
	add_child(piv)
	piv.position = local_centre
	var xf := _xf_in_self(part)
	part.get_parent().remove_child(part)
	piv.add_child(part)
	part.transform = Transform3D(Basis.IDENTITY, -local_centre) * xf
	return piv


func _xf_in_self(n: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var c: Node = n
	while c != null and c != self:
		if c is Node3D:
			xf = (c as Node3D).transform * xf
		c = c.get_parent()
	return xf


func _centre_in_self(m: MeshInstance3D) -> Vector3:
	return _xf_in_self(m) * m.mesh.get_aabb().get_center()
