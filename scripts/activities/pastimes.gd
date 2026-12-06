class_name Pastimes
extends Node3D
## Ways to get about and things to do, added in Milestone 9:
##   - the Route 0 bus between Fernhollow's stop and Brindle Cove's (once you've
##     walked over the pass at least once)
##   - your bicycle (bought from Mabel)
##   - flat stones for skipping, washed up each morning on the lake and the beach
##   - Nell's fish counter in The Salty Kipper

const STONE := preload("res://scenes/props/flat_stone.tscn")
const FARE := 4
const STOPS := {
	"fernhollow": {"name": "Fernhollow", "sign": Vector3(18.6, 0, 88.0), "arrive": Vector3(14.0, 0, 87.5)},
	"cove": {"name": "Brindle Cove", "sign": Vector3(236.0, 0, 23.0), "arrive": Vector3(231.0, 0, 21.0)},
}
const STONE_SPOTS := [Vector2(-34.6, -50.6), Vector2(-45.0, -45.6), Vector2(-65.5, -48.5),
	Vector2(334.0, -20.0), Vector2(330.0, 25.0), Vector2(332.8, 35.0), Vector2(339.5, -30.0)]
const BIKE_SPOT := Vector3(-10.0, 0, 10.5)  ## just outside the General Store

var _world: Node
var _terrain: Terrain
var _bike: Bicycle
var _riding_bus := false


func _ready() -> void:
	add_to_group("pastimes")


func start(world: Node) -> void:
	_world = world
	_terrain = world.get_node("Terrain") as Terrain
	for id in STOPS:
		_build_stop_sign(id)
	var reg := world.get_node_or_null("Locations/BrindleCove/SaltyKipper/Counter/Register")
	if reg:
		for c in reg.get_children():
			if c is Interactable:
				(c as Interactable).enabled = false
		var counter := Interactable.new()
		counter.name = "FishCounter"
		counter.display_name = "Fish Counter"
		counter.action_text = "Shop at the"
		reg.add_child(counter)
		counter.interacted.connect(func(_by: Node) -> void:
			(world.get_node("ShopUI")).call("open_vendor", "nell"))
	restock_stones()
	TimeManager.day_changed.connect(func(_d: int) -> void: restock_stones())


## After loading a save (or buying): put the bike where it was left.
func apply_loaded() -> void:
	if Progress.bike.get("owned", false):
		var a: Array = Progress.bike.get("pos", [])
		var pos := Vector3(a[0], a[1], a[2]) if a.size() == 3 else _ground(BIKE_SPOT)
		_spawn_bike(pos, float(Progress.bike.get("rot", 0.0)))


func _ground(p: Vector3) -> Vector3:
	return Vector3(p.x, _terrain.sample_height(p.x, p.z), p.z)


# --- The bicycle --------------------------------------------------------------------

func give_bike() -> void:
	_spawn_bike(_ground(BIKE_SPOT), PI * 0.5)
	EventBus.notify.emit("Your new (old) bicycle is leaning against the General Store. Press E on it to ride.")


func _spawn_bike(pos: Vector3, rot: float) -> void:
	if _bike and is_instance_valid(_bike):
		return
	_bike = Bicycle.new()
	_bike.name = "Bicycle"
	add_child(_bike)
	_bike.global_position = pos
	_bike.rotation.y = rot
	_bike.remember()


func bike() -> Bicycle:
	return _bike


# --- The bus ------------------------------------------------------------------------

func _build_stop_sign(id: String) -> void:
	var spec: Dictionary = STOPS[id]
	var body := StaticBody3D.new()
	body.name = "BusSign_" + id
	add_child(body)
	body.global_position = _ground(spec["sign"])
	var kit := MeshKit.new()
	kit.box(Vector3(0, 1.1, 0), Vector3(0.08, 2.2, 0.08), Color(0.3, 0.3, 0.32))
	kit.cylinder(Vector3(0, 2.2, 0), 0.32, 0.32, 0.05, 14, Color(0.9, 0.75, 0.15), Basis(Vector3.RIGHT, PI / 2))
	kit.box(Vector3(0, 1.4, 0.06), Vector3(0.45, 0.5, 0.03), Color(0.95, 0.95, 0.92))
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit()
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, 2.5, 0.4)
	cs.shape = box
	cs.position.y = 1.25
	body.add_child(cs)
	var label := Label3D.new()
	label.text = "BUS\nRoute 0"
	label.font_size = 40
	label.pixel_size = 0.004
	label.position = Vector3(0, 2.2, 0.04)
	label.modulate = Color(0.15, 0.15, 0.2)
	label.outline_size = 0
	body.add_child(label)
	var it := BusStopSign.new()
	it.stop_id = id
	it.pastimes = self
	body.add_child(it)


func bus_ready() -> bool:
	return DiscoveryManager.locations.has("brindle_cove") or Story.flags.has("bus_runs")


func other_stop(id: String) -> String:
	return "cove" if id == "fernhollow" else "fernhollow"


## Ride the Route 0 bus from `from_id` to the other stop.
func ride_bus(from_id: String, player: Player) -> void:
	if _riding_bus:
		return
	if not bus_ready():
		EventBus.notify.emit("The timetable is blank, apart from a little doodle of a seagull. Maybe the bus only runs for people who know where it's going.")
		return
	var dot_drives := Story.flags.has("bus_runs")  # Dot's back at the wheel: you ride free
	if not dot_drives and not Progress.spend(FARE):
		EventBus.notify.emit("The fare is %d coins. You rummage. You do not have %d coins." % [FARE, FARE])
		return
	_riding_bus = true
	if player.bike:
		player.bike.call("dismount", "")
	var to: Dictionary = STOPS[other_stop(from_id)]
	var arrive := func() -> void:
		TimeManager.advance(35.0)
		var dest := _ground(to["arrive"]) + Vector3(0, 0.2, 0)
		var carried := player.interactor.carried_body()
		player.global_position = dest
		player.velocity = Vector3.ZERO
		if carried:
			carried.global_position = dest + Vector3(0, 1.2, 0)
		_riding_bus = false
		EventBus.notify.emit("...and you're in %s. The bus pulls away and is gone before you can turn round." % to["name"])
		DiscoveryManager.find_secret("all_aboard")
	# Dot's first run out of Fernhollow gets a proper send-off.
	var route := _world.get_node_or_null("RouteZero") as RouteZero
	var cs := _world.get_node_or_null("Cutscene") as Cutscene
	if dot_drives and from_id == "fernhollow" and cs and route and route.bus_at_stop and not Story.flags.has("route0_first_ride"):
		Story.flags["route0_first_ride"] = true
		cs.play_first_ride(route.bus_at_stop, arrive)
		return
	if dot_drives:
		EventBus.notify.emit(["Dot waves you aboard. \"Free for you, passenger. Mind the step.\"", "Dot hums along to the radio all the way. It's humming back.", "\"Hold tight,\" says Dot, and takes the pass like it's personally offended her."][randi() % 3])
	else:
		EventBus.notify.emit("A bus rattles up out of nowhere. No driver. The doors sigh open. You drop %d coins in the box and sit down." % FARE)
	SoundBank.play("bell", player.global_position, -10.0, 0.7)
	EventBus.fade_transition.emit(arrive)


func restock_stones() -> void:
	var wl := _world.get_node_or_null("Wildlife") as Wildlife
	if wl and wl.suppress_restock:
		return  # loading a save: its stones are restored instead
	var have: Array = []
	for b in get_tree().get_nodes_in_group("items"):
		var c := Interactable.find_on(b) as Carryable
		if c and c.item_id == "flat_stone":
			have.append(b)
	for s in STONE_SPOTS:
		var taken := false
		for b in have:
			if Vector2((b as Node3D).global_position.x - s.x, (b as Node3D).global_position.z - s.y).length() < 1.5:
				taken = true
		if not taken:
			var st := STONE.instantiate() as Node3D
			st.name = "FlatStone_%d_%d" % [int(s.x), int(s.y)]
			add_child(st)
			st.global_position = _ground(Vector3(s.x, 0, s.y)) + Vector3(0, 0.1, 0)
