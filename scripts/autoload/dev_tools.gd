extends Node
## Developer helpers driven by command-line arguments (autoload "DevTools").
##
## Normal players never trigger any of this. It lets automated tests launch
## straight into the world, set the time, move the camera and take screenshots:
##   Godot --path . -- --world --hour=21 --pos=0,0,40 --shot=C:/tmp/a.png --quit
## Supported: --world --hour=H --pos=x,z[,y] --yaw=deg --pitch=deg --dist=m
##            --cam=x,y,z --look=x,y,z --frames=N --shot=path --selftest --quit

var args: Dictionary = {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	if args.has("world"):
		get_tree().change_scene_to_file.call_deferred("res://scenes/world/world.tscn")
	elif args.has("shot"):
		_menu_shot.call_deferred()


func _menu_shot() -> void:
	for i in int(args.get("frames", "60")):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(String(args["shot"]))
	if args.has("quit"):
		get_tree().quit()


func on_world_ready(world: Node) -> void:
	if args.is_empty():
		return
	var player: Player = world.get_node("Player")
	var terrain: Terrain = world.get_node("Terrain")
	if args.has("hour"):
		TimeManager.minutes = float(args["hour"]) * 60.0
		TimeManager.advance(0.0)
	if args.has("freeze") or args.has("shot"):
		TimeManager.running = false
	if args.has("pos"):
		var p: PackedStringArray = String(args["pos"]).split(",")
		var x := float(p[0])
		var z := float(p[1])
		var y := terrain.sample_height(x, z) + 0.1 if p.size() < 3 else float(p[2])
		player.global_position = Vector3(x, y, z)
	if args.has("yaw"):
		player.camera_rig.yaw = float(args["yaw"])
	if args.has("pitch"):
		player.camera_rig.pitch = float(args["pitch"])
	if args.has("dist"):
		player.camera_rig.set_distance(float(args["dist"]))
	if args.has("cam"):
		var c: PackedStringArray = String(args["cam"]).split(",")
		var cam := Camera3D.new()
		cam.far = 1000.0
		world.add_child(cam)
		cam.global_position = Vector3(float(c[0]), float(c[1]), float(c[2]))
		var l: PackedStringArray = String(args.get("look", "0,0,0")).split(",")
		cam.look_at(Vector3(float(l[0]), float(l[1]), float(l[2])))
		cam.make_current()
	if args.has("use"):
		# Interact with things before a screenshot, e.g. --use=Locations/HollowFarm/BarnLever/Switch
		for path in String(args["use"]).split(","):
			var target := world.get_node_or_null(path) as Interactable
			if target:
				target.interact(player)
		await get_tree().create_timer(1.0).timeout
	if args.has("selftest"):
		await _selftest(world, player)
	if args.has("npcday"):
		await _npc_day()
	if args.has("talk"):
		var manager := world.get_node("NPCManager") as NPCManager
		while not manager.ready_done:
			await get_tree().process_frame
		await get_tree().create_timer(0.5).timeout
		var npc := world.get_node("Villagers/" + String(args["talk"]).capitalize()) as NPC
		var front := npc.global_position + npc.visual.global_basis.z * -2.2
		player.global_position = front + Vector3(0, 0.2, 0)
		player.camera_rig.yaw = rad_to_deg(atan2(front.x - npc.global_position.x, front.z - npc.global_position.z))
		player.camera_rig.pitch = -8.0
		player.camera_rig.set_distance(3.0)
		await get_tree().create_timer(0.3).timeout
		world.get_node("DialogueUI").open(npc)
	var frames := int(args.get("frames", "60"))
	for i in frames:
		await get_tree().process_frame
	if args.has("shot"):
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(String(args["shot"]))
		print("DevTools: saved screenshot ", args["shot"])
	if args.has("quit"):
		get_tree().quit()


func _selftest(world: Node, player: Player) -> void:
	print("SELFTEST: start")
	var interactables: Array = []
	_collect(world, interactables)
	print("SELFTEST: %d interactables" % interactables.size())
	for it: Interactable in interactables:
		var prompt := it.get_prompt(player)
		if prompt == "":
			push_warning("Empty prompt on " + str(it.get_path()))
	# Carry + throw a crate
	var crate: Carryable = null
	for it in interactables:
		if it is Carryable and it.get_body().name.begins_with("Crate"):
			crate = it
			break
	if crate:
		var body := crate.get_body() as RigidBody3D
		var terrain: Terrain = world.get_node("Terrain")
		body.global_position = Vector3(0, terrain.sample_height(0, 60) + 1.0, 60)
		player.global_position = Vector3(0, terrain.sample_height(0, 62) + 0.1, 62)
		player.camera_rig.yaw = 0.0
		await get_tree().physics_frame
		player.interactor.pick_up(crate)
		for i in 30:
			await get_tree().physics_frame
		var before := body.global_position
		player.interactor.throw_carried(1.0)
		for i in 60:
			await get_tree().physics_frame
		print("SELFTEST: crate thrown %.1f m" % before.distance_to(body.global_position))
	# Doors, seats, readables, misc
	for it in interactables:
		if it is Door and not it.locked:
			it.interact(player)
			print("SELFTEST: opened door ", it.get_path())
			break
	for it in interactables:
		if it is Seat:
			it.interact(player)
			await get_tree().physics_frame
			print("SELFTEST: sitting = ", player.state == Player.State.SITTING)
			player.stand_up()
			break
	for it in interactables:
		if it is Readable or it is Radio or it is MessageInteractable or it is Bell:
			it.interact(player)
	EventBus.input_locked = false
	await _test_items(world, player)
	EventBus.input_locked = false
	print("SELFTEST: found secrets ", DiscoveryManager.found.keys())
	print("SELFTEST: done")


## Uses carried items on things, the same way the player's E key does.
func _use(player: Player, item_node: Node, target: Node, label: String) -> bool:
	var item := Interactable.find_on(item_node) as Carryable
	if item == null:
		print("SELFTEST: %s - no carryable" % label)
		return false
	if player.interactor.is_carrying():
		player.interactor.drop()
	player.interactor.pick_up(item)
	await get_tree().physics_frame
	var recv := Interactable.find_receiver(target, item)
	if recv == null:
		print("SELFTEST: %s - FAILED (not accepted)" % label)
		return false
	recv.use_item(player, item)
	await get_tree().physics_frame
	print("SELFTEST: %s - ok" % label)
	return true


func _test_items(world: Node, player: Player) -> void:
	var town := world.get_node("Locations/Fernhollow")
	var key := town.get_node("GeneralStore/Key")
	var door_body := town.get_node("HouseForSale/Generated/Door")
	await _use(player, key, door_body, "key unlocks corner house")
	print("SELFTEST:   door locked now = ", (door_body.get_node("DoorInteract") as Door).locked)
	var bucket := world.get_node("Props/Bucket")
	await _use(player, bucket, town.get_node("Well"), "fill bucket at well")
	print("SELFTEST:   bucket is now ", (Interactable.find_on(bucket) as Carryable).item_id)
	var camp := world.get_node("Locations/Campsite/Campfire")
	await _use(player, bucket, camp, "water puts out campfire")
	print("SELFTEST:   campfire lit = ", camp.lit)
	await _use(player, world.get_node("Locations/Campsite/Firewood1"), camp, "firewood relights campfire")
	print("SELFTEST:   campfire lit = ", camp.lit)
	TimeManager.minutes = 60.0
	TimeManager.advance(0.0)
	await get_tree().process_frame
	await get_tree().process_frame
	await _use(player, world.get_node("Locations/HiddenCave/Fragment"), world.get_node("Locations/LookoutHill/StandingStones/CenterStone"), "fragment into stones at 1 AM")
	if player.interactor.is_carrying():
		player.interactor.drop()
	# Footsteps on terrain, road and a wooden floor.
	for p in [Vector3(30, 3, 50), Vector3(0, 3, 50), Vector3(-14, 2.3, 4)]:
		player.global_position = p
		await get_tree().physics_frame
		player._on_footstep()
	print("SELFTEST: footsteps ok")
	await _test_npcs(world, player)
	await _test_m3(world, player)
	await _test_m5(world, player)


## Milestone 5: gossip, knocking, the lost dog, the power cut, the festival, the visitor, beds.
func _test_m5(world: Node, player: Player) -> void:
	if player.interactor.is_carrying():
		player.interactor.drop()
	var m := world.get_node("NPCManager") as NPCManager
	var ev := world.get_node("TownEvents") as TownEvents
	var v := func(id: String) -> NPC: return world.get_node("Villagers/" + id) as NPC
	var gerald: NPC = v.call("Gerald")
	var hattie: NPC = v.call("Hattie")
	var toby: NPC = v.call("Toby")
	var mabel: NPC = v.call("Mabel")
	for n: NPC in [gerald, hattie, toby, mabel]:
		n.brain.finish_activity()
		if n.hidden_indoors:
			n.unhide()
	# Gossip: Gerald sees the player give Hattie a gift, then tells Toby.
	hattie.place_at(Vector3(0, 2.1, 22), null)
	gerald.place_at(Vector3(3, 2.1, 22), null)
	toby.place_at(Vector3(-30, 1.2, -44), null)
	EventBus.player_deed.emit("gift", {"target": "Hattie", "victim": hattie}, hattie.global_position)
	var shared := m.share_gossip(gerald, toby)
	print("SELFTEST: gossip - news items %d, Gerald told Toby: %s" % [m.news.size(), not shared.is_empty()])
	var ui := world.get_node("DialogueUI")
	ui.set("_npc", toby)
	print("SELFTEST:   Toby mentions it: ", String(ui.call("_gossip_line")).left(60))
	# Knocking: Mabel at home. A stranger gets turned away; a friend is let in.
	var house_a := m.get_building("HouseA")
	mabel.place_at(house_a.get_door_inside(), house_a)
	mabel.memory["met"] = true
	mabel.player_affinity = 0.0
	print("SELFTEST: knock (acquaintance): ", String(m.knock(house_a).get("message", "")).left(60))
	mabel.player_affinity = 0.5
	print("SELFTEST: knock (friend): open = ", m.knock(house_a).get("open", false))
	# Lost dog: find Biscuit, he follows, bring him to Otis.
	var dog := world.get_node("Locations/Snapped/Biscuit") as Dog
	ev.active["lost_dog"] = true
	dog.get_lost(player.global_position + Vector3(2, 0, 0))
	dog.call("_on_pet", player)
	var otis: NPC = v.call("Otis")
	otis.brain.finish_activity()
	if otis.hidden_indoors:
		otis.unhide()
	otis.place_at(Vector3(10, 2.1, 30), null)
	player.global_position = Vector3(10, 2.2, 33)
	dog.global_position = Vector3(10, 2.0, 34)
	await _frames(20)
	print("SELFTEST: Biscuit home = %s, good_boy = %s, event resolved = %s" % [dog.state == Dog.State.HOME, DiscoveryManager.has_secret("good_boy"), not ev.is_active("lost_dog")])
	# Power cut, fixed at the fuse box.
	ev.active["power_cut"] = true
	ev.call("_set_power", false)
	print("SELFTEST: power cut -> power on = ", EventBus.power_on)
	(world.get_node("Locations/Fernhollow/FuseBox/Switch") as Switch).interact(player)
	print("SELFTEST: fuse box -> power on = %s, electrician = %s" % [EventBus.power_on, DiscoveryManager.has_secret("electrician")])
	# Lantern Night: be in the square at 8 PM.
	ev.active["festival"] = true
	TimeManager.minutes = 20.0 * 60.0
	TimeManager.advance(0.0)
	ev.call("_update")
	player.global_position = Vector3(4, 2.2, 15)
	await get_tree().create_timer(1.5).timeout
	print("SELFTEST: festival lanterns = %s, festival secret = %s" % [ev.get("_lanterns").visible, DiscoveryManager.has_secret("festival")])
	# The Visitor, at night.
	ev.active["visitor"] = true
	TimeManager.minutes = 22.0 * 60.0
	TimeManager.advance(0.0)
	ev.call("_update")
	var visitor: NPC = v.call("Visitor")
	await _frames(5)
	ui.call("close")
	ui.call("open", visitor)
	ui.call("close")
	print("SELFTEST: visitor active = %s, met secret = %s" % [visitor.active, DiscoveryManager.has_secret("visitor")])
	# Bedtime: everyone replans at 23:00 (teleport) - who's in bed?
	TimeManager.minutes = 23.0 * 60.0
	TimeManager.advance(0.0)
	var in_bed: Array = []
	for n in get_tree().get_nodes_in_group("npc"):
		(n as NPC).brain.replan(true)
		if (n as NPC).lying:
			in_bed.append((n as NPC).profile.id)
	print("SELFTEST: in bed at 23:00: ", in_bed)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Milestone 3: placing, containers, switches, fishing, cooking, pouring, breaking, dragging.
func _test_m3(world: Node, player: Player) -> void:
	var it := player.interactor
	if it.is_carrying():
		it.drop()
	var terrain: Terrain = world.get_node("Terrain")
	# Precise placing, turned 45 degrees.
	var crate := world.get_node("Props/Crate2") as RigidBody3D
	player.global_position = Vector3(0, terrain.sample_height(0, 52) + 0.1, 52)
	await _frames(2)
	it.pick_up(Interactable.find_on(crate) as Carryable)
	it.set("_yaw_offset", PI / 4.0)
	var spot := Vector3(0, terrain.sample_height(0, 50), 50)
	var bottom: float = it.call("_lowest_point_offset", crate, it.call("_target_basis"))
	it.place_carried(spot + Vector3(0, -bottom + 0.015, 0))
	await _frames(30)
	print("SELFTEST: placed crate %.2f m from target, upright = %s" % [Vector2(crate.global_position.x - spot.x, crate.global_position.z - spot.z).length(), crate.global_basis.y.dot(Vector3.UP) > 0.98])
	# Chest -> fishing rod (frozen inside, freed when taken).
	var chest_lid := world.get_node("Locations/ForestCabin/Chest/Lid/Openable") as Openable
	chest_lid.interact(player)
	await _frames(30)
	var rod := world.get_node("Locations/ForestCabin/Chest/FishingRod") as RigidBody3D
	it.pick_up(Interactable.find_on(rod) as Carryable)
	print("SELFTEST: chest open = %s, rod taken out = %s" % [chest_lid.is_open, rod.get_parent() == get_tree().current_scene and not rod.freeze])
	# Fishing from the end of the dock.
	it.drop()
	player.global_position = Vector3(-38.0, 1.3, -53.2)
	player.camera_rig.yaw = rad_to_deg(0.6435)
	rod.global_position = player.global_position + Vector3(0, 1.2, 0)
	await _frames(5)
	it.pick_up(Interactable.find_on(rod) as Carryable)
	await _frames(10)
	rod.on_use(player)
	print("SELFTEST: cast line, state = ", rod.state)
	rod.set("_timer", 0.0)
	await get_tree().process_frame
	await get_tree().process_frame
	var fish_before := get_tree().get_nodes_in_group("fish").size()
	rod.on_use(player)
	await _frames(3)
	print("SELFTEST: reeled in (fish %d -> %d, secrets angler/fashion: %s/%s)" % [fish_before, get_tree().get_nodes_in_group("fish").size(), DiscoveryManager.has_secret("angler"), DiscoveryManager.has_secret("fashion")])
	it.drop()
	# Drawer -> apple -> cook it -> give it to Mabel.
	var drawer := world.get_node("Locations/Fernhollow/HouseForSale/Dresser/DrawerBottom/Openable") as Openable
	drawer.interact(player)
	await _frames(30)
	var apple := world.get_node("Locations/Fernhollow/HouseForSale/Dresser/DrawerBottom/Contents/OldApple")
	var camp := world.get_node("Locations/Campsite/Campfire")
	if not camp.lit:
		camp.lit = true
		camp._apply()
	await _use(player, apple, camp, "roast apple at campfire")
	var apple_c := Interactable.find_on(apple) as Carryable
	print("SELFTEST:   apple is now ", apple_c.item_id)
	var mabel := world.get_node("Villagers/Mabel") as NPC
	var before := mabel.player_affinity
	await _use(player, apple, mabel, "give baked apple to Mabel")
	print("SELFTEST:   Mabel friendship %.2f -> %.2f" % [before, mabel.player_affinity])
	# Fill a bucket at the fountain and pour it over Otis.
	var bucket := world.get_node("Props/Bucket")
	if not is_instance_valid(bucket):
		bucket = null
	var otis := world.get_node("Villagers/Otis") as NPC
	if bucket:
		await _use(player, bucket, world.get_node("Locations/Fernhollow/Fountain"), "fill bucket at fountain")
		if otis.hidden_indoors:
			otis.unhide()
		player.global_position = otis.global_position + Vector3(0, 0.2, 1.4)
		player.camera_rig.yaw = 0.0
		await _frames(2)
		bucket.on_use(player)
		print("SELFTEST: poured bucket - soaked secret = ", DiscoveryManager.has_secret("soaked"))
		it.drop()
	# Smash a pot by dropping it from a height.
	var pot := world.get_node("Locations/Fernhollow/TownPot1") as RigidBody3D
	pot.global_position += Vector3(0, 5, 0)
	pot.linear_velocity = Vector3(0, -2, 0)
	await _frames(120)
	print("SELFTEST: dropped pot broke = %s, oops secret = %s" % [not is_instance_valid(pot), DiscoveryManager.has_secret("oops")])
	# Lever opens the jammed barn; valve turns the fountain off.
	var barn_door := world.get_node("Locations/HollowFarm/Barn/Generated/Door/DoorInteract") as Door
	(world.get_node("Locations/HollowFarm/BarnLever/Switch") as Switch).interact(player)
	await _frames(40)
	print("SELFTEST: barn lever -> door locked = %s, open = %s" % [barn_door.locked, barn_door.is_open])
	(world.get_node("Locations/Fernhollow/FountainValve/Switch") as Switch).interact(player)
	print("SELFTEST: valve -> fountain jet emitting = ", (world.get_node("Locations/Fernhollow/Fountain/Jet") as GPUParticles3D).emitting)
	# Drag the piano a couple of metres.
	var piano := world.get_node("Locations/HollowFarm/Farmhouse/Piano") as RigidBody3D
	var start := piano.global_position
	player.global_position = start + Vector3(0, 0.1, 1.6)
	await _frames(3)
	it.start_drag(Interactable.find_on(piano) as Carryable)
	for i in 60:
		player.global_position += Vector3(0, 0, 0.03)
		await get_tree().physics_frame
	it.stop_drag()
	print("SELFTEST: dragged piano %.2f m" % start.distance_to(piano.global_position))
	# Rabbits bolt from a nearby crash.
	var rabbit := world.get_node("Locations/Snapped/Rabbit1") as Critter
	EventBus.physics_impact.emit(rabbit.global_position + Vector3(2, 0, 0), 8.0, null)
	print("SELFTEST: rabbit fleeing after crash = ", rabbit.get("_flee") > 0.0)


func _test_npcs(world: Node, player: Player) -> void:
	var manager := world.get_node("NPCManager") as NPCManager
	while not manager.ready_done:
		await get_tree().process_frame
	var gerald := world.get_node("Villagers/Gerald") as NPC
	var hattie := world.get_node("Villagers/Hattie") as NPC
	# Gift: the gnome to Gerald, an apple to Hattie.
	await _use(player, world.get_node("Props/Gnome"), gerald, "give gnome to Gerald")
	await _use(player, world.get_node("Locations/Fernhollow/StallApple1"), hattie, "give apple to Hattie")
	print("SELFTEST:   Gerald likes you: %.2f, Hattie: %.2f" % [gerald.player_affinity, hattie.player_affinity])
	# Conversation through the real dialogue window.
	var ui := world.get_node("DialogueUI")
	ui.open(gerald)
	for opt in ["_ask_mood", "_ask_about", "_ask_tip", "_ask_rumor"]:
		ui.call(opt)
		print("SELFTEST:   Gerald says: ", (ui.get("_text") as Label).text.left(70))
	ui.close()
	print("SELFTEST: dialogue ok, input unlocked = ", not EventBus.input_locked)
	# Throw something at Hattie.
	var crate := world.get_node("Props/Crate1") as RigidBody3D
	crate.set_meta("thrown_at", Time.get_ticks_msec())
	EventBus.physics_impact.emit(hattie.global_position + Vector3(0, 1, 0), 8.0, crate)
	print("SELFTEST:   Hattie after being hit: %.2f, hits remembered: %d" % [hattie.player_affinity, hattie.memory["hits"]])


## Runs the clock fast and prints what every villager is doing each hour.
func _npc_day() -> void:
	TimeManager.running = true
	TimeManager.time_scale = float(args.get("timescale", "20"))
	var hours := int(args.get("npcday", "24"))
	if hours <= 1:
		hours = 24
	var last := -1
	var seen := 0
	while seen < hours:
		await get_tree().process_frame
		var h := TimeManager.get_hour()
		if h != last:
			last = h
			seen += 1
			_npc_report()
	TimeManager.time_scale = 1.0


func _npc_report() -> void:
	var line := "NPCS %s |" % TimeManager.get_clock_text()
	for n in get_tree().get_nodes_in_group("npc"):
		var npc := n as NPC
		var where := "inside " + str(npc.current_building.name) if npc.current_building else npc.manager.area_of(npc.global_position) if npc.manager else "?"
		var state := npc.brain.current_activity_name()
		if npc.hidden_indoors:
			state += "(zzz)"
		elif npc.is_traveling():
			state += "(walking)"
		elif npc.seat:
			state += "(seated)"
		elif npc.talk_partner:
			state += "(chatting)"
		line += " %s:%s@%s |" % [npc.profile.id, state, where]
	print(line)


func _collect(node: Node, out: Array) -> void:
	if node is Interactable:
		out.append(node)
	for c in node.get_children():
		_collect(c, out)
