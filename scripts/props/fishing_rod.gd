extends RigidBody3D
## A collapsible fishing rod. Hold it facing deep water and press F to cast.
## Wait... when something bites, press F again quickly to reel it in.

const FISH_SCENE := preload("res://scenes/props/fish.tscn")
const BOOT_SCENE := preload("res://scenes/props/boot.tscn")
const FISH_NAMES := ["Silver Perch", "Lake Trout", "Grumpy Carp", "Speckled Bream", "Tiny Minnow", "Old Whiskers the Catfish", "Suspiciously Calm Pike"]

enum State { IDLE, WAITING, BITING }

var state := State.IDLE
var _timer := 0.0
var _bobber: MeshInstance3D
var _player: Player
var _cast_pos := Vector3.ZERO
var _t := 0.0
var _baited := false  ## a worm on the hook this cast (from the bag)

@onready var carry: Carryable = $Carryable


func on_use(player: Player) -> void:
	match state:
		State.IDLE:
			_cast(player)
		State.WAITING:
			_reset("You reel in. Nothing on the hook. Patience...")
		State.BITING:
			_catch()


func _cast(player: Player) -> void:
	var terrain := get_tree().get_first_node_in_group("terrain") as Terrain
	var fwd := player.camera_rig.get_flat_basis() * Vector3.FORWARD
	var spot := Vector3.ZERO
	var found := false
	for dist in [3.5, 5.0, 6.5, 8.0]:
		var p: Vector3 = player.global_position + fwd * dist
		if terrain.sample_height(p.x, p.z) < terrain.water_level - 0.4:
			spot = p
			found = true
			break
	var surface := terrain.water_level + 0.03
	var ice := get_tree().get_first_node_in_group("frozen_lake") as FrozenLake
	if ice and ice.frozen:
		if ice.on_ice(player.global_position):
			# Ice fishing: chip a hole right in front of you and drop the line straight down.
			spot = player.global_position + fwd * 1.1
			found = true
			surface = ice.top_y() + 0.02
			EventBus.notify.emit("You chip a little hole in the ice and drop a line through it.")
		elif found and ice.covers(spot):
			EventBus.notify.emit("The lake's frozen solid. Walk out onto the ice and fish through it.")
			return
	if not found:
		EventBus.notify.emit("You need deeper water to fish. Try the end of the dock, or face the lake from the shore.")
		return
	_player = player
	_cast_pos = Vector3(spot.x, surface, spot.z)
	_bobber = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.07
	s.height = 0.14
	s.radial_segments = 8
	s.rings = 4
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.2, 0.15)
	s.material = m
	_bobber.mesh = s
	get_tree().current_scene.add_child(_bobber)
	_bobber.global_position = _cast_pos
	SoundBank.play("whoosh", global_position, -6.0, 1.2)
	SoundBank.play("plip", _cast_pos, -6.0)
	state = State.WAITING
	# Better anglers get bites sooner.
	_timer = randf_range(3.0, 9.0) * (1.0 - 0.12 * (Progress.level("fishing") - 1))
	if Weather.is_raining():
		_timer *= 0.7  # fish bite more in the rain
	_baited = Progress.take_from_bag("bait")
	if _baited:
		_timer *= 0.55
		if Progress.bag_count("bait") == 0:
			EventBus.notify.emit("That was your last worm.")


func _process(delta: float) -> void:
	if state == State.IDLE:
		return
	_t += delta
	if not carry.is_carried() or _player == null or _player.global_position.distance_to(_cast_pos) > 14.0:
		_reset("Your line goes slack.")
		return
	_timer -= delta
	var dip := 0.0
	if state == State.WAITING:
		dip = sin(_t * 2.0) * 0.015
		if _timer <= 0.0:
			state = State.BITING
			_timer = 1.4
			SoundBank.play("plip", _cast_pos, 0.0, 0.8)
			EventBus.notify.emit("Something's biting! Press F!")
	elif state == State.BITING:
		dip = -0.08 + sin(_t * 30.0) * 0.04
		if _timer <= 0.0:
			_reset("It got away...")
			return
	if _bobber:
		_bobber.global_position = _cast_pos + Vector3(0, dip, 0)


func _catch() -> void:
	# Land the catch at the player's feet (slightly behind), not over the water.
	var front := _player.global_position - _player.camera_rig.get_flat_basis() * Vector3.FORWARD * 0.7 + Vector3(0, 0.6, 0)
	var item: RigidBody3D
	Progress.add_xp("fishing", 3)
	if not _baited and randf() < 0.15 - 0.025 * (Progress.level("fishing") - 1):
		item = BOOT_SCENE.instantiate()
		get_tree().current_scene.add_child(item)
		EventBus.notify.emit("You reel in... a soggy old boot. Fashionable, in its way.")
		DiscoveryManager.find_secret("fashion")
	else:
		item = FISH_SCENE.instantiate()
		get_tree().current_scene.add_child(item)
		# Which water? Brindle Cove's bay is the sea; everything else is the lake.
		var terrain := get_tree().get_first_node_in_group("terrain") as Terrain
		var water := "sea" if terrain and terrain.lake_index(_cast_pos.x, _cast_pos.z) == 1 else "lake"
		var fish_name := Progress.pick_fish(water, TimeManager.is_night(), false, _baited)
		var spec: Dictionary = Progress.FISH[fish_name]
		var kg := randf_range(float(spec["kg"][0]), float(spec["kg"][1]))
		var carry := item.get_node("Carryable") as Carryable
		carry.display_name = fish_name
		if spec.has("tint"):
			carry.tint(spec["tint"])
		if spec.get("glow", false):
			for c in item.get_children():
				if c is MeshInstance3D and (c as MeshInstance3D).material_override is StandardMaterial3D:
					var m := (c as MeshInstance3D).material_override as StandardMaterial3D
					m.emission_enabled = true
					m.emission = Color(0.4, 1.0, 0.9)
					m.emission_energy_multiplier = 1.5
		var result := Progress.log_fish(fish_name, kg)
		var extra := "  New to your fish log!" if result == "new" else ("  A new personal best!" if result == "record" else "")
		EventBus.notify.emit("You caught a %s (%.2f kg)!%s" % [fish_name, kg, extra])
		DiscoveryManager.find_secret("angler")
		EventBus.player_deed.emit("fish", {}, _cast_pos)
	item.global_position = front
	SoundBank.play("splash", _cast_pos, -2.0, 1.2)
	_reset("")


func _reset(message: String) -> void:
	if message != "":
		EventBus.notify.emit(message)
	if _bobber and is_instance_valid(_bobber):
		_bobber.queue_free()
	_bobber = null
	state = State.IDLE
