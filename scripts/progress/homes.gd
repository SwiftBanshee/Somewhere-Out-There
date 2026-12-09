class_name Homes
extends Node3D
## Places you can own, and arranging furniture in them.
##   - R.'s cabin becomes yours when you read R.'s letter on the table.
##   - The corner house can be bought from Mabel (shop -> Buy -> Property).
##   - In a home you own: open your bag (I) -> Home -> Place. While placing:
##     Left Mouse puts it down, R turns it, Right Mouse cancels.
##     Aim at furniture you placed and press X to pack it back up.
## Also hooks Mabel's shop up to the General Store counter.

const HOMES := {
	"cabin": {"name": "R.'s Cabin", "path": "Locations/ForestCabin", "garden": 9.0},
	"farm": {"name": "Hollow Farm", "path": "Locations/HollowFarm/Farmhouse", "garden": 24.0},
	"corner_house": {"name": "The Corner House", "path": "Locations/Fernhollow/HouseForSale", "price": 150,
		"blurb": "Two rooms (one room). Cosy (small). Full of character (creaks). In the middle of Fernhollow.",
		"title": "home, sweet (small, creaky) home", "deed": "Dresser/DrawerTop/Contents/Deed/Readable", "secret": "homeowner"},
	"seaview": {"name": "Seaview Cottage", "path": "Locations/BrindleCove/SeaviewCottage", "price": 250,
		"blurb": "A white cottage in Brindle Cove. Sea views (if you lean). Gulls included at no extra charge.",
		"title": "the sea is right there", "secret": "sea_views", "garden": 6.0},
}
const YARD := 3.0  ## How far outside the walls still counts as your place (indoor furniture).
## Garden pieces (FURNITURE "outdoor") can go further out: each home's "garden" (metres past the walls).

var placing := ""            ## furniture id being placed, or ""
var _ghost: Node3D
var _ghost_rot := 0.0
var _ghost_ok := false
var _ghost_xform := Transform3D()
var _hint := ""
var _player: Player
var _world: Node
var _next_id := 0


func _ready() -> void:
	add_to_group("homes")


func start() -> void:
	_world = get_parent()
	_player = _world.get_node("Player") as Player
	# Mabel's counter: the old "ding" bell becomes the shop.
	var reg := _world.get_node_or_null("Locations/Fernhollow/GeneralStore/Counter/Register")
	if reg:
		for c in reg.get_children():
			if c is Interactable:
				(c as Interactable).enabled = false
		var shop := Interactable.new()
		shop.name = "ShopCounter"
		shop.display_name = "Counter"
		shop.action_text = "Shop at the"
		reg.add_child(shop)
		shop.interacted.connect(func(_by: Node) -> void:
			var ui := _world.get_node_or_null("ShopUI")
			if ui:
				ui.call("open"))
	var letter := _world.get_node_or_null("Locations/ForestCabin/Letter/Readable") as Interactable
	if letter:
		letter.interacted.connect(func(_by: Node) -> void: claim("cabin"))
	Progress.apply_look(_player)


## Called after loading a save: make the world match what you own.
func apply_owned() -> void:
	for id in Progress.HOMES_FOR_SALE:
		if Progress.owns(id):
			_set_up_bought(id)
	for p in Progress.placed:
		_spawn_placed(p)


func building(home_id: String) -> Building:
	return _world.get_node(String(HOMES[home_id]["path"])) as Building


## Which of your homes is this point in (or its yard; or, with garden = true, its garden)? "" if none.
func home_at(pos: Vector3, garden := false) -> String:
	for id in HOMES:
		if not Progress.owns(id):
			continue
		var b := building(id)
		var local := b.to_local(pos)
		var reach: float = float(HOMES[id].get("garden", YARD)) if garden else YARD
		if absf(local.x) < b.size.x * 0.5 + reach and absf(local.z) < b.size.z * 0.5 + reach and local.y > (-4.0 if garden else -2.0) and local.y < b.size.y + 1.0:
			return id
	return ""


func claim(home_id: String) -> void:
	if Progress.owns(home_id):
		return
	Progress.homes[home_id] = true
	Progress.changed.emit()
	if home_id == "cabin":
		EventBus.notify.emit("R.'s cabin is yours now. Make yourself at home: open your bag (I) to arrange furniture here.")
	elif home_id == "farm":
		EventBus.notify.emit("Hollow Farm is yours. It's a wreck. The Town Board in the square takes funding for repairs.")


func buy_house(home_id := "corner_house") -> bool:
	var spec: Dictionary = HOMES[home_id]
	var price: int = spec["price"]
	if Progress.owns(home_id) or not Progress.spend(price):
		return false
	Progress.homes[home_id] = true
	Progress.changed.emit()
	_set_up_bought(home_id)
	DiscoveryManager.find_secret(String(spec["secret"]))
	EventBus.player_deed.emit("house", {}, building(home_id).global_position)
	EventBus.big_title.emit(String(spec["name"]), String(spec["title"]))
	EventBus.notify.emit("%s is yours! The door's unlocked and the FOR SALE sign is coming down." % spec["name"])
	return true


func _set_up_bought(home_id: String) -> void:
	var b := building(home_id)
	for d in _find_all(b, "Door"):
		(d as Door).locked = false
	for l in _find_all(b, "Label3D"):
		if (l as Label3D).text == "FOR SALE":
			(l as Label3D).text = "HOME"
	var deed_path := String(HOMES[home_id].get("deed", ""))
	var deed := b.get_node_or_null(deed_path) as Readable if deed_path != "" else null
	if deed:
		deed.text = "DEED OF OWNERSHIP - THE CORNER HOUSE, FERNHOLLOW\n\nNew owner: you.\n\n(Mabel has drawn a little heart next to it, and underneath: 'Welcome to Fernhollow, properly this time.')"


func _find_all(node: Node, cls: String) -> Array:
	var out: Array = []
	for c in node.get_children():
		if c.is_class(cls) or (c.get_script() and (c.get_script() as Script).get_global_name() == cls):
			out.append(c)
		out.append_array(_find_all(c, cls))
	return out


# --- Furniture ---------------------------------------------------------------------

func start_placing(furn_id: String) -> void:
	if int(Progress.furniture.get(furn_id, 0)) <= 0:
		return
	if home_at(_player.global_position, true) == "":
		EventBus.notify.emit("You can only arrange furniture at a home you own (garden pieces can go out in the garden).")
		return
	cancel_placing()
	if _player.interactor.is_carrying():
		_player.interactor.drop()
	placing = furn_id
	_ghost = (load(String(Progress.FURNITURE[furn_id]["scene"])) as PackedScene).instantiate() as Node3D
	add_child(_ghost)
	_make_ghost(_ghost)
	_ghost_rot = _player.camera_rig.get_flat_basis().get_euler().y + PI
	EventBus.notify.emit("Placing: %s.  [Left Mouse] put it down   [R] turn   [Right Mouse] cancel" % Progress.FURNITURE[furn_id]["name"])


func cancel_placing() -> void:
	if _ghost:
		_ghost.queue_free()
	_ghost = null
	placing = ""


func _make_ghost(n: Node) -> void:
	if n is CollisionObject3D:
		(n as CollisionObject3D).collision_layer = 0
		(n as CollisionObject3D).collision_mask = 0
	if n is RigidBody3D:
		(n as RigidBody3D).freeze = true
	if n is Interactable:
		(n as Interactable).enabled = false
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).transparency = 0.45
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_make_ghost(c)


## Put a real piece of furniture in the world from a saved/placed entry.
func _spawn_placed(p: Dictionary) -> Node3D:
	var spec: Dictionary = Progress.FURNITURE.get(p["id"], {})
	if spec.is_empty():
		return null
	var n := (load(String(spec["scene"])) as PackedScene).instantiate() as Node3D
	add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, float(p["rot"])), p["pos"])
	if n is RigidBody3D:
		(n as RigidBody3D).freeze = true
		(n as RigidBody3D).freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		n.remove_from_group("items")
	for c in n.get_children():
		if c is Carryable:
			(c as Carryable).enabled = false
	if not p.has("uid"):
		_next_id += 1
		p["uid"] = _next_id
	n.set_meta("placed_uid", p["uid"])
	n.set_meta("furniture_id", p["id"])
	n.add_to_group("placed_furniture")
	var nm := get_tree().get_first_node_in_group("npc_manager") as NPCManager
	if nm and nm.ready_done:
		nm.register_garden_seats(n)  # (before that, the manager finds it itself)
	return n


func place_ghost() -> void:
	if _ghost == null or not _ghost_ok:
		return
	var entry := {"id": placing, "home": home_at(_ghost_xform.origin, true), "pos": _ghost_xform.origin, "rot": _ghost_rot}
	Progress.placed.append(entry)
	Progress.add_furniture(placing, -1)
	_spawn_placed(entry)
	SoundBank.play("thud", _ghost_xform.origin, -6.0, 1.2)
	DiscoveryManager.find_secret("decorator")
	var left := int(Progress.furniture.get(placing, 0))
	cancel_placing()
	if left > 0:
		EventBus.notify.emit("Placed. (%d more in storage.)" % left)


func pack_up(n: Node3D) -> void:
	var uid = n.get_meta("placed_uid")
	for i in Progress.placed.size():
		if Progress.placed[i].get("uid") == uid:
			Progress.add_furniture(String(Progress.placed[i]["id"]), 1)
			Progress.placed.remove_at(i)
			break
	var nm := get_tree().get_first_node_in_group("npc_manager") as NPCManager
	if nm:
		nm.unregister_garden_seats(n)
	SoundBank.play("pickup", n.global_position, -6.0, 0.7)
	EventBus.notify.emit("Packed up. It's back in storage (bag -> Home).")
	n.queue_free()


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	var hint := ""
	if _ghost:
		_update_ghost()
		hint = "[Left Mouse] Place   [R] Turn   [Right Mouse] Cancel" if _ghost_ok else "Can't put it there (aim at the floor of your home)"
	elif not _player.interactor.is_carrying() and not EventBus.input_locked and home_at(_player.global_position, true) != "":
		var hit := _aim(4.0)
		var n := _placed_root(hit.get("collider"))
		if n:
			hint = "[X] Pack up the %s" % Progress.FURNITURE[n.get_meta("furniture_id")]["name"]
	if hint != _hint:
		_hint = hint
		EventBus.side_hint.emit(hint)


func _placed_root(o: Object) -> Node3D:
	var n := o as Node
	while n and n != self:
		if n.has_meta("placed_uid"):
			return n as Node3D
		n = n.get_parent()
	return null


func _aim(reach: float) -> Dictionary:
	var cam := _player.camera_rig.camera
	var from := cam.global_position
	var to := from + _player.camera_rig.get_aim_direction() * (_player.camera_rig.spring.get_hit_length() + reach)
	var q := PhysicsRayQueryParameters3D.create(from, to, 1, [_player.get_rid()])
	return _player.get_world_3d().direct_space_state.intersect_ray(q)


func _update_ghost() -> void:
	var hit := _aim(6.0)
	_ghost_ok = false
	if not hit.is_empty():
		var pos: Vector3 = hit["position"]
		var normal: Vector3 = hit["normal"]
		var outdoor: bool = Progress.FURNITURE[placing].get("outdoor", false)
		_ghost_ok = normal.y > 0.7 and home_at(pos, outdoor) != "" and pos.distance_to(_player.global_position) < 6.5
		_ghost_xform = Transform3D(Basis(Vector3.UP, _ghost_rot), pos)
		_ghost.global_transform = _ghost_xform
		_ghost.visible = true
	else:
		_ghost.visible = false
	for g in _find_geometry(_ghost):
		(g as GeometryInstance3D).transparency = 0.4 if _ghost_ok else 0.8


func _find_geometry(n: Node) -> Array:
	var out: Array = []
	if n is GeometryInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_find_geometry(c))
	return out


func _unhandled_input(event: InputEvent) -> void:
	if EventBus.input_locked:
		return
	if _ghost:
		if event.is_action_pressed("throw"):
			place_ghost()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("place_item"):
			cancel_placing()
			EventBus.notify.emit("Never mind. It's still in storage.")
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("rotate_item"):
			_ghost_rot += PI / 4.0
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pack_up") and home_at(_player.global_position, true) != "":
		var n := _placed_root(_aim(4.0).get("collider"))
		if n:
			pack_up(n)
			get_viewport().set_input_as_handled()
