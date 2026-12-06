class_name RouteZero
extends Node3D
## The last newcomer: Dot Mercer, the Route 0 driver who brought you in on the
## last bus (and signed the note in the barn: "Last stop. Everybody off. - D.").
## She comes back once Fernhollow is Home and moves into the old depot by the bus
## stop. Her favour "Route 0 Runs Again" gets the barn bus going: after that it's
## parked at the Fernhollow stop by day, Dot drives it, and you ride free.

const NPC_SCENE := preload("res://scenes/npc/npc.tscn")
const BED := preload("res://scenes/props/bed.tscn")
const TABLE := preload("res://scenes/props/table.tscn")

const DEPOT_POS := Vector2(27, 80)       ## east of the bus shelter, off the road
const BUS_PARK := Vector3(6.5, 0, 83)    ## on the road by the shelter, nose towards town
const HOME_STAGE := 4

var depot: Building
var dot: NPC
var bus_at_stop: Node3D
var _world: Node
var _terrain: Terrain


func build(world: Node) -> void:
	_world = world
	_terrain = world.get_node("Terrain") as Terrain
	var root := Node3D.new()
	root.name = "RouteZero"
	world.get_node("Locations").add_child(root)
	depot = Building.new()
	depot.name = "Depot"
	depot.size = Vector3(6, 3.2, 5)
	depot.wall_color = Color(0.55, 0.62, 0.5)
	depot.roof_color = Color(0.35, 0.3, 0.28)
	depot.door_color = Color(0.85, 0.65, 0.2)
	depot.abandoned = true
	depot.sign_text = "DEPOT"
	depot.door_locked = true
	depot.locked_message = "ROUTE 0 DEPOT. Boarded up. A faded timetable in the window, every time crossed out in red."
	root.add_child(depot)
	depot.global_position = Vector3(DEPOT_POS.x, _terrain.sample_height(DEPOT_POS.x, DEPOT_POS.y), DEPOT_POS.y)
	depot.rotation.y = -PI * 0.5  # door faces the road (west)
	var bed := BED.instantiate() as Node3D
	depot.add_child(bed)
	bed.position = Vector3(-1.8, 0.2, -1.2)
	bed.rotation.y = PI * 0.5
	var table := TABLE.instantiate() as Node3D
	depot.add_child(table)
	table.position = Vector3(1.4, 0.2, -1.3)
	var work := POI.new()
	work.kind = "work_depot"
	work.area = "town"
	depot.add_child(work)
	work.position = Vector3(1.4, 0.2, -0.4)
	work.rotation.y = PI
	dot = NPC_SCENE.instantiate() as NPC
	dot.name = "Dot"
	dot.profile = load("res://data/npcs/dot.tres") as NPCProfile
	world.get_node("Villagers").add_child(dot)
	dot.global_position = depot.get_door_outside()
	Story.stage_changed.connect(func(_s: int) -> void: sync(true))
	Story.flag_set.connect(func(f: String) -> void:
		if f == "bus_runs":
			sync(true))


## After loading, and whenever the town's spirit rises or the bus is fixed.
func sync(announce := false) -> void:
	if Story.stage() >= HOME_STAGE and not Story.flags.has("dot_home"):
		Story.flags["dot_home"] = true
		if announce:
			var cs := _world.get_node_or_null("Cutscene") as Cutscene
			if cs and Story.chapter_scenes:
				cs.queue("dot")  # a look at the depot, lights on, once you're free
			else:
				EventBus.big_title.emit("Route 0 Depot", "someone has come back to Fernhollow")
				EventBus.notify.emit("The lights are on in the old bus depot by the stop. Someone's hung up a driver's cap by the door.")
	if Story.flags.has("dot_home"):
		if depot.abandoned:
			depot.abandoned = false
			depot.door_locked = false
			depot.sign_text = "ROUTE 0"
			await get_tree().process_frame
			if depot.get_door():
				depot.get_door().locked = false
		if not dot.active:
			dot.set_active(true)
			var m := _world.get_node_or_null("NPCManager") as NPCManager
			if dot.brain and m and m.ready_done:
				dot.brain.replan(true)
	else:
		dot.set_active(false)
	_sync_bus(announce)


## Once it runs, the bus lives at the Fernhollow stop (and the barn stands empty).
func _sync_bus(announce: bool) -> void:
	var runs := Story.flags.has("bus_runs")
	var barn_bus := _world.get_node_or_null("Locations/HollowFarm/Barn/OldBus") as Node3D
	if barn_bus:
		barn_bus.visible = not runs
		var cs := barn_bus.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if cs:
			cs.disabled = runs
	if runs and bus_at_stop == null:
		bus_at_stop = _make_bus()
		if bus_at_stop and announce:
			EventBus.achievement.emit("Route 0 Runs Again", "Dot's bus waits at the stop. You ride free.", "achievement")


func _make_bus() -> Node3D:
	var body := StaticBody3D.new()
	body.name = "Route0Bus"
	_world.get_node("Locations/RouteZero").add_child(body)
	var model := VehicleModel.build("Bus.fbx", 7.0, true, PI, {
		"Top": Color(0.93, 0.72, 0.2), "Bottom": Color(0.86, 0.6, 0.15), "Windows": Color(0.5, 0.66, 0.78),
		"Details": Color(0.24, 0.24, 0.27), "Bumper": Color(0.62, 0.62, 0.64), "Lights": Color(1.0, 0.9, 0.62),
		"Material": Color(0.1, 0.1, 0.11)})
	if model:
		body.add_child(model)
	else:  # no model file: borrow the code-built barn bus's look
		var old := (load("res://scenes/props/old_bus.tscn") as PackedScene).instantiate()
		for c in old.get_children():
			if c is MeshInstance3D:
				c.get_parent().remove_child(c)
				body.add_child(c)
		old.free()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(7.0, 2.7, 2.3)
	cs.shape = box
	cs.position.y = 1.4
	body.add_child(cs)
	var at := BUS_PARK
	at.y = _terrain.sample_height(at.x, at.z)
	body.global_position = at
	body.rotation.y = PI * 0.5  # length along the road, front (+X) towards town (north)
	var sign := Label3D.new()
	sign.text = "ROUTE 0  ·  ALL STOPS"
	sign.font_size = 56
	sign.pixel_size = 0.004
	sign.modulate = Color(1, 0.75, 0.25)
	sign.position = Vector3(3.56, 2.45, 0)
	sign.rotation.y = PI * 0.5
	body.add_child(sign)
	var ci := CallbackInteract.new()
	ci.name = "Interact"
	ci.display_name = "Route 0 Bus"
	ci.prompt_fn = func() -> String: return "Ride Route 0 to Brindle Cove (free)"
	ci.use_fn = func(by: Node) -> void:
		var pt := _world.get_node_or_null("Pastimes") as Pastimes
		if pt and by is Player:
			pt.ride_bus("fernhollow", by as Player)
	body.add_child(ci)
	return body
