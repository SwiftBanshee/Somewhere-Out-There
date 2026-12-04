extends Node3D
## The stone circle on Lookout Hill. Between midnight and 4 AM the stones
## glow and hum. Touch the centre stone then...

const STONE_TEXT := "The carvings glow faintly. As you trace them, they almost make sense:\n\nWE CAME DOWN WHERE THE HILL MEETS THE SKY.\nWE WAIT. WE LISTEN.\nWHEN THE LIGHT RETURNS, SO WILL THEY.\n\nThe hum stops the moment you take your hand away."

@export var glow_from := 0.0
@export var glow_to := 4.0

@onready var center_interact: Interactable = $CenterStone/Interactable
@onready var hum: AudioStreamPlayer3D = $Hum

var _glow_mat: StandardMaterial3D
var _glowing := false


func _ready() -> void:
	_glow_mat = StandardMaterial3D.new()
	_glow_mat.albedo_color = Color(0.5, 0.52, 0.55)
	_glow_mat.roughness = 0.9
	_glow_mat.emission_enabled = true
	_glow_mat.emission = Color(0.4, 1.0, 0.9)
	_glow_mat.emission_energy_multiplier = 0.0
	for c in get_children():
		var m := c.get_node_or_null("Mesh") as MeshInstance3D
		if m:
			m.material_override = _glow_mat
	hum.stream = SoundBank.get_stream("hum")
	center_interact.interacted.connect(_on_touch)


func _process(delta: float) -> void:
	if _beam:
		_beam.visible = TimeManager.is_night()
	var should := TimeManager.is_between(glow_from, glow_to)
	var target := 0.35 + sin(Time.get_ticks_msec() * 0.002) * 0.15 if should else 0.0
	_glow_mat.emission_energy_multiplier = move_toward(_glow_mat.emission_energy_multiplier, target, delta * 2.0)
	if should != _glowing:
		_glowing = should
		if should:
			hum.play()
		else:
			hum.stop()


func _on_touch(_by: Node) -> void:
	if Finale.ready_now():
		var f := get_tree().get_first_node_in_group("finale")
		if f:
			f.call("begin")
			return
	if _glowing:
		EventBus.show_reading.emit("The Centre Stone", STONE_TEXT)
		DiscoveryManager.find_secret("stones_listen")
	elif _beacon_on:
		EventBus.notify.emit("The fragment sits snugly in the stone, warm and humming.")
	else:
		EventBus.notify.emit("The stone is cold. Spirals are carved into it, around a small, oddly-shaped hollow. Someone left fresh flowers here.")


# --- The beacon (bring the Strange Fragment here while the stones glow) ---

const BEACON_TEXT := "The fragment slides into the hollow as if it was cut for it.\n\nThe hum rises into a single clear note. A column of light pours straight up out of the stone, into the night, further than you can see.\n\nFar, far above, something answers with one slow flash.\n\nThen everything is quiet again, except for the light. It looks like it's waiting."

var _beacon_on := false
var _beam: MeshInstance3D


func can_receive(_item: Carryable) -> bool:
	return _glowing and not _beacon_on


func on_item_used(_by: Node, item: Carryable, receiver: ItemReceiver) -> void:
	_light(item, receiver)
	SoundBank.play("bell", global_position, 0.0, 1.6)
	EventBus.show_reading.emit("The Centre Stone", BEACON_TEXT)
	DiscoveryManager.find_secret("beacon")
	var sky := get_tree().get_first_node_in_group("sky_light")
	if sky:
		sky.summon()


## Loading a save where the beacon was already lit: put it back, quietly.
func restore_beacon() -> void:
	if _beacon_on:
		return
	for b in get_tree().get_nodes_in_group("items"):
		var c := Interactable.find_on(b) as Carryable
		if c and c.item_id == "fragment":
			var receiver: ItemReceiver = null
			for n in $CenterStone.get_children():
				if n is ItemReceiver:
					receiver = n
			_light(c, receiver)
			return


func _light(item: Carryable, receiver: ItemReceiver) -> void:
	_beacon_on = true
	if receiver:
		receiver.enabled = false
	var body := item.get_rigid_body()
	if item.carrier is Player:
		(item.carrier as Player).interactor.drop()
	item.enabled = false
	body.freeze = true
	body.collision_layer = 0
	body.global_position = $CenterStone.global_position + Vector3(0, 1.05, 0)
	body.rotation = Vector3.ZERO
	_beam = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.5
	cyl.bottom_radius = 0.3
	cyl.height = 300.0
	cyl.radial_segments = 10
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.5, 1.0, 0.95, 0.45)
	cyl.material = m
	_beam.mesh = cyl
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	_beam.position = Vector3(0, 151.0, 0)
