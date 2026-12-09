class_name Cutscene
extends CanvasLayer
## Little in-engine cutscenes: black bars top and bottom, a caption, a camera of
## its own, the HUD put away and the player's controls locked. Any of [Space],
## [E] or [Esc] skips. Used for the arrival on a new game (play_arrival), and
## reusable for others: build a timeline function and hand it to run().

signal finished

var _top: ColorRect
var _bottom: ColorRect
var _black: ColorRect
var _caption: Label
var _hint: Label
var _letter: Label
var _cam: Camera3D
var _hidden: Array = []
var _running := false
var _skip := false
var _t := 0.0
var _said := ""


func _ready() -> void:
	add_to_group("cutscene")
	layer = 13
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.theme = UITheme.get_theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_top = _bar(root, true)
	_bottom = _bar(root, false)
	_caption = UITheme.make_label("", 24)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_caption)
	_caption.anchor_left = 0.1
	_caption.anchor_right = 0.9
	_caption.anchor_top = 1.0
	_caption.anchor_bottom = 1.0
	_caption.offset_top = -100
	_caption.offset_bottom = -20
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.modulate.a = 0.0
	_caption.add_theme_color_override("font_color", Color(0.97, 0.95, 0.9))
	_caption.add_theme_color_override("font_outline_color", Color.BLACK)
	_caption.add_theme_constant_override("outline_size", 6)
	_hint = UITheme.make_label("[Space] skip", 14)
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	root.add_child(_hint)
	_hint.anchor_left = 1.0
	_hint.anchor_right = 1.0
	_hint.offset_left = -150
	_hint.offset_right = -20
	_hint.offset_top = 22
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_black)
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.modulate.a = 0.0
	_letter = UITheme.make_label("", 26)
	_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_letter.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_letter)
	_letter.anchor_left = 0.2
	_letter.anchor_right = 0.8
	_letter.anchor_top = 0.0
	_letter.anchor_bottom = 1.0
	_letter.add_theme_color_override("font_color", Color(1.0, 0.94, 0.82))
	_letter.modulate.a = 0.0
	visible = false
	var a: Dictionary = DevTools.args
	if not (a.has("storytest") or a.has("selftest") or a.has("noscenes")):  # (tests play them by hand)
		Story.project_funded.connect(func(id: String) -> void: queue("project:" + id))
		Story.chapter_scenes = true  # chapter endings come here instead of a HUD title
		Story.chapter_done.connect(func(id: String) -> void: queue("chapter:" + id))


func _exit_tree() -> void:
	Story.chapter_scenes = false


# --- Story moments, queued: each plays once you're free (board shut, not talking) -----

var _queue: Array = []
var _calm := 0.0


## "project:<id>", "chapter:<quest id>" or "dot".
func queue(moment: String) -> void:
	if not _queue.has(moment):
		_queue.append(moment)


func _process(delta: float) -> void:
	if _running or _queue.is_empty():
		return
	if get_tree().paused or EventBus.input_locked:
		_calm = 0.0
		return
	_calm += delta
	if _calm > 0.7:
		play_moment(String(_queue.pop_front()))


func play_moment(moment: String) -> void:
	var p := moment.split(":")
	match p[0]:
		"project": play_reveal(p[1])
		"chapter": play_chapter(p[1])
		"dot": play_dot_returns()
		"fair": play_fair()


# --- The fair results -------------------------------------------------------------------

var fair_text := ""


## The judges at the fair table at 4 PM, and how your entry did.
func play_fair() -> void:
	if _running:
		return
	var text := fair_text if fair_text != "" else "%s results: Hattie won Best Marrow. Again." % Story.fair_name()
	fair_text = ""
	await _orbit(Vector3(-4.5, 0, 25.0), 7.5, 3.2, INF, "%s: the results" % Story.fair_name(), text, 9.0, 0.08)


## Where to look, how far out and how high, for each project.
func _reveal_spot(id: String) -> Array:
	var world := get_tree().current_scene
	var at := Vector3.INF
	var r := 13.0
	var h := 5.0
	match id:
		"farm_repair":
			var n := world.get_node_or_null("Locations/HollowFarm/Farmhouse") as Node3D
			if n:
				at = n.global_position
		"farm_fields": at = Vector3(110.0, 0, 43.5); r = 11.0; h = 6.0
		"produce_stall": at = Vector3(7.5, 0, 22.0); r = 8.0; h = 3.0
		"square": at = Vector3(0, 0, 15.0); r = 12.0; h = 4.5
		"post_office":
			var n := world.get_node_or_null("Locations/Fernhollow/PostOffice") as Node3D
			if n:
				at = n.global_position
			r = 11.0
		"museum":
			var ex := world.get_node_or_null("Extras") as FernhollowExtras
			if ex and ex.museum:
				at = ex.museum.global_position
			r = 15.0
		"lighthouse": at = Vector3(318, 0, -14); r = 24.0; h = 17.0
	return [at, r, h]


## Fade in on a slow arc round the place the project changed, with its "done" line.
func play_reveal(id: String) -> void:
	if _running:
		return
	var spot := _reveal_spot(id)
	if spot[0] == Vector3.INF or not Story.defs.get("projects", {}).has(id):
		return
	var spec := Story.project_spec(id)
	await _orbit(spot[0], spot[1], spot[2], INF, String(spec["name"]), String(spec["done"]), 7.0)


## A slow arc round `at` (ground height added), title then line as captions.
## a0 = INF: start from the side the player is on.
func _orbit(at: Vector3, r: float, h: float, a0: float, title: String, line: String, length: float, sweep := 0.09) -> void:
	var world := get_tree().current_scene
	var terrain := world.get_node("Terrain") as Terrain
	var player := world.get_node("Player") as Node3D
	at.y = terrain.sample_height(at.x, at.z) + 1.2
	if a0 == INF:
		var away := Vector2(player.global_position.x - at.x, player.global_position.z - at.z)
		a0 = atan2(away.x, away.y) - 0.35 if away.length() > 1.0 else 0.6
	_claim()  # (before the fade, so nothing else starts)
	await _fade(1.0, 0.35)
	_begin()
	await get_tree().process_frame
	_fade(0.0, 0.5)
	SoundBank.play("chime", null, -10.0, 0.9)
	var split := minf(2.6, length * 0.35)
	await run(length, func(t: float) -> void:
		var a := a0 + t * sweep
		var c := at + Vector3(sin(a), 0, cos(a)) * (r - t * 0.25)
		c.y = maxf(at.y + h - t * 0.15, terrain.sample_height(c.x, c.z) + 1.5)
		_look(c, at)
		say(title if t < split or line == "" else line))
	await _fade(1.0, 0.35)
	await _end()
	await _fade(0.0, 0.5)


# --- Chapter endings ------------------------------------------------------------------

## Where each chapter ends up: [centre, radius, height, start angle].
const CHAPTER_SHOTS := {
	"arrival": [Vector3(92, 0, 34), 34.0, 17.0, 0.9],         # Hollow Farm: yours now
	"decline": [Vector3(0, 0, 15), 30.0, 13.0, 0.4],          # the square, still standing
	"lights": [Vector3(-86, 0, 40), 16.0, 6.0, 1.2],          # Lookout Hill, the stones
	"signs_of_life": [Vector3(0, 0, 10), 48.0, 24.0, 3.6],    # the whole town from above
	"return_address": [Vector3(-86, 0, 40), 26.0, 10.0, 4.4], # the hill again: they'll be back
}


func play_chapter(id: String) -> void:
	if _running or not CHAPTER_SHOTS.has(id):
		return
	var q := Story.spec(id)
	var s: Array = CHAPTER_SHOTS[id]
	var title := "Chapter %d complete: %s" % [int(q.get("chapter", 0)), String(q.get("title", ""))]
	await _orbit(s[0], s[1], s[2], s[3], title, String(q.get("done", "")), 9.0, 0.07)


# --- Dot comes home ---------------------------------------------------------------------

func play_dot_returns() -> void:
	if _running:
		return
	var world := get_tree().current_scene
	var route := world.get_node_or_null("RouteZero") as RouteZero
	if route == null or route.depot == null:
		return
	route.sync(false)  # (make sure she's moved in: boards down, door unlocked)
	await get_tree().process_frame
	var door := route.depot.get_door_outside()
	if route.dot and route.dot.active:
		route.dot.place_at(door + Vector3(-1.2, 0, 0.8), null)  # out front, cap in hand
	var at := door
	await _orbit(Vector3(at.x - 1.0, 0, at.z), 9.0, 2.2, -PI * 0.5 - 0.5, "Route 0 Depot",
		"The lights are on in the old bus depot. Someone's hung a driver's cap by the door.", 7.5, 0.1)


# --- Route 0's first run with Dot at the wheel ------------------------------------

## The bus pulls out of the Fernhollow stop with you aboard; `arrive` runs on the
## black (it moves you to the other stop). Only the first time: after that it's a fade.
func play_first_ride(bus: Node3D, arrive: Callable) -> void:
	if _running or bus == null:
		arrive.call()
		return
	var world := get_tree().current_scene
	var terrain := world.get_node("Terrain") as Terrain
	var player := world.get_node("Player") as Node3D
	var park := bus.global_position
	_claim()
	await _fade(1.0, 0.35)
	player.visible = false  # (aboard)
	_begin()
	var g := func(x: float, z: float, up: float) -> Vector3: return Vector3(x, terrain.sample_height(x, z) + up, z)
	_fade(0.0, 0.5)
	var doors := {}  # (a dictionary: lambdas can't reassign the locals they capture)
	await run(9.0, func(t: float) -> void:
		var k := clampf((t - 3.2) / 5.8, 0.0, 1.0)
		bus.global_position = park + Vector3(0, 0, -k * k * 38.0)
		bus.global_position.y = terrain.sample_height(bus.global_position.x, bus.global_position.z)
		var at := bus.global_position + Vector3(0, 1.6, 0)
		if t < 3.2:
			_look(g.call(11.5, 86.5, 1.7), at + Vector3(0, 0, 0.5))
			say("Dot pulls the lever. The doors fold shut with a happy sigh.")
			if t > 1.4 and not doors.has("shut"):
				doors["shut"] = true
				SoundBank.play("whoosh", bus.global_position, -10.0, 0.5)
				SoundBank.play("bell", bus.global_position, -12.0, 0.8)
		else:
			_look(g.call(10.5 + k * 1.5, 92.0 - k * 4.0, 2.4 + k * 2.0), at)
			say("\"Route 0, all stops! First proper run in years. Hold tight, passenger!\""))
	await _fade(1.0, 0.4)
	bus.global_position = park
	player.visible = true
	arrive.call()
	await _end()
	await _fade(0.0, 0.6)


func _bar(root: Control, top: bool) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color.BLACK
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(r)
	r.anchor_right = 1.0
	r.anchor_top = 0.0 if top else 1.0
	r.anchor_bottom = 0.0 if top else 1.0
	r.offset_top = 0.0 if top else -0.0
	r.offset_bottom = 0.0
	return r


func is_running() -> bool:
	return _running


func _unhandled_input(event: InputEvent) -> void:
	if _running and (event.is_action_pressed("jump") or event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel")):
		_skip = true
		get_viewport().set_input_as_handled()


# --- Building blocks ----------------------------------------------------------------

func _claim() -> void:
	_running = true
	_skip = false
	EventBus.input_locked = true


func _begin() -> void:
	if not _running:
		_claim()
	visible = true
	EventBus.input_locked = true
	var world := get_tree().current_scene
	for c in world.get_children():
		if c is CanvasLayer and c != self and (c as CanvasLayer).visible:
			_hidden.append(c)
			(c as CanvasLayer).visible = false
	_cam = Camera3D.new()
	_cam.name = "CutsceneCamera"
	_cam.far = 1500.0
	_cam.fov = 60.0
	world.add_child(_cam)
	_cam.make_current()
	var bars := create_tween().set_parallel()
	bars.tween_property(_top, "offset_bottom", 90.0, 0.6)
	bars.tween_property(_bottom, "offset_top", -90.0, 0.6)


func _end() -> void:
	var bars := create_tween().set_parallel()
	bars.tween_property(_top, "offset_bottom", 0.0, 0.5)
	bars.tween_property(_bottom, "offset_top", 0.0, 0.5)
	_caption.modulate.a = 0.0
	_said = ""
	for c in _hidden:
		if is_instance_valid(c):
			(c as CanvasLayer).visible = true
	_hidden.clear()
	var player := get_tree().get_first_node_in_group("player") as Player
	if player:
		player.camera_rig.snap_to_target()
		player.camera_rig.camera.make_current()
	if _cam:
		_cam.queue_free()
		_cam = null
	EventBus.input_locked = false
	_running = false
	await bars.finished
	visible = false
	finished.emit()


func _fade(to: float, secs: float) -> void:
	var tw := create_tween()
	tw.tween_property(_black, "modulate:a", to, secs)
	await tw.finished


func say(text: String) -> void:
	if text == _said:
		return  # (called every frame by timelines: only act on a change)
	_said = text
	var tw := create_tween()
	if _caption.modulate.a > 0.01:
		tw.tween_property(_caption, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func() -> void: _caption.text = text)
	if text != "":
		tw.tween_property(_caption, "modulate:a", 1.0, 0.5)


## Run a timeline: `step.call(t)` every frame for `length` seconds (it moves the
## camera and whatever else). Skipping jumps straight to the end.
func run(length: float, step: Callable) -> void:
	_t = 0.0
	step.call(0.0)
	var regions := get_tree().current_scene.get_node_or_null("Regions") as RegionStreamer
	if regions:
		regions.update_now()  # wake wherever the camera has just gone
	while _t < length and not _skip:
		step.call(_t)
		await get_tree().process_frame
		_t += get_process_delta_time()
	step.call(length)


func _look(from: Vector3, at: Vector3) -> void:
	_cam.global_position = from
	if from.distance_to(at) > 0.01:
		_cam.look_at(at)


# --- The arrival ---------------------------------------------------------------------

const STOP := Vector3(8.0, 0, 90.5)          ## where the bus pulls up (door side faces the shelter)
## (Starts where the valley opens out: further back the road runs through a dark gorge.)
const ARRIVE_ROAD := [Vector2(2, 134), Vector2(3, 120), Vector2(7.5, 100), Vector2(8.0, 90.5)]
## Pulls out from the stop and drives straight on up the road towards town - no turning
## round (every U-turn on this narrow road looked wrong). Road centres from --areamap.
const LEAVE_ROAD := [Vector2(8.0, 90.5), Vector2(7.6, 86), Vector2(6.8, 80), Vector2(5.2, 70), Vector2(3.2, 60),
	Vector2(2, 50), Vector2(1, 40), Vector2(0.5, 25)]


## A new game: R.'s letter, the bus up the valley road, stepping off at the stop.
func play_arrival() -> void:
	if _running:
		return
	var world := get_tree().current_scene
	var player := world.get_node("Player") as Player
	var terrain := world.get_node("Terrain") as Terrain
	var regions := world.get_node_or_null("Regions")
	_begin()
	var was_running := TimeManager.running
	TimeManager.running = false
	player.visible = false
	var home := player.global_position
	var home_yaw := player.camera_rig.yaw
	# The letter, on black.
	_black.modulate.a = 1.0
	for line in ["A letter came last month. No return address. Inside, a deed, and a note:",
			"\"Hollow Farm is yours, if you want it.\nFernhollow could use someone like you.\n\n- R.\""]:
		if _skip:
			break
		_letter.text = line
		var tw := create_tween()
		tw.tween_property(_letter, "modulate:a", 1.0, 0.8)
		tw.tween_interval(3.2 if line.length() < 80 else 4.2)
		tw.tween_property(_letter, "modulate:a", 0.0, 0.7)
		while tw.is_running() and not _skip:
			await get_tree().process_frame
		tw.kill()
	_letter.modulate.a = 0.0
	# The bus.
	var bus := _make_bus()
	world.add_child(bus)
	var arrive := _curve(ARRIVE_ROAD)
	var leave := _curve(LEAVE_ROAD)
	if regions and regions.has_method("update_now"):
		regions.call("update_now")
	var place_bus := func(c: Curve3D, k: float) -> void:
		var d := clampf(k, 0.0, 1.0) * c.get_baked_length()
		var p := c.sample_baked(d)
		var ahead := c.sample_baked(minf(d + 1.5, c.get_baked_length()))
		if ahead.distance_to(p) < 0.05:
			ahead = p + (p - c.sample_baked(maxf(d - 1.5, 0.0)))
		p.y = terrain.sample_height(p.x, p.z)
		bus.global_position = p
		var dir := ahead - p
		dir.y = 0.0
		if dir.length() > 0.01:
			bus.rotation.y = atan2(-dir.x, -dir.z)
	var off := {}  # (a dictionary: lambdas can't reassign the locals they capture)
	_fade(0.0, 1.5)
	await run(22.0, func(t: float) -> void:
		var bus_at := bus.global_position + Vector3(0, 1.8, 0)
		if t < 9.0:
			place_bus.call(arrive, 1.0 - pow(1.0 - t / 9.0, 2.0))  # slowing for the stop
			# High over the open valley, drifting down towards the stop (not down in the gorge
			# the road comes through - that looked like a cave). Kept well above any slope nearby.
			# Behind and above the bus, looking ahead over it into the open, sunny valley.
			var cx := bus_at.x + 4.0
			var cz := bus_at.z + 13.0 - t * 0.4
			var ground := terrain.sample_height(cx, cz)
			for o: Vector2 in [Vector2(5, 0), Vector2(-5, 0), Vector2(0, 5), Vector2(0, -5)]:
				ground = maxf(ground, terrain.sample_height(cx + o.x, cz + o.y))
			var cam_y := maxf(ground + 5.0, bus_at.y + 9.0 - t * 0.5)
			_look(Vector3(cx, cam_y, cz), bus_at + Vector3(-1.0, 1.0, -14.0 + t * 1.2))
			say("Two trains, three buses and one very long night later...")
		elif t < 13.5:
			place_bus.call(arrive, 1.0)
			_look(Vector3(15.5, terrain.sample_height(15.5, 97) + 2.0, 97), Vector3(8.5, terrain.sample_height(8, 89) + 1.5, 89))
			say("Route 0. Last stop: Fernhollow.")
			if t > 10.6 and not off.has("yes"):
				off["yes"] = true
				player.visible = true
				SoundBank.play("whoosh", bus.global_position, -10.0, 0.5)  # the doors
				SoundBank.play("step_gravel", home, -12.0)
		else:
			var k := (t - 13.5) / 8.5
			place_bus.call(leave, k * k * 0.75)  # pulling away up the road, picking up speed
			var foot := home + Vector3(0, 1.4, 0)
			# Behind you and a little to the side: you in the foreground, the bus going on ahead.
			var cam := foot + Vector3(1.8, 0.5 + k * 0.4, 5.5)
			_look(cam, foot.lerp(bus_at, 0.45 + k * 0.2) + Vector3(0, 0.3, 0))
			say("The bus rattles off up the valley. Hollow Farm is somewhere ahead.")
		)
	player.visible = true
	await _fade(1.0, 0.6)
	bus.queue_free()
	player.global_position = home
	player.velocity = Vector3.ZERO
	player.camera_rig.yaw = home_yaw
	TimeManager.running = was_running
	await _end()
	await _fade(0.0, 0.8)
	EventBus.big_title.emit("Somewhere Out There", "Walk up the road into Fernhollow.")


func _curve(pts: Array) -> Curve3D:
	var c := Curve3D.new()
	for p: Vector2 in pts:
		c.add_point(Vector3(p.x, 0, p.y))
	return c


## Route 0, Dot's yellow bus: the last bus into Fernhollow (later it's the one you find in the barn).
func _make_bus() -> Node3D:
	var bus := Node3D.new()
	bus.name = "IntroBus"
	var model := VehicleModel.build("Bus.fbx", 7.0, true, PI, {
		"Top": Color(0.93, 0.72, 0.2), "Bottom": Color(0.86, 0.6, 0.15), "Windows": Color(0.5, 0.66, 0.78),
		"Details": Color(0.24, 0.24, 0.27), "Bumper": Color(0.62, 0.62, 0.64), "Lights": Color(1.0, 0.9, 0.62),
		"Material": Color(0.1, 0.1, 0.11)})
	if model:
		model.rotation.y = BUS_TURN  # its length runs along X: turn it to face our -Z
		bus.add_child(model)
	else:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(2.4, 2.8, 7.0)
		mi.mesh = box
		mi.position.y = 1.5
		bus.add_child(mi)
	var lamp := SpotLight3D.new()  # headlamps in the morning haze
	lamp.light_color = Color(1.0, 0.92, 0.7)
	lamp.spot_range = 18.0
	lamp.light_energy = 1.5
	lamp.position = Vector3(0, 1.0, -3.6)
	bus.add_child(lamp)
	return bus


const BUS_TURN := PI * 0.5
