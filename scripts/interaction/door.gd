class_name Door
extends Interactable
## A hinged door. The parent body's origin must be at the hinge, with the door
## extending along its +X axis. It swings away from whoever opens it.
## Optional: a key (carry an item whose item_id == key_id and press E) and
## opening hours (locked outside open_hour..close_hour).

@export var locked := false
@export_multiline var locked_message := "It's locked."
@export var open_angle := 100.0
@export var key_id := ""
@export var open_hour := -1.0
@export var close_hour := -1.0
@export_multiline var closed_message := "Closed for the night."
## Optional secret unlocked when this door is opened with its key.
@export var unlock_secret := ""

var is_open := false
var _tween: Tween


func _ready() -> void:
	if display_name == "Object":
		display_name = "Door"


func is_closed_for_hours() -> bool:
	return open_hour >= 0.0 and not TimeManager.is_between(open_hour, close_hour)


func get_prompt(_by: Node) -> String:
	if locked or (is_closed_for_hours() and not is_open):
		return "Try %s" % display_name
	return ("Close %s" if is_open else "Open %s") % display_name


func interact(by: Node) -> void:
	super(by)
	var body := get_body()
	if locked:
		EventBus.notify.emit(locked_message)
		SoundBank.play("knock", body.global_position, -4.0)
		return
	if is_closed_for_hours() and not is_open:
		EventBus.notify.emit(closed_message)
		SoundBank.play("knock", body.global_position, -4.0)
		return
	set_open(not is_open, by)


func set_open(open: bool, by: Node = null) -> void:
	var body := get_body()
	is_open = open
	var target := 0.0
	if is_open:
		var side := 1.0
		if by is Node3D:
			var hinge_parent := body.get_parent() as Node3D
			var local: Vector3 = hinge_parent.to_local((by as Node3D).global_position)
			side = 1.0 if local.z > body.position.z else -1.0
		target = deg_to_rad(open_angle) * side
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(body, "rotation:y", target, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	SoundBank.play("door", body.global_position, -3.0, randf_range(0.9, 1.1))


## Controlled by a Switch: on = unlock and swing open, off = close.
func on_switch(on: bool) -> void:
	if on:
		locked = false
		set_open(true)
	else:
		set_open(false)


func accepts_item(item: Carryable) -> bool:
	return locked and key_id != "" and item.item_id == key_id


func get_item_prompt(item: Carryable) -> String:
	return "Unlock %s with %s" % [display_name, item.display_name]


func use_item(by: Node, _item: Carryable) -> void:
	locked = false
	SoundBank.play("click", get_body().global_position, 2.0, 0.7)
	EventBus.notify.emit("The key turns with a satisfying clunk.")
	if unlock_secret != "":
		DiscoveryManager.find_secret(unlock_secret)
	set_open(true, by)
