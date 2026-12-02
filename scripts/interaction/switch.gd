class_name Switch
extends Interactable
## A lever, valve or button that controls OTHER things.
## Each node listed in `targets` gets `on_switch(is_on)` called on it.
## Already understood by: Door (unlocks/opens), Fountain (water jet),
## and anything else you give an on_switch(on: bool) function.

@export var targets: Array[NodePath] = []
@export var start_on := false
## Part that moves when switched (a lever handle, a valve wheel).
@export var handle_path: NodePath
@export var handle_on_rotation := Vector3(0, 0, -50)
## Once switched on, it stays on (e.g. a rusty lever).
@export var one_way := false
@export_multiline var on_message := ""
@export_multiline var off_message := ""

var is_on := false
var _handle_off_rot := Vector3.ZERO


func _ready() -> void:
	if action_text == "Use":
		action_text = "Pull"
	var h := get_node_or_null(handle_path) as Node3D
	if h:
		_handle_off_rot = h.rotation
	is_on = start_on
	if is_on:
		_apply(true)


func can_interact(by: Node) -> bool:
	return enabled and not (one_way and is_on)


func get_prompt(_by: Node) -> String:
	return "%s %s" % [action_text, display_name]


func interact(by: Node) -> void:
	super(by)
	is_on = not is_on
	_apply(false)
	var msg := on_message if is_on else off_message
	if msg != "":
		EventBus.notify.emit(msg)


func _apply(instant: bool) -> void:
	var h := get_node_or_null(handle_path) as Node3D
	if h:
		var rot := _handle_off_rot + (handle_on_rotation * (PI / 180.0) if is_on else Vector3.ZERO)
		if instant:
			h.rotation = rot
		else:
			create_tween().tween_property(h, "rotation", rot, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not instant:
		SoundBank.play("door", get_body().global_position, -4.0, 0.7)
	for path in targets:
		var t := get_node_or_null(path)
		if t and t.has_method("on_switch"):
			t.on_switch(is_on)
