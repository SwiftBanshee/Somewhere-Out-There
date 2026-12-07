class_name CozySpots
extends Node3D
## Little things to go and do around the valley:
##   - Bramble bushes along the paths: in summer and autumn they're heavy with
##     berries (E to pick a punnet; they fill up again by the next day).
##   - Snow piles in winter: E to roll a snowman, one ball at a time (a carrot
##     from your bag makes a nose). They melt when winter does.
##   - A rope swing on the lake shore: E to grab it, and off you go into the water.
## What's picked and built today is saved in Progress.cozy.

const BUSHES := [Vector2(-30, -46), Vector2(-64, -44), Vector2(-24, -84), Vector2(26, -58), Vector2(46, -80),
	Vector2(76, 58), Vector2(-72, 24), Vector2(12, -32), Vector2(-40, -20)]
## Chanterelle patches under the trees (autumn only).
const MUSHROOMS := [Vector2(32, -66), Vector2(44, -90), Vector2(-58, -82), Vector2(-34, -104), Vector2(64, -54), Vector2(-84, -6), Vector2(6, -100)]
const SNOW_SPOTS :=[Vector2(6, 26), Vector2(86, 28), Vector2(-14, 8)]  ## the square, the farm, outside the store
const SWING := Vector2(-23.5, -70.0)   ## east shore of Whispering Lake; it swings west, out over the water

var _terrain: Terrain
var _bushes: Array = []      ## [body, berries node, index]
var _snowmen: Array = []     ## [body, model root, index]
var _patches: Array = []     ## [body, -, index] (mushrooms)
var _rope: Node3D


func build(world: Node) -> void:
	_terrain = world.get_node("Terrain") as Terrain
	for i in BUSHES.size():
		_make_bush(i, BUSHES[i])
	for i in MUSHROOMS.size():
		_make_patch(i, MUSHROOMS[i])
	for i in SNOW_SPOTS.size():
		_make_snow_spot(i, SNOW_SPOTS[i])
	_make_swing()
	TimeManager.day_changed.connect(func(_d: int) -> void: refresh())
	refresh()
	_find_room.call_deferred()


## Once the world's physics is up: a bush that landed on a bench, a fence or a
## rock shuffles along until it has room of its own.
func _find_room() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	for b in _bushes:
		var body := b[0] as StaticBody3D
		var home := body.global_position
		for k in 16:
			var q := PhysicsShapeQueryParameters3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(1.6, 0.8, 1.6)
			q.shape = box
			q.transform = Transform3D(Basis.IDENTITY, body.global_position + Vector3(0, 0.6, 0))
			q.collision_mask = 1 | 4
			q.exclude = [body.get_rid()]
			var hits := space.intersect_shape(q, 4).filter(func(h: Dictionary) -> bool:
				return not (h["collider"] is Terrain or String((h["collider"] as Node).name) == "TerrainBody"))
			if hits.is_empty():
				break
			var a := k * 2.4
			var p := Vector2(home.x, home.z) + Vector2(cos(a), sin(a)) * (1.5 + k * 0.5)
			body.global_position = _ground(p)


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, _terrain.sample_height(p.x, p.y), p.y)


func _callback(body: Node, display: String, prompt: Callable, use: Callable) -> void:
	var ci := CallbackInteract.new()
	ci.name = "Interact"
	ci.display_name = display
	ci.prompt_fn = prompt
	ci.use_fn = use
	body.add_child(ci)


func _body_at(p: Vector3, size: Vector3, node_name: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.add_to_group("scatter_blocker")  # (no trees or rocks growing through it)
	body.set_meta("blocker_radius", maxf(size.x, size.z) + 0.8)
	add_child(body)
	body.global_position = p
	var cs := CollisionShape3D.new()
	cs.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position.y = size.y * 0.5
	body.add_child(cs)
	return body


## Shown again every morning (berries regrow, the season may have turned).
func refresh() -> void:
	var season := TimeManager.season()
	var picked: Dictionary = Progress.cozy.get("picked", {})
	for b in _bushes:
		var ripe := season in [1, 2] and int(picked.get(str(b[2]), -1)) != TimeManager.day
		(b[1] as Node3D).visible = ripe
	var found: Dictionary = Progress.cozy.get("foraged", {})
	for m in _patches:
		var up := season == 2 and int(found.get(str(m[2]), -1)) != TimeManager.day
		(m[0] as Node3D).visible = up
		(m[0].get_node("CollisionShape3D") as CollisionShape3D).disabled = not up
	var snow := season == 3
	var built: Dictionary = Progress.cozy.get("snowmen", {})
	for s in _snowmen:
		(s[0] as Node3D).visible = snow
		(s[0].get_node("CollisionShape3D") as CollisionShape3D).disabled = not snow
		_show_snowman(s, int(built.get(str(s[2]), 0)) if snow else 0)


# --- Brambles ---------------------------------------------------------------------------

func _make_bush(i: int, p: Vector2) -> void:
	var body := _body_at(_ground(p), Vector3(1.4, 0.9, 1.4), "Bramble%d" % i)
	var rng := RandomNumberGenerator.new()
	rng.seed = 400 + i
	var kit := MeshKit.new()
	kit.blob(Vector3(0, 0.45, 0), Vector3(0.75, 0.5, 0.7), Color(0.26, 0.42, 0.2), rng, 0.2, true)
	kit.blob(Vector3(0.35, 0.35, 0.2), Vector3(0.45, 0.4, 0.45), Color(0.3, 0.46, 0.22), rng, 0.2)
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit()
	body.add_child(mi)
	var berries := Node3D.new()
	berries.name = "Berries"
	body.add_child(berries)
	var bk := MeshKit.new()
	for k in 34:
		# On the outside of the leaves (an ellipsoid round the main blob), upper half mostly.
		var a := rng.randf() * TAU
		var up := rng.randf_range(-0.25, 0.95)
		var dir := Vector3(cos(a) * sqrt(1.0 - up * up), up, sin(a) * sqrt(1.0 - up * up))
		var pos := Vector3(0, 0.45, 0) + dir * Vector3(0.78, 0.53, 0.73)
		bk.blob(pos, Vector3(0.065, 0.065, 0.065), Color(0.36, 0.12, 0.42) if k % 3 else Color(0.66, 0.1, 0.16), rng, 0.0)
	var bmi := MeshInstance3D.new()
	bmi.mesh = bk.commit()
	berries.add_child(bmi)
	_bushes.append([body, berries, i])
	_callback(body, "Bramble Bush", func() -> String:
		return "Pick berries" if berries.visible else "",
		func(_by: Node) -> void: _pick(i, berries))


func _pick(i: int, berries: Node3D) -> void:
	if not berries.visible:
		return
	if Progress.bag_full():
		EventBus.notify.emit("Your bag's full. The berries will keep till you've room.")
		return
	var picked: Dictionary = Progress.cozy.get("picked", {})
	picked[str(i)] = TimeManager.day
	Progress.cozy["picked"] = picked
	berries.visible = false
	Progress.add_to_bag("berries")
	Progress.add_xp("foraging", 2)
	SoundBank.play("pickup", null, -6.0, 1.2)
	EventBus.notify.emit(["You pick a punnet of berries. Your fingers are purple now. That's the deal.",
		"A handful for the punnet, one for you. Then another for you.",
		"Brambles: two for the basket, one scratch for your trouble."][randi() % 3])
	DiscoveryManager.find_secret("bramble_picker")


# --- Mushrooms --------------------------------------------------------------------------

func _make_patch(i: int, p: Vector2) -> void:
	var body := _body_at(_ground(p), Vector3(1.0, 0.25, 1.0), "Mushrooms%d" % i)
	var rng := RandomNumberGenerator.new()
	rng.seed = 700 + i
	var kit := MeshKit.new()
	for k in 7:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.0, 0.42)
		var at := Vector3(cos(a) * d, 0, sin(a) * d)
		var s := rng.randf_range(0.9, 1.5)
		kit.cylinder(at, 0.025 * s, 0.03 * s, 0.12 * s, 6, Color(0.95, 0.85, 0.62))
		kit.blob(at + Vector3(0, 0.12 * s, 0), Vector3(0.075, 0.035, 0.075) * s, Color(0.96, 0.62, 0.16), rng, 0.08)
	for k in 6:  # a few fallen leaves
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.15, 0.55)
		kit.blob(Vector3(cos(a) * d, 0.01, sin(a) * d), Vector3(0.07, 0.008, 0.045), [Color(0.78, 0.38, 0.14), Color(0.86, 0.6, 0.2), Color(0.6, 0.3, 0.14)][k % 3], rng, 0.05)
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit()
	body.add_child(mi)
	_patches.append([body, null, i])
	_callback(body, "Chanterelles", func() -> String:
		return "Gather the mushrooms" if body.visible else "",
		func(_by: Node) -> void: _forage(i, body))


func _forage(i: int, body: Node3D) -> void:
	if not body.visible:
		return
	if Progress.bag_full():
		EventBus.notify.emit("Your bag's full. The mushrooms aren't going anywhere. Probably.")
		return
	var found: Dictionary = Progress.cozy.get("foraged", {})
	found[str(i)] = TimeManager.day
	Progress.cozy["foraged"] = found
	body.visible = false
	(body.get_node("CollisionShape3D") as CollisionShape3D).disabled = true
	Progress.add_to_bag("mushrooms")
	Progress.add_xp("foraging", 2)
	SoundBank.play("pickup", null, -6.0, 0.9)
	EventBus.notify.emit(["Golden chanterelles, smelling faintly of apricots. Into the basket.",
		"A little cluster of chanterelles, tucked under the leaves. Good eye.",
		"You twist the mushrooms free and leave the smallest ones to grow."][randi() % 3])
	DiscoveryManager.find_secret("mushroom_hunter")


# --- Snowmen ----------------------------------------------------------------------------

func _make_snow_spot(i: int, p: Vector2) -> void:
	var body := _body_at(_ground(p), Vector3(1.2, 1.9, 1.2), "SnowPile%d" % i)
	var root := Node3D.new()
	root.name = "Snowman"
	body.add_child(root)
	var entry := [body, root, i]
	_snowmen.append(entry)
	_callback(body, "Snow", func() -> String:
		var stage := int((Progress.cozy.get("snowmen", {}) as Dictionary).get(str(i), 0))
		return ["Roll a big snowball", "Roll the middle", "Add a head", "Give it a face", ""][mini(stage, 4)] if body.visible else "",
		func(_by: Node) -> void: _build_snowman(entry))


func _build_snowman(entry: Array) -> void:
	var built: Dictionary = Progress.cozy.get("snowmen", {})
	var stage := int(built.get(str(entry[2]), 0)) + 1
	if stage > 4:
		return
	var line := ""
	match stage:
		1: line = "You roll a ball of snow until it's too heavy to push. That's the bottom sorted."
		2: line = "Another ball, smaller, heaved on top. Your gloves are soaked."
		3: line = "A head. It's a bit lopsided. It has character."
		4:
			if Progress.take_from_bag("carrot"):
				line = "Two stones for eyes, a carrot for a nose, a stick smile. Hello, you."
				entry[1].set_meta("carrot", true)
			else:
				line = "Two stones for eyes, a stone for a nose, a stick smile. (A carrot would've been nicer.)"
			DiscoveryManager.find_secret("snowman")
	built[str(entry[2])] = stage
	Progress.cozy["snowmen"] = built
	SoundBank.play("step_gravel", (entry[0] as Node3D).global_position, -6.0, 0.7)
	EventBus.notify.emit(line)
	_show_snowman(entry, stage)


func _show_snowman(entry: Array, stage: int) -> void:
	var root := entry[1] as Node3D
	for c in root.get_children():
		c.queue_free()
	if stage <= 0:
		return
	# Smooth, round snowballs (soft-shaded spheres, not the craggy blobs rocks use).
	var snow := StandardMaterial3D.new()
	snow.albedo_color = Color(0.95, 0.97, 1.0)
	snow.roughness = 0.95
	var balls := [[0.38, 0.0], [0.28, 0.66], [0.2, 1.16]]
	for k in mini(stage, 3):
		var r: float = balls[k][0]
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 1.9
		sm.radial_segments = 20
		sm.rings = 10
		sm.material = snow
		var ball := MeshInstance3D.new()
		ball.mesh = sm
		ball.position.y = float(balls[k][1]) + r * 0.95
		root.add_child(ball)
	if stage >= 4:
		# The face looks south, down the road people walk in on.
		var kit := MeshKit.new()
		var face_y := 1.16 + 0.19
		for sx in [-0.07, 0.07]:
			kit.box(Vector3(sx, face_y + 0.05, 0.18), Vector3(0.04, 0.04, 0.03), Color(0.12, 0.12, 0.13))
		if root.has_meta("carrot"):
			kit.cylinder(Vector3(0, face_y, 0.19), 0.03, 0.0, 0.16, 6, Color(0.95, 0.5, 0.12), Basis(Vector3.RIGHT, PI * 0.5))
		else:
			kit.box(Vector3(0, face_y, 0.2), Vector3(0.04, 0.04, 0.04), Color(0.4, 0.4, 0.42))
		for k in 5:  # a stick smile
			kit.box(Vector3(-0.08 + k * 0.04, face_y - 0.075 + absf(k - 2) * 0.012, 0.17), Vector3(0.025, 0.025, 0.02), Color(0.2, 0.15, 0.1))
		for sx in [-1.0, 1.0]:  # twig arms
			kit.cylinder(Vector3(sx * 0.26, 0.95, 0), 0.015, 0.01, 0.45, 4, Color(0.35, 0.24, 0.15), Basis(Vector3.BACK, sx * 1.1))
		var mi := MeshInstance3D.new()
		mi.mesh = kit.commit()
		root.add_child(mi)


# --- The rope swing ---------------------------------------------------------------------

func _make_swing() -> void:
	var base := _ground(SWING)
	var tree := _body_at(base + Vector3(1.2, 0, 0), Vector3(0.5, 4.5, 0.5), "SwingTree")
	var kit := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	kit.cylinder(Vector3(0, -0.5, 0), 0.28, 0.2, 5.2, 7, Color(0.38, 0.27, 0.18))
	kit.cylinder(Vector3(0, 3.6, 0), 0.12, 0.08, 2.6, 6, Color(0.38, 0.27, 0.18), Basis(Vector3.BACK, PI * 0.5 - 0.15))  # the branch, out over the water
	kit.blob(Vector3(-0.4, 5.0, 0), Vector3(2.0, 1.4, 1.8), Color(0.3, 0.48, 0.26), rng, 0.2)
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit()
	tree.add_child(mi)
	# The rope hangs from the end of the branch; it swings out when you use it.
	_rope = Node3D.new()
	_rope.name = "Rope"
	tree.add_child(_rope)
	_rope.position = Vector3(-2.2, 3.85, 0)
	var rk := MeshKit.new()
	rk.cylinder(Vector3(0, -2.6, 0), 0.025, 0.025, 2.6, 5, Color(0.72, 0.62, 0.42))
	rk.box(Vector3(0, -2.65, 0), Vector3(0.12, 0.12, 0.12), Color(0.6, 0.5, 0.34))  # a knot to hold
	var rmi := MeshInstance3D.new()
	rmi.mesh = rk.commit()
	_rope.add_child(rmi)
	var grab := StaticBody3D.new()
	grab.name = "RopeGrab"
	_rope.add_child(grab)
	grab.position = Vector3(0, -2.4, 0)
	grab.collision_layer = 8  # (the interaction ray sees layer 8, but you don't collide with it - so you can fly past)
	grab.collision_mask = 0
	var gcs := CollisionShape3D.new()
	var gbox := BoxShape3D.new()
	gbox.size = Vector3(0.5, 1.0, 0.5)
	gcs.shape = gbox
	grab.add_child(gcs)
	_callback(grab, "Rope Swing", func() -> String: return "Swing out over the lake", func(by: Node) -> void: _swing(by))


func _swing(by: Node) -> void:
	var p := by as Player
	if p == null or p.bike or p.state != Player.State.NORMAL:
		return
	if p.interactor.is_carrying():
		p.interactor.drop()
	var out := Vector3(-1, 0, 0)  # west, over the water
	p.launch(out * 8.5 + Vector3(0, 6.5, 0))
	SoundBank.play("whoosh", p.global_position, -4.0, 0.8)
	EventBus.notify.emit("WHEEEEE-")
	DiscoveryManager.find_secret("rope_swing")
	var tw := create_tween()
	tw.tween_property(_rope, "rotation:z", -0.9, 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_property(_rope, "rotation:z", 0.5, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_rope, "rotation:z", -0.2, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_rope, "rotation:z", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
