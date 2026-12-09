class_name NPC
extends CharacterBody3D
## A villager's BODY: looks, walking, doors, sitting, speech bubbles,
## memory of the player and reactions. Decisions live in NPCBrain;
## routes and shared knowledge live in NPCManager.
##
## To add a villager: create an NPCProfile (.tres in data/npcs/), instance
## scenes/npc/npc.tscn in the world and drag the profile into `profile`.

signal arrived

const FAR_DISTANCE := 55.0      ## Beyond this, simplified movement (no physics/animation).
const HIDE_DISTANCE := 150.0
const NPC_LAYER := 32           ## Physics layer 6 "NPCs".
## How every villager reacts to common gifts (a profile's gift_reactions overrides these).
const DEFAULT_GIFTS := {
	"apple": ["Ooh, an apple! Thank you, that's very kind.", 0.08, true],
	"baked_apple": ["A baked apple! Still warm! You spoil me.", 0.15, true],
	"fish": ["A... raw fish. Er. Thank you. I think.", 0.03, true],
	"cooked_fish": ["Supper! Oh, that smells wonderful. Thank you!", 0.15, true],
	"carrot": ["A carrot! Fresh from Hollow Farm, I'd bet. Thank you!", 0.06, true],
	"bread": ["Ooh, a nice crusty loaf. Thank you!", 0.08, true],
	"pumpkin": ["A whole pumpkin! Grown it yourself? Look at the size of it!", 0.1, true],
	"carrot_soup": ["Homemade soup? Oh, that's warmed me right through just looking at it.", 0.18, true],
	"apple_crumble": ["Crumble! With proper lumpy bits! You're spoiling me.", 0.2, true],
	"fish_supper": ["A fish supper! Like the old days. Thank you, really.", 0.22, true],
	"pumpkin_pie": ["A whole pumpkin pie?! I may weep. I may also eat it all tonight.", 0.25, true],
	"strawberries": ["Strawberries! Proper ones, still warm from the sun. Thank you!", 0.1, true],
	"potato": ["A potato. Honest, solid, dependable. Like you. Thank you!", 0.04, true],
	"leek": ["A leek in the middle of winter! You must have a green thumb. Thank you.", 0.08, true],
	"strawberry_tart": ["A strawberry tart?! It's like summer on a plate. You're too kind.", 0.2, true],
	"leek_potato_soup": ["Leek and potato soup! My gran made this. You've made my whole week.", 0.2, true],
	"cherries": ["Cherries! I'll try not to eat them all at once. I will fail.", 0.1, true],
	"pear": ["A ripe pear! Lovely and juicy. Thank you.", 0.07, true],
	"plum": ["A plum! Perfectly ripe, too. Thank you!", 0.07, true],
	"orchard_jam": ["Homemade jam! From your own trees? That's going on everything.", 0.2, true],
	"boot": ["A wet boot. For me? You shouldn't have. Really, you shouldn't have.", -0.02, true],
}

@export var profile: NPCProfile

var brain: NPCBrain
var manager: NPCManager
var visual: CharacterVisual
var model: CharacterModel = null         ## the animated body (null = code-built body)
var bubble: Label3D
var rod: Node3D
var props: Dictionary = {}              ## Things they can hold: "rod", "bucket", "bag".
var active := true                      ## Inactive villagers are hidden and frozen (e.g. the Visitor by day).
var lying := false                      ## In bed.
var dancing := false

var current_building: Building = null   ## Which building they're inside (null = outdoors).
var hidden_indoors := false
var seat: Seat = null
var talk_partner: Node3D = null         ## Player or NPC they've stopped to talk to.
var holding_pose := false               ## Arms forward (fishing rod etc).

## What this villager remembers about the player.
var memory := {"met": false, "talks": 0, "hits": 0, "gifts": 0, "last_chat_day": -1, "tip_i": 0, "rumor_i": 0}
var player_affinity := 0.0              ## -1 .. 1

var _steps: Array = []
var _step_i := 0
var _wait := 0.0
var _last_pos := Vector3.ZERO
var _stuck_t := 0.0
var _yield_t := 0.0     ## How long we've been letting someone past (head-on in a doorway).
var _yielding := false
## How many times anyone had to "hop" past something they were stuck on (for tests).
static var hops := 0
var _bubble_t := 0.0
var _mutter_t := 30.0
var _marker: Label3D        ## "!" over their head when they have something for you
var _marker_t := 0.0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _terrain: Terrain
var _player: Player
var _shape: CollisionShape3D


func _ready() -> void:
	add_to_group("npc")
	collision_layer = NPC_LAYER
	collision_mask = 1 | 4
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.4
	_shape = $CollisionShape3D
	_build_body()
	brain = NPCBrain.new()
	brain.name = "Brain"
	add_child(brain)
	_terrain = get_tree().get_first_node_in_group("terrain") as Terrain
	_last_pos = global_position
	_mutter_t = randf_range(15.0, 60.0)
	EventBus.physics_impact.connect(_on_physics_impact)


func setup(m: NPCManager) -> void:
	manager = m
	SoundBank.warm_voice(profile)
	brain.setup(self)


# --- Look -----------------------------------------------------------------

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m


func _part(parent: Node3D, part_name: String, mesh: Mesh, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = part_name
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi


func _sphere(r: float, h: float, mat: Material, seg := 10) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = h
	s.radial_segments = seg
	s.rings = maxi(seg / 2, 2)
	s.material = mat
	return s


func _capsule(r: float, h: float, mat: Material) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 8
	c.rings = 3
	c.material = mat
	return c


func _build_body() -> void:
	var p := profile if profile else NPCProfile.new()
	var skin := _mat(p.skin_color)
	var shirt := _mat(p.shirt_color)
	var pants := _mat(p.pants_color)
	var hair := _mat(p.hair_color)
	var dark := _mat(Color(0.08, 0.08, 0.09))
	var boots := _mat(p.pants_color.darkened(0.5))

	visual = CharacterVisual.new()
	visual.name = "Visual"
	var rig := Node3D.new()
	rig.name = "Rig"
	visual.add_child(rig)
	_part(rig, "Torso", _capsule(0.3 * p.build, 0.88, shirt), Vector3(0, 1.08, 0))
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 1.68, 0)
	rig.add_child(head)
	_part(head, "HeadMesh", _sphere(0.22, 0.44, skin, 12), Vector3.ZERO)
	_part(head, "EyeL", _sphere(0.035, 0.07, dark, 6), Vector3(-0.08, 0.03, -0.195))
	_part(head, "EyeR", _sphere(0.035, 0.07, dark, 6), Vector3(0.08, 0.03, -0.195))
	_part(head, "Nose", _sphere(0.045, 0.09, skin, 6), Vector3(0, -0.03, -0.215))
	match p.hair_style:
		"hair":
			_part(head, "Hair", _sphere(0.235, 0.36, hair, 10), Vector3(0, 0.08, 0.03))
		"bun":
			_part(head, "Hair", _sphere(0.235, 0.36, hair, 10), Vector3(0, 0.08, 0.03))
			_part(head, "Bun", _sphere(0.1, 0.2, hair, 8), Vector3(0, 0.25, 0.12))
		"hat":
			var hat := CylinderMesh.new()
			hat.top_radius = 0.17
			hat.bottom_radius = 0.235
			hat.height = 0.22
			hat.radial_segments = 10
			hat.material = _mat(p.hat_color)
			_part(head, "Hat", hat, Vector3(0, 0.14, 0))
			var brim := CylinderMesh.new()
			brim.top_radius = 0.34
			brim.bottom_radius = 0.34
			brim.height = 0.03
			brim.radial_segments = 12
			brim.material = _mat(p.hat_color.darkened(0.15))
			_part(head, "Brim", brim, Vector3(0, 0.05, 0))
		"cap":
			_part(head, "Cap", _sphere(0.235, 0.3, _mat(p.hat_color), 10), Vector3(0, 0.1, 0.0))
			var visor := BoxMesh.new()
			visor.size = Vector3(0.26, 0.03, 0.16)
			visor.material = _mat(p.hat_color.darkened(0.2))
			_part(head, "Visor", visor, Vector3(0, 0.08, -0.25))
	if p.beard:
		_part(head, "Beard", _sphere(0.16, 0.22, hair, 8), Vector3(0, -0.12, -0.1))
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "ArmL" if side < 0 else "ArmR"
		arm.position = Vector3(side * 0.37 * p.build, 1.4, 0)
		rig.add_child(arm)
		_part(arm, "Mesh", _capsule(0.08, 0.62, shirt), Vector3(0, -0.27, 0))
		_part(arm, "Hand", _sphere(0.075, 0.15, skin, 6), Vector3(0, -0.58, 0))
		var leg := Node3D.new()
		leg.name = "LegL" if side < 0 else "LegR"
		leg.position = Vector3(side * 0.14, 0.78, 0)
		rig.add_child(leg)
		_part(leg, "Mesh", _capsule(0.1, 0.78, pants), Vector3(0, -0.36, 0))
		var boot := BoxMesh.new()
		boot.size = Vector3(0.17, 0.11, 0.28)
		boot.material = boots
		_part(leg, "Boot", boot, Vector3(0, -0.73, -0.04))
	# Fishing rod (hidden until needed), held in the right hand.
	var rod_mesh := CylinderMesh.new()
	rod_mesh.top_radius = 0.012
	rod_mesh.bottom_radius = 0.025
	rod_mesh.height = 2.2
	rod_mesh.radial_segments = 5
	rod_mesh.material = _mat(Color(0.35, 0.22, 0.12))
	rod = _part(rig.get_node("ArmR") as Node3D, "Rod", rod_mesh, Vector3(0, -1.6, -0.1))
	rod.visible = false
	props["rod"] = rod
	var pail := CylinderMesh.new()
	pail.top_radius = 0.16
	pail.bottom_radius = 0.12
	pail.height = 0.28
	pail.radial_segments = 8
	pail.material = _mat(Color(0.25, 0.27, 0.3))
	props["bucket"] = _part(rig.get_node("ArmR") as Node3D, "Bucket", pail, Vector3(0, -0.75, 0))
	var bag := BoxMesh.new()
	bag.size = Vector3(0.16, 0.2, 0.1)
	bag.material = _mat(Color(0.85, 0.78, 0.6))
	props["bag"] = _part(rig.get_node("ArmL") as Node3D, "Bag", bag, Vector3(0, -0.7, 0))
	for k in props:
		(props[k] as Node3D).visible = false
	visual.scale = Vector3(1.0, p.height, 1.0)
	add_child(visual)
	_attach_model(p)

	bubble = Label3D.new()
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.font_size = 40
	bubble.outline_size = 10
	bubble.pixel_size = 0.005
	bubble.position = Vector3(0, 2.25 * p.height, 0)
	bubble.modulate = Color(1, 0.98, 0.9)
	bubble.width = 420.0
	bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble.visible = false
	add_child(bubble)
	_marker = Label3D.new()
	_marker.text = "!"
	_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_marker.font_size = 96
	_marker.outline_size = 18
	_marker.pixel_size = 0.005
	_marker.modulate = Color(1.0, 0.82, 0.3)
	_marker.position = Vector3(0, 2.5 * p.height, 0)
	_marker.no_depth_test = true
	_marker.visible = false
	add_child(_marker)


## Swap the code-built body for an animated one from the same family as the
## player's (the old rig stays, hidden, for head-look and props). Hats, caps,
## buns and beards move onto the new head; held props move into its hands.
func _attach_model(p: NPCProfile) -> void:
	var body_id := CharacterModel.resolve(p.model)
	if body_id == "":
		return
	var m := CharacterModel.new()
	m.name = "CharacterModel"
	visual.add_child(m)
	if not m.setup(body_id):
		m.queue_free()
		return
	model = m
	var width := lerpf(1.0, p.build, 0.5)
	# visual is stretched (1, height, 1); stretch x/z to match so the body stays in proportion.
	(m.get_node("Model") as Node3D).scale *= Vector3(p.height * width, 1.0, p.height * width)
	m.set_skin_color(p.skin_color)
	m.set_part_color("Shirt", p.shirt_color)
	m.set_part_color("Pants", p.pants_color)
	m.set_part_color("Hair", p.hair_color)
	var rig := visual.get_node("Rig") as Node3D
	var head := rig.get_node("Head") as Node3D
	var s := m.head_radius / 0.22
	var holder := Node3D.new()
	holder.name = "HatHolder"
	m.head_anchor.add_child(holder)
	holder.scale = Vector3.ONE * s
	holder.position.y = m.head_radius * 0.15
	# Some bodies come with a hat of their own (Gerald's, Dot's, Silas's tricorn...):
	# wear that one, in their colours, rather than balancing a second hat on top.
	if p.hair_style == "bun":
		holder.position.y = m.head_half_height - 0.25 * s  # bun centred on the top of the hair, half sunk in
	var own_hat := m.own_hat_surfaces()
	if not own_hat.is_empty() and p.hair_style in ["bun", "hair", "bald"]:
		# Someone who doesn't wear a hat, on a body that came with one: take it off.
		m.hide_surfaces(own_hat)
		own_hat = []
	if not own_hat.is_empty():
		holder.visible = false
		if p.hair_style in ["hat", "cap"]:
			var k := 0
			for surf in own_hat:
				if String(surf).begins_with("Hat"):  # (not the pirate's "Black": that's his boots too)
					m.set_part_color(String(surf), p.hat_color.lightened(0.22 * k))  # a lighter band
					k += 1
	var face := Node3D.new()  # beards stay put whatever the hat does
	face.name = "FaceHolder"
	m.head_anchor.add_child(face)
	face.scale = holder.scale
	face.position.y = m.head_radius * 0.15
	for part in ["Hat", "Brim", "Cap", "Visor", "Bun", "Beard"]:
		var n := head.get_node_or_null(part) as Node3D
		if n:
			n.reparent(face if part == "Beard" else holder, false)
	if p.hair_style == "bald":
		m.set_part_color("Hair", p.skin_color)
	var right := m.hand_anchor("R")
	var left := m.hand_anchor("L")
	rod.reparent(right, false)
	rod.transform = Transform3D(Basis(Vector3.RIGHT, -0.95), Basis(Vector3.RIGHT, -0.95) * Vector3(0, 0.75, 0))
	(props["bucket"] as Node3D).reparent(right, false)
	(props["bucket"] as Node3D).position = Vector3(0, -0.2, 0)
	(props["bag"] as Node3D).reparent(left, false)
	(props["bag"] as Node3D).position = Vector3(0, -0.15, 0)
	rig.visible = false


# --- Speech ----------------------------------------------------------------

func say(text: String, seconds := 3.5) -> void:
	bubble.text = text
	bubble.visible = true
	_bubble_t = seconds
	# Babble it out loud too (only heard nearby): about one syllable per few letters.
	_babble_text = text
	_babble_i = 0
	_babble_left = clampi(text.length() / 4, 2, 12)
	_babble_wait = 0.0


var _babble_text := ""
var _speak_t := 0.0  ## > 0 while they're talking (they gesture)


## They just said a syllable: keep the hands moving for a moment.
func speak_pulse() -> void:
	_speak_t = 0.45


var _babble_i := 0
var _babble_left := 0
var _babble_wait := 0.0


func _update_babble(delta: float, dist_p: float) -> void:
	if _babble_left <= 0:
		return
	if dist_p > 22.0 or not bubble.visible:
		_babble_left = 0
		return
	_babble_wait -= delta
	if _babble_wait > 0.0:
		return
	_babble_wait = randf_range(0.85, 1.2) / profile.voice_speed
	_babble_i = mini(_babble_i + 4, _babble_text.length() - 1)
	SoundBank.babble(_babble_text, _babble_i, profile, global_position + Vector3(0, 1.6, 0), -6.0)
	speak_pulse()
	_babble_left -= 1


func display_label() -> String:
	return profile.npc_name if memory["met"] else profile.title


# --- Movement --------------------------------------------------------------

func start_steps(steps: Array) -> void:
	_steps = steps
	_step_i = 0
	_wait = 0.0
	_stuck_t = 0.0
	if _steps.is_empty():
		arrived.emit.call_deferred()


func stop_travel() -> void:
	_steps = []
	_step_i = 0


func is_traveling() -> bool:
	return _step_i < _steps.size()


func place_at(pos: Vector3, building: Building) -> void:
	stop_travel()
	current_building = building
	global_position = pos + Vector3(0, 0.05, 0)
	velocity = Vector3.ZERO
	_last_pos = global_position


var _tick_pos := Vector3.ZERO


func _physics_process(delta: float) -> void:
	if global_position.distance_to(_tick_pos) > 1.0:
		reset_physics_interpolation()  # placed somewhere (sat down, went indoors...): no slide
	_tick_pos = global_position
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
	var dist_p := global_position.distance_to(_player.global_position) if _player else 999.0
	var far := dist_p > FAR_DISTANCE or TimeManager.effective_speed() > 3.0

	if _bubble_t > 0.0:
		_bubble_t -= delta
		if _bubble_t <= 0.0:
			bubble.visible = false
		_update_babble(delta, dist_p)
	if hidden_indoors or not active or lying:
		return

	if talk_partner and is_instance_valid(talk_partner):
		var to := talk_partner.global_position - global_position
		visual.face_direction(to, 8.0, delta)
		if seat == null and not far:
			_idle_physics(delta)
	elif is_traveling():
		_process_travel(delta, far)
	elif seat == null and not far:
		_idle_physics(delta)

	var moved := global_position - _last_pos
	moved.y = 0.0
	var hv := moved.length() / maxf(delta, 0.0001)
	_last_pos = global_position
	visual.visible = dist_p < HIDE_DISTANCE
	if dist_p < 70.0 and not lying:
		# Glance at the player when they come close (or at a chat partner).
		if talk_partner and is_instance_valid(talk_partner):
			visual.look_target = talk_partner.global_position + Vector3(0, 1.5, 0)
		elif dist_p < 5.0 and _player:
			visual.look_target = _player.global_position + Vector3(0, 1.5, 0)
		else:
			visual.look_target = Vector3.INF
		visual.animate_state(minf(hv, 6.0), 4.0, true, seat != null, false, holding_pose, delta)
		if model:
			_speak_t -= delta
			model.pose_tweaks.gesture = move_toward(model.pose_tweaks.gesture, 0.85 if _speak_t > 0.0 and not lying else 0.0, delta * 2.5)
			model.pose_tweaks.gesture_t += delta
			model.update(minf(hv, 6.0), true, seat != null, false, holding_pose, false, visual.head.rotation.y, visual.head.rotation.x, delta)
			model.position.y = lerpf(model.position.y, 0.26 if seat else 0.0, 1.0 - exp(-10.0 * delta))
			if dancing and not model.busy_with_oneshot():
				model.play_once("Victory", randf_range(0.8, 1.1))
		if dancing:
			visual.rig.position.y = absf(sin(Time.get_ticks_msec() * 0.008)) * 0.15
			visual.rotation.y += delta * (0.6 if model else 1.5)
	if model:
		model.anim.active = dist_p < 70.0 or lying

	if dist_p < 14.0 and _bubble_t <= 0.0 and talk_partner == null:
		_mutter_t -= delta
		if _mutter_t <= 0.0:
			_mutter_t = randf_range(25.0, 70.0)
			_ambient_line(dist_p)
	_marker_t -= delta
	if _marker_t <= 0.0:
		_marker_t = 1.5
		_marker.visible = dist_p < 40.0 and talk_partner == null and not brain.is_asleep() and Story.has_news_for(self)


## Something to say out loud when the player is around: call out to them if
## they're close (or ask for help), otherwise mutter to themselves.
func _ambient_line(dist_p: float) -> void:
	var text := ""
	if dist_p < 7.0 and memory["met"] and not brain.is_asleep():
		if Story.has_news_for(self):
			text = DialogueBank.line(self, "ask")
			if text == "":
				text = "Oh - have you got a minute?"
		elif randf() < 0.6:
			text = DialogueBank.line(self, "bark")
	if text == "" and not profile.mutters.is_empty():
		text = profile.mutters[randi() % profile.mutters.size()]
	if text != "":
		say(text)


func _idle_physics(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	if not is_on_floor():
		velocity.y -= _gravity * delta
	move_and_slide()


func _process_travel(delta: float, far: bool) -> void:
	if _wait > 0.0:
		_wait -= delta * maxf(1.0, TimeManager.effective_speed())
		return
	var s: Dictionary = _steps[_step_i]
	match String(s["type"]):
		"walk":
			if _walk_to(s["pos"], delta, far):
				_step_i += 1
		"door_open":
			var door := s["door"] as Door
			if door and not door.is_open:
				door.set_open(true, self)
				_wait = 0.5
			_step_i += 1
		"door_close":
			var door := s["door"] as Door
			if door and door.is_open and not _someone_near(door.get_body().global_position, 2.2):
				door.set_open(false, self)  # (never in someone's face: they'd be shut in or out)
			_step_i += 1
		"inside":
			current_building = s["building"]
			_step_i += 1
		"say":
			say(s["text"])
			_step_i += 1
		"pause":
			_wait = s["seconds"]
			_step_i += 1
		_:
			_step_i += 1
	if not is_traveling():
		arrived.emit()


## Moves towards `target`. Returns true once there.
func _walk_to(target: Vector3, delta: float, far: bool) -> bool:
	var speed := profile.walk_speed * clampf(TimeManager.effective_speed(), 1.0, 40.0)
	var flat := Vector3(target.x - global_position.x, 0, target.z - global_position.z)
	var dist := flat.length()
	if dist < 0.3:
		return true
	var dir := flat / dist
	visual.face_direction(dir, 10.0, delta)
	if far:
		var step := minf(speed * delta, dist)
		var p := global_position + dir * step
		if current_building:
			p.y = current_building.get_floor_y() + 0.02
		elif _terrain:
			var ground := _terrain.sample_height(p.x, p.z)
			p.y = lerpf(ground, target.y, clampf(1.0 - (dist - step) / 3.0, 0.0, 1.0))
		global_position = p
		velocity = Vector3.ZERO
		return dist - step < 0.3
	dir = _avoid(dir, delta)
	if _yielding:
		speed *= 0.3  # "after you": shuffle aside and let them through
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if not is_on_floor():
		velocity.y -= _gravity * delta
	var before := global_position
	move_and_slide()
	_push_bodies()
	if _yielding:
		pass  # standing aside on purpose isn't being stuck
	elif (global_position - before).length() < speed * delta * 0.25:
		_stuck_t += delta
	else:
		_stuck_t = maxf(_stuck_t - delta, 0.0)
	if _stuck_t > 2.0:
		# Fallback: hop past whatever we're stuck on.
		_stuck_t = 0.0
		hops += 1
		global_position = target + Vector3(0, 0.1, 0)
		return true
	return false


func _push_bodies() -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var b := c.get_collider() as RigidBody3D
		if b == null:
			continue
		var dir := -c.get_normal()
		dir.y = 0.0
		if dir.length_squared() > 0.01:
			b.apply_central_impulse(dir.normalized() * minf(b.mass * 0.5, 3.0) * 0.1)


# --- Sitting & hiding ------------------------------------------------------

func sit_on(s: Seat) -> void:
	if s.occupant != null:
		return
	seat = s
	s.on_sat(self)
	_shape.disabled = true
	var t := s.get_sit_transform()
	var fwd := t.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	global_position = t.origin - Vector3(0, 0.74, 0) - fwd * 0.08
	visual.set_facing(fwd)


func stand_up() -> void:
	if seat == null:
		return
	var t := seat.get_sit_transform()
	var fwd := t.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	seat.on_stood(self)
	seat = null
	global_position = t.origin + fwd * 0.8 - Vector3(0, 0.35, 0)
	_shape.disabled = false


## Show one held prop ("rod", "bucket", "bag") or none ("").
func show_prop(prop_name: String) -> void:
	for k in props:
		(props[k] as Node3D).visible = (k == prop_name)
	holding_pose = prop_name == "rod"


## Lie down in a bed (on our back, head on the pillow).
func lie_on(bed: Bed) -> void:
	var b := bed.get_body()
	bed.set_meta("sleeper", self)
	lying = true
	_marker.visible = false
	if model:
		model.update(0.0, true, false, false, false, false, 0.0, 0.0, 0.016)  # lie still
	_shape.disabled = true
	stop_travel()
	var bx := b.global_basis.x.normalized()
	var bz := b.global_basis.z.normalized()
	global_position = b.global_position + bz * 0.95 + Vector3(0, 0.8, 0)
	visual.global_basis = Basis(-bx, -bz, Vector3.DOWN)
	visual.scale = Vector3(1.0, profile.height, 1.0)
	bubble.position = Vector3(0, 0.9, 0)


func get_up() -> void:
	if not lying:
		return
	lying = false
	for bed in get_tree().get_nodes_in_group("bed"):
		if bed.has_meta("sleeper") and bed.get_meta("sleeper") == self:
			bed.remove_meta("sleeper")
			global_position = (bed as Bed).get_body().global_position + (bed as Bed).get_body().global_basis.x * 0.95 + Vector3(0, 0.1, 0)
	visual.rotation = Vector3(0, visual.rotation.y, 0)
	visual.basis = Basis(Vector3.UP, visual.rotation.y)
	visual.scale = Vector3(1.0, profile.height, 1.0)
	bubble.position = Vector3(0, 2.25 * profile.height, 0)
	_shape.disabled = false


## Turn the villager on or off entirely (used for special visitors).
func set_active(on: bool) -> void:
	active = on
	visible = on
	_shape.disabled = not on
	if not on:
		stop_travel()
		bubble.visible = false


## Is the player or another (walking, visible) villager within `dist` of `pos`?
func _someone_near(pos: Vector3, dist: float) -> bool:
	if _player and _player.global_position.distance_to(pos) < 2.5:
		return true
	for o in (manager.npcs if manager else []):
		var other := o as NPC
		if other != self and other.visible and not other.hidden_indoors and other.global_position.distance_to(pos) < dist:
			return true
	return false


func player_nearby(dist: float) -> bool:
	return _player != null and _player.global_position.distance_to(global_position) < dist


## Gently steer around other villagers and the player. Two people meeting
## head-on both keep to their right (so they pass instead of mirroring each
## other), and in a tight spot one of them waits a moment to let the other by.
func _avoid(dir: Vector3, delta := 0.0) -> Vector3:
	var push := Vector3.ZERO
	var right := Vector3(-dir.z, 0, dir.x)
	var head_on := false
	var give_way := false
	var others: Array = manager.npcs if manager else []
	for o in others:
		if o == self or not (o as NPC).visible:
			continue
		var other := o as NPC
		var away: Vector3 = global_position - other.global_position
		away.y = 0.0
		var d := away.length()
		if d < 1.3 and d > 0.01:
			push += away / d * (1.3 - d)
		# Someone just ahead, walking towards us?
		if d < 2.2 and d > 0.01 and (-away / d).dot(dir) > 0.75:
			var their_v := Vector3(other.velocity.x, 0, other.velocity.z)
			if their_v.dot(dir) < -0.3:
				head_on = true
				# The lower id goes first; the other gives way (unless they're already waiting).
				if get_instance_id() > other.get_instance_id() and not other._yielding:
					give_way = true
	_yielding = give_way and _yield_t < 3.0
	_yield_t = _yield_t + delta if give_way else 0.0
	if _yielding:
		return (right * 0.8 - dir * 0.2).normalized()  # step to our right, a touch back
	if head_on:
		push += right * 0.5  # keep right while passing
	if _player:
		var away_p := global_position - _player.global_position
		away_p.y = 0.0
		var dp := away_p.length()
		if dp < 1.5 and dp > 0.01:
			push += away_p / dp * (1.5 - dp) * 1.5
	if push.length_squared() < 0.0001:
		return dir
	# Sidestep: mostly sideways, so we still make progress.
	var side := right
	if side.dot(push) < -0.05:
		side = -side
	return (dir + side * push.length() * 1.6 + push * 0.6).normalized()


func hide_indoors() -> void:
	hidden_indoors = true
	visible = false
	_shape.disabled = true
	bubble.visible = false


func unhide() -> void:
	if not hidden_indoors:
		return
	hidden_indoors = false
	visible = true
	_shape.disabled = false
	if current_building:
		global_position = current_building.get_door_inside()
	_last_pos = global_position


## Someone poured a bucket of water over us.
func get_soaked() -> void:
	DiscoveryManager.find_secret("soaked")
	EventBus.player_deed.emit("soaked", {"target": profile.npc_name, "victim": self}, global_position)
	if model and seat == null:
		model.play_once("RecieveHit", 1.0)
	if profile.id == "toby":
		say("Ahh. Refreshing, actually. Saves me a bath.", 4.0)
		change_affinity(0.02)
	else:
		say(["Hey! I'm SOAKED!", "Was that really necessary?!", "My good clothes!"][randi() % 3], 3.5)
		change_affinity(-0.06)
	if _player:
		visual.set_facing(_player.global_position - global_position)


# --- Talking with the player ------------------------------------------------

func can_talk() -> bool:
	return active and not hidden_indoors and visible and not lying


func begin_talk(p: Node3D) -> void:
	talk_partner = p
	bubble.visible = false


func end_talk() -> void:
	talk_partner = null
	var today := TimeManager.day
	if memory["last_chat_day"] != today:
		memory["last_chat_day"] = today
		change_affinity(0.05)


func change_affinity(delta: float) -> void:
	player_affinity = clampf(player_affinity + delta, -1.0, 1.0)
	Bonds.check(self)


static func relationship_label(value: float, met: bool) -> String:
	if not met:
		return "Stranger"
	if value < -0.3:
		return "Not a fan"
	if value < 0.15:
		return "Acquaintance"
	if value < 0.4:
		return "Friendly"
	if value < 0.7:
		return "Friend"
	return "Good friend"


# --- Gifts -------------------------------------------------------------------

func accepts_gift(item: Carryable) -> bool:
	return can_talk() and accepts_item(item.item_id, item.display_name)


## Would they take this (by id and name - e.g. something still in your bag)?
func accepts_item(item_id: String, item_name: String) -> bool:
	if item_id == "parcel":  # only the parcel with their name on it
		return Story.parcel_for(profile.id, item_name, DialogueBank.first_name(self))
	return DEFAULT_GIFTS.has(item_id) or profile.gift_reactions.has(item_id) or Story.wants(profile.id, item_id)


## Returns what they said. `in_talk`: handed over in a conversation (the window shows the reply).
func receive_gift(item: Carryable, in_talk := false) -> String:
	var reaction: Array = profile.gift_reactions.get(item.item_id, DEFAULT_GIFTS.get(item.item_id, ["Oh! Thank you.", 0.05, true]))
	var text: String = reaction[0]
	var story_line := Story.deliver(profile.id) if item.item_id == "parcel" else Story.on_give(profile.id, item.item_id)  # post, a favour or an odd job
	if story_line != "":
		text = story_line
		memory["favours"] = int(memory.get("favours", 0)) + 1
	var change: float = reaction[1] if reaction.size() > 1 else 0.05
	var consume: bool = reaction[2] if reaction.size() > 2 else true
	if story_line == "" and item.item_id != "gnome" and change > 0.0:
		# Presents: the first each day counts fully (double on their birthday), then less.
		var weight := Bonds.gift_weight(self)
		var thanks := Bonds.birthday_thanks(self) if weight >= 2.0 else ""
		if thanks != "":
			text = thanks
			change = maxf(change, 0.1)
		elif weight <= 0.0:
			var no: String = ["You've spoiled me enough for one day! Keep it for tomorrow.", "Oh, I couldn't! Not another one today. Save it.", "Any more and I'll have to start a shop. Tomorrow, perhaps?"][randi() % 3]
			if not in_talk:
				say(no, 4.0)
			return no
		change *= weight
	memory["met"] = true
	memory["gifts"] += 1
	change_affinity(change)
	if not in_talk:
		say(text, 5.0)
	if model and (change >= 0.1 or story_line != "") and seat == null:
		model.play_once("Victory", 1.1)  # a little cheer
	if not in_talk:
		EventBus.notify.emit("%s: \"%s\"" % [profile.npc_name, text])
	DiscoveryManager.find_secret("generous")
	EventBus.player_deed.emit("gnome" if item.item_id == "gnome" else "gift", {"target": profile.npc_name, "victim": self}, global_position)
	if reaction.size() > 3:
		DiscoveryManager.find_secret(String(reaction[3]))
	if item.item_id == "gnome":
		# The gnome goes home... for now.
		var body := item.get_rigid_body()
		if item.carrier is Player:
			(item.carrier as Player).interactor.drop()
		var home := manager.get_building(profile.home_building) if manager else null
		if home:
			body.global_position = home.get_door_outside() + home.global_basis.x * 2.0 + Vector3(0, 0.5, 0)
	elif consume:
		item.consume()
	return text


# --- Reactions ---------------------------------------------------------------

func _on_physics_impact(pos: Vector3, strength: float, source: Node) -> void:
	if hidden_indoors or strength < 3.5:
		return
	var d := pos.distance_to(global_position + Vector3(0, 1.0, 0))
	if d > 3.0:
		return
	var by_player := false
	if source and source.has_meta("thrown_at"):
		by_player = Time.get_ticks_msec() - int(source.get_meta("thrown_at")) < 5000
	if d < 1.3:
		if model and not lying and seat == null:
			model.play_once("RecieveHit", 1.2)
		if by_player:
			memory["hits"] += 1
			change_affinity(-0.15)
			DiscoveryManager.find_secret("rude")
			EventBus.player_deed.emit("hit", {"target": profile.npc_name, "victim": self}, global_position)
			say(["OW! Hey!", "Was that really necessary?!", "Right in the ear!", "I'm telling everyone about this."][randi() % 4], 3.0)
			if _player:
				visual.set_facing(_player.global_position - global_position)
		else:
			say("Ow!", 2.0)
	elif strength > 6.0 and _bubble_t <= 0.0:
		say(["Whoa!", "Careful!", "Eek!"][randi() % 3], 2.0)
