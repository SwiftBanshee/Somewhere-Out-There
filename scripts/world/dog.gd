class_name Dog
extends AnimatableBody3D
## Biscuit, Otis and Hattie's dog. Normally pootles around their garden.
## During the "Lost Dog" event he's somewhere out in the wilds: find him,
## press E, and he follows you. Bring him near Otis or Hattie to finish.

enum State { HOME, LOST, FOLLOW }

@export var home_spot := Vector3.ZERO
@export var speed := 1.6
@export var run_speed := 5.5

var state := State.HOME
var _target := Vector3.ZERO
var _wait := 0.0
var _time := 0.0
var _terrain: Terrain
var _player: Player
var _wander_center := Vector3.ZERO
var _model: AnimalModel  ## the imported dog body, when its file is there

@onready var visual: Node3D = $Visual
@onready var tail: Node3D = $Visual/Tail
@onready var talk: Interactable = $Pet


func _ready() -> void:
	add_to_group("dog")
	_terrain = get_tree().get_first_node_in_group("terrain") as Terrain
	if home_spot == Vector3.ZERO:
		home_spot = global_position
	_wander_center = home_spot
	_target = global_position
	talk.interacted.connect(_on_pet)
	_model = AnimalModel.build("dog")
	if _model:
		for c in visual.get_children():
			if c is Node3D:
				(c as Node3D).visible = false
		_model.name = "Model"
		visual.add_child(_model)


func get_lost(where: Vector3) -> void:
	state = State.LOST
	_wander_center = where
	global_position = where
	_target = where


func go_home() -> void:
	state = State.HOME
	_wander_center = home_spot


func _on_pet(by: Node) -> void:
	_player = by as Player
	match state:
		State.LOST:
			state = State.FOLLOW
			EventBus.notify.emit("Biscuit's tail goes wild. He's decided you're his new best friend. Take him home to Otis and Hattie!")
			SoundBank.play("boing", global_position, -10.0, 2.2)
		State.FOLLOW:
			EventBus.notify.emit("Biscuit gives your hand a lick. Keep going, he's right behind you.")
		State.HOME:
			EventBus.notify.emit(["Biscuit rolls over for belly rubs.", "Biscuit sniffs your shoes with great interest.", "Good boy. Very good boy."][randi() % 3])


func _physics_process(delta: float) -> void:
	_time += delta
	var pos := global_position
	var moving := 0.0
	if state == State.FOLLOW and _player:
		var to := _player.global_position - pos
		to.y = 0.0
		if to.length() > 2.2:
			_target = _player.global_position - to.normalized() * 1.6
			moving = run_speed if to.length() > 6.0 else speed * 2.0
		_check_reunion()
	else:
		_wait -= delta
		if _wait <= 0.0:
			var a := randf() * TAU
			_target = _wander_center + Vector3(cos(a), 0, sin(a)) * randf_range(0.5, 5.0)
			_wait = randf_range(2.0, 6.0)
		moving = speed
	var flat := _target - pos
	flat.y = 0.0
	if moving > 0.0 and flat.length() > 0.3:
		var step := flat.normalized() * minf(moving * delta, flat.length())
		pos += step
		rotation.y = lerp_angle(rotation.y, atan2(-step.x, -step.z), 1.0 - exp(-10.0 * delta))
		tail.rotation.y = sin(_time * 18.0) * 0.6
	else:
		tail.rotation.y = sin(_time * (14.0 if state == State.FOLLOW else 4.0)) * 0.4
	if _terrain:
		pos.y = _terrain.sample_height(pos.x, pos.z)
	global_position = pos
	if _model:
		_model.drive(moving if (moving > 0.0 and flat.length() > 0.3) else 0.0, 3.0)
		visual.position.y = 0.0
	else:
		visual.position.y = absf(sin(_time * 12.0)) * 0.05 if flat.length() > 0.3 else 0.0


func _check_reunion() -> void:
	for n in get_tree().get_nodes_in_group("npc"):
		var npc := n as NPC
		if (npc.profile.id == "otis" or npc.profile.id == "hattie") and npc.visible and npc.global_position.distance_to(global_position) < 6.0:
			go_home()
			npc.say("BISCUIT! Oh, you clever, clever thing. Thank you!", 5.0)
			EventBus.notify.emit("%s scoops Biscuit up in a big hug. \"Thank you! We were worried sick!\"" % npc.profile.npc_name)
			for m in get_tree().get_nodes_in_group("npc"):
				if (m as NPC).profile.id in ["otis", "hattie"]:
					(m as NPC).change_affinity(0.3)
			EventBus.player_deed.emit("dog", {}, global_position)
			DiscoveryManager.find_secret("good_boy")
			var ev := get_tree().get_first_node_in_group("town_events") as TownEvents
			if ev:
				ev.resolve("lost_dog")
			return
