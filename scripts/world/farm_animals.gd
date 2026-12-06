class_name FarmAnimals
extends Node3D
## Hollow Farm's animals: a horse, a few sheep and a pig, grazing in the meadow
## south of the barn. Only there if their model files are in assets/models/animals/.
## They amble about, graze, and you can give them a pat (E). Purely for company.

const PASTURE := Vector3(100, 0, 59)   ## middle of the meadow below the barn
const RADIUS := 8.0
const HERD := [
	["horse", "Clover", Vector3(-3, 0, 1)],
	["sheep", "", Vector3(2, 0, -2)],
	["sheep", "", Vector3(4, 0, 1)],
	["sheep", "", Vector3(1, 0, 3)],
	["pig", "Mrs Trotter", Vector3(-5, 0, -5)],
]
const PATS := {
	"horse": ["%s leans her big warm head on your shoulder.", "%s snorts into your hair. Affectionately, probably.", "%s would like an apple. %s would always like an apple."],
	"sheep": ["The sheep looks at you with deep suspicion, then lets you scratch its ear.", "Baaa. (The sheep has said its piece.)", "Very woolly. Surprisingly warm."],
	"pig": ["%s grunts happily and flops over for a belly scratch.", "%s inspects your boots for snacks. There are none. She forgives you.", "%s is the cleanest pig in the valley, and she knows it."],
}

var _terrain: Terrain
var _player: Node3D
var _beasts: Array = []  ## [{body, model, kind, name, target, wait, speed}]


func _ready() -> void:
	name = "FarmAnimals"
	_terrain = get_tree().get_first_node_in_group("terrain") as Terrain
	for h in HERD:
		_add(String(h[0]), String(h[1]), PASTURE + (h[2] as Vector3))


func _add(kind: String, beast_name: String, at: Vector3) -> void:
	if kind == "horse":
		# Clover can be ridden: she's her own thing.
		if not AnimalModel.has_model("horse"):
			return
		var horse := RideableHorse.new()
		horse.name = beast_name
		horse.horse_name = beast_name
		horse.home = at
		add_child(horse)
		at.y = _ground(at)
		horse.global_position = at
		return
	var model := AnimalModel.build(kind)
	if model == null:
		return
	var body := AnimatableBody3D.new()
	body.name = beast_name if beast_name != "" else kind.capitalize()
	body.sync_to_physics = false
	body.collision_layer = 8
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.55 if kind == "horse" else 0.4
	cs.shape = sh
	cs.position.y = sh.radius * (1.8 if kind == "horse" else 1.0)
	body.add_child(cs)
	body.add_child(model)
	var ci := CallbackInteract.new()
	ci.name = "Interact"
	ci.display_name = beast_name if beast_name != "" else "Sheep"
	ci.prompt_fn = func() -> String: return "Give %s a pat" % (beast_name if beast_name != "" else "the sheep")
	ci.use_fn = func(_by: Node) -> void: _pat(kind, beast_name, model)
	body.add_child(ci)
	add_child(body)
	at.y = _ground(at)
	body.global_position = at
	body.rotation.y = randf() * TAU
	_beasts.append({"body": body, "model": model, "kind": kind, "target": at, "wait": randf_range(1.0, 6.0),
		"speed": 0.0, "walk": 1.1 if kind == "horse" else 0.6})


func _pat(kind: String, beast_name: String, model: AnimalModel) -> void:
	var lines: Array = PATS.get(kind, ["It seems pleased."])
	var line := String(lines[randi() % lines.size()])
	EventBus.notify.emit(line.replace("%s", beast_name) if beast_name != "" else line)
	SoundBank.play("pickup", null, -14.0, 0.7)
	model.play_for("Hop" if kind in ["sheep", "pig"] else "Eating", 1.0, 0.1)  # a happy little hop
	model.set_meta("busy_until", Time.get_ticks_msec() + 1300)


func _ground(p: Vector3) -> float:
	return _terrain.sample_height(p.x, p.z) if _terrain else p.y


func _physics_process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if _player and _player.global_position.distance_to(PASTURE) > 90.0:
		return  # nobody's looking: let them be
	for b: Dictionary in _beasts:
		var body := b["body"] as Node3D
		var model := b["model"] as AnimalModel
		var pos := body.global_position
		var to: Vector3 = (b["target"] as Vector3) - pos
		to.y = 0.0
		if to.length() < 0.3:
			b["wait"] = float(b["wait"]) - delta
			b["speed"] = move_toward(float(b["speed"]), 0.0, delta * 2.0)
			if float(b["wait"]) <= 0.0:
				var a := randf() * TAU
				b["target"] = PASTURE + Vector3(cos(a), 0, sin(a)) * randf_range(0.0, RADIUS)
				b["wait"] = randf_range(4.0, 12.0)
			# Mostly grazing while they stand about.
			if float(b["speed"]) < 0.05 and Time.get_ticks_msec() > int(model.get_meta("busy_until", 0)):
				model.play_for("Eating" if fmod(float(b["wait"]), 6.0) > 2.5 else "Idle", 0.8)
			continue
		b["speed"] = move_toward(float(b["speed"]), float(b["walk"]), delta * 1.5)
		var step := to.normalized() * minf(float(b["speed"]) * delta, to.length())
		pos += step
		pos.y = _ground(pos)
		body.global_position = pos
		body.rotation.y = lerp_angle(body.rotation.y, atan2(-step.x, -step.z), 1.0 - exp(-4.0 * delta))
		model.drive(float(b["speed"]), 3.0)
