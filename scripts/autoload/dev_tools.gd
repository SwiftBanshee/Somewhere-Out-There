extends Node
## Developer helpers driven by command-line arguments (autoload "DevTools").
##
## Normal players never trigger any of this. It lets automated tests launch
## straight into the world, set the time, move the camera and take screenshots:
##   Godot --path . -- --world --hour=21 --pos=0,0,40 --shot=C:/tmp/a.png --quit
## Supported: --world --hour=H --pos=x,z[,y] --yaw=deg --pitch=deg --dist=m
##            --cam=x,y,z --look=x,y,z --frames=N --shot=path --selftest --quit

var args: Dictionary = {}


func _sound_export(names: PackedStringArray) -> void:
	DirAccess.make_dir_recursive_absolute("user://sounds")
	if names.size() == 1 and names[0] == "all":
		names = PackedStringArray(SoundBank._streams.keys())
	for n in names:
		var w := SoundBank.get_stream(n) as AudioStreamWAV
		if w == null:
			print("SOUND %s: unknown" % n)
			continue
		var gain := float(w.get_meta("gain_db", 0.0))
		var sum := 0.0
		var peak := 0.0
		var count := w.data.size() / 2
		for i in count:
			var v := absf(w.data.decode_s16(i * 2) / 32000.0)
			sum += v * v
			peak = maxf(peak, v)
		var rms := sqrt(sum / maxf(count, 1.0))
		# Brightness: zero crossings per second (hiss/buzz is high). Clicks: a jump at the very start or end.
		var zc := 0
		var prev := 0.0
		for i in count:
			var v2 := w.data.decode_s16(i * 2) / 32000.0
			if (v2 >= 0.0) != (prev >= 0.0):
				zc += 1
			prev = v2
		var first := absf(w.data.decode_s16(0) / 32000.0) if count > 0 else 0.0
		var last := absf(w.data.decode_s16((count - 1) * 2) / 32000.0) if count > 0 else 0.0
		w.save_to_wav("user://sounds/%s.wav" % n)
		print("SOUND %-14s %.2f s  rms %6.1f dB  peak %6.1f dB  gain %5.1f  -> %6.1f dB   zc/s %5d  edges %.3f/%.3f" % [n, count / float(w.mix_rate), linear_to_db(maxf(rms, 1e-6)), linear_to_db(maxf(peak, 1e-6)), gain, linear_to_db(maxf(rms, 1e-6)) + gain, int(zc / maxf(count / float(w.mix_rate), 0.01)), first, last])
	print("SOUND files in ", ProjectSettings.globalize_path("user://sounds"))
	get_tree().quit()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	if args.has("inspect_model"):
		_inspect_model.call_deferred(String(args["inspect_model"]))
		return
	if args.has("soundexport"):  # --soundexport=door_open,door_close,rain : save as .wav in user://sounds and print levels
		_sound_export.call_deferred(String(args["soundexport"]).split(","))
		return
	if args.has("world") and not args.has("savefile"):
		args["savefile"] = "devtest"  # test runs never touch the real save
	if args.has("load"):
		SaveGame.load_pending.call_deferred()
	if args.has("world"):
		get_tree().change_scene_to_file.call_deferred("res://scenes/world/world.tscn")
	elif args.has("shot"):
		_menu_shot.call_deferred()


## Print what's inside an imported model (bones, size, animations).
func _inspect_model(path: String) -> void:
	var scene := load(path) as PackedScene
	var root := scene.instantiate()
	get_tree().root.add_child(root)
	var out: Array = []
	var walk := func(n: Node, depth: int, f: Callable) -> void:
		out.append("  ".repeat(depth) + n.name + " (" + n.get_class() + ")")
		for c in n.get_children():
			f.call(c, depth + 1, f)
	walk.call(root, 0, walk)
	print("MODEL tree:\n" + "\n".join(out))
	for sk in root.find_children("*", "Skeleton3D", true, false):
		var s := sk as Skeleton3D
		var bones: Array = []
		for i in s.get_bone_count():
			bones.append("%s(parent %d) at %s" % [s.get_bone_name(i), s.get_bone_parent(i), s.get_bone_global_rest(i).origin.snapped(Vector3.ONE * 0.01)])
		print("MODEL bones:\n  " + "\n  ".join(bones))
		print("MODEL skeleton transform: ", s.global_transform)
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		print("MODEL mesh %s aabb %s surfaces %d" % [m.name, m.get_aabb(), m.mesh.get_surface_count()])
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i)
			print("   surface %d: %s %s" % [i, mat.resource_name if mat else "-", (mat as BaseMaterial3D).albedo_color if mat is BaseMaterial3D else ""])
	for ap in root.find_children("*", "AnimationPlayer", true, false):
		var p := ap as AnimationPlayer
		for a in p.get_animation_list():
			var anim := p.get_animation(a)
			print("MODEL anim %s length %.2f loop %d" % [a, anim.length, anim.loop_mode])
	get_tree().quit()


func _menu_shot() -> void:
	for i in int(args.get("frames", "60")):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(String(args["shot"]))
	if args.has("quit"):
		get_tree().quit()


func _burst(dir: String, every: int) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var n := 0
	while is_inside_tree():
		for i in maxi(1, every):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/f%04d.png" % [dir, n])
		n += 1


func on_world_ready(world: Node) -> void:
	if args.is_empty():
		return
	var player: Player = world.get_node("Player")
	var terrain: Terrain = world.get_node("Terrain")
	if args.has("areamap"):  # --areamap=x0,z0,x1,z1: ASCII map, # road, T tree trunk, B building/static, . open
		var a := String(args["areamap"]).split(",")
		await get_tree().physics_frame
		await get_tree().physics_frame
		var space: PhysicsDirectSpaceState3D = (world as Node3D).get_world_3d().direct_space_state
		for z in range(int(a[1]), int(a[3]) + 1, 2):
			var row := "%4d " % z
			for x in range(int(a[0]), int(a[2]) + 1, 2):
				var q := PhysicsShapeQueryParameters3D.new()
				var ball := SphereShape3D.new()
				ball.radius = 1.0
				q.shape = ball
				q.transform = Transform3D(Basis.IDENTITY, Vector3(x, terrain.sample_height(x, z) + 2.0, z))
				q.collision_mask = 1
				var hit: Array[Dictionary] = space.intersect_shape(q, 1)
				if not hit.is_empty():
					row += "T" if hit[0]["collider"] is Nature else "B"
				elif terrain.road_distance_fast(x, z) < terrain.road_width:
					row += "#"
				else:
					row += "."
			print("AREAMAP ", row)
	if args.has("vsyncmode"):  # --vsyncmode=0..3 (disabled, enabled, adaptive, mailbox) for frame-rate checks
		DisplayServer.window_set_vsync_mode(int(args["vsyncmode"]) as DisplayServer.VSyncMode)
	if args.has("maxfps"):
		Engine.max_fps = int(args["maxfps"])
	if args.has("bedcheck"):  # every building: does it have a bed? who lives there?
		await get_tree().create_timer(2.0).timeout
		var homes_of := {}
		for n in get_tree().get_nodes_in_group("npc"):
			homes_of[String((n as NPC).profile.home_building)] = homes_of.get(String((n as NPC).profile.home_building), []) + [(n as NPC).profile.id]
		for b in world.find_children("*", "Building", true, false):
			var beds := 0
			for c in b.find_children("*", "", true, false):
				if c is Bed:
					beds += 1
			print("BEDCHECK %-40s beds %d  lives: %s  abandoned %s" % [String(world.get_path_to(b)), beds, homes_of.get(String(b.name), []), b.get("abandoned")])
	if args.has("fpslog"):  # --fpslog=secs: print the frame rate and worst frame each second (normal vsync)
		for s in int(args["fpslog"]):
			var worst := 0.0
			var t0 := Time.get_ticks_usec()
			var last := t0
			while Time.get_ticks_usec() - t0 < 1000000:
				await get_tree().process_frame
				var now := Time.get_ticks_usec()
				worst = maxf(worst, (now - last) / 1000.0)
				last = now
			print("FPSLOG %2ds: %d fps, worst frame %.1f ms, vsync %d, focused %s" % [s, Engine.get_frames_per_second(), worst, DisplayServer.window_get_vsync_mode(), get_window().has_focus()])
	if args.has("burst"):  # --burst=dir [--every=N]: save a screenshot every N frames (default 30) into dir
		_burst(String(args["burst"]), int(args.get("every", "30")))
	if args.has("day"):  # jump to a day (and its season): --day=17 is autumn
		TimeManager.day = int(args["day"])
	if args.has("floatcheck"):
		_float_check(world)
	if args.has("wildcheck"):  # tour the map, then report animals that are underground, outside the world, stuck or lost
		await _wild_check(world, player, terrain)
		get_tree().quit()
	if args.has("gardentest") or args.has("garden"):  # garden pieces go out in the farm's garden; furniture doesn't
		var homes := get_tree().get_first_node_in_group("homes") as Node
		await get_tree().create_timer(1.0).timeout
		Progress.homes["farm"] = true
		var house := (world.get_node("Locations/HollowFarm/Farmhouse") as Node3D).global_position
		var spot := Vector3(house.x + 9.0, 0, house.z - 3.0)  # the open ground east of the farmhouse
		spot.y = terrain.sample_height(spot.x, spot.z)
		if args.has("garden"):  # a furnished garden (screenshots)
			var items := [["picnic_table", Vector3(0, 0, 0), 0.3], ["lamp_post", Vector3(3, 0, -2), 0.0], ["lamp_post", Vector3(-3, 0, -2), 0.0],
				["flower_box", Vector3(2, 0, 3), 0.0], ["flower_box", Vector3(-2, 0, 3), 0.0], ["bench", Vector3(5, 0, 2), -1.2],
				["scarecrow", Vector3(-6, 0, 0), 0.8], ["tent", Vector3(-4, 0, -7), 0.5],
				["fence", Vector3(-1.5, 0, 6), 0.0], ["fence", Vector3(1.5, 0, 6), 0.0], ["fence", Vector3(4.5, 0, 6), 0.0]]
			for it in items:
				var p: Vector3 = spot + it[1]
				p.y = terrain.sample_height(p.x, p.z)
				var e := {"id": it[0], "home": "farm", "pos": p, "rot": it[2]}
				Progress.placed.append(e)
				homes.call("_spawn_placed", e)
		else:
			var ok := true
			var in_garden: String = homes.home_at(spot, true)
			var as_inside: String = homes.home_at(spot)
			print("GARDENTEST: spot east of the farmhouse: garden '%s', indoor-furniture '%s'" % [in_garden, as_inside])
			ok = ok and in_garden == "farm" and as_inside == ""
			player.global_position = spot + Vector3(0, 0.2, 3.0)
			player.camera_rig.yaw = 0.0
			player.camera_rig.pitch = -55.0
			await get_tree().create_timer(0.5).timeout
			for furn in ["armchair", "picnic_table"]:
				Progress.add_furniture(furn)
				homes.start_placing(furn)
				await get_tree().create_timer(0.3).timeout
				var placed_ok: bool = homes.get("_ghost_ok")
				print("GARDENTEST: %s out in the garden: allowed %s" % [furn, placed_ok])
				ok = ok and placed_ok == (furn == "picnic_table")
				if placed_ok:
					homes.place_ghost()
				else:
					homes.cancel_placing()
			var found := false
			for e in Progress.placed:
				found = found or (e["id"] == "picnic_table" and e["home"] == "farm")
			print("GARDENTEST: placed list has the picnic table: ", found)
			ok = ok and found
			# A good friend comes round and sits at it; packing it away sends them off.
			var nm := world.get_node("NPCManager") as NPCManager
			var mabel := world.get_node("Villagers/Mabel") as NPC
			mabel.player_affinity = 0.5
			TimeManager.minutes = 12.0 * 60.0
			nm.garden_visit_day = -1
			var allowed: bool = mabel.brain._may_visit_garden()
			mabel.brain.finish_activity()
			var started: bool = mabel.brain._start("garden_visit", "", true)
			await get_tree().create_timer(0.5).timeout
			var sitting := mabel.seat != null
			var table: Node3D = null
			for n in get_tree().get_nodes_in_group("placed_furniture"):
				if n.get_meta("furniture_id") == "picnic_table":
					table = n
			homes.pack_up(table)
			await get_tree().process_frame
			var left := mabel.brain.current_activity_name() != "garden_visit" and mabel.seat == null
			print("GARDENTEST: Mabel may visit %s, started %s, sitting %s, leaves when packed up %s, again today %s" % [allowed, started, sitting, left, mabel.brain._may_visit_garden()])
			ok = ok and allowed and started and sitting and left and not mabel.brain._may_visit_garden()
			Progress.placed.append({"id": "lamp_post", "home": "farm", "pos": spot, "rot": 0.0})
			var talk := DialogueBank.holds(mabel, "visited_garden,garden:1,furnished:1") and not DialogueBank.holds(mabel, "garden:9")
			print("GARDENTEST: Mabel remembers the visit / sees the garden in conversation: ", talk)
			ok = ok and talk
			Progress.placed.pop_back()
			if args.has("gardenwalk"):  # ...and walking there from the square for real (physics sped up)
				var e2 := {"id": "picnic_table", "home": "farm", "pos": spot, "rot": 0.0}
				Progress.placed.append(e2)
				homes.call("_spawn_placed", e2)
				var hattie := world.get_node("Villagers/Hattie") as NPC
				hattie.player_affinity = 0.5
				nm.garden_visit_day = -1
				hattie.brain.finish_activity()
				hattie.place_at((world.get_node("Locations/Fernhollow/Fountain") as Node3D).global_position + Vector3(3, 0, 0), null)
				print("GARDENTEST: Hattie sets off from the square: ", hattie.brain._start("garden_visit", "", false), " poi at ", (hattie.brain.activity.get("poi") as POI).global_position if hattie.brain.activity.get("poi") else null, " table at ", spot, " steps ", hattie._steps.size(), " from ", hattie.global_position)
				Engine.time_scale = 8.0
				var t0 := Time.get_ticks_msec()
				while Time.get_ticks_msec() - t0 < 150000 and not (hattie.brain.activity.get("arrived", false)):
					await get_tree().create_timer(4.0).timeout
					if int(Time.get_ticks_msec() - t0) % 20000 < 4000: print("GARDENTEST:   Hattie %s at %s, %d steps left" % [hattie.brain.current_activity_name(), hattie.global_position.snapped(Vector3.ONE), hattie._steps.size() - hattie._step_i])
				Engine.time_scale = 1.0
				print("GARDENTEST: Hattie arrived %s, sitting %s, %.1f m from the table, hops %d" % [hattie.brain.activity.get("arrived", false), hattie.seat != null, hattie.global_position.distance_to(spot), NPC.hops])
				ok = ok and hattie.seat != null
			print("GARDENTEST: ", "PASS" if ok else "FAIL")
			get_tree().quit()
	if args.has("icons"):  # every item's pixel icon: sprite problems + a contact sheet (--icons=path.png)
		var probs := PixelIcons.problems()
		for p in probs:
			print("ICONS: ", p)
		var ids: Array = Progress.ITEMS.keys()
		ids.append_array(["letter", "shell", "feather", "flower", "postcard_1", "mystery_thing"])
		var cols := 8
		var sheet := Image.create(cols * 72 + 8, int(ceil(ids.size() / float(cols))) * 72 + 8, false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0.3, 0.19, 0.11))
		for i in ids.size():
			var img := (PixelIcons.icon(String(ids[i])) as ImageTexture).get_image()
			img.resize(64, 64, Image.INTERPOLATE_NEAREST)
			sheet.blend_rect(img, Rect2i(0, 0, 64, 64), Vector2i(8 + (i % cols) * 72, 8 + (i / cols) * 72))
		if String(args["icons"]) != "":
			sheet.save_png(String(args["icons"]))
		print("ICONS: %d items drawn, %d sprite problems -> %s" % [ids.size(), probs.size(), "PASS" if probs.is_empty() else "FAIL"])
	if args.has("depotcheck"):
		var terr2 := world.get_node("Terrain") as Terrain
		var dp := world.get_node("Locations/RouteZero/Depot") as Building
		print("DEPOT floor y %.2f" % dp.get_floor_y())
		for c in dp.get_children():
			if c is Node3D and (c as Node3D).scene_file_path != "":
				var g3 := (c as Node3D).global_position
				print("DEPOT %s at %s, ground there %.2f" % [c.name, g3.snapped(Vector3.ONE * 0.01), terr2.sample_height(g3.x, g3.z)])
		for dx in [-3.0, 0.0, 3.0]:
			for dz in [-2.5, 0.0, 2.5]:
				var w := dp.global_transform * Vector3(dx, 0, dz)
				print("DEPOT ground at local (%.0f, %.1f): %.2f" % [dx, dz, terr2.sample_height(w.x, w.z)])
	if args.has("roadcheck"):  # farm beds and orchard trees must sit clear of roads and trails
		var terr := world.get_node("Terrain") as Terrain
		var rv := world.get_node("Revival")
		rv.call("_build_plots")
		var bad := 0
		var pts: Array = []
		for i in Story.PLOTS_MAX:
			pts.append(["bed %d" % i, rv.call("_plot_position", i), 1.6])
		for v: Vector2 in rv.get("ORCHARD_ROW"):
			pts.append(["tree", Vector3(v.x, 0, v.y), 1.2])
		for p in pts:
			var q: Vector3 = p[1]
			var rd: float = terr.road_distance_fast(q.x, q.z) - terr.road_width
			var td: float = terr.trail_distance_fast(q.x, q.z) - terr.trail_width
			var sq := PhysicsShapeQueryParameters3D.new()
			var sph := SphereShape3D.new()
			sph.radius = float(p[2]) + 0.4
			sq.shape = sph
			sq.transform = Transform3D(Basis(), Vector3(q.x, terr.height_at(q.x, q.z) + 1.0, q.z))
			sq.collision_mask = 1
			var wild := 0
			for hh in (world as Node3D).get_world_3d().direct_space_state.intersect_shape(sq, 16):
				var cn := hh["collider"] as Node
				if cn and cn.name == "Nature":
					wild += 1
			var clear: bool = rd > p[2] and td > p[2] and wild == 0
			if wild > 0:
				print("ROADCHECK: %s has %d wild trees/rocks on it" % [p[0], wild])
			if not clear:
				bad += 1
			if args.has("roadgrid"):
				print("ROADCHECK: ground at %s: %.2f" % [p[0], terr.height_at(q.x, q.z)])
			print("ROADCHECK: %s at (%.0f, %.0f): road edge %.1f m, trail edge %.1f m %s" % [p[0], q.x, q.z, rd, td, "" if clear else "<-- ON THE PATH"])
		print("ROADCHECK: ", "PASS" if bad == 0 else "FAIL (%d)" % bad)
		if args.has("roadgrid"):  # x 70..130, z 0..60 in 2 m cells: # road, B something built, ~ steep, . free
			var space: PhysicsDirectSpaceState3D = (world as Node3D).get_world_3d().direct_space_state
			for z in range(0, 62, 2):
				var row := "%3d " % z
				for x in range(70, 132, 2):
					var ch := "."
					var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 60, z), Vector3(x, -20, z), 1))
					if terr.road_distance_fast(x, z) < terr.road_width + 0.5:
						ch = "#"
					elif not hit.is_empty() and (hit["collider"] as Node).name != "TerrainBody" and not String((hit["collider"] as Node).name).begins_with("FarmBed"):
						ch = "B"
					elif absf(terr.height_at(x + 1, z) - terr.height_at(x - 1, z)) > 1.0 or absf(terr.height_at(x, z + 1) - terr.height_at(x, z - 1)) > 1.0:
						ch = "~"
					row += ch
				print("GRID ", row)
	if args.has("eyecheck"):  # first person from the very first frames: is your own head ever in view?
		var pl3 := get_tree().get_first_node_in_group("player") as Player
		var bad := 0
		var frames := 0
		for i in 240:
			await get_tree().process_frame
			frames += 1
			if pl3.camera_rig.first_person and pl3.camera_rig.camera.current:
				for n in pl3.visual.find_children("*", "MeshInstance3D", true, false):
					var mi := n as MeshInstance3D
					var model := pl3.visual.model
					var is_body: bool = model != null and ((mi.skin != null or mi.get_parent() == model.skeleton) or (model.head_anchor != null and model.head_anchor.is_ancestor_of(mi)))
					if is_body and mi.is_visible_in_tree() and mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
						bad += 1
						if bad < 4:
							print("EYECHECK: frame %d visible body part %s" % [i, mi.get_path()])
						break
		print("EYECHECK: first person %s (setting %s), frames with your body in view %d / %d" % [pl3.camera_rig.first_person, Settings.first_person, bad, frames])
		print("EYECHECK: ", "PASS" if bad == 0 and pl3.camera_rig.first_person else "FAIL")
	if args.has("givetest"):  # "Give from bag" in a conversation: hands it over, keeps what they won't take
		var nm2 := world.get_node("NPCManager") as NPCManager
		while not nm2.ready_done:
			await get_tree().process_frame
		await get_tree().create_timer(1.0).timeout
		var mabel := world.get_node("Villagers/Mabel") as NPC
		Progress.bag.clear()
		Progress.add_to_bag("apple")
		Progress.add_to_bag("apple")
		Progress.add_to_bag("stone")
		var ui2 := world.get_node("DialogueUI")
		ui2.open(mabel)
		await get_tree().create_timer(0.3).timeout
		var labels: Array = []
		for b in ui2.get("_options").get_children():
			labels.append((b as Button).text)
		var offered: bool = labels.any(func(s: String) -> bool: return s.begins_with("Give from bag"))
		var kinds: Array = (ui2.call("bag_gifts") as Array).map(func(g: Dictionary) -> String: return g["id"])
		var aff0 := mabel.player_affinity
		ui2.call("_give_menu")
		await get_tree().create_timer(0.2).timeout
		var picker: Array = []
		for b in ui2.get("_options").get_children():
			picker.append([(b as Button).text, (b as Button).icon != null])
		ui2.call("give_from_bag", "apple", "Apple")
		await get_tree().create_timer(0.3).timeout
		var reply := String(ui2.get("_text").text)
		var good_g: bool = offered and kinds == ["apple"] and Progress.bag_count("apple") == 1 and Progress.bag_count("stone") == 1 and mabel.player_affinity > aff0 and reply != "" and get_tree().get_nodes_in_group("fish").is_empty()
		print("GIVETEST: offered %s, giftable %s, picker %s, apples left %d, affinity %.2f -> %.2f, reply \"%s\"" % [offered, kinds, picker, Progress.bag_count("apple"), aff0, mabel.player_affinity, reply])
		print("GIVETEST: ", "PASS" if good_g else "FAIL")
		if args.has("shot"):
			ui2.call("_give_menu")
	if args.has("trainingtest"):  # (with --training) walk, jump, V: each lesson ticks off in turn
		var pl2 := get_tree().get_first_node_in_group("player") as Player
		var tr: Node = null
		while tr == null:
			await get_tree().process_frame
			tr = world.get_node_or_null("Training")
		await get_tree().create_timer(0.5).timeout
		var steps: Array = [int(tr.call("step"))]
		var third_at_start: bool = not pl2.camera_rig.first_person
		pl2.global_position += Vector3(4, 0, 0)
		await get_tree().create_timer(0.3).timeout
		steps.append(int(tr.call("step")))
		pl2.velocity.y = pl2.jump_velocity
		for i in 4:
			await get_tree().physics_frame
		await get_tree().process_frame
		steps.append(int(tr.call("step")))
		pl2.camera_rig._set_first_person(true)  # (also leaves the saved setting as it started: first person)
		await get_tree().create_timer(0.3).timeout
		steps.append(int(tr.call("step")))
		var good_t: bool = third_at_start and steps == [0, 1, 2, 3] and Story.flags.has("trained")
		print("TRAININGTEST: starts in third person %s, lessons %s, trained flag %s" % [third_at_start, steps, Story.flags.has("trained")])
		print("TRAININGTEST: ", "PASS" if good_t else "FAIL")
	if args.has("weathertest"):  # 20 simulated years of weather rolls: dry start, no long dry spells, first-of-winter snow
		var ok_w := true
		var worst_gap := 0
		var rainy_total := 0
		for run in 20:
			Weather.reset()
			var last := 0
			var early_rain := false
			var winter_snow := false
			for d in range(1, 29):
				TimeManager.day = d
				for hr in [6, 14]:
					Weather._last_hour = -1
					Weather._on_hour(hr)
					if Weather.kind == "rain":
						if d <= Weather.DRY_DAYS:
							early_rain = true
						if d > Weather.DRY_DAYS:
							worst_gap = maxi(worst_gap, d - maxi(last, Weather.DRY_DAYS))
						last = d
						rainy_total += 1
						if d == 22:
							winter_snow = true
			worst_gap = maxi(worst_gap, 28 - last)
			ok_w = ok_w and not early_rain and winter_snow
		TimeManager.day = 1
		Weather.reset()
		print("WEATHERTEST: 20 years: longest dry spell %d days (max %d), rain/snow half-days per year %.1f, dry first %d days + snow on day 22 every year: %s" % [worst_gap, Weather.MAX_DRY, rainy_total / 20.0, Weather.DRY_DAYS, ok_w])
		print("WEATHERTEST: ", "PASS" if ok_w and worst_gap <= Weather.MAX_DRY else "FAIL")
	if args.has("dogtest"):  # Otis's favour: Biscuit goes missing and stays missing until found
		await get_tree().create_timer(0.5).timeout
		var ev2 := world.get_node("TownEvents")
		var dog2: Dog = null
		var dl: Array = []
		(world.get_node("NPCManager") as NPCManager)._find_all(world, "Dog", dl)
		dog2 = dl[0] if not dl.is_empty() else null
		Story.accept_favour("good_boy")
		ev2.call("plan_day", 5)
		var p1 := dog2.global_position
		var lost1: bool = ev2.call("is_active", "lost_dog") and dog2.state == Dog.State.LOST
		ev2.call("plan_day", 6)
		var lost2: bool = ev2.call("is_active", "lost_dog") and dog2.state == Dog.State.LOST and dog2.global_position.distance_to(p1) < 3.0
		DiscoveryManager.find_secret("good_boy")
		var done: bool = not Story.is_active("good_boy")
		print("DOGTEST: favour taken -> lost next day %s, still lost (same spot) the day after %s, favour done when found %s" % [lost1, lost2, done])
		print("DOGTEST: ", "PASS" if lost1 and lost2 and done else "FAIL")
	if args.has("sittalk"):  # aim at a seated villager: the prompt should be them, not the bench
		var nm2 := world.get_node("NPCManager") as NPCManager
		while not nm2.ready_done:
			await get_tree().process_frame
		await get_tree().create_timer(1.0).timeout
		var pl := get_tree().get_first_node_in_group("player") as Player
		pl.camera_rig.first_person = true  # (this check is about aiming, not the camera setting; not saved)
		var who := world.get_node("Villagers/Mabel") as NPC
		who.brain.finish_activity()
		who.brain.set_process(false)
		var seats: Array = []
		nm2._find_all(world, "Seat", seats)
		var sres := []
		for s: Seat in seats:
			if s.occupant != null or s.get_body() == null or s.get_body().global_position.distance_to(Vector3(0, 2, 0)) > 40.0:
				continue
			who.sit_on(s)
			var t := s.get_sit_transform()
			var fwd := (t.basis.z * Vector3(1, 0, 1)).normalized()
			pl.global_position = t.origin + fwd * 1.5 - Vector3(0, 0.5, 0)
			pl.velocity = Vector3.ZERO
			var to_npc := who.global_position + Vector3(0, 0.9, 0) - (pl.global_position + Vector3(0, 1.6, 0))
			pl.camera_rig.yaw = rad_to_deg(atan2(-to_npc.x, -to_npc.z))
			pl.camera_rig.pitch = rad_to_deg(atan2(to_npc.y, Vector2(to_npc.x, to_npc.z).length()))
			for i in 6:
				await get_tree().physics_frame
			var it := pl.interactor._scan()
			sres.append(it != null and Interactable.find_on(who) == it)
			print("SITTALK: %s on %s -> focus %s" % [who.name, s.get_body().name, it.get_parent().name if it else "nothing"])
			who.stand_up()
			if sres.size() >= 3:
				break
		print("SITTALK: ", "PASS" if not sres.is_empty() and not sres.has(false) else "FAIL")
	if args.has("chatsave"):  # two villagers chatting when you save pick the conversation up again on load
		var nm := world.get_node("NPCManager") as NPCManager
		while not nm.ready_done:
			await get_tree().process_frame
		await get_tree().create_timer(1.0).timeout
		var ok := true
		var a := world.get_node("Villagers/Mabel") as NPC
		var b := world.get_node("Villagers/Gerald") as NPC
		for order in [[a, b], [b, a]]:
			for n: NPC in [a, b]:
				n.brain.finish_activity()
				n.brain.set_process(false)
			var fountain := (world.get_node("Locations/Fernhollow/Fountain") as Node3D).global_position
			var spot := fountain + Vector3(10, 0, 6)
			a.place_at(fountain + Vector3(3, 0, 0), null)
			b.place_at(a.global_position + Vector3(1.3, 0, 0), null)
			b.brain.hold_for(a)
			a.brain.activity = {"name": "socialize", "area": "", "poi": null, "partner": b, "arrived": true, "next_line": 0.0, "rounds": 2, "end": TimeManager.total_minutes() + 30.0}
			a.talk_partner = b
			var sa := a.brain.snapshot()
			var sb := b.brain.snapshot()
			var pa := a.global_position
			# Pretend we loaded: everyone elsewhere, resumes pending.
			for n: NPC in [a, b]:
				n.brain.finish_activity()
				n.brain.release_hold(a)
				n.talk_partner = null
				n.place_at(spot, null)
			a.brain.pending_resume = sa
			b.brain.pending_resume = sb
			var res: Array = []
			for n: NPC in order:
				res.append(n.brain.resume(n.brain.pending_resume))
				n.brain.pending_resume = {}
			var good: bool = sa.get("act") == "socialize" and sb.get("act") == "held" and res == [true, true] \
				and a.brain.current_activity_name() == "socialize" and b.talk_partner == a and a.talk_partner == b \
				and a.global_position.distance_to(pa) < 0.5 and a.global_position.distance_to(b.global_position) < 3.0
			print("CHATSAVE: order %s first: saved %s/%s resumed %s -> %s" % [order[0].name, sa.get("act"), sb.get("act"), res, "ok" if good else "BROKEN"])
			ok = ok and good
		# Someone relaxing at home goes back to sitting at home (not re-planned).
		var relaxer: NPC = null
		for h in [3.0, 8.0, 13.0, 18.0, 21.0]:
			TimeManager.skip_to_hour(h)
			for n: NPC in nm.npcs:
				n.brain._block = n.brain._block_at(TimeManager.get_hours())
				if n.brain._allowed_now("relax") and nm.get_building(n.profile.home_building) != null:
					relaxer = n
					break
			if relaxer:
				break
		if relaxer == null:
			print("CHATSAVE: relax resume: no one may relax at the tried hours (skipped)")
		else:
			relaxer.brain.finish_activity()
			var started := relaxer.brain._start("relax", "", true)
			var sr := relaxer.brain.snapshot()
			relaxer.brain.finish_activity()
			relaxer.place_at(Vector3(0, 3, 40), null)
			var back := relaxer.brain.resume(sr)
			var rgood: bool = started and sr.get("act") == "relax" and back and relaxer.brain.current_activity_name() == "relax" \
				and relaxer.current_building == nm.get_building(relaxer.profile.home_building)
			print("CHATSAVE: %s relaxing at home: saved %s, resumed %s, home again %s -> %s" % [relaxer.name, sr.get("act"), back, relaxer.current_building != null, "ok" if rgood else "BROKEN"])
			ok = ok and rgood
		print("CHATSAVE: ", "PASS" if ok else "FAIL")
		get_tree().quit()
	if args.has("croptest"):  # every crop: seeds exist, grows, harvests into a real item; every recipe's items exist
		await get_tree().create_timer(1.0).timeout
		var ok := true
		for crop in Story.defs["crops"]:
			var cs := Story.crop_spec(crop)
			Story.plant(0, crop)
			var grow := Story.grow_days(crop)
			var growing := Story.plot_state(0)
			TimeManager.day += grow
			var ready := Story.plot_state(0)
			var got := Story.harvest(0)
			var rb := Progress.spawn_item(String(got[0]), "", world, player.global_position + Vector3(0, 2, 2))
			var good := growing == "growing" and ready == "ready" and Progress.ITEMS.has(cs["seed"]) and rb != null
			print("CROPTEST: %s grows %d nights, harvest %d x %s %s" % [crop, grow, int(got[1]), got[0], "ok" if good else "BROKEN"])
			ok = ok and good
			if rb:
				rb.queue_free()
		for dish in Progress.RECIPES:
			for it in Progress.RECIPES[dish]:
				if not Progress.ITEMS.has(it):
					print("CROPTEST: recipe %s needs unknown %s" % [dish, it])
					ok = false
		TimeManager.day = 22  # winter: leeks are hardy, carrots slow down
		print("CROPTEST: winter grow days leek %d carrot %d" % [Story.grow_days("leek"), Story.grow_days("carrot")])
		ok = ok and Story.grow_days("leek") < Story.grow_days("carrot") + 1
		var rw := [world.get_node_or_null("Revival")]
		if rw[0] and not rw[0].has_node("FarmBed1"):
			rw[0].call("_build_plots")
		print("CROPTEST: farm beds built: ", rw[0] != null and rw[0].has_node("FarmBed1"))
		if rw[0] and rw[0].has_node("FarmBed1"):
			Story.plant(1, "leek")
			Story.changed.emit()
			await get_tree().process_frame
			var top := (rw[0].get_node("FarmBed1/Tops").get_child(0) as MeshInstance3D).material_override as StandardMaterial3D
			print("CROPTEST: leek bed leaf colour ", top.albedo_color if top else "(default)")
			ok = ok and top != null
		# The orchard: young -> ripe in season -> resting after picking -> bare in winter; saved with the story.
		TimeManager.day = 8  # first day of summer
		Story.upgrades["orchard"] = true
		Story.orchard = {"planted": 8, "picked": {}}
		rw[0].call("_apply_upgrade", "orchard")
		var states: Array = [Story.tree_state(0)]
		TimeManager.day = 11
		states.append(Story.tree_state(0))
		var picked := Story.pick_tree(0)
		states.append(Story.tree_state(0))
		var saved := Story.to_dict()
		Story.from_dict(JSON.parse_string(JSON.stringify(saved)))
		states.append(Story.tree_state(0))
		TimeManager.day = 13
		states.append(Story.tree_state(0))
		TimeManager.day = 23  # winter
		states.append(Story.tree_state(0))
		var bad_jobs: Array = []
		for job in Story.defs["jobs"]:
			var g := String(job["goal"]).split(":")
			var known_npc := false
			for n in get_tree().get_nodes_in_group("npc"):
				known_npc = known_npc or (n as NPC).profile.id == g[1]
			if g[0] == "give" and (not Progress.ITEMS.has(g[2]) or not known_npc):
				bad_jobs.append(job["id"])
		Story.projects["farm_fields"] = 1
		Story.flags["bakery_open"] = true
		TimeManager.day = 9
		Story.bakery = {}
		var summer_pool := {}
		for d in range(8, 15):
			TimeManager.day = d
			Story.bakery = {}
			for it in Story.bakery_order()["need"]:
				summer_pool[it] = true
		print("CROPTEST: bad jobs %s, summer bakery asks for %s, season job ok %s" % [bad_jobs, summer_pool.keys(), Story.meets("season:summer|autumn") and not Story.meets("season:winter")])
		ok = ok and bad_jobs.is_empty() and (summer_pool.has("strawberries") or summer_pool.has("cherries") or summer_pool.has("pear") or summer_pool.has("plum"))
		# Mastery: every crop grown + every fish caught -> two keepsake jackets, once each.
		Story._running = true
		for crop in Story.defs["crops"]:
			Story.flags["grew_" + crop] = true
		for fish in Progress.FISH:
			Progress.fish_log[fish] = {"count": 1, "best": 1.0}
		var before_m := Progress.jackets.size()
		Story.check_mastery()
		Story.check_mastery()
		var got_m: bool = Progress.jackets.has("m_grower") and Progress.jackets.has("m_angler") and Progress.jackets.size() == before_m + 2 and not Progress.jackets.has("m_fernhollow")
		print("CROPTEST: mastery jackets grower+angler only once: ", got_m)
		ok = ok and got_m
		var trees_built: bool = rw[0].has_node("FruitTree3")
		print("CROPTEST: orchard states %s, picked %s, trees built %s" % [states, picked, trees_built])
		ok = ok and states == ["young", "ready", "resting", "resting", "ready", "bare"] and picked.size() == 2 and trees_built and Progress.ITEMS.has("plum")
		print("CROPTEST: ", "PASS" if ok else "FAIL")
		get_tree().quit()
	if args.has("bondtest"):  # friendship: gift falloff, birthdays, milestone keepsakes, save round-trip
		await get_tree().create_timer(1.0).timeout
		var ok := true
		var mabel := world.get_node("Villagers/Mabel") as NPC
		mabel.memory["met"] = true
		var w: Array = [Bonds.gift_weight(mabel), Bonds.gift_weight(mabel), Bonds.gift_weight(mabel)]
		print("BONDTEST: gift weights today ", w)
		ok = ok and (w == [1.0, 0.5, 0.0] or w == [2.0, 0.5, 0.0])
		var bd := 0
		for d in range(1, 29):
			if Bonds.is_birthday("mabel", d):
				bd = d
		print("BONDTEST: Mabel's birthday is day %d (%s)" % [bd, Bonds.birthday_text("mabel")])
		ok = ok and bd == 3 and Bonds.is_birthday("mabel", 31) and not Bonds.is_birthday("mabel", 4)
		var furn_before := int(Progress.furniture.get("armchair", 0))
		mabel.player_affinity = 0.35
		mabel.change_affinity(0.1)
		var line1 := Bonds.take_moment(mabel)
		mabel.change_affinity(0.4)
		var line2 := Bonds.take_moment(mabel)
		var again := Bonds.take_moment(mabel)
		print("BONDTEST: friend moment: %s | close moment: %s | repeat: '%s'" % [line1.left(40), line2.left(40), again])
		ok = ok and line1 != "" and line2 != "" and again == ""
		ok = ok and int(Progress.furniture.get("armchair", 0)) == furn_before + 1 and Progress.jackets.has("mabel")
		var missing: Array = []
		for n: NPC in get_tree().get_nodes_in_group("npc"):
			var s := Bonds.spec(n.profile.id)
			if n.profile.id != "visitor" and (s.is_empty() or not Progress.JACKETS.has(String(s["close"]["jacket"])) or not Progress.FURNITURE.has(String(s["friend"]["furniture"]))):
				missing.append(n.profile.id)
		print("BONDTEST: villagers missing bond data: ", missing)
		ok = ok and missing.is_empty()
		var snap := SaveGame.collect(world)
		var text := JSON.stringify(snap)
		mabel.memory.erase("bond_close")
		Progress.jackets.erase("mabel")
		var parsed: Variant = JSON.parse_string(text)
		SaveGame.apply(world, parsed)
		ok = ok and mabel.memory.has("bond_close") and Progress.jackets.has("mabel")
		print("BONDTEST: after reload bond_close=%s jacket=%s" % [mabel.memory.get("bond_close"), Progress.jackets.has("mabel")])
		print("BONDTEST: ", "PASS" if ok else "FAIL")
		get_tree().quit()
	if args.has("savesafety"):  # a save survives being damaged: the backup takes over
		await get_tree().create_timer(1.0).timeout
		var p := SaveGame.path()
		var first := SaveGame.save_game()
		Progress.add_coins(7)
		var second := SaveGame.save_game()
		var good := SaveGame.peek()
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_string("{\"time\": {\"day\": ")  # a save cut off half-way through writing
		f.close()
		var rescued := SaveGame.peek()
		var third := SaveGame.save_game()  # and saving again repairs it
		var after := SaveGame.peek()
		var tmp_left := FileAccess.file_exists(p + ".tmp")
		print("SAVESAFETY: saved %s/%s, damaged file -> backup used: %s (day %s), saved again %s, readable %s, no temp file left %s" % [first, second,
			not rescued.is_empty(), (rescued.get("time", {}) as Dictionary).get("day", "?"), third, not after.is_empty(), not tmp_left])
		print("SAVESAFETY: %s" % ("PASS" if first and second and not good.is_empty() and not rescued.is_empty() and third and not after.is_empty() and not tmp_left else "FAIL"))
		get_tree().quit()
	if args.has("shadows"):  # --shadows=0|1|2 for this run only (not saved): bench each quality
		Settings.shadow_quality = int(args["shadows"])
		Settings.apply()
	if args.has("reachtest"):  # --reachtest[=jump velocity]: run at each giant mushroom, jumping; can you get on top?
		if String(args["reachtest"]).is_valid_float():
			player.jump_velocity = float(args["reachtest"])
		await get_tree().create_timer(1.0).timeout
		(world.get_node("Regions") as RegionStreamer).wake_all()
		for m in world.find_children("*", "StaticBody3D", true, false):
			if not (m as Node).has_node("BounceArea"):
				continue
			# Hop up the toadstool steps one at a time, then onto the cap: a jump at a
			# time, steering at the next top the way a player would.
			var mp := (m as Node3D).global_position
			var tops: Array = (m.get("step_tops") as Array).duplicate()
			tops.append(mp + Vector3(0, 2.7, 0))
			var first: Vector3 = tops[0]
			var out := Vector3(first.x - mp.x, 0, first.z - mp.z).normalized()
			var start := first + out * 1.6
			start.y = terrain.sample_height(start.x, start.z) + 0.2
			player.global_position = start
			player.velocity = Vector3.ZERO
			for k in 15:
				await get_tree().physics_frame
			var made := 0
			var peak := 0.0
			for target: Vector3 in tops:
				var to := Vector3(target.x - player.global_position.x, 0, target.z - player.global_position.z)
				player.camera_rig.yaw = rad_to_deg(atan2(-to.x, -to.z))  # (the camera looks down its -Z)
				Input.action_press("move_forward")
				Input.action_press("jump")
				for k in 70:
					await get_tree().physics_frame
					if k == 4:
						Input.action_release("jump")
					peak = maxf(peak, player.global_position.y - mp.y)
					if Vector2(target.x - player.global_position.x, target.z - player.global_position.z).length() < 0.25:
						Input.action_release("move_forward")
					if k > 10 and player.is_on_floor():
						break
				Input.action_release("move_forward")
				for k in 10:
					await get_tree().physics_frame
				if player.global_position.y < target.y - 0.2 and peak < 5.0:
					break
				made += 1
				if peak > 5.0:
					break  # bounced!
			print("REACH %s: %d of %d hops (steps then cap), highest %.1f m above its base%s" % [m.name, made, tops.size(), peak, "  BOING" if peak > 5.0 else ""])
		get_tree().quit()
	if args.has("solecheck"):  # how far the body's soles sit below the player's feet (rest pose)
		await get_tree().create_timer(1.0).timeout
		var m := player.visual.model
		if m:
			var aabb := m.body_mesh.global_transform * m.body_mesh.get_aabb()
			print("SOLES: mesh bottom %.3f m vs feet %.3f m (diff %.3f), foot bones L %.3f R %.3f" % [aabb.position.y, player.global_position.y,
				aabb.position.y - player.global_position.y, m.bone_world("Foot.L").y - player.global_position.y, m.bone_world("Foot.R").y - player.global_position.y])
		get_tree().quit()
	if args.has("voicesample"):  # --voicesample=file.wav : every villager saying a line, one after another
		var all := PackedFloat32Array()
		for n in get_tree().get_nodes_in_group("npc"):
			var p := (n as NPC).profile
			print("VOICE: %s pitch %.2f speed %.1f" % [p.id, p.voice_pitch, p.voice_speed])
			all.append_array(SoundBank.render_babble("Oh, hello there! Lovely to see you. Have you heard the news?", p))
			all.resize(all.size() + int(0.6 * SoundBank.RATE))
		SoundBank.save_wav(all, String(args["voicesample"]))
		print("VOICE: saved ", args["voicesample"])
	if args.has("rowing"):  # out in the bay in your own rowboat, heading for Gull Rock
		var bay := world.get_node("Bay") as TheBay
		Story.flags["silas_home"] = true
		bay.sync(false)
		Progress.add_coins(200)
		bay.buy_boat()
		bay.boat.place(Vector2(392, -12), deg_to_rad(-100.0))
		await get_tree().physics_frame
		player.global_position = bay.boat.global_position + Vector3(0, 1, 0)
		bay.boat.seat.interact(player)
		if args.has("boatfish"):  # ...with a line out over the side
			Progress.add_to_bag("fishing_rod")
			await get_tree().create_timer(0.5).timeout
			bay.boat.fish_action(player)
	if args.has("snow"):  # winter, snowing, snow already lying (screenshots): use with --day=24
		Weather.set_now("rain")
		Weather.snow_cover = 0.95
	if args.has("finale"):  # jump to the finale: the light comes down over the stones
		Story.state["radio_sings"] = {"step": 1, "count": 0, "done": false}
		Story.flags["radio_sang"] = true
		var stones := world.get_node("Locations/LookoutHill/StandingStones") as Node3D
		player.global_position = stones.global_position + Vector3(0, 0.5, 9)
		(world.get_node("Finale") as Finale).begin()
	if args.has("epilogue"):  # straight to the epilogue (=stay|go); add --epilogue_auto=secs to page through
		Story.flags["ending_" + String(args["epilogue"])] = true
		Story.flags["ending"] = true
		var epi := world.get_node("Epilogue") as Epilogue
		epi.play(String(args["epilogue"]))
		if args.has("epilogue_keys"):  # press E through every shot, then Keep playing, and report
			var presses := 0
			while epi._end == null and presses < 20:
				await get_tree().create_timer(3.2).timeout
				var ev := InputEventAction.new()
				ev.action = "interact"
				ev.pressed = true
				Input.parse_input_event(ev)
				presses += 1
			await get_tree().create_timer(2.0).timeout
			print("EPILOGUE: end screen after %d presses, completed flag %s, save says %s" % [presses, Story.flags.has("the_end"), SaveGame.describe(SaveGame.peek()).get_slice("Â·", 0)])
			epi._keep_playing()
			await get_tree().create_timer(2.5).timeout
			print("EPILOGUE: keep playing -> input unlocked %s, player camera %s, time running %s, overlay gone %s" % [not EventBus.input_locked, player.camera_rig.camera.current, TimeManager.running, not epi.visible])
			get_tree().quit()
	if args.has("boardtab"):  # open the Town Board on a tab (screenshots), e.g. --boardtab=4
		var bui := world.get_node("BoardUI")
		bui.call("open")
		(bui.get("_tabs") as TabContainer).current_tab = int(args["boardtab"])
	if args.has("cardtest"):  # show the message area and an achievement card (screenshots)
		EventBus.achievement.emit("The Gnome Problem", "Favour done", "achievement")
		for m in ["Town spirit +3", "Town spirit +5", "Radio: Static... then, faintly, a polka.", "Radio: Static... then, faintly, a polka."]:
			EventBus.notify.emit(m)
	if args.has("nohud"):  # clean screenshots: hide every on-screen UI layer
		for c in world.get_children():
			if c is CanvasLayer:
				(c as CanvasLayer).visible = false
	if args.has("projects"):  # --projects=all or --projects=square,farm_repair (for screenshots)
		var want := String(args["projects"])
		Progress.add_coins(5000)
		Story.state["arrival"] = {"step": 9, "count": 0, "done": true}
		Story.revival = 30
		for pid in Story.defs["projects"]:
			if want == "all" or want.split(",").has(pid):
				Story.fund(pid)
	if args.has("friends"):  # everyone met, friendships spread from new to good friend (journal screenshots)
		var nm := get_tree().get_first_node_in_group("npc_manager") as NPCManager
		while nm and nm.npcs.is_empty():
			await get_tree().physics_frame
		var i := 0
		for n: NPC in get_tree().get_nodes_in_group("npc"):
			if n.profile.id != "visitor":
				n.memory["met"] = true
				n.player_affinity = 0.1 + 0.07 * i
				i += 1
	if args.has("collectall"):  # every collectible found, Project Lantern donated (museum screenshots)
		Story.flags["lantern_exhibit"] = true
		for set_id in DiscoveryManager.COLLECTIONS:
			for item_id in DiscoveryManager.COLLECTIONS[set_id]["items"]:
				DiscoveryManager.collect(set_id, item_id)
	if args.has("farmdemo"):  # all upgrades, beds full of ripe carrots and pumpkins (for screenshots)
		for uid in Story.defs["upgrades"]:
			Story.buy_upgrade(uid)
		if Story.upgrades.has("orchard"):
			Story.orchard["planted"] = -10  # long settled in
		for i in Story.plot_count():
			var crops: Array = Story.defs["crops"].keys()
			Story.plant(i, String(crops[i % crops.size()]))
			Story.plots[i]["planted"] = 0  # long enough ago to be ripe
		Story.changed.emit()
		for it in ["carrot", "carrot", "apple", "apple", "bread", "fish", "pumpkin"]:
			Progress.add_to_bag(it)
	if args.has("hour"):
		TimeManager.minutes = float(args["hour"]) * 60.0
		TimeManager.advance(0.0)
	if args.has("freeze") or args.has("shot"):
		TimeManager.running = false
	if args.has("weather"):
		Weather.set_now(String(args["weather"]))
	if args.has("body"):
		Progress.body = String(args["body"])  # dev flag: any body, locked costumes too
		Progress.set_body(Progress.body)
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
	if args.has("frame"):  # --frame=<species>: a close-up of the first animal of that kind (screenshots)
		for a in get_tree().get_nodes_in_group("animals"):
			if (a as Animal).species == String(args["frame"]):
				var at := (a as Node3D).global_position
				var cam := Camera3D.new()
				cam.fov = 45.0
				world.add_child(cam)
				cam.global_position = at + Vector3(1.3, 0.55, 0.9)
				cam.look_at(at + Vector3(0, 0.15, 0))
				cam.make_current()
				break
	if args.has("horse"):  # on Clover's back in her meadow (screenshots)
		var horse := get_tree().get_first_node_in_group("horse") as RideableHorse
		if horse:
			player.global_position = horse.global_position + Vector3(0, 0.3, 0)
			await get_tree().physics_frame
			horse.mount(player)
	if args.has("doorway"):  # Mabel and Gerald passing in her doorway (screenshot)
		_stage_doorway(world, player)
	if args.has("flag"):  # set story flags (screenshots), e.g. --flag=bus_runs
		for fl in String(args["flag"]).split(","):
			Story.set_flag(fl)
	if args.has("lineup"):  # every imported animal model in a row beside the player, side-on (scale/facing check)
		var i := 0
		for sp in AnimalModel.MODELS:
			var am := AnimalModel.build(String(sp))
			if am == null:
				continue
			world.add_child(am)
			var at := player.global_position + Vector3(-6.0 + i * 2.4, 0, -5.0)
			am.global_position = Vector3(at.x, terrain.sample_height(at.x, at.z), at.z)
			am.rotation.y = PI * 0.5  # facing -X: side-on to a camera looking north
			am.play_for(String(args.get("lineup", "Idle")) if String(args.get("lineup", "")) != "" else "Idle")
			var tag := Label3D.new()
			tag.text = String(sp)
			tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			tag.position.y = 2.6
			am.add_child(tag)
			i += 1
		var lc := Camera3D.new()
		world.add_child(lc)
		lc.global_position = player.global_position + Vector3(2.0, 2.2, 3.5)
		lc.look_at(player.global_position + Vector3(2.0, 0.8, -5.0))
		lc.make_current()
	if args.has("folk"):  # --folk[=a,b,c]: villagers in a row facing the camera (hats, hair, beards check)
		var ids := String(args["folk"]).split(",", false) if not String(args["folk"]) in ["", "true"] else PackedStringArray(["gerald", "silas", "dot", "visitor", "otis", "ada", "rowan", "mabel", "nell", "teddy"])
		var mgr := world.get_node("NPCManager") as NPCManager
		while not mgr.ready_done:
			await get_tree().process_frame
		var base := player.global_position + Vector3(0, 0, -4.0)
		base.y = terrain.sample_height(base.x, base.z)
		var k := 0
		for id in ids:
			var n := world.get_node_or_null("Villagers/" + String(id).capitalize()) as NPC
			if n == null:
				continue
			n.set_active(true)
			n.brain.set_process(false)
			n.brain.finish_activity()
			var at := base + Vector3((k - (ids.size() - 1) * 0.5) * 1.1, 0, 0)
			at.y = terrain.sample_height(at.x, at.z)
			n.place_at(at, null)
			n.visual.rotation.y = PI  # facing +Z, towards the camera
			k += 1
		player.visible = false
		var fc := Camera3D.new()
		world.add_child(fc)
		fc.fov = 40.0
		fc.global_position = base + Vector3(0, 1.5, 4.0 + ids.size() * 0.75)
		fc.look_at(base + Vector3(0, 1.2, 0))
		fc.make_current()
	if args.has("selfie"):
		# A camera in front of the player, looking back at them (outfit screenshots).
		await get_tree().create_timer(0.5).timeout
		var front := -player.visual.global_basis.z.normalized()
		var sc := Camera3D.new()
		world.add_child(sc)
		sc.global_position = player.global_position + front * 2.8 + Vector3(0, 1.4, 0)
		sc.look_at(player.global_position + Vector3(0, 1.0, 0))
		sc.make_current()
	if args.has("use"):
		# Interact with things before a screenshot, e.g. --use=Locations/HollowFarm/BarnLever/Switch
		for path in String(args["use"]).split(","):
			var target := world.get_node_or_null(path) as Interactable
			if target:
				target.interact(player)
		await get_tree().create_timer(1.0).timeout
	if args.has("bagfill"):  # a bag with a few of everything (screenshots)
		for id in ["carrot", "apple", "fish", "bread", "berries", "mushrooms", "flat_stone", "kite", "pumpkin_pie", "seeds_carrot", "bait"]:
			Progress.bag.append({"id": id, "name": Progress.item_display_name(id)})
	if args.has("bag"):
		world.get_node("BagUI").call("open")
	if args.has("cozy"):  # --cozy=roast|berries|snowman|swing : set one of the little activities up for a screenshot
		var cz := world.get_node("CozySpots") as CozySpots
		var what := String(args["cozy"])
		await get_tree().create_timer(0.5).timeout
		cz.refresh()  # (after --day, which sets the date without a new morning)
		match what:
			"roast":
				var cf := world.get_node("Locations/Campsite/Campfire") as Node3D
				player.global_position = cf.global_position + Vector3(1.6, 0.3, 0.6)
				player.camera_rig.yaw = rad_to_deg(atan2(-(-1.6), -(-0.6)))
				await get_tree().physics_frame
				cf.set("lit", true)
				cf.call("_apply")
				cf.call("_start_roast")
			"berries":
				await get_tree().create_timer(0.3).timeout
				var bush := cz._bushes[int(args.get("bush", "1"))][0] as Node3D
				var bc := Camera3D.new()
				world.add_child(bc)
				bc.global_position = bush.global_position + Vector3(2.2, 1.6, 2.2)
				bc.look_at(bush.global_position + Vector3(0, 0.5, 0))
				bc.make_current()
			"snowman":
				for i in CozySpots.SNOW_SPOTS.size():
					(Progress.cozy.get_or_add("snowmen", {}) as Dictionary)[str(i)] = 4
				cz.refresh()
			"swing":
				player.global_position = Vector3(CozySpots.SWING.x + 0.6, terrain.sample_height(CozySpots.SWING.x + 0.6, CozySpots.SWING.y) + 0.3, CozySpots.SWING.y)
				player.camera_rig.yaw = 90.0
				await get_tree().create_timer(0.6).timeout
				cz._swing(player)
			"mushrooms":  # (with --day=17, autumn)
				await get_tree().create_timer(0.3).timeout
				var mp := cz._patches[int(args.get("bush", "0"))][0] as Node3D
				var mc := Camera3D.new()
				world.add_child(mc)
				mc.global_position = mp.global_position + Vector3(1.0, 0.8, 1.0)
				mc.look_at(mp.global_position + Vector3(0, 0.05, 0))
				mc.make_current()
			"kite":
				player.global_position = Vector3(-84, terrain.sample_height(-84, 44) + 0.3, 44)
				await get_tree().physics_frame
				var kt := _spawn_item(world, "res://scenes/props/kite.tscn", player.global_position + Vector3(0, 1, 0))
				player.interactor.pick_up(Interactable.find_on(kt) as Carryable)
				await get_tree().physics_frame
				kt.call("on_use", player)
				var wa := TimeManager.day * 1.3
				player.camera_rig.yaw = rad_to_deg(atan2(-cos(wa), -sin(wa)))
				player.camera_rig.pitch = 32.0
	if args.has("shop"):  # --shop=mabel|nell : the shop window (screenshots)
		Progress.add_coins(60)
		world.get_node("ShopUI").call("open_vendor", "mabel" if String(args["shop"]) in ["", "true"] else String(args["shop"]))
	if args.has("cam"):  # --cam=x,y,z,lookx,looky,lookz : a free camera for screenshots
		var cv := String(args["cam"]).split(",")
		var fc := Camera3D.new()
		world.add_child(fc)
		fc.global_position = Vector3(float(cv[0]), float(cv[1]), float(cv[2]))
		fc.look_at(Vector3(float(cv[3]), float(cv[4]), float(cv[5])))
		fc.make_current()
	if args.has("kitchen"):  # the farmhouse stove's cooking window (screenshots)
		for it in ["carrot", "carrot", "apple", "apple", "bread", "fish"]:
			Progress.add_to_bag(it)
		world.get_node("KitchenUI").call("open")
	if args.has("pause"):
		var pm := world.get_node("PauseMenu")
		pm.call("open")
		var tabs := pm.find_children("*", "TabContainer", true, false)
		if not tabs.is_empty():
			var tc := tabs[0] as TabContainer
			for i in tc.get_tab_count():
				if tc.get_tab_title(i).begins_with(String(args["pause"])):  # (--pause=Hidden for "Hidden (???)")
					tc.current_tab = i
	if args.has("ride"):
		var pt := world.get_node("Pastimes") as Pastimes
		pt.give_bike()
		pt.bike().mount(player)
	if args.has("side"):
		# A camera beside the player that follows them (riding/pose checks), e.g. --side=3.5
		if args.has("sidepos"):  # ...out in the open first, e.g. --sidepos=-20,60
			var sp := String(args["sidepos"]).split(",")
			var tr := world.get_node("Terrain") as Terrain
			player.global_position = Vector3(float(sp[0]), tr.sample_height(float(sp[0]), float(sp[1])) + 0.3, float(sp[1]))
			player.camera_rig.yaw = float(sp[2]) if sp.size() > 2 else 0.0
			(world.get_node("Regions") as RegionStreamer).update_now()
		var sc2 := Camera3D.new()
		sc2.name = "SideCam"
		world.add_child(sc2)
		sc2.make_current()
		var dist := float(args["side"]) if String(args["side"]).is_valid_float() else 3.5
		var follow := func() -> void:
			var right := player.visual.global_basis.x.normalized()
			sc2.global_position = player.global_position + right * dist + Vector3(0, 1.3, 0)
			sc2.look_at(player.global_position + Vector3(0, 1.0, 0))
		follow.call()
		get_tree().process_frame.connect(follow)
	if args.has("selftest"):
		await _selftest(world, player)
	if args.has("storytest"):
		await _story_test(world, player)
	if args.has("fairplay"):  # --fairplay[=days]: an honest playthrough bot (no free coins)
		var days := int(args["fairplay"]) if String(args["fairplay"]).is_valid_int() else 60
		await load("res://scripts/autoload/dev_fairplay.gd").new().run(get_tree(), world, player, days)
	if args.has("savecheck"):
		while not (world.get_node("NPCManager") as NPCManager).ready_done:
			await get_tree().process_frame
		await get_tree().process_frame
		_save_check(world, player)
	if args.has("clutter"):  # --clutter=N: N loose objects strewn about town and the farm (stress test)
		var scenes := ["res://scenes/props/apple.tscn", "res://scenes/props/crate.tscn", "res://scenes/props/carrot.tscn", "res://scenes/props/bread.tscn", "res://scenes/props/flat_stone.tscn"]
		var n := int(args["clutter"])
		for i in n:
			var s := String(scenes[i % scenes.size()])
			if not ResourceLoader.exists(s):
				continue
			var at := Vector3(randf_range(-25, 25), 0, randf_range(0, 45)) if i % 2 == 0 else Vector3(randf_range(75, 105), 0, randf_range(20, 50))
			at.y = terrain.sample_height(at.x, at.z) + 0.6
			_spawn_item(world, s, at)
		print("CLUTTER: %d objects added (%d items in the world)" % [n, get_tree().get_nodes_in_group("items").size()])
		await get_tree().create_timer(3.0).timeout  # let them settle
	if args.has("bench"):
		await _bench(world, player)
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
		if args.has("talkwall"):  # back up against the wall behind you first (conversation camera check)
			if args.has("thirdperson"):
				player.camera_rig.first_person = false
				player.camera_rig._hide_body(false)
			var away := (player.global_position - npc.global_position) * Vector3(1, 0, 1)
			var from := player.global_position + Vector3(0, 1.0, 0)
			var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + away.normalized() * 12.0, 1, [player.get_rid()]))
			if not hit.is_empty():
				player.global_position = (hit["position"] as Vector3) - away.normalized() * 0.45 - Vector3(0, 1.0, 0) + Vector3(0, 0.1, 0)
				print("DevTools: backed up %.1f m from %s" % [player.global_position.distance_to(npc.global_position), npc.name])
			await get_tree().create_timer(0.3).timeout
		world.get_node("DialogueUI").open(npc)
		if args.has("talkwall"):
			await get_tree().create_timer(1.0).timeout
			print("DevTools: conversation camera face-to-face = %s, side %.0f, room R %.1f L %.1f, spring hit %.1f" % [player.camera_rig._talk_close, player.camera_rig._talk_side, player.camera_rig._shoulder_room(1.0), player.camera_rig._shoulder_room(-1.0), player.camera_rig.spring.get_hit_length()])
	if args.has("thirdperson"):  # this shot only: doesn't change the saved setting
		player.camera_rig.first_person = false
		player.camera_rig._hide_body(false)
	if args.has("grab"):  # pick up the nearest liftable thing (see how it's held)
		var best: Carryable = null
		for n in world.find_children("*", "Carryable", true, false):
			var c := n as Carryable
			var rb := c.get_rigid_body()
			if rb and rb.mass <= c.max_lift_mass and (best == null or rb.global_position.distance_to(player.global_position) < best.get_rigid_body().global_position.distance_to(player.global_position)):
				best = c
		if best:
			var rb := best.get_rigid_body()
			print("DevTools: grabbing %s %.1f m away" % [rb.name, rb.global_position.distance_to(player.global_position)])
			rb.global_position = player.global_position + Vector3(0, 1.0, 0) + player.camera_rig.get_flat_basis() * Vector3.FORWARD * 0.8
			player.interactor.pick_up(best)
	if args.has("hold"):  # keep keys held, e.g. --hold=move_forward,sprint (see a swim stroke, a run...)
		for act in String(args["hold"]).split(","):
			Input.action_press(act)
	var frames := int(args.get("frames", "60"))
	for i in frames:
		await get_tree().process_frame
		if args.has("jump") and i == frames - int(args.get("jumpframes", "20")):
			player.velocity.y = player.jump_velocity  # jump just before the screenshot
	if args.has("shot"):
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(String(args["shot"]))
		print("DevTools: saved screenshot ", args["shot"])
	if args.has("quit"):
		get_tree().quit()


## Milestones 11-13: the story, favours, jobs, projects, farm, stall, dialogue,
## villager bodies, saving, and both endings.
func _story_test(world: Node, player: Player) -> void:
	var manager := world.get_node("NPCManager") as NPCManager
	while not manager.ready_done:
		await get_tree().process_frame
	var result := {"ok": true}  # lambdas capture by value, so keep the flag in a dictionary
	var check := func(label: String, cond: bool) -> void:
		print("STORYTEST: %s %s" % ["ok  " if cond else "FAIL", label])
		if not cond:
			result["ok"] = false
	check.call("data loaded (%d quests, %d favours, %d jobs, %d projects)" % [Story.defs["quests"].size(), Story.defs["favours"].size(), Story.defs["jobs"].size(), Story.defs["projects"].size()], Story.defs["quests"].size() >= 6)
	check.call("chapter 1 started by itself", Story.is_active("arrival"))
	DiscoveryManager.discover_location("fernhollow", "Fernhollow")
	check.call("walked into town -> step 2 (talk to Mabel)", Story.current_step("arrival").get("goal", "") == "talk:mabel")
	check.call("Mabel has a '!' for you", Story.has_news_for(world.get_node("Villagers/Mabel") as NPC))
	check.call("Mabel's story line", Story.talk_line("mabel").begins_with("A deed?"))
	DiscoveryManager.discover_location("farm", "Hollow Farm")
	var ledger := world.get_node("Locations/HollowFarm/Farmhouse/FarmLedger/Readable") as Readable
	ledger.interact(player)
	EventBus.input_locked = false
	check.call("ledger read -> chapter 1 done, farm owned", Story.is_done("arrival") and Progress.owns("farm"))
	check.call("chapter 2 + 3 started", Story.is_active("decline") and Story.is_active("lights"))
	var board := world.get_node("BoardUI")
	board.call("open")
	board.call("close_window")
	check.call("council notice read -> talk to Otis", Story.current_step("decline").get("goal", "") == "talk:otis")
	Story.talk_line("otis")
	var gerald := world.get_node("Villagers/Gerald") as NPC
	gerald.memory["met"] = true
	check.call("Gerald offers a favour", Story.available_favours(gerald).has("gnome"))
	for f in ["gnome", "stall_stock", "lost_sole"]:
		Story.accept_favour(f)
	Story.on_give("gerald", "gnome")
	for i in 3:
		Story.on_give("hattie", "carrot")
	check.call("Hattie counts carrots (wants more after 3? %s)" % Story.wants("hattie", "carrot"), not Story.wants("hattie", "carrot"))
	Story.on_give("toby", "boot")
	check.call("three favours done (%d), town spirit %d -> %s" % [Story.favours_done(), Story.revival, Story.stage_name()], Story.favours_done() == 3 and Story.stage() >= 1)
	check.call("chapter 2 done -> chapter 4 started", Story.is_done("decline") and Story.is_active("signs_of_life"))
	Progress.add_coins(1000)
	for pid in ["farm_repair", "square", "farm_fields", "produce_stall", "post_office"]:
		check.call("fund " + pid, Story.fund(pid))
	await get_tree().process_frame
	var farmhouse := world.get_node("Locations/HollowFarm/Farmhouse") as Building
	check.call("farmhouse repaired, has a bed", not farmhouse.abandoned and farmhouse.get_node_or_null("YourBed") != null)
	var po := world.get_node("Locations/Fernhollow/PostOffice") as Building
	check.call("post office unlocked 9-5", po.get_door() != null and not po.get_door().locked)
	check.call("chapter 4 at 'tell Mabel' (stage %s)" % Story.stage_name(), Story.current_step("signs_of_life").get("goal", "") == "talk:mabel")
	Story.talk_line("mabel")
	check.call("chapter 4 done, cap reward", Story.is_done("signs_of_life") and Progress.hats.has("cap"))
	# Farm beds and the stall.
	var revival := world.get_node("Revival")
	revival.call("_use_plot", 0, player)
	check.call("planted bed 0", Story.plot_state(0) == "growing")
	TimeManager.advance(TimeManager.MINUTES_PER_DAY)
	check.call("next day: ready", Story.plot_state(0) == "ready")
	var before := Progress.bag.filter(func(it: Dictionary) -> bool: return it["id"] == "carrot").size()
	revival.call("_use_plot", 0, player)
	var after := Progress.bag.filter(func(it: Dictionary) -> bool: return it["id"] == "carrot").size()
	check.call("harvested %d carrots" % (after - before), after - before >= 3)
	revival.call("_use_stall")
	check.call("stall stocked (%d)" % (Story.stall["stock"] as Array).size(), (Story.stall["stock"] as Array).size() >= 3)
	TimeManager.advance(TimeManager.MINUTES_PER_DAY)
	var takings := int(Story.stall["takings"])
	var coins := Progress.coins
	revival.call("_use_stall")
	check.call("overnight takings %d collected" % takings, takings > 0 and Progress.coins == coins + takings)
	# Odd jobs.
	var offers := Story.todays_jobs()
	check.call("3 odd jobs today %s" % [offers], offers.size() == 3)
	var job := String(offers[0])
	Story.take_job(job)
	var goal := String(Story._job(job)["goal"]).split(":")
	coins = Progress.coins
	for i in (int(goal[3]) if goal.size() > 3 else 1):
		Story.on_give(goal[1], goal[2])
	check.call("job '%s' paid %d" % [job, Progress.coins - coins], Progress.coins > coins and (Story.jobs["done"] as Array).has(job))
	# Milestone 15: upgrades, crops, cooking, post rounds, the Harvest Fair.
	Progress.add_coins(1000)
	for uid in ["kitchen", "sprinklers", "more_beds", "stall_sign", "stall_big", "parcel_bag"]:
		check.call("upgrade " + uid, Story.buy_upgrade(uid))
	await get_tree().process_frame
	check.call("12 beds, bed 7 visible", Story.plot_count() == 12 and (revival.get_node("FarmBed7") as Node3D).visible)
	check.call("stove in the farmhouse", world.get_node_or_null("Locations/HollowFarm/Farmhouse/Stove") != null)
	Progress.bag.clear()
	Progress.add_to_bag("seeds_pumpkin")
	revival.call("_use_plot", 7, player)
	check.call("pumpkin planted from seeds (%s, %d nights with sprinklers)" % [Story.plots[7]["crop"], Story.grow_days("pumpkin")], Story.plots[7]["crop"] == "pumpkin" and Progress.bag_count("seeds_pumpkin") == 0)
	TimeManager.advance(TimeManager.MINUTES_PER_DAY)
	revival.call("_use_plot", 7, player)
	check.call("harvested %d pumpkins, green_thumb" % Progress.bag_count("pumpkin"), Progress.bag_count("pumpkin") >= 3 and DiscoveryManager.has_secret("green_thumb"))
	for it in ["carrot", "carrot", "apple"]:
		Progress.add_to_bag(it)
	check.call("cook carrot soup", Progress.cook("carrot_soup") and Progress.bag_count("carrot_soup") == 1)
	check.call("cook pumpkin pie (home_cooking)", Progress.cook("pumpkin_pie") and DiscoveryManager.has_secret("home_cooking"))
	check.call("can't cook without ingredients", not Progress.cook("fish_supper"))
	check.call("stall: 20 slots, sign price %d (Mabel %d)" % [Story.stall_price("pumpkin_pie", ""), Progress.sell_price("pumpkin_pie")], Story.stall_capacity() == 20 and Story.stall_price("pumpkin_pie", "") >= int(Progress.sell_price("pumpkin_pie") * 1.8))
	check.call("parcel rack at the post office", revival.get_node_or_null("ParcelRack") != null)
	revival.call("_take_round", player)
	var round_ids: Array = Story.deliveries.keys()
	check.call("post round: %s" % [round_ids], round_ids.size() == 5 and Progress.bag_count("parcel") == 5)
	var first_npc := manager.npcs.filter(func(n: NPC) -> bool: return n.profile.id == round_ids[0])[0] as NPC
	check.call("parcel only fits its addressee", Story.parcel_for(first_npc.profile.id, "Parcel for " + DialogueBank.first_name(first_npc), DialogueBank.first_name(first_npc)) and not Story.parcel_for(first_npc.profile.id, "Parcel for Nobody", DialogueBank.first_name(first_npc)))
	coins = Progress.coins
	for id in round_ids:
		Story.deliver(String(id))
	check.call("round delivered: +%d coins, postie" % (Progress.coins - coins), Progress.coins > coins and DiscoveryManager.has_secret("postie"))
	while not Story.is_fair_day():
		TimeManager.advance(TimeManager.MINUTES_PER_DAY)
	TimeManager.skip_to_hour(10.0)
	check.call("fair day %d: can enter" % TimeManager.day, Story.can_enter_fair())
	Story.enter_fair("pumpkin_pie", "Pumpkin Pie")
	var verdict := Story.judge_fair()
	print("STORYTEST:   " + verdict)
	check.call("fair judged (score %d)" % int(Story.fair["score"]), verdict != "" and not Story.can_enter_fair())
	# Rowan and Ashby's Bakery (opens once the town is Waking).
	var ex := world.get_node("Extras") as FernhollowExtras
	check.call("bakery open, Rowan arrived (stage %s)" % Story.stage_name(), Story.flags.has("bakery_open") and not ex.bakery.abandoned and ex.rowan.active)
	var order: Dictionary = Story.bakery_order()
	coins = Progress.coins
	for id in order["need"]:
		for k in int(order["need"][id]):
			var fake := _fake_carryable(String(id))
			check.call("Rowan wants %s" % id, ex.rowan.accepts_gift(fake))
			fake.free()
			Story.on_give("rowan", String(id))
	check.call("order filled, paid %d" % (Progress.coins - coins), Story.bakery_order()["done"] and Progress.coins > coins + 10)
	check.call("Rowan stops wanting things once it's filled", not Story.wants("rowan", "carrot"))
	# The bay: Silas comes home at Thriving, sells you a boat; row it; Gull Rock.
	var bay := world.get_node("Bay") as TheBay
	bay.sync(false)
	await get_tree().process_frame
	check.call("Silas home, boatshed open (stage %s)" % Story.stage_name(), Story.flags.has("silas_home") and bay.silas.active and not bay.shed.abandoned)
	Progress.add_coins(200)
	check.call("bought the rowboat", bay.buy_boat() and bay.boat.owned and bay.boat.seat.enabled)
	player.global_position = bay.boat.global_position + Vector3(0, 1, 2)
	bay.boat.seat.interact(player)
	check.call("sitting in the boat", player.state == Player.State.SITTING and bay.boat.is_rowing(player))
	var start_pos := bay.boat.global_position
	Input.action_press("move_forward")
	for k in 120:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	check.call("rowed %.1f m and the player came along" % bay.boat.global_position.distance_to(start_pos), bay.boat.global_position.distance_to(start_pos) > 2.0 and player.global_position.distance_to(bay.boat.global_position) < 2.0)
	# Fishing over the side, out in deep water.
	var deep_spot := Vector2.INF
	var sea := world.get_node("Terrain") as Terrain
	for x in range(330, 380, 4):
		for z in range(-40, 30, 4):
			if sea.sample_height(x + 3.2, z) < Rowboat.DEEP_BELOW - 0.5 and sea.sample_height(x, z) < Rowboat.DEEP_BELOW - 0.5 and sea.sample_height(x, z - 3) < Rowboat.DEEP_BELOW - 0.5:
				deep_spot = Vector2(x, z)
				break
		if deep_spot != Vector2.INF:
			break
	bay.boat.place(deep_spot, 0.0)  # heading 0: the line goes out to +X
	for k in 30:
		await get_tree().physics_frame
	bay.boat.fish_action(player)
	check.call("no rod, no fishing", bay.boat.fishing == 0)
	Progress.add_to_bag("fishing_rod")
	bay.boat.fish_action(player)
	check.call("cast from the boat at %s (deep %s)" % [deep_spot, bay.boat.is_deep(bay.boat._cast_at)], bay.boat.fishing == 1 and bay.boat.is_deep(bay.boat._cast_at))
	var deep_caught := false
	for attempt in 40:
		if bay.boat.fishing == 0:
			bay.boat.fish_action(player)
		bay.boat._fish_timer = 0.0
		await get_tree().physics_frame
		await get_tree().physics_frame
		var fish_before := Progress.bag_count("fish")
		bay.boat.fish_action(player)
		if Progress.bag_count("fish") <= fish_before and not Progress.bag_full():
			break
		if Progress.FISH[bay.boat.last_catch].get("deep", false):
			deep_caught = true
			break
		Progress.take_from_bag("fish")
	check.call("caught %s from the boat; deep-water fish possible %s" % [bay.boat.last_catch, deep_caught], bay.boat.last_catch != "" and deep_caught and DiscoveryManager.has_secret("deep_water"))
	bay.boat.place(Vector2(TheBay.ISLAND.x - 15.0, TheBay.ISLAND.z), -PI * 0.5)  # facing east, towards the island
	player.global_position = bay.boat.global_position
	(world.get_node("Regions") as RegionStreamer).update_now()  # wake the bay (teleporting skips the usual wake-up)
	await get_tree().physics_frame
	# Row east until the bow bumps the island's beach.
	Input.action_press("move_forward")
	for k in 240:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	print("STORYTEST:   boat stopped %.1f m from the island's centre" % Vector2(bay.boat.global_position.x - TheBay.ISLAND.x, bay.boat.global_position.z - TheBay.ISLAND.z).length())
	check.call("stepped ashore on Gull Rock", bay.boat.step_ashore(player) and player.state == Player.State.NORMAL and player.global_position.y > 0.3)
	var agnes := world.get_node("Locations/TheBay/GullRock/Workshop/Note/Readable") as Readable
	(world.get_node("Villagers/Wendell") as NPC).player_affinity = 0.6
	if Story.available_favours(world.get_node("Villagers/Wendell") as NPC).has("gran_workshop"):
		Story.accept_favour("gran_workshop")
	agnes.interact(player)
	EventBus.input_locked = false
	Story.talk_line("wendell")
	check.call("Agnes's workshop found, Wendell told", DiscoveryManager.has_secret("agnes_workshop") and Story.is_done("gran_workshop"))
	# Dot Mercer comes home at Home and gets Route 0 running again.
	var route := world.get_node("RouteZero") as RouteZero
	Story.add_revival(maxi(0, int(Story.defs["stages"][4]["at"]) - Story.revival))
	route.sync(false)
	await get_tree().process_frame
	check.call("Dot home at stage %s, depot open" % Story.stage_name(), Story.flags.has("dot_home") and route.dot.active and not route.depot.abandoned)
	route.dot.player_affinity = 0.2
	check.call("Dot offers Route 0 Runs Again", Story.available_favours(route.dot).has("route_zero"))
	Story.accept_favour("route_zero")
	DiscoveryManager.find_secret("last_stop")
	Story.talk_line("dot")
	EventBus.input_locked = false
	Story.on_give("dot", "bucket_water")
	var dot_coins := Progress.coins
	Story.on_give("dot", "fish_supper")
	await get_tree().process_frame
	check.call("bus fixed: favour done, bus at the stop, barn empty", Story.is_done("route_zero") and Story.flags.has("bus_runs") and route.bus_at_stop != null
		and not (world.get_node("Locations/HollowFarm/Barn/OldBus") as Node3D).visible)
	var pt := world.get_node("Pastimes") as Pastimes
	var before_ride := Progress.coins
	pt.ride_bus("fernhollow", player)
	check.call("Dot drives you free (coins %d -> %d)" % [before_ride, Progress.coins], Progress.coins == before_ride and dot_coins < Progress.coins + 1)
	await get_tree().create_timer(2.5).timeout
	# Save slots.
	check.call("slot paths %s / %s" % [SaveGame.slot_path(1), SaveGame.slot_path(3)], SaveGame.slot_path(1) == "user://savegame.json" and SaveGame.slot_path(3) == "user://savegame_3.json")
	check.call("save summary: " + SaveGame.describe(SaveGame.collect(world)), SaveGame.describe(SaveGame.collect(world)).contains("Fernhollow is"))
	# Milestone 16: seasons, the museum, Teddy, the Signal Hut, Beryl's Garden.
	var real_day := TimeManager.day
	var names: Array = []
	for d in [3, 10, 17, 24, 31]:
		TimeManager.day = d
		names.append(TimeManager.season_name())
	TimeManager.day = real_day
	check.call("seasons by day %s" % [names], names == ["Spring", "Summer", "Autumn", "Winter", "Spring"])
	var extras := world.get_node("Extras") as FernhollowExtras
	check.call("museum starts boarded up, curator away", extras.museum.abandoned and not extras.teddy.active)
	check.call("fund the museum", Story.fund("museum"))
	await get_tree().process_frame
	await get_tree().process_frame
	check.call("museum open 9-6, Teddy arrived", not extras.museum.abandoned and extras.museum.get_door() != null and not extras.museum.get_door().locked and extras.teddy.active)
	DiscoveryManager.collect("flowers", "bluebell")
	await get_tree().process_frame
	check.call("exhibits on display (%d)" % FernhollowExtras.exhibit_count(), FernhollowExtras.exhibit_count() > 0 and extras.get_node("../Locations/Fernhollow/Museum/Exhibits").get_child_count() > 0)
	TimeManager.advance(TimeManager.MINUTES_PER_DAY)
	check.call("museum donations %d" % int(Story.museum["takings"]), int(Story.museum["takings"]) > 3)
	var hut_roster := world.get_node("Locations/SignalHut/Hut/Roster/Readable") as Readable
	check.call("signal hut + logbook exist", hut_roster != null and world.get_node_or_null("Locations/SignalHut/Hut/Logbook") != null)
	extras.teddy.memory["met"] = true
	check.call("Teddy offers Project Lantern", Story.available_favours(extras.teddy).has("lantern_files"))
	Story.accept_favour("lantern_files")
	hut_roster.interact(player)
	EventBus.input_locked = false
	check.call("found the hut -> bring the logbook", Story.current_step("lantern_files").get("goal", "") == "give:teddy:logbook")
	check.call("Teddy wants the logbook", extras.teddy.accepts_gift(Interactable.find_on(world.get_node("Locations/SignalHut/Hut/Logbook")) as Carryable))
	Story.on_give("teddy", "logbook")
	Story.talk_line("juniper")  # one chat covers every quest waiting on Juniper
	Story.talk_line("teddy")
	check.call("Project Lantern done, exhibit flag", Story.is_done("lantern_files") and Story.flags.has("lantern_exhibit"))
	gerald.player_affinity = 0.6
	check.call("Gerald asks about Beryl's garden", Story.available_favours(gerald).has("secret_garden"))
	Story.accept_favour("secret_garden")
	var garden_plaque := world.get_node_or_null("Locations/BerylsGarden/Note/Readable") as Readable
	check.call("garden plaque exists", garden_plaque != null)
	if garden_plaque:
		garden_plaque.interact(player)
	EventBus.input_locked = false
	Story.talk_line("gerald")
	check.call("Beryl's garden found and told", Story.is_done("secret_garden") and DiscoveryManager.has_secret("beryls_garden"))
	# Dialogue.
	var n_lines := 0
	var n_models := 0
	for npc: NPC in manager.npcs:
		if npc.profile.id == "visitor":
			continue
		npc.memory["met"] = true
		var g := DialogueBank.line(npc, "greet")
		var o := DialogueBank.opinion(npc, manager.npcs[0] if manager.npcs[0] != npc else manager.npcs[1])
		var dd := DialogueBank.data(npc.profile.id)
		if o != "" and not (dd.get("greet", []) as Array).is_empty() and (dd.get("about", []) as Array).size() >= 4 and (dd.get("opinions", {}) as Dictionary).size() >= 7:
			n_lines += 1
		if npc.model:
			n_models += 1
		print("STORYTEST:   %s: \"%s\" / \"%s\"" % [npc.profile.id, g.left(60), o.left(60)])
	check.call("everyone has greetings + opinions (%d)" % n_lines, n_lines == manager.npcs.size() - 1)
	check.call("villagers on animated bodies (%d / %d)" % [n_models, manager.npcs.size() - 1], n_models == manager.npcs.size() - 1)
	var pair := DialogueBank.chat_pair(world.get_node("Villagers/Hattie") as NPC, world.get_node("Villagers/Otis") as NPC, 0.9)
	check.call("villager chat: %s" % [pair], pair.size() == 3)
	var said: Array = []
	var mabel := world.get_node("Villagers/Mabel") as NPC
	mabel.player_affinity = 0.8
	for i in 8:
		var l := DialogueBank.line(mabel, "greet")
		if l != "":
			said.append(l)
	var unique := {}
	for l in said:
		unique[l] = true
	check.call("Mabel never repeats an authored greeting (%d said, %d unique)" % [said.size(), unique.size()], said.size() == unique.size() and said.size() >= 2)
	# Saving.
	var d := SaveGame.collect(world)
	check.call("story saved (revival %d)" % int(d["story"]["revival"]), int(d["story"]["revival"]) == Story.revival)
	# Riding Clover.
	var horse := get_tree().get_first_node_in_group("horse") as RideableHorse
	if horse:
		player.global_position = horse.global_position + Vector3(0, 0.3, 0)
		(world.get_node("Regions") as RegionStreamer).update_now()
		for k in 5:
			await get_tree().physics_frame
		# She's Hattie's: no riding until Hattie says so (pat her, offer an apple, tell Hattie).
		var hattie := world.get_node("Villagers/Hattie") as NPC
		var locked := not horse.may_ride() and horse._prompt().begins_with("Pat")
		horse._use(player)
		var offered := Story.available_favours(hattie).has("clover")
		Story.accept_favour("clover")
		var apple := _spawn_item(world, "res://scenes/props/apple.tscn", player.global_position + Vector3(0, 1, 0))
		var ac := Interactable.find_on(apple) as Carryable
		player.interactor.pick_up(ac)
		await get_tree().physics_frame
		var offer_prompt := horse._prompt()
		horse._use(player)
		Story.talk_line("hattie")
		check.call("Clover is Hattie's: locked %s, favour offered %s, '%s', then allowed %s" % [locked, offered, offer_prompt, horse.may_ride()],
			locked and offered and offer_prompt.begins_with("Offer") and Story.is_done("clover") and horse.may_ride())
		horse.mount(player)
		var ride_from := player.global_position
		Input.action_press("move_forward")
		Input.action_press("sprint")
		for k in 90:
			await get_tree().physics_frame
		Input.action_release("sprint")
		Input.action_release("move_forward")
		var rode := Vector2(player.global_position.x - ride_from.x, player.global_position.z - ride_from.z).length()
		check.call("rode Clover %.1f m in 1.5 s, she stayed under you" % rode, player.bike == horse and rode > 12.0 and horse.global_position.distance_to(player.global_position) < 1.5)
		# Gallop straight at the barn's back wall: her nose should stop short of it.
		var barn := world.get_node("Locations/HollowFarm/Barn") as Node3D
		var start := Vector3(barn.global_position.x, 0, barn.global_position.z + 12.0)
		start.y = (world.get_node("Terrain") as Terrain).sample_height(start.x, start.z) + 0.2
		player.global_position = start
		player.velocity = Vector3.ZERO
		player.camera_rig.yaw = 0.0
		var q := PhysicsRayQueryParameters3D.create(start + Vector3(0, 1.0, 0), start + Vector3(0, 1.0, -20), 1)
		q.exclude = [player.get_rid()]
		var wall_hit := player.get_world_3d().direct_space_state.intersect_ray(q)
		Input.action_press("move_forward")
		Input.action_press("sprint")
		for k in 150:
			await get_tree().physics_frame
		Input.action_release("sprint")
		Input.action_release("move_forward")
		var wall_z: float = (wall_hit["position"] as Vector3).z if not wall_hit.is_empty() else -INF
		check.call("Clover stops at the barn wall (rider %.1f m from it)" % (player.global_position.z - wall_z), not wall_hit.is_empty() and player.global_position.z - wall_z > 0.9)
		# Saving in the saddle must work (it used to fail), and she's remembered.
		var saved_on := SaveGame.collect(world)
		var left_at := horse.global_position
		horse.dismount("")
		check.call("got down; Clover stays put and can be ridden again", player.bike == null and horse.rider == null and horse.collision_layer == 8 and DiscoveryManager.has_secret("saddle_up"))
		var hs: Dictionary = saved_on["progress"].get("horse", {})
		horse._place(horse.home)
		Progress.horse = hs
		horse.restore()
		var back := Vector2(horse.global_position.x - left_at.x, horse.global_position.z - left_at.z).length()
		check.call("saved on horseback; Clover reloads beside that spot (%.1f m)" % back, bool(hs.get("ridden", false)) and back > 1.0 and back < 2.5)
	else:
		check.call("Clover is at the farm (Horse.gltf present)", not AnimalModel.has_model("horse"))
	# Two villagers meeting head-on in a doorway: they should pass without anyone "hopping".
	var stage := await _stage_doorway(world, player)
	if not stage.is_empty():
		var va: NPC = stage[0]
		var vb: NPC = stage[1]
		var inside: Vector3 = stage[2]
		var outside: Vector3 = stage[3]
		var hops_before := NPC.hops
		var frames := 0
		while frames < 900 and (va.is_traveling() or vb.is_traveling()):
			await get_tree().physics_frame
			frames += 1
			if args.has("doordebug") and frames % 20 == 0:
				print("DOOR %d  A %s y=%s step %d/%d  B %s y=%s step %d/%d  hops %d" % [frames, va.global_position.snapped(Vector3.ONE * 0.1), va._yielding, va._step_i, va._steps.size(), vb.global_position.snapped(Vector3.ONE * 0.1), vb._yielding, vb._step_i, vb._steps.size(), NPC.hops - hops_before])
		var took := frames / 60.0
		check.call("Mabel and Gerald pass in her doorway (%d hops, %.1f s)" % [NPC.hops - hops_before, took],
			NPC.hops == hops_before and not va.is_traveling() and not vb.is_traveling() and frames < 800
			and va.global_position.distance_to(inside) < 1.0 and vb.global_position.distance_to(outside) < 1.0)
		for v in [va, vb]:
			v.brain.set_process(true)
			v.brain.replan(true)
	# Things to go and do: a marshmallow at the campfire, berries, a snowman, the rope swing.
	var fire := world.get_node_or_null("Locations/Campsite/Campfire")
	var cozy := world.get_node_or_null("CozySpots") as CozySpots
	if fire and cozy:
		(world.get_node("Regions") as RegionStreamer).wake_all()
		fire.set("lit", true)
		fire.call("_apply")
		player.global_position = (fire as Node3D).global_position + Vector3(2.0, 0.5, 0)
		await get_tree().physics_frame
		var mallow := _spawn_item(world, "res://scenes/props/marshmallow.tscn", player.global_position + Vector3(0, 1, 0))
		player.interactor.pick_up(Interactable.find_on(mallow) as Carryable)
		await get_tree().physics_frame
		fire.call("on_item_used", player, Interactable.find_on(mallow) as Carryable, null)
		var roasting: bool = float(fire.get("_roast_t")) >= 0.0
		fire.set("_roast_t", 3.8)  # (golden: pull it out now)
		fire.call("_on_interacted", player)
		check.call("marshmallow roasts at the campfire and comes out golden (%s)" % roasting, roasting and float(fire.get("_roast_t")) < 0.0 and DiscoveryManager.has_secret("golden_brown") and bool(fire.get("lit")))
		var today := TimeManager.day
		TimeManager.day = 10  # summer
		cozy.refresh()
		var berries_before := Progress.bag_count("berries")
		var bush: Array = cozy._bushes[0]
		cozy._pick(0, bush[1])
		cozy.refresh()
		check.call("berries picked in summer (%d), the bush is bare till tomorrow" % (Progress.bag_count("berries") - berries_before),
			Progress.bag_count("berries") == berries_before + 1 and not (bush[1] as Node3D).visible)
		TimeManager.day = 24  # winter
		cozy.refresh()
		Progress.add_to_bag("carrot")
		var spot: Array = cozy._snowmen[0]
		for k in 4:
			cozy._build_snowman(spot)
		check.call("a snowman built in four steps, with a carrot nose", int((Progress.cozy["snowmen"] as Dictionary).get("0", 0)) == 4 and (spot[1] as Node3D).has_meta("carrot") and DiscoveryManager.has_secret("snowman"))
		var patch: Node3D = cozy._patches[0][0]
		var winter_hidden := not patch.visible
		TimeManager.day = 17  # autumn
		cozy.refresh()
		var shrooms := Progress.bag_count("mushrooms")
		var shown := patch.visible
		cozy._forage(0, patch)
		cozy.refresh()
		Progress.add_to_bag("carrot")
		var picked := Progress.bag_count("mushrooms") == shrooms + 1
		Progress.add_to_bag("mushrooms")
		var souped := Progress.cook("mushroom_soup")
		check.call("chanterelles only in autumn; picked, gone till tomorrow, cooked into soup",
			winter_hidden and shown and picked and not patch.visible and souped and DiscoveryManager.has_secret("mushroom_hunter"))
		TimeManager.day = today
		cozy.refresh()
		var sw := Vector2(CozySpots.SWING.x + 0.6, CozySpots.SWING.y)
		player.global_position = Vector3(sw.x, (world.get_node("Terrain") as Terrain).sample_height(sw.x, sw.y) + 0.3, sw.y)
		player.velocity = Vector3.ZERO
		for k in 10:
			await get_tree().physics_frame
		var take_off := player.global_position
		cozy._swing(player)
		await get_tree().create_timer(1.3).timeout
		var flown := take_off.x - player.global_position.x
		check.call("the rope swing throws you out over the lake (%.1f m)" % flown, flown > 5.0 and DiscoveryManager.has_secret("rope_swing"))
		player.velocity = Vector3.ZERO
		# A kite on top of Lookout Hill.
		var hill_t := world.get_node("Terrain") as Terrain
		var hill := Vector2(-84, 44)
		player.global_position = Vector3(hill.x, hill_t.sample_height(hill.x, hill.y) + 0.4, hill.y)
		for k in 5:
			await get_tree().physics_frame
		var kite := _spawn_item(world, "res://scenes/props/kite.tscn", player.global_position + Vector3(0, 1, 0))
		player.interactor.pick_up(Interactable.find_on(kite) as Carryable)
		await get_tree().physics_frame
		kite.call("on_use", player)
		await get_tree().create_timer(3.5).timeout
		kite.set("_aloft", 7.0)
		await get_tree().create_timer(0.2).timeout
		var up_by: float = (kite.get("_kite") as Node3D).global_position.y - player.global_position.y if kite.get("_kite") else 0.0
		var was_up: bool = kite.get("flying")
		kite.call("on_use", player)
		check.call("kite flies off Lookout Hill (%.1f m up) and reels back in" % up_by, was_up and up_by > 6.0 and not kite.get("flying") and DiscoveryManager.has_secret("high_flyer"))
		player.interactor.drop()
		kite.queue_free()
		# Scruff fetches whatever you throw, once he's your friend.
		var dog: Animal = null
		for a in get_tree().get_nodes_in_group("animals"):
			if (a as Animal).species == "dog":
				dog = a
				break
		if dog:
			var was_friend := dog.is_friend
			dog.is_friend = true
			dog.state = Animal.State.WANDER
			var near := dog.global_position + Vector3(2.0, 0, 0)
			player.global_position = Vector3(near.x, hill_t.sample_height(near.x, near.z) + 0.4, near.z)
			await get_tree().physics_frame
			var stick := _spawn_item(world, "res://scenes/props/boot.tscn", dog.global_position + Vector3(-6, 1, 0))
			stick.set_meta("thrown_at", Time.get_ticks_msec())
			var t0 := dog.fetches
			var waited := 0.0
			while waited < 15.0 and dog.fetches == t0:
				await get_tree().create_timer(0.25).timeout
				waited += 0.25
			check.call("Scruff fetches a thrown boot and brings it back (%.1f s)" % waited, dog.fetches > t0 and DiscoveryManager.has_secret("fetch") and stick.global_position.distance_to(player.global_position) < 3.5)
			dog.is_friend = was_friend
			stick.queue_free()
	# Something that slipped through the ground is put back by your feet, not lost forever.
	var safety := world.get_node_or_null("ItemSafety") as ItemSafety
	if safety:
		var lost := _spawn_item(world, "res://scenes/props/apple.tscn", player.global_position + Vector3(0, -60, 0))
		var before_rescues := safety.rescued
		await get_tree().create_timer(2.6).timeout
		check.call("an apple that fell out of the world is put back near you (%.0f m away)" % lost.global_position.distance_to(player.global_position),
			safety.rescued > before_rescues and lost.global_position.distance_to(player.global_position) < 4.0)
		lost.queue_free()
	# Winter: the lake freezes, you can stand on it, glide, and fish through a hole; bait gets used.
	var ice := world.get_node_or_null("FrozenLake") as FrozenLake
	if ice:
		ice.hold = true
		ice._set_frozen(true, true)
		var lk: Vector4 = (world.get_node("Terrain") as Terrain).lakes[0]
		player.global_position = Vector3(lk.x, ice.top_y() + 0.6, lk.y + 6.0)
		player.velocity = Vector3.ZERO
		player.camera_rig.yaw = 0.0
		for k in 40:
			await get_tree().physics_frame
		var stood := ice.on_ice(player.global_position) and not player.is_swimming()
		Input.action_press("move_forward")
		for k in 70:
			await get_tree().physics_frame
		Input.action_release("move_forward")
		var let_go := player.global_position
		for k in 50:
			await get_tree().physics_frame
		var glide := Vector2(player.global_position.x - let_go.x, player.global_position.z - let_go.z).length()
		check.call("frozen lake: stood on the ice (%s), skating %s, glided %.1f m after letting go" % [stood, player.skating, glide],
			stood and player.skating and glide > 1.2)
		var rod := _spawn_item(world, "res://scenes/props/fishing_rod.tscn", player.global_position + Vector3(0, 1, 0))
		player.interactor.pick_up(Interactable.find_on(rod) as Carryable)
		await get_tree().physics_frame
		Progress.add_to_bag("bait")
		var baits := Progress.bag_count("bait")
		rod.call("on_use", player)
		var fishing: bool = rod.get("state") != 0
		check.call("ice fishing through a hole, bait used (%d -> %d)" % [baits, Progress.bag_count("bait")], fishing and Progress.bag_count("bait") == baits - 1)
		rod.call("_reset", "")
		player.interactor.drop()
		rod.queue_free()
		ice._set_frozen(false, true)
		ice.hold = false
		player.global_position = Vector3(lk.x + lk.z + 6.0, 3.0, lk.y)
		await get_tree().physics_frame
	# Saved mid-round: the postman picks the round up again on load (and a chat reloads as standing there).
	var otis := world.get_node_or_null("Villagers/Otis") as NPC
	if otis and otis.active:
		otis.brain._block = otis.brain._block_at(TimeManager.get_hours())
		otis.brain.finish_activity()
		otis.place_at(Vector3(4, 0, 30) + Vector3(0, (world.get_node("Terrain") as Terrain).sample_height(4, 30), 0), null)
		otis.brain.activity = {"name": "deliver", "area": "", "poi": null, "arrived": false, "end": TimeManager.total_minutes() + 60.0}
		otis.brain._start_deliveries(false)
		var snap: Dictionary = otis.brain.snapshot()
		otis.brain.finish_activity()
		var ok_deliver: bool = otis.brain.resume(snap)
		var allowed: bool = otis.brain._allowed_now("deliver")
		var moving := otis.is_traveling()
		otis.brain.finish_activity()
		otis.brain.activity = {"name": "socialize", "area": "", "poi": null, "end": TimeManager.total_minutes() + 30.0}
		var chat_snap: Dictionary = otis.brain.snapshot()
		otis.brain.activity = {}
		check.call("saved mid-round, Otis carries on (%s, resumed %s, allowed %s); a chat saves as %s" % [snap.get("act", "-"), ok_deliver, allowed, chat_snap.get("act", "-")],
			snap.get("act", "") == "deliver" and ok_deliver == allowed and (not ok_deliver or moving)
			and chat_snap.get("act", "") == "idle")
		otis.brain.replan(true)
	# The arrival cutscene: plays, can be skipped, and hands control back.
	var cs := world.get_node_or_null("Cutscene") as Cutscene
	if cs:
		var before_pos := player.global_position
		cs.play_arrival()
		for k in 30:
			await get_tree().process_frame
		var was_locked := EventBus.input_locked and cs.is_running()
		cs._skip = true
		var waited := 0
		while cs.is_running() and waited < 600:
			await get_tree().process_frame
			waited += 1
		check.call("arrival cutscene locks controls, skips, hands back (%d frames)" % waited,
			was_locked and not cs.is_running() and not EventBus.input_locked and player.visible
			and player.camera_rig.camera.current and player.global_position.distance_to(before_pos) < 0.5)
		await get_tree().create_timer(1.0).timeout
		# A project reveal, and Route 0's first run (skipped part-way; you still arrive).
		for moment in ["project:square", "chapter:decline", "chapter:signs_of_life", "dot", "fair"]:
			cs.play_moment(moment)
			await get_tree().create_timer(1.2).timeout
			var rev_on := cs.is_running() and EventBus.input_locked
			var caption := cs._said
			cs._skip = true
			var w2 := 0
			while cs.is_running() and w2 < 600:
				await get_tree().process_frame
				w2 += 1
			check.call("%s cutscene plays (\"%s\") and hands back" % [moment, caption.left(40)], rev_on and caption != ""
				and not cs.is_running() and not EventBus.input_locked and player.camera_rig.camera.current)
			await get_tree().create_timer(1.0).timeout
		Story.set_flag("bus_runs")
		await get_tree().process_frame
		var r0 := world.get_node_or_null("RouteZero") as RouteZero
		if r0 and r0.bus_at_stop:
			var park := r0.bus_at_stop.global_position
			var back := player.global_position
			Story.flags.erase("route0_first_ride")
			(world.get_node("Pastimes") as Pastimes).ride_bus("fernhollow", player)
			await get_tree().create_timer(1.2).timeout
			var ride_on := cs.is_running() and not player.visible
			cs._skip = true
			var w3 := 0
			while cs.is_running() and w3 < 600:
				await get_tree().process_frame
				w3 += 1
			check.call("Route 0 first-ride cutscene drops you at the cove", ride_on and not cs.is_running() and player.visible
				and player.global_position.x > 200.0 and r0.bus_at_stop.global_position.distance_to(park) < 0.1
				and Story.flags.has("route0_first_ride"))
			player.global_position = back
			player.velocity = Vector3.ZERO
			(world.get_node("Regions") as RegionStreamer).update_now()
			await get_tree().create_timer(1.0).timeout
	# The finale.
	Story._start("radio_sings")
	TimeManager.skip_to_hour(1.0)
	check.call("finale: the radio step comes first (no waiting)", Story.current_step("radio_sings").get("goal", "") == "flag:radio_sang")
	var radio := world.get_node("Locations/ForestCabin/Radio")
	for c in radio.get_children():
		if c is Radio:
			(c as Radio).interact(player)
	EventBus.input_locked = false
	check.call("radio sang", Story.flags.has("radio_sang") and Finale.ready_now())
	(world.get_node("Finale") as Finale).begin()
	(world.get_node("Finale") as Finale)._choose(String(args.get("ending", "stay")))
	check.call("ending chosen -> chapter 6 done (%s)" % Story.stage_name(), Story.is_done("radio_sings"))
	# The epilogue and The End.
	var ep := world.get_node("Epilogue") as Epilogue
	var cards := ep.build_cards(String(args.get("ending", "stay")))
	var texts_ok := cards.all(func(c) -> bool: return String(c["title"]) != "" and String(c["text"]).strip_edges() != "")
	check.call("epilogue has %d shots, all with words; %d villager lines" % [cards.size(), ep.people_lines().size()], cards.size() >= 5 and texts_ok and ep.people_lines().size() >= 3)
	check.call("goal line before the end: " + String(Story.goal_lines()[1]), String(Story.goal_lines()[0]).begins_with("GOAL"))
	ep.mark_complete()
	var desc := SaveGame.describe(SaveGame.collect(world))
	check.call("save marked completed: " + desc, desc.contains("Completed") and Story.flags.has("the_end"))
	var comp := Story.completion()
	check.call("100%% list has %d rows" % comp.size(), comp.size() >= 7)
	print("STORYTEST: saved = %s" % SaveGame.save_game())
	print("STORYTEST: %s" % ("ALL PASSED" if result["ok"] else "SOME FAILED"))


## A throwaway Carryable for gift checks.
func _fake_carryable(item_id: String) -> Carryable:
	var c := Carryable.new()
	c.item_id = item_id
	return c


func _selftest(world: Node, player: Player) -> void:
	print("SELFTEST: start")
	var interactables: Array = []
	_collect(world, interactables)
	print("SELFTEST: %d interactables" % interactables.size())
	for it: Interactable in interactables:
		var prompt := it.get_prompt(player)
		if prompt == "" and not it is CallbackInteract:  # (those hide on purpose until they're useful)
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
	# The well keeps ordinary things (an apple) but spits back things that matter (a rod).
	var well := town.get_node("Well") as Node3D
	var rod := (load("res://scenes/props/fishing_rod.tscn") as PackedScene).instantiate() as RigidBody3D
	var apple := (load("res://scenes/props/apple.tscn") as PackedScene).instantiate() as RigidBody3D
	world.add_child(rod)
	world.add_child(apple)
	var shaft := well.get_node("Shaft") as Area3D
	rod.global_position = shaft.global_position + Vector3(0, 0.6, 0)
	apple.global_position = shaft.global_position + Vector3(0.1, 1.2, 0)
	await get_tree().create_timer(6.0).timeout
	print("SELFTEST: well spat the rod back = %s (at %.1f m), kept the apple = %s" % [is_instance_valid(rod) and rod.visible and not rod.freeze, rod.global_position.distance_to(well.global_position) if is_instance_valid(rod) else -1.0, not is_instance_valid(apple)])
	if is_instance_valid(rod):
		rod.queue_free()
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
	var snow_was := Weather.snow_cover
	Weather.snow_cover = 0.95
	player.global_position = Vector3(30, 3, 50)
	await get_tree().physics_frame
	player._on_footstep()
	Weather.snow_cover = snow_was
	print("SELFTEST: snow footstep played: ", SoundBank._last_played.has("step_snow"))
	var on_bus := SoundBank.get_children().filter(func(c): return c is AudioStreamPlayer3D and c.bus == "Footsteps").size()
	var fb := AudioServer.get_bus_index("Footsteps")
	print("SELFTEST: footsteps ok (%d on the Footsteps bus, sends to %s)" % [on_bus, AudioServer.get_bus_send(fb) if fb >= 0 else "none"])
	await _test_npcs(world, player)
	await _test_m3(world, player)
	await _test_m5(world, player)
	await _test_m6(world, player)
	await _test_m7(world, player)
	await _test_m8(world, player)
	await _test_m9(world, player)
	await _test_m10(world, player)


## Milestone 8: coins, bag, shop, homes, furniture, outfits, skills, then a save.
func _test_m8(world: Node, player: Player) -> void:
	var it := player.interactor
	if it.is_carrying():
		it.drop()
	EventBus.input_locked = false
	var homes := world.get_node("Homes") as Homes
	var shop := world.get_node("ShopUI")
	var terrain: Terrain = world.get_node("Terrain")
	print("SELFTEST: M8 start coins %d" % Progress.coins)
	# Bag: pick up a carrot, bag it with Q's code path, take it out again.
	player.global_position = Vector3(0, terrain.sample_height(0, 50) + 0.2, 50)
	var carrot := _spawn_item(world, "res://scenes/props/carrot.tscn", player.global_position + Vector3(0, 1.2, 0))
	await _frames(2)
	it.pick_up(Interactable.find_on(carrot) as Carryable)
	Progress.put_in_bag(it.carried)
	await _frames(2)
	print("SELFTEST: bagged carrot -> bag %s, still carrying = %s" % [Progress.bag, it.is_carrying()])
	Progress.take_out(0, player)
	await _frames(2)
	print("SELFTEST: took it out -> carrying %s" % (it.carried.item_id if it.is_carrying() else "nothing"))
	Progress.put_in_bag(it.carried)
	Progress.add_to_bag("cooked_fish", "Cooked Lake Trout")
	# The shop: sell the fish, buy bread, a chair and a hat.
	shop.call("open")
	var before := Progress.coins
	for i in Progress.bag.size():
		if Progress.bag[i]["id"] == "cooked_fish":
			shop.call("_sell", i, Progress.sell_price("cooked_fish"))
			break
	shop.call("_buy_item", "bread", 3)
	shop.call("_buy_furniture", "chair", 12)
	Progress.add_coins(40)
	shop.call("_buy_hat", "top_hat", 35)
	shop.call("close_window")
	print("SELFTEST: shop: coins %d -> %d, bag %d items, chairs in storage %d, hat %s, dressed_up %s" % [before, Progress.coins, Progress.bag.size(), int(Progress.furniture.get("chair", 0)), Progress.hat, DiscoveryManager.has_secret("dressed_up")])
	var hat_mesh := player.visual.hat_mesh()
	print("SELFTEST:   top hat on head = %s, pompom hidden = %s" % [hat_mesh.visible and hat_mesh.mesh != hat_mesh.get_meta("beanie_mesh"), not player.visual.pompom_mesh().visible])
	# The cabin: read R.'s letter, then place the chair inside, pack it up, place it again.
	(world.get_node("Locations/ForestCabin/Letter/Readable") as Interactable).interact(player)
	EventBus.input_locked = false
	var cabin := homes.building("cabin")
	player.global_position = cabin.to_global(Vector3(0.5, 0.3, 0.8))
	await _frames(3)
	print("SELFTEST: owns cabin = %s, inside = '%s'" % [Progress.owns("cabin"), homes.home_at(player.global_position)])
	homes.start_placing("chair")
	homes.set("_ghost_ok", true)
	homes.set("_ghost_xform", Transform3D(Basis.IDENTITY, cabin.to_global(Vector3(-0.3, 0.2, 0.9))))
	homes.place_ghost()
	await _frames(2)
	var placed := get_tree().get_nodes_in_group("placed_furniture")
	print("SELFTEST: placed chair: placed list %d, in world %d, storage %d, decorator %s" % [Progress.placed.size(), placed.size(), int(Progress.furniture.get("chair", 0)), DiscoveryManager.has_secret("decorator")])
	homes.pack_up(placed[0])
	await _frames(2)
	print("SELFTEST:   packed up -> placed %d, storage %d" % [Progress.placed.size(), int(Progress.furniture.get("chair", 0))])
	homes.start_placing("chair")
	homes.set("_ghost_ok", true)
	homes.set("_ghost_xform", Transform3D(Basis.IDENTITY, cabin.to_global(Vector3(-0.3, 0.2, 0.9))))
	homes.place_ghost()
	# Buy the corner house.
	Progress.add_coins(200)
	var bought := homes.buy_house()
	var door := world.get_node("Locations/Fernhollow/HouseForSale/Generated/Door/DoorInteract") as Door
	print("SELFTEST: bought corner house = %s, homeowner = %s, door locked = %s" % [bought, DiscoveryManager.has_secret("homeowner"), door.locked])
	# Skills.
	for s in Progress.SKILLS:
		Progress.add_xp(s, 20)
	print("SELFTEST: skill levels %s, jack_of_all = %s" % [Progress.SKILLS.keys().map(func(s: String) -> int: return Progress.level(s)), DiscoveryManager.has_secret("jack_of_all")])
	# Save everything (a later run with --load --savecheck checks it all comes back).
	player.global_position = Vector3(3, terrain.sample_height(3, 20) + 0.2, 20)
	await _frames(2)
	var ok := SaveGame.save_game()
	print("SELFTEST: saved = %s to %s (%d bytes) | coins %d, secrets %d, day %d %s" % [ok, SaveGame.path(), FileAccess.get_file_as_bytes(SaveGame.path()).size(), Progress.coins, DiscoveryManager.found.size(), TimeManager.day, TimeManager.get_clock_text()])


## Milestone 9: Brindle Cove, the pass, the bus, the bike, sea fishing, skipping, bedroll, streaming.
func _test_m9(world: Node, player: Player) -> void:
	var it := player.interactor
	if it.is_carrying():
		it.drop()
	EventBus.input_locked = false
	var terrain: Terrain = world.get_node("Terrain")
	var pastimes := world.get_node("Pastimes") as Pastimes
	var regions := world.get_node("Regions") as RegionStreamer
	var m := world.get_node("NPCManager") as NPCManager
	# The new land: village height, the sea, and the highest point on the pass road.
	var top := 0.0
	for x in range(80, 300, 4):
		top = maxf(top, terrain.sample_height(x, _road_z(terrain, x)))
	print("SELFTEST: cove ground %.2f, sea floor %.2f (sea index %d), highest point on pass road %.1f m" % [terrain.sample_height(296, 10), terrain.sample_height(385, 10), terrain.lake_index(385, 10), top])
	var cove_npcs: Array = []
	for n in m.npcs:
		if n.profile.id in ["ada", "nell", "wendell"]:
			cove_npcs.append("%s@%s" % [n.profile.id, m.area_of(n.global_position)])
	print("SELFTEST: villagers %d, cove folk %s, waypoints %d, cove houses %s" % [m.npcs.size(), cove_npcs, m.astar.get_point_count(), ["CoveHarbourHouse", "SaltyKipper", "NellCottage", "SeaviewCottage", "KeeperHouse"].map(func(h: String) -> bool: return m.get_building(h) != null)])
	# Meet everyone by the sea.
	var ui := world.get_node("DialogueUI")
	for n in m.npcs:
		if n.profile.id in ["ada", "nell", "wendell"]:
			if n.hidden_indoors:
				n.unhide()
			ui.call("open", n)
			ui.call("close")
	print("SELFTEST: met the cove folk -> salty = %s" % DiscoveryManager.has_secret("salty"))
	# Walk there (teleport): discovery zones, then streaming puts Fernhollow to sleep.
	player.global_position = Vector3(135, terrain.sample_height(135, 28) + 0.3, 28)
	regions.update_now()  # (walking there would wake the cove up long before you arrive)
	await _frames(5)
	player.global_position = Vector3(300, terrain.sample_height(300, 8) + 0.3, 8)
	regions.update_now()
	await _frames(5)
	print("SELFTEST: pass + cove discovered = %s/%s, over_the_hills = %s, asleep regions %s" % [DiscoveryManager.locations.has("eastern_pass"), DiscoveryManager.locations.has("brindle_cove"), DiscoveryManager.has_secret("over_the_hills"), regions.asleep.keys()])
	# Nell buys fish for more.
	Progress.add_to_bag("fish", "Sea Bass")
	var shop := world.get_node("ShopUI")
	shop.call("open_vendor", "nell")
	var before := Progress.coins
	for i in Progress.bag.size():
		if Progress.bag[i]["name"] == "Sea Bass":
			shop.call("_sell", i, int(ceil(Progress.sell_price("fish", "Sea Bass") * 1.5)))
			break
	shop.call("_buy_item", "bedroll", 15)
	shop.call("close_window")
	print("SELFTEST: Nell paid %d for a sea bass (Mabel would pay %d); bedroll in bag = %s" % [Progress.coins - before + 15, Progress.sell_price("fish", "Sea Bass"), Progress.bag.any(func(e: Dictionary) -> bool: return e["id"] == "bedroll")])
	# Buy the seaview cottage.
	Progress.add_coins(300)
	var homes := world.get_node("Homes") as Homes
	print("SELFTEST: bought Seaview Cottage = %s, sea_views = %s" % [homes.buy_house("seaview"), DiscoveryManager.has_secret("sea_views")])
	# The bus home and back.
	var c0 := Progress.coins
	player.global_position = Vector3(236, terrain.sample_height(236, 24) + 0.3, 24)
	pastimes.ride_bus("cove", player)
	await get_tree().create_timer(2.2).timeout
	print("SELFTEST: bus -> now at (%.0f, %.0f), fare paid %d, all_aboard = %s" % [player.global_position.x, player.global_position.z, c0 - Progress.coins, DiscoveryManager.has_secret("all_aboard")])
	regions.update_now()
	print("SELFTEST:   back in Fernhollow, asleep regions %s" % [regions.asleep.keys()])
	# The bicycle.
	pastimes.give_bike()
	var bike := pastimes.bike()
	player.global_position = bike.global_position + Vector3(1.5, 0.3, 0)
	await _frames(2)
	bike.mount(player)
	await _frames(3)
	var riding := player.bike == bike and player.visual.riding
	bike.dismount("")
	print("SELFTEST: bike: mounted = %s, dismounted = %s, pedal_power = %s, saved spot = %s" % [riding, player.bike == null, DiscoveryManager.has_secret("pedal_power"), Progress.bike.get("pos")])
	# Fishing: species by water and time.
	var seen := {}
	for i in 400:
		seen[Progress.pick_fish("sea", true)] = true
		seen[Progress.pick_fish("lake", false)] = true
	for f in seen:
		Progress.log_fish(f, 1.0)
	print("SELFTEST: fish species possible %d, logged %d, seasoned_angler = %s, glimmerfin seen = %s" % [seen.size(), Progress.fish_log.size(), DiscoveryManager.has_secret("seasoned_angler"), seen.has("Glimmerfin")])
	# Skip a stone across the lake.
	TimeManager.minutes = 12.0 * 60.0
	TimeManager.advance(0.0)
	var stone := _spawn_item(world, "res://scenes/props/flat_stone.tscn", Vector3(-52, terrain.water_level + 0.6, -55))
	player.global_position = Vector3(-52, terrain.sample_height(-52, -42) + 0.3, -42)
	await _frames(1)
	stone.linear_velocity = Vector3(0, -1.5, -22)
	for i in 240:
		await get_tree().physics_frame
		if stone.get("_counting") == false and int(stone.get("skips")) > 0:
			break
	print("SELFTEST: skipped a stone %d times (best %d), skipper = %s" % [int(stone.get("skips")), Progress.best_skips, DiscoveryManager.has_secret("skipper")])
	# A night under the stars.
	TimeManager.minutes = 22.0 * 60.0
	TimeManager.advance(0.0)
	var roll := _spawn_item(world, "res://scenes/props/bedroll.tscn", player.global_position + Vector3(0, 1.2, 0))
	await _frames(2)
	it.pick_up(Interactable.find_on(roll) as Carryable)
	roll.call("on_use", player)
	await get_tree().create_timer(2.8).timeout
	EventBus.input_locked = false
	print("SELFTEST: bedroll -> %s, under_stars = %s" % [TimeManager.get_clock_text(), DiscoveryManager.has_secret("under_stars")])
	if it.is_carrying():
		it.drop()
	player.global_position = Vector3(3, terrain.sample_height(3, 20) + 0.2, 20)
	await _frames(2)
	print("SELFTEST: saved again = %s" % SaveGame.save_game())


func _road_z(terrain: Terrain, x: float) -> float:
	# z of the pass road at a given x (closest road point on a coarse scan).
	var best := 0.0
	var best_d := 1e9
	for z in range(-10, 50):
		var d := terrain.road_distance(x, z)
		if d < best_d:
			best_d = d
			best = z
	return best


## Milestone 10: weather, music, settings & key rebinding, look-at animation.
func _test_m10(world: Node, player: Player) -> void:
	EventBus.input_locked = false
	var terrain: Terrain = world.get_node("Terrain")
	# Rain at midday in town: who stays out?
	TimeManager.minutes = 13.0 * 60.0
	TimeManager.advance(0.0)
	Weather.set_now("clear")
	var out_dry := 0
	var out_wet := 0
	var m := world.get_node("NPCManager") as NPCManager
	for pass_i in 2:
		if pass_i == 1:
			Weather.set_now("rain")
		var outside := 0
		for trial in 3:
			for n in m.npcs:
				var npc := n as NPC
				if not npc.active:
					continue
				npc.brain.replan(true)
				if npc.current_building == null and not npc.lying:
					outside += 1
		if pass_i == 0:
			out_dry = outside
		else:
			out_wet = outside
	print("SELFTEST: villagers outdoors (3 replans): clear %d, rain %d" % [out_dry, out_wet])
	await _frames(3)
	var bird: Animal = null
	var frog: Animal = null
	for n in get_tree().get_nodes_in_group("animals"):
		if (n as Animal).species == "bird" and bird == null:
			bird = n
		if (n as Animal).species == "frog" and frog == null:
			frog = n
	print("SELFTEST: in the rain by day: bird sheltering = %s, frog out = %s" % [bird.is_hidden(), not frog.is_hidden()])
	var wv := world.get_node("WeatherView")
	await get_tree().process_frame
	print("SELFTEST: rain particles emitting = %s, fog density %.4f" % [(wv.get_node("Rain") as GPUParticles3D).emitting, (world.get_node("WorldEnvironment") as WorldEnvironment).environment.fog_density])
	# Sit on an outdoor bench in the rain.
	var bench := world.get_node("Locations/Fernhollow/BenchW/SeatInteract") as Seat
	if bench:
		bench.interact(player)
		player.stand_up()
	print("SELFTEST: rainy_day = %s" % DiscoveryManager.has_secret("rainy_day"))
	Weather.set_now("fog")
	print("SELFTEST: weather now %s (cloud %.2f rain %.2f fog %.2f), saved weather = %s" % [Weather.kind, Weather.cloud, Weather.rain, Weather.fog, Weather.to_dict()["kind"]])
	# Music: instruments ready, the mood follows where you are.
	player.global_position = Vector3(300, terrain.sample_height(300, 8) + 0.3, 8)
	print("SELFTEST: music instruments %d, mood in the cove at 1 PM = %s" % [(Music.get("_samples") as Dictionary).size(), Music.call("_pick_mood")])
	# Settings: rebind jump to K, then reset.
	Settings.rebind("jump", KEY_K)
	var has_k := InputMap.action_get_events("jump").any(func(e: InputEvent) -> bool: return e is InputEventKey and (e as InputEventKey).physical_keycode == KEY_K)
	Settings.reset_keys()
	var has_space := InputMap.action_get_events("jump").any(func(e: InputEvent) -> bool: return e is InputEventKey and (e as InputEventKey).physical_keycode == KEY_SPACE)
	print("SELFTEST: rebind jump -> K = %s, reset -> Space = %s, music bus exists = %s" % [has_k, has_space, AudioServer.get_bus_index("Music") >= 0])
	# Look-at: aim at something and the head turns towards it.
	player.global_position = Vector3(0, terrain.sample_height(0, 22) + 0.3, 22)
	var target := player.visual.head.global_position + player.visual.global_basis.x * 2.0 - player.visual.global_basis.z * 3.0
	var to_t := (target - player.visual.head.global_position).normalized()
	var before := (-player.visual.head.global_basis.z).normalized().dot(to_t)
	player.visual.look_target = target
	for i in 40:
		player.visual.animate_state(0.0, 7.8, true, false, false, false, 1.0 / 60.0)
	var after := (-player.visual.head.global_basis.z).normalized().dot(to_t)
	print("SELFTEST: head turned %.2f rad; facing the target %.2f -> %.2f (1 = straight at it)" % [player.visual.head.rotation.y, before, after])
	Weather.set_now("clear")
	# The imported character body: animations follow what the player is doing.
	var pv := player.visual
	if pv.model:
		var picks: Array = []
		for st in [[0.0, true, false, false, false, false], [3.5, true, false, false, false, false], [7.5, true, false, false, false, false],
				[3.0, true, false, false, true, false], [0.0, false, false, false, false, false], [0.0, true, true, false, false, false]]:
			for i in 12:
				pv.model.update(st[0], st[1], st[2], st[3], st[4], st[5], 0.0, 0.0, 1.0 / 60.0)
			picks.append(pv.model.get("_current"))
		print("SELFTEST: body %s, animations idle/walk/run/carry/air/sit -> %s" % [pv.body_id, picks])
		Progress.set_body("classic")
		var classic_ok := pv.model == null and pv.rig.visible
		Progress.set_body("female")
		print("SELFTEST:   switch to classic ok = %s, then female model = %s, hat follows = %s" % [classic_ok, pv.body_id, pv.hat_mesh().get_parent().name])
		Progress.set_body("male")
	else:
		print("SELFTEST: character model NOT loaded (body %s)" % pv.body_id)


## Performance check: stand at a few places, look around, measure FPS and draw calls.
func _bench(world: Node, player: Player) -> void:
	var terrain: Terrain = world.get_node("Terrain")
	var regions := world.get_node("Regions") as RegionStreamer
	TimeManager.running = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)  # measure the real speed
	var spots := [["bus stop", 11, 88, 10.0], ["town square", 2, 22, 13.0], ["lake", -32, -46, 13.0], ["north woods", 20, -70, 13.0],
		["farm", 84, 32, 13.0], ["eastern pass", 135, 28, 15.0], ["brindle cove", 290, 12, 11.0], ["cove, raining at night", 300, -10, 22.0]]
	for s in spots:
		TimeManager.minutes = float(s[3]) * 60.0
		TimeManager.advance(0.0)
		Weather.set_now("rain" if String(s[0]).contains("raining") else "clear")
		player.global_position = Vector3(s[1], terrain.sample_height(s[1], s[2]) + 0.3, s[2])
		regions.update_now()
		for i in 90:
			player.camera_rig.yaw += 1.0
			await get_tree().process_frame
		var frames := 0
		var worst := 0.0
		var t0 := Time.get_ticks_usec()
		var last := t0
		var draws := 0
		while Time.get_ticks_usec() - t0 < 3000000:
			player.camera_rig.yaw += 0.6
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			worst = maxf(worst, (now - last) / 1000.0)
			last = now
			frames += 1
			draws = maxi(draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		var secs := (Time.get_ticks_usec() - t0) / 1000000.0
		print("BENCH: %-24s %5.1f fps  worst frame %5.1f ms  draw calls %d  primitives %dk" % [s[0], frames / secs, worst, draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])


## Run after loading the save written by the self-test.
func _save_check(world: Node, player: Player) -> void:
	var done_q: Array = Story.state.keys().filter(func(id: String) -> bool: return Story.is_done(id))
	print("SAVECHECK: story done %s | spirit %d (%s) | projects %s | flags %s | farm repaired = %s, stall = %s, beds = %d" % [done_q, Story.revival, Story.stage_name(), Story.projects.keys(), Story.flags.keys(),
		not (world.get_node("Locations/HollowFarm/Farmhouse") as Building).abandoned, world.get_node_or_null("Revival/YourStall") != null, world.get_node("Revival").get_child_count()])
	print("SAVECHECK: upgrades %s | beds %d | stove = %s | parcel rack = %s | fair %s" % [Story.upgrades.keys(), Story.plot_count(),
		world.get_node_or_null("Locations/HollowFarm/Farmhouse/Stove") != null, world.get_node_or_null("Revival/ParcelRack") != null, Story.fair])
	var door := world.get_node("Locations/Fernhollow/HouseForSale/Generated/Door/DoorInteract") as Door
	var ginger: Animal = null
	for n in get_tree().get_nodes_in_group("animals"):
		if (n as Animal).animal_name == "Ginger":
			ginger = n
	var hat_mesh := player.visual.hat_mesh()
	print("SAVECHECK: day %d %s | coins %d | secrets %d | places %d" % [TimeManager.day, TimeManager.get_clock_text(), Progress.coins, DiscoveryManager.found.size(), DiscoveryManager.locations.size()])
	print("SAVECHECK: bag %s" % [Progress.bag.map(func(e: Dictionary) -> String: return e["name"])])
	print("SAVECHECK: homes %s, corner door locked = %s, placed furniture %d (in world %d), storage %s" % [Progress.homes.keys(), door.locked, Progress.placed.size(), get_tree().get_nodes_in_group("placed_furniture").size(), Progress.furniture])
	print("SAVECHECK: hat %s (mesh swapped = %s), jacket %s, skills %s" % [Progress.hat, hat_mesh.mesh != hat_mesh.get_meta("beanie_mesh", null), Progress.jacket, Progress.xp])
	print("SAVECHECK: collections %d/%d/%d, wild finds found %d, telescope revealed %s, pod open %s" % [DiscoveryManager.collected_count("flowers"), DiscoveryManager.collected_count("postcards"), DiscoveryManager.collected_count("stones"), (world.get_node("WildFinds") as WildFinds).found.size(), (world.get_node("Exploration") as Exploration).revealed, (world.get_node("Exploration") as Exploration).pod_open])
	print("SAVECHECK: Ginger pet = %s following = %s trust %.2f | Mabel affinity %.2f, Gerald %.2f" % [ginger.is_pet, ginger.pet_following, ginger.trust, (world.get_node("Villagers/Mabel") as NPC).player_affinity, (world.get_node("Villagers/Gerald") as NPC).player_affinity])
	var stall := world.get_node_or_null("Locations/Fernhollow/StallApple1")
	var stones := world.get_node("Locations/LookoutHill/StandingStones")
	var bikes := get_tree().get_nodes_in_group("bicycle")
	print("SAVECHECK: bike in world %d at %s | fish log %d | best skips %d | homes %s" % [bikes.size(), (bikes[0] as Node3D).global_position.snapped(Vector3.ONE * 0.1) if not bikes.is_empty() else "-", Progress.fish_log.size(), Progress.best_skips, Progress.homes.keys()])
	# Villagers carry on with what they were doing when you saved.
	var people: Dictionary = (SaveGame.peek().get("npcs", {}) as Dictionary).get("people", {})
	var saved_doing := 0
	var resumed := 0
	for n in get_tree().get_nodes_in_group("npc"):
		var npc := n as NPC
		var dn: Dictionary = (people.get(npc.profile.id, {}) as Dictionary).get("doing", {})
		if dn.is_empty():
			continue
		saved_doing += 1
		if npc.brain.current_activity_name() == String(dn["act"]) and (int(dn.get("poi", -1)) < 0 or npc.brain.activity.get("poi") == npc.manager.pois[int(dn["poi"])]):
			resumed += 1
	var clover := get_tree().get_first_node_in_group("horse") as Node3D
	print("SAVECHECK: villagers resumed %d of %d saved activities | Clover at %s (saved %s)" % [resumed, saved_doing, clover.global_position.snapped(Vector3.ONE * 0.1) if clover else "-", Progress.horse.get("pos", "-")])
	print("SAVECHECK: gifted stall apple gone = %s, beacon lit = %s, player at %s, collectibles left %d" % [stall == null or stall.is_queued_for_deletion(), stones.get("_beacon_on"), player.global_position.snapped(Vector3.ONE * 0.1), get_tree().get_nodes_in_group("collectibles").filter(func(c: Node) -> bool: return not (c as Collectible).get_body().is_queued_for_deletion()).size()])


## Milestone 7: collectibles, small finds, the fairy ring, R.'s Lookout, the telescope and the pod.
func _test_m7(world: Node, player: Player) -> void:
	if player.interactor.is_carrying():
		player.interactor.drop()
	var ex := world.get_node("Exploration") as Exploration
	var wf := world.get_node("WildFinds") as WildFinds
	var terrain: Terrain = world.get_node("Terrain")
	var kinds: Array = []
	for f in wf.finds:
		kinds.append("%s@(%d,%d)" % [f["kind"], (f["position"] as Vector3).x, (f["position"] as Vector3).z])
	print("SELFTEST: small finds placed %d: %s" % [wf.total(), kinds])
	var cols := get_tree().get_nodes_in_group("collectibles")
	var worst := 0.0
	for c: Collectible in cols:
		var p := c.get_body().global_position
		if c.set_id != "postcards" and c.item_id not in ["ghost_orchid", "stone_den", "stone_perch", "water_lily"]:
			worst = maxf(worst, absf(p.y - terrain.sample_height(p.x, p.z)))
	print("SELFTEST: collectibles %d (worst ground offset %.2f m)" % [cols.size(), worst])
	# Night: the stones glow; telescope with only 4 stones shows the light but doesn't reveal.
	TimeManager.minutes = 22.0 * 60.0
	TimeManager.advance(0.0)
	await _frames(2)
	for c: Collectible in cols:
		if c.set_id == "stones" and c.item_id != "stone_summit":
			c.interact(player)
	ex.use_telescope()
	await get_tree().create_timer(3.5).timeout
	EventBus.input_locked = false
	print("SELFTEST: telescope with 4 stones -> revealed = %s" % ex.revealed)
	ex.touch_pod()
	print("SELFTEST:   pod before reveal stays shut = %s" % (not ex.pod_open))
	for c: Collectible in get_tree().get_nodes_in_group("collectibles"):
		if c.item_id == "stone_summit":
			c.interact(player)
	await _frames(2)
	ex.use_telescope()
	await get_tree().create_timer(5.5).timeout
	EventBus.input_locked = false
	print("SELFTEST: telescope with 5 stones -> revealed = %s, sky_pebbles = %s, player camera back = %s" % [ex.revealed, DiscoveryManager.has_secret("sky_pebbles"), player.camera_rig.camera.current])
	ex.touch_pod()
	EventBus.input_locked = false
	print("SELFTEST: pod opened = %s, landing = %s" % [ex.pod_open, DiscoveryManager.has_secret("landing")])
	# Everything else in the collections.
	for c: Collectible in get_tree().get_nodes_in_group("collectibles"):
		if is_instance_valid(c) and not c.is_queued_for_deletion():
			c.interact(player)
	EventBus.input_locked = false
	await _frames(2)
	print("SELFTEST: florist = %s, postmaster = %s, collected %d/%d/%d" % [DiscoveryManager.has_secret("florist"), DiscoveryManager.has_secret("postmaster"),
		DiscoveryManager.collected_count("flowers"), DiscoveryManager.collected_count("postcards"), DiscoveryManager.collected_count("stones")])
	# The fairy ring takes an hour at night.
	var ring := Exploration.FAIRY_RING
	var before := TimeManager.total_minutes()
	player.global_position = Vector3(ring.x, terrain.sample_height(ring.x, ring.z) + 0.2, ring.z)
	await get_tree().create_timer(2.5).timeout
	print("SELFTEST: fairy ring - lost %.0f minutes, secret = %s" % [TimeManager.total_minutes() - before, DiscoveryManager.has_secret("fairy_ring")])
	# Walk up to R.'s Lookout.
	var lk := Exploration.LOOKOUT
	player.global_position = Vector3(lk.x + 1, terrain.sample_height(lk.x, lk.z) + 0.4, lk.z + 1)
	await _frames(10)
	print("SELFTEST: R.'s Lookout discovered = %s, observatory = %s" % [DiscoveryManager.locations.has("rs_lookout"), DiscoveryManager.has_secret("observatory")])
	# Visit one small find for real, then the rest.
	if wf.total() > 0:
		var fp: Vector3 = wf.finds[0]["position"]
		player.global_position = fp + Vector3(2.5, 0.3, 0)
		await _frames(10)
		print("SELFTEST: walked into a small find -> found %d" % wf.found.size())
		for f in wf.finds:
			wf.on_found(f["kind"])
	print("SELFTEST: wanderer = ", DiscoveryManager.has_secret("wanderer"))


func _animal(world: Node, species: String, animal_name := "", variant := "") -> Animal:
	for n in get_tree().get_nodes_in_group("animals"):
		var a := n as Animal
		if a.species == species and (animal_name == "" or a.animal_name == animal_name) and (variant == "" or a.variant == variant):
			return a
	return null


func _spawn_item(world: Node, scene: String, at: Vector3) -> RigidBody3D:
	var b := (load(scene) as PackedScene).instantiate() as RigidBody3D
	b.position = at
	world.add_child(b)
	return b


## Milestone 6: feeding, trust, befriending, adopting, the fox thief, birds, owl, frogs, stag, field guide.
func _test_m6(world: Node, player: Player) -> void:
	var it := player.interactor
	if it.is_carrying():
		it.drop()
	var w := world.get_node("Wildlife") as Wildlife
	var terrain: Terrain = world.get_node("Terrain")
	var counts := {}
	for n in get_tree().get_nodes_in_group("animals"):
		counts[(n as Animal).species] = int(counts.get((n as Animal).species, 0)) + 1
	print("SELFTEST: animals by species ", counts)
	TimeManager.minutes = 10.0 * 60.0
	TimeManager.advance(0.0)
	await _frames(3)
	# Deer: won't eat from your hand at first...
	var deer := _animal(world, "deer", "", "fawn")
	deer.state = Animal.State.WANDER
	var dp := deer.global_position
	player.global_position = dp + Vector3(0, 0.3, 2.0)
	var apple := _spawn_item(world, "res://scenes/props/apple.tscn", player.global_position + Vector3(0, 1.2, 0))
	await _frames(2)
	await _use(player, apple, deer, "offer apple to a wild deer")
	print("SELFTEST:   deer refused (apple still here = %s, deer fleeing = %s, trust %.2f)" % [is_instance_valid(apple), deer.state == Animal.State.FLEE, deer.trust])
	if it.is_carrying():
		it.drop()
	# ...but comes to eat food left on the ground once you've backed off.
	await _frames(150)
	player.global_position = deer.global_position + Vector3(0, 0.3, 25.0)
	apple.global_position = deer.global_position + Vector3(2.0, 0.3, 0)
	apple.linear_velocity = Vector3.ZERO
	var herd_trust := func() -> float:
		var t := 0.0
		for n in get_tree().get_nodes_in_group("animals"):
			if (n as Animal).species == "deer":
				t += (n as Animal).trust
		return t
	var t0: float = herd_trust.call()
	for i in 1800:  # a deer may be busy with other food first (small finds can drop snacks nearby)
		await get_tree().physics_frame
		if not is_instance_valid(apple):
			break
	print("SELFTEST: apple left on the ground got eaten = %s, deer herd trust %.2f -> %.2f" % [not is_instance_valid(apple), t0, herd_trust.call()])
	# Hand-feeding once trusted (secret), then friendship.
	deer.trust = 0.6
	deer.state = Animal.State.WANDER
	player.global_position = deer.global_position + Vector3(0, 0.3, 2.0)
	var carrot := _spawn_item(world, "res://scenes/props/carrot.tscn", player.global_position + Vector3(0, 1.2, 0))
	await _frames(2)
	await _use(player, carrot, deer, "hand-feed a carrot to the deer")
	print("SELFTEST:   deer friend = %s, oh_deer = %s, following = %s" % [deer.is_friend, DiscoveryManager.has_secret("oh_deer"), deer.state == Animal.State.FOLLOW])
	# Ginger the farm cat: befriend with fish, adopt, then she follows and catches up.
	var ginger := _animal(world, "cat", "Ginger")
	player.global_position = ginger.global_position + Vector3(0, 0.3, 1.8)
	ginger.trust = 0.6
	var fish := _spawn_item(world, "res://scenes/props/fish.tscn", player.global_position + Vector3(0, 1.2, 0))
	await _frames(2)
	await _use(player, fish, ginger, "feed Ginger a fish")
	print("SELFTEST:   Ginger friend = %s, prompt now: '%s'" % [ginger.is_friend, ginger.interact.get_prompt(player)])
	ginger.interact.interact(player)
	print("SELFTEST: adopted Ginger = %s, forever_home = %s" % [ginger.is_pet and ginger.pet_following, DiscoveryManager.has_secret("forever_home")])
	player.global_position = Vector3(40, terrain.sample_height(40, 20) + 0.2, 20)
	await _frames(5)
	print("SELFTEST:   Ginger caught up, %.1f m away" % ginger.global_position.distance_to(player.global_position))
	ginger.interact.interact(player)
	print("SELFTEST:   Ginger told to stay: state STAY = %s" % (ginger.state == Animal.State.STAY))
	var m := world.get_node("NPCManager") as NPCManager
	var adopt_news := m.news.filter(func(n: Dictionary) -> bool: return n.get("kind", "") == "adopt")
	print("SELFTEST:   town heard about the adoption: ", not adopt_news.is_empty())
	# The fox steals a crate's worth of... an apple left out at night, and stashes it at the den.
	TimeManager.minutes = 22.0 * 60.0
	TimeManager.advance(0.0)
	await _frames(3)
	var fox := _animal(world, "fox")
	for n in get_tree().get_nodes_in_group("animals"):
		if (n as Animal).thief:
			fox = n
	player.global_position = fox.global_position + Vector3(0, 0.3, 30)
	var stolen_before := fox.stolen_count
	var loot := _spawn_item(world, "res://scenes/props/boot.tscn", fox.global_position + Vector3(3, 0.4, 0))
	fox.state = Animal.State.WANDER
	fox.set("_wait", 0.0)
	var grabbed := false
	for i in 1500:
		await get_tree().physics_frame
		if fox.state == Animal.State.CARRY:
			grabbed = true
		if grabbed and fox.state != Animal.State.CARRY:
			break
	print("SELFTEST: fox grabbed the boot = %s, now %.1f m from den, stolen %d -> %d" % [grabbed, loot.global_position.distance_to(fox.den) if is_instance_valid(loot) else -1.0, stolen_before, fox.stolen_count])
	(w.get_node("FoxDen").get_child(2) as Interactable).interact(player)
	print("SELFTEST:   fox_den secret = ", DiscoveryManager.has_secret("fox_den"))
	# Owl and frogs at night.
	var owl := _animal(world, "owl")
	var frog := _animal(world, "frog")
	print("SELFTEST: night: owl visible = %s, frog visible = %s" % [owl.visible, frog.visible])
	owl.interact.interact(player)
	frog.interact.interact(player)
	print("SELFTEST:   owl secret = %s, frog_prince = %s" % [DiscoveryManager.has_secret("owl"), DiscoveryManager.has_secret("frog_prince")])
	# Birds by day: stand still and one lands on your head.
	TimeManager.minutes = 9.0 * 60.0
	TimeManager.advance(0.0)
	await _frames(3)
	var bird := _animal(world, "bird")
	print("SELFTEST: day: owl hidden = %s, bird visible = %s" % [not owl.visible, bird.visible])
	player.global_position = bird.global_position + Vector3(0, 0.3, 3.0)
	player.velocity = Vector3.ZERO
	for b in get_tree().get_nodes_in_group("animals"):
		if (b as Animal).species == "bird":
			(b as Animal).state = Animal.State.WANDER
	w.set("_still_time", 12.5)
	for i in 240:
		await get_tree().physics_frame
		player.velocity = Vector3.ZERO
		if DiscoveryManager.has_secret("bird_perch"):
			break
	print("SELFTEST: bird landed on head = ", DiscoveryManager.has_secret("bird_perch"))
	# The white stag at dawn.
	TimeManager.minutes = 5.0 * 60.0
	TimeManager.advance(0.0)
	var stag := w.spawn_stag(Vector3(2, 0, -78))
	await _frames(2)
	player.global_position = stag.global_position + Vector3(0, 0.3, 10)
	await get_tree().create_timer(1.2).timeout
	print("SELFTEST: white stag seen = %s, vanishing = %s" % [DiscoveryManager.has_secret("white_stag"), stag.get("_vanish") >= 0.0 if is_instance_valid(stag) else true])
	# Field guide.
	for s in Species.GUIDE:
		w.spot(s)
	print("SELFTEST: field guide %d / %d, zoologist = %s" % [w.seen.size(), Species.GUIDE.size(), DiscoveryManager.has_secret("zoologist")])
	print("SELFTEST: restocked carrots/bread: ", get_tree().get_nodes_in_group("items").filter(func(b: Node) -> bool: return Interactable.find_on(b) is Carryable and (Interactable.find_on(b) as Carryable).item_id in ["carrot", "bread"]).size())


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
	var bag_before := Progress.bag.size()
	rod.on_use(player)
	await _frames(3)
	print("SELFTEST: reeled in: straight into the bag %s (bag %d -> %d), secrets angler/fashion: %s/%s" % ["ok" if Progress.bag.size() == bag_before + 1 else "FAIL", bag_before, Progress.bag.size(), DiscoveryManager.has_secret("angler"), DiscoveryManager.has_secret("fashion")])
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
	var rabbit := world.get_node("Locations/Snapped/Rabbit1") as Animal
	EventBus.physics_impact.emit(rabbit.global_position + Vector3(2, 0, 0), 8.0, null)
	print("SELFTEST: rabbit fleeing after crash = ", rabbit.state == Animal.State.FLEE)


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

## Mabel outside her door, Gerald inside, each about to walk to the other's spot
## (the doorway test and the --doorway screenshot). Returns [a, b, inside, outside].
## --wildcheck: walk the player round the map (animals only think near you), at a few
## times of day, and list any animal that ends up somewhere it shouldn't be.
func _wild_check(world: Node, player: Player, terrain: Terrain) -> void:
	var spots := [Vector3(-50, 0, -10), Vector3(30, 0, -70), Vector3(95, 0, 50), Vector3(-30, 0, -55), Vector3(0, 0, 20), Vector3(-80, 0, 35), Vector3(-15, 0, -95), Vector3(320, 0, 0)]
	var limit := float(world.get("world_limit"))
	var east := limit + terrain.east_extent
	var problems := {}
	var stuck_t := {}
	for hour in [7.0, 13.0, 21.0]:
		TimeManager.skip_to_hour(hour)
		for s: Vector3 in spots:
			player.global_position = Vector3(s.x, terrain.sample_height(s.x, s.z) + 0.5, s.z)
			player.velocity = Vector3.ZERO
			(world.get_node("Regions") as RegionStreamer).update_now()
			for k in 240:
				await get_tree().physics_frame
				if k % 30 != 0:
					continue
				for n in get_tree().get_nodes_in_group("animals"):
					var a := n as Animal
					if a.is_hidden() or not a.visible:
						continue
					var p := a.global_position
					var id := String(a.name)
					if not p.is_finite():
						problems[id] = "position is not a number"
					elif p.x > east + 2 or p.x < -limit - 2 or absf(p.z) > limit + 2:
						problems[id] = "outside the world at %s" % p.snapped(Vector3.ONE)
					elif a.state != Animal.State.FLY and a.state != Animal.State.PERCH and p.y < terrain.sample_height(p.x, p.z) - 1.0 and p.y < terrain.water_level - 1.0:
						problems[id] = "underground at %s (ground %.1f)" % [p.snapped(Vector3.ONE * 0.1), terrain.sample_height(p.x, p.z)]
					elif not a.is_pet and a.state != Animal.State.FLY and a.home != Vector3.ZERO and Vector2(p.x - a.home.x, p.z - a.home.z).length() > 60.0:
						problems[id] = "%.0f m from home (%s)" % [Vector2(p.x - a.home.x, p.z - a.home.z).length(), Animal.State.keys()[a.state]]
					if a.state == Animal.State.FLEE:
						stuck_t[id] = int(stuck_t.get(id, 0)) + 1
						if int(stuck_t[id]) > 24:
							problems[id] = "fleeing for over 2 minutes"
					else:
						stuck_t[id] = 0
	var total := get_tree().get_nodes_in_group("animals").size()
	for id in problems:
		print("WILD %s: %s" % [id, problems[id]])
	print("WILDCHECK: %d animals, %d with problems" % [total, problems.size()])


## --floatcheck: after things settle, look under every prop for a gap to whatever's
## below it, and list the ones hovering (or sunk deep). Wakes every region first.
func _float_check(world: Node) -> void:
	var regions := world.get_node("Regions") as RegionStreamer
	await get_tree().create_timer(4.0).timeout
	regions.wake_all()
	regions.set_process(false)
	await get_tree().create_timer(2.0).timeout
	var space := (world as Node3D).get_world_3d().direct_space_state
	var settled := 0
	for n in world.find_children("*", "StaticBody3D", true, false):
		if n.get("settle") == true:
			n.call("settle_now")  # notes drop onto what's under them when you come near; do them all now
			settled += 1
	await get_tree().physics_frame
	print("FLOATCHECK: settled %d paper notes first" % settled)
	var bodies: Array = []
	for root_name in ["Locations", "Extras", "Bay", "RouteZero", "Revival", "Cove", "Exploration", "Homes", "Pastimes", "WildFinds"]:
		var r := world.get_node_or_null(root_name)
		if r:
			bodies.append_array(r.find_children("*", "PhysicsBody3D", true, false))
	var found := 0
	var sunk_n := 0
	for b: PhysicsBody3D in bodies:
		if b is CharacterBody3D or not b.is_visible_in_tree():
			continue
		var aabb := AABB()
		var first := true
		for mi in b.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).is_visible_in_tree() and (mi as MeshInstance3D).mesh:
				var box := (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
				aabb = box if first else aabb.merge(box)
				first = false
		if first:
			continue
		var thin := aabb.size.y < 0.05  # paper, flat things: they must lie right on something
		# Probe a few points under the footprint; the smallest gap is what it rests on.
		var low := INF
		for off in [Vector2(0, 0), Vector2(0.3, 0.3), Vector2(-0.3, 0.3), Vector2(0.3, -0.3), Vector2(-0.3, -0.3)]:
			var p := aabb.get_center() + Vector3(aabb.size.x * off.x, 0, aabb.size.z * off.y)
			p.y = aabb.position.y + 0.05
			var q := PhysicsRayQueryParameters3D.create(p, p - Vector3(0, 6, 0), 1 | 4)
			q.exclude = [b.get_rid()]
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				var gap := aabb.position.y - (hit["position"] as Vector3).y
				if gap < low:
					low = gap
					b.set_meta("_under", "%s y=%.2f" % [String((hit["collider"] as Node).name), (hit["position"] as Vector3).y])
		if low != INF and low > (0.03 if thin else 0.12):
			found += 1
			var kids := []
			for c in b.get_children():
				kids.append(String(c.name))
			print("FLOAT %5.2f m  %s at %s  %s  over %s, bottom y=%.2f" % [low, String(world.get_path_to(b)), b.global_position.snapped(Vector3.ONE * 0.1), kids.slice(0, 4), b.get_meta("_under", "?"), aabb.position.y])
		# Sunk: a floor or other solid surface (not the ground, which slopes) cuts through the body.
		var sunk := 0.0
		var into := ""
		for off in [Vector2(0, 0), Vector2(0.3, 0.3), Vector2(-0.3, -0.3)]:
			var p2 := aabb.get_center() + Vector3(aabb.size.x * off.x, 0, aabb.size.z * off.y)
			p2.y = aabb.end.y + 0.01
			var q2 := PhysicsRayQueryParameters3D.create(p2, Vector3(p2.x, aabb.position.y - 0.5, p2.z), 1 | 4)
			q2.exclude = [b.get_rid()]
			var h2 := space.intersect_ray(q2)
			if h2.is_empty() or (h2["collider"] as Node).name == "TerrainBody" or (h2["collider"] as Node).name == "Nature":
				continue
			var d2: float = (h2["position"] as Vector3).y - aabb.position.y
			if d2 > sunk and (h2["position"] as Vector3).y < aabb.end.y - 0.15 and (h2["normal"] as Vector3).y > 0.9:
				sunk = d2
				into = String((h2["collider"] as Node).name)
		if sunk > 0.06 and not (into in ["Deed", "FarmLedger", "Photo"]) and into != "GullRock":
			sunk_n += 1
			print("SUNK %5.2f m  %s at %s  into %s" % [sunk, String(world.get_path_to(b)), b.global_position.snapped(Vector3.ONE * 0.1), into])
	# Ground coming up through a building's floor (a building on a slope).
	var terr3 := world.get_node("Terrain") as Terrain
	var blds: Array = []
	(world.get_node("NPCManager") as NPCManager)._find_all(world, "Building", blds)
	var poke := 0
	for bl: Building in blds:
		if not bl.is_visible_in_tree():
			continue
		var worst := -INF
		for fx in [-0.4, 0.0, 0.4]:
			for fz in [-0.4, 0.0, 0.4]:
				var w := bl.global_transform * Vector3(bl.size.x * fx, 0, bl.size.z * fz)
				worst = maxf(worst, terr3.sample_height(w.x, w.z) - bl.get_floor_y())
		if worst > -0.02:
			poke += 1
			print("GROUND UP THROUGH FLOOR %.2f m  %s" % [worst + 0.02, world.get_path_to(bl)])
	print("FLOATCHECK: %d bodies checked, %d hovering, %d sunk, %d buildings with ground through the floor" % [bodies.size(), found, sunk_n, poke])
	get_tree().quit()


func _stage_doorway(world: Node, player: Player) -> Array:
	var mgr := world.get_node("NPCManager") as NPCManager
	while not mgr.ready_done:
		await get_tree().process_frame
	var va := world.get_node("Villagers/Mabel") as NPC
	var vb := world.get_node("Villagers/Gerald") as NPC
	var house := mgr.get_building(va.profile.home_building)
	if house == null:
		return []
	for v in [va, vb]:
		v.brain.finish_activity()
		v.brain.set_process(false)
	var out_dir := (house.get_door_outside() - house.get_door_inside())
	out_dir.y = 0.0
	out_dir = out_dir.normalized()
	var outside := house.get_door_outside() + out_dir * 3.0
	outside.y = (world.get_node("Terrain") as Terrain).sample_height(outside.x, outside.z)
	var inside := house.get_door_inside() - out_dir * 2.0
	inside.y = house.get_floor_y()
	player.global_position = outside + out_dir * 5.0 + Vector3(0, 0.5, 0)
	player.camera_rig.yaw = rad_to_deg(atan2(out_dir.x, out_dir.z))
	va.place_at(outside, null)
	vb.place_at(inside, house)
	await get_tree().physics_frame
	va.start_steps(mgr.plan(va, inside, house))
	vb.start_steps(mgr.plan(vb, outside, null))
	return [va, vb, inside, outside]
