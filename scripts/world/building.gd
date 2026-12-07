@tool
class_name Building
extends Node3D
## A configurable low-poly house. Change the settings in the Inspector and it
## rebuilds itself instantly in the editor.
##
## The front door is on the +Z side (the blue arrow in the editor). The floor
## is 0.2 m above this node's origin. Add furniture as children of this node;
## they are kept when the house rebuilds (only generated parts are replaced).

const WINDOW_GLOW := preload("res://assets/materials/window_glow.tres")
const DOOR_SCRIPT := preload("res://scripts/interaction/door.gd")
const FLOOR_Y := 0.2

@export var size := Vector3(7, 3, 6):
	set(v):
		size = v
		_queue_rebuild()
@export var wall_color := Color(0.93, 0.88, 0.76):
	set(v):
		wall_color = v
		_queue_rebuild()
@export var roof_color := Color(0.64, 0.28, 0.22):
	set(v):
		roof_color = v
		_queue_rebuild()
@export var trim_color := Color(0.42, 0.29, 0.2):
	set(v):
		trim_color = v
		_queue_rebuild()
@export var door_color := Color(0.33, 0.48, 0.6):
	set(v):
		door_color = v
		_queue_rebuild()
@export var door_locked := true
@export_multiline var locked_message := "It's locked. Nobody answers."
@export var chimney := true:
	set(v):
		chimney = v
		_queue_rebuild()
@export var abandoned := false:
	set(v):
		abandoned = v
		_queue_rebuild()
@export var sign_text := "":
	set(v):
		sign_text = v
		_queue_rebuild()
## Interior light switches on automatically at night.
@export var interior_light := true
@export_group("Door Access")
## If set, carrying a Carryable with this item_id unlocks the door.
@export var key_id := ""
## Opening hours (e.g. 8 and 18). -1 = always open (if unlocked).
@export var open_hour := -1.0
@export var close_hour := -1.0
@export_multiline var closed_message := "Closed for the night."
@export var unlock_secret := ""

var door_body: AnimatableBody3D
var _light: OmniLight3D
var _pending := false


func _ready() -> void:
	set_meta("blocker_radius", Vector2(size.x, size.z).length() * 0.5 + 2.0)
	add_to_group("scatter_blocker")
	_rebuild()
	if not Engine.is_editor_hint() and _light:
		TimeManager.hour_changed.connect(func(_h: int) -> void: _update_light())
		TimeManager.lights_changed.connect(func(_on: bool) -> void: _update_light())
		EventBus.power_changed.connect(func(_on: bool) -> void: _update_light())
		_update_light()


## Where villagers stand just outside the front door.
func get_door_outside() -> Vector3:
	return global_transform * Vector3(0, 0.0, size.z * 0.5 + 1.6)


## Just inside the front door, on the floor.
func get_door_inside() -> Vector3:
	return global_transform * Vector3(0, FLOOR_Y + 0.05, size.z * 0.5 - 1.3)


func get_floor_y() -> float:
	return global_position.y + FLOOR_Y


func get_door() -> Door:
	if door_body and is_instance_valid(door_body):
		return door_body.get_node_or_null("DoorInteract") as Door
	return null


## Lights are on at night, and all day long in shops while they're open.
func _update_light() -> void:
	if _light == null:
		return
	var shop_open := open_hour >= 0.0 and TimeManager.is_between(open_hour, close_hour)
	_light.visible = (TimeManager.should_lights_be_on() or shop_open) and EventBus.power_on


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

	var w := size.x
	var h := size.y
	var d := size.z
	var t := 0.22
	var door_w := 1.15
	var door_h := 2.15
	var wall := wall_color
	var roof := roof_color
	var trim := trim_color
	if abandoned:
		wall = wall.darkened(0.3).lerp(Color(0.5, 0.5, 0.45), 0.4)
		roof = roof.darkened(0.35)
		trim = trim.darkened(0.25)
	var stone := Color(0.55, 0.54, 0.5)
	var top := FLOOR_Y + h

	var kit := MeshKit.new()
	var shapes: Array = []  # [center, size, basis]

	# Foundation (also the floor you walk on).
	_add_box(kit, shapes, Vector3(0, FLOOR_Y - 0.6, 0), Vector3(w + 0.3, 1.2, d + 0.3), stone)
	kit.box(Vector3(0, FLOOR_Y + 0.01, 0), Vector3(w - 2 * t, 0.02, d - 2 * t), Color(0.6, 0.45, 0.3))
	# Step in front of the door.
	kit.box(Vector3(0, FLOOR_Y - 0.1, d * 0.5 + 0.45), Vector3(1.6, 0.2, 0.6), stone.darkened(0.1))
	# Walls.
	var wy := FLOOR_Y + h * 0.5
	_add_box(kit, shapes, Vector3(0, wy, -d * 0.5 + t * 0.5), Vector3(w, h, t), wall)
	_add_box(kit, shapes, Vector3(-w * 0.5 + t * 0.5, wy, 0), Vector3(t, h, d), wall)
	_add_box(kit, shapes, Vector3(w * 0.5 - t * 0.5, wy, 0), Vector3(t, h, d), wall)
	var side_w := (w - door_w) * 0.5
	var fz := d * 0.5 - t * 0.5
	_add_box(kit, shapes, Vector3(-w * 0.5 + side_w * 0.5, wy, fz), Vector3(side_w, h, t), wall)
	_add_box(kit, shapes, Vector3(w * 0.5 - side_w * 0.5, wy, fz), Vector3(side_w, h, t), wall)
	_add_box(kit, shapes, Vector3(0, FLOOR_Y + door_h + (h - door_h) * 0.5, fz), Vector3(door_w, h - door_h, t), wall)
	# Corner posts & door frame trim.
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			kit.box(Vector3(sx * (w * 0.5 + 0.02), wy, sz * (d * 0.5 + 0.02)), Vector3(0.18, h, 0.18), trim)
		kit.box(Vector3(sx * (door_w * 0.5 + 0.06), FLOOR_Y + door_h * 0.5, d * 0.5 + 0.03), Vector3(0.12, door_h, 0.1), trim)
	kit.box(Vector3(0, FLOOR_Y + door_h + 0.06, d * 0.5 + 0.03), Vector3(door_w + 0.24, 0.12, 0.1), trim)

	# Gable (doubles as the ceiling) and roof slabs.
	var roof_h := d * 0.38
	kit.prism(Vector3(0, top, 0), w, d, roof_h, wall)
	shapes.append([Vector3(0, top + 0.05, 0), Vector3(w, 0.1, d), Basis.IDENTITY])
	var ang := atan2(roof_h, d * 0.5)
	var slope_len := sqrt(d * d * 0.25 + roof_h * roof_h) + 0.5
	var ridge := Vector3(0, top + roof_h, 0)
	for side in [-1.0, 1.0]:
		var nrm := Vector3(0, cos(ang), side * sin(ang))
		var down := Vector3(0, -sin(ang), side * cos(ang))
		var slab_basis := Basis(Vector3.RIGHT, nrm, down)
		var c := ridge + down * (slope_len * 0.5) + nrm * 0.08
		_add_box(kit, shapes, c, Vector3(w + 0.7, 0.16, slope_len), roof, slab_basis)
	if chimney:
		# Starts at the ceiling so it never pokes into the room below.
		kit.box(Vector3(w * 0.25, top + 0.15 + (roof_h + 0.6) * 0.5, -d * 0.18), Vector3(0.6, roof_h + 0.6, 0.6), stone.darkened(0.1))

	# Windows (glow at night unless abandoned).
	var glow := MeshKit.new()
	var win_y := FLOOR_Y + 1.5
	var spots: Array = []
	if side_w > 1.6:
		spots.append([Vector3(-w * 0.5 + side_w * 0.5, win_y, d * 0.5 + 0.02), Vector3(0.9, 0.9, 0.06)])
		spots.append([Vector3(w * 0.5 - side_w * 0.5, win_y, d * 0.5 + 0.02), Vector3(0.9, 0.9, 0.06)])
	spots.append([Vector3(-w * 0.5 - 0.02, win_y, 0), Vector3(0.06, 0.9, 1.0)])
	spots.append([Vector3(w * 0.5 + 0.02, win_y, 0), Vector3(0.06, 0.9, 1.0)])
	spots.append([Vector3(0, win_y, -d * 0.5 - 0.02), Vector3(1.0, 0.9, 0.06)])
	for s in spots:
		var p: Vector3 = s[0]
		var sz: Vector3 = s[1]
		var outward := Vector3(signf(p.x), 0, 0) if sz.x < 0.1 else Vector3(0, 0, signf(p.z))
		var in_plane := Vector3(1, 1, 1) - outward.abs()
		kit.box(p, sz + in_plane * 0.16, trim)
		var pane := p + outward * 0.03
		var pane_size := sz * (in_plane * 0.85 + outward.abs())
		if abandoned:
			kit.box(pane, pane_size, Color(0.1, 0.1, 0.12))
			var plank := Vector3(1.1, 0.14, 0.06) if sz.z < 0.1 else Vector3(0.06, 0.14, 1.1)
			kit.box(pane + outward * 0.05, plank, trim, Basis(outward, 0.5))
		else:
			glow.box(pane, pane_size, Color.WHITE)

	if sign_text != "":
		# Above the door, but always clear of the roof's overhang on low buildings.
		var low := size.y < 3.4
		var sign_y := FLOOR_Y + door_h + (0.25 if low else 0.5)
		kit.box(Vector3(0, sign_y, d * 0.5 + 0.1), Vector3(minf(w - 0.6, sign_text.length() * 0.28 + 0.6), 0.42 if low else 0.55, 0.08), trim.darkened(0.2))
		var label := Label3D.new()
		label.text = sign_text
		label.font_size = 54 if low else 64
		label.pixel_size = 0.005
		label.outline_size = 8
		label.modulate = Color(0.98, 0.94, 0.82)
		label.position = Vector3(0, sign_y, d * 0.5 + 0.16)
		root.add_child(label)

	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = kit.commit()
	root.add_child(mi)
	if not glow.is_empty():
		var gm := glow.commit()
		gm.surface_set_material(0, WINDOW_GLOW)
		var gmi := MeshInstance3D.new()
		gmi.name = "Windows"
		gmi.mesh = gm
		root.add_child(gmi)

	# Collision.
	var body := StaticBody3D.new()
	body.name = "Shell"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	for s in shapes:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = s[1]
		cs.shape = bs
		cs.transform = Transform3D(s[2], s[0])
		body.add_child(cs)
	# Gentle ramp so the player walks up onto the floor without catching.
	var ramp := CollisionShape3D.new()
	var rs := BoxShape3D.new()
	rs.size = Vector3(1.6, 0.1, 1.2)
	ramp.shape = rs
	ramp.transform = Transform3D(Basis(Vector3.RIGHT, 0.17), Vector3(0, FLOOR_Y - 0.12, d * 0.5 + 0.55))
	body.add_child(ramp)

	# Door (hinged on the left side).
	door_body = AnimatableBody3D.new()
	door_body.name = "Door"
	door_body.collision_layer = 1
	door_body.collision_mask = 0
	door_body.sync_to_physics = false
	door_body.position = Vector3(-door_w * 0.5, FLOOR_Y, d * 0.5 - t * 0.5)
	root.add_child(door_body)
	var dk := MeshKit.new()
	var dcol := door_color.darkened(0.35) if abandoned else door_color
	dk.box(Vector3(door_w * 0.5, door_h * 0.5, 0), Vector3(door_w - 0.04, door_h - 0.02, 0.08), dcol)
	dk.box(Vector3(door_w * 0.5, door_h * 0.75, 0.05), Vector3(door_w * 0.6, door_h * 0.3, 0.02), dcol.darkened(0.15))
	dk.box(Vector3(door_w * 0.5, door_h * 0.3, 0.05), Vector3(door_w * 0.6, door_h * 0.3, 0.02), dcol.darkened(0.15))
	dk.box(Vector3(door_w - 0.16, door_h * 0.48, 0.07), Vector3(0.07, 0.07, 0.08), Color(0.85, 0.7, 0.3))
	dk.box(Vector3(door_w - 0.16, door_h * 0.48, -0.07), Vector3(0.07, 0.07, 0.08), Color(0.85, 0.7, 0.3))
	var dmi := MeshInstance3D.new()
	dmi.mesh = dk.commit()
	door_body.add_child(dmi)
	var dcs := CollisionShape3D.new()
	var dbs := BoxShape3D.new()
	dbs.size = Vector3(door_w - 0.04, door_h - 0.02, 0.1)
	dcs.shape = dbs
	dcs.position = Vector3(door_w * 0.5, door_h * 0.5, 0)
	door_body.add_child(dcs)
	var door := Node.new()
	door.name = "DoorInteract"
	door.set_script(DOOR_SCRIPT)
	door.set("locked", door_locked)
	door.set("locked_message", locked_message)
	door.set("key_id", key_id)
	door.set("open_hour", open_hour)
	door.set("close_hour", close_hour)
	door.set("closed_message", closed_message)
	door.set("unlock_secret", unlock_secret)
	door_body.add_child(door)

	if interior_light and not abandoned:
		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.8, 0.55)
		_light.light_energy = 1.4
		_light.omni_range = maxf(w, d) * 0.9
		_light.position = Vector3(0, top - 0.5, 0)
		root.add_child(_light)
	else:
		_light = null


func _add_box(kit: MeshKit, shapes: Array, center: Vector3, box_size: Vector3, col: Color, rot := Basis.IDENTITY) -> void:
	kit.box(center, box_size, col, rot)
	shapes.append([center, box_size, rot])
