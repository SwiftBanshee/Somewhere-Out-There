class_name Carryable
extends Interactable
## Lets the player pick up, carry, drop and throw a RigidBody3D.
## Add as a child of a RigidBody3D.

signal picked_up(by: Node)
signal dropped(by: Node)

@export var hold_distance := 1.3
@export var throwable := true
@export var floats := true  ## Does it bob on water?
@export var max_lift_mass := 40.0
@export var impact_sound := "thud"
## Identifies what kind of item this is, for using it on other things
## ("key_for_sale", "bucket", "firewood"...). Empty = not usable on anything.
@export var item_id := ""
## Too heavy to lift? Then it can be dragged along the ground instead.
@export var draggable := true
## Shown as "[F] ..." when the held object's script has an on_use(player) function.
@export var use_hint := "Use"

var carrier: Node = null
var _last_impact := 0.0


func _ready() -> void:
	if action_text == "Use":
		action_text = "Pick up"
	var b := get_body() as RigidBody3D
	if b:
		b.add_to_group("items")  # animals look through these for food (and loot)
		b.contact_monitor = true
		b.max_contacts_reported = 3
		b.body_entered.connect(_on_body_entered)


func get_rigid_body() -> RigidBody3D:
	return get_parent() as RigidBody3D


func can_interact(by: Node) -> bool:
	return enabled and carrier == null


func get_prompt(by: Node) -> String:
	var b := get_rigid_body()
	if b and b.mass > max_lift_mass:
		return ("Drag %s" % display_name) if draggable else ("%s is too heavy to move" % display_name)
	return super(by)


func interact(by: Node) -> void:
	var b := get_rigid_body()
	if b == null:
		return
	if b.mass > max_lift_mass:
		if draggable and by is Player:
			(by as Player).interactor.start_drag(self)
		return
	super(by)
	if by is Player:
		(by as Player).interactor.pick_up(self)


func is_carried() -> bool:
	return carrier != null


## Turns this item into another kind (e.g. empty bucket -> bucket of water).
## A child node named after the new item_id (e.g. "Water") is shown if present.
func become(new_item_id: String, new_name: String, show_child := "", hide_child := "") -> void:
	item_id = new_item_id
	display_name = new_name
	var b := get_body()
	if show_child != "" and b.has_node(show_child):
		(b.get_node(show_child) as Node3D).visible = true
	if hide_child != "" and b.has_node(hide_child):
		(b.get_node(hide_child) as Node3D).visible = false


## Recolours every mesh of the item (e.g. an apple turning brown when baked).
func tint(col: Color) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.8
	for c in get_body().get_children():
		if c is MeshInstance3D and c.visible:
			(c as MeshInstance3D).material_override = m
			break


## Removes the item from the world (eaten, burned, used up...).
func consume() -> void:
	if carrier is Player:
		(carrier as Player).interactor.drop()
	get_body().queue_free()


func _on_body_entered(_other: Node) -> void:
	var b := get_rigid_body()
	var speed := b.linear_velocity.length()
	var now := Time.get_ticks_msec() / 1000.0
	if speed > 3.5 and now - _last_impact > 0.15:
		_last_impact = now
		EventBus.physics_impact.emit(b.global_position, speed, b)
		if impact_sound != "":
			SoundBank.play(impact_sound, b.global_position, linear_to_db(clampf(speed / 12.0, 0.15, 1.0)), randf_range(0.85, 1.15) * clampf(4.0 / sqrt(b.mass), 0.6, 1.6))
