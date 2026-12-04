extends RigidBody3D
## A flat stone for skipping. Throw it low and hard across deep water (hold
## Left Mouse to charge, aim nearly level) and it bounces off the surface.
## Your record is kept in Progress.best_skips.

var skips := 0
var _counting := false
var _terrain: Terrain


func _ready() -> void:
	_terrain = get_tree().get_first_node_in_group("terrain") as Terrain
	var c := get_node("Carryable") as Carryable
	c.picked_up.connect(func(_by: Node) -> void:
		skips = 0
		_counting = false)


func _physics_process(_delta: float) -> void:
	if freeze or _terrain == null:
		return
	var p := global_position
	var v := linear_velocity
	var water := _terrain.water_level
	var h := Vector2(v.x, v.z).length()
	var over_water := _terrain.sample_height(p.x, p.z) < water - 0.3
	if over_water and p.y <= water + 0.06 and p.y > water - 0.4 and v.y < 0.0:
		if h > 4.5 and -v.y < h * 0.9:
			skips += 1
			_counting = true
			linear_velocity = Vector3(v.x * 0.86, absf(v.y) * 0.5 + 1.2, v.z * 0.86)
			global_position = Vector3(p.x, water + 0.07, p.z)
			SoundBank.play("plip", p, -6.0, randf_range(1.1, 1.4))
			return
		elif _counting:
			_finish()
	elif _counting and (p.y < water - 0.4 or (h < 1.0 and not over_water)):
		_finish()


func _finish() -> void:
	_counting = false
	if skips <= 0:
		return
	SoundBank.play("splash", global_position, -10.0, 1.6)
	var record := skips > Progress.best_skips
	if record:
		Progress.best_skips = skips
	var words := ["", "One skip.", "Two skips!", "Three skips!", "Four skips!", "FIVE skips!"]
	var line: String = words[skips] if skips < words.size() else "%d skips! Incredible!" % skips
	EventBus.notify.emit(line + ("  New record!" if record and skips > 1 else ""))
	if skips >= 5:
		DiscoveryManager.find_secret("skipper")
