class_name Openable
extends Interactable
## Something that opens and closes: a chest lid, a drawer, a cupboard door.
## Put it on the MOVING part (ideally an AnimatableBody3D so its collision
## moves too). "Open" = its closed position/rotation plus the offsets below.
##
## Storing things inside: add RigidBody3D items as children of the container
## and tick "Freeze" on them. They stay put (and move with drawers) until
## the player picks them up.

@export var open_rotation_degrees := Vector3(-100, 0, 0)  ## e.g. lid hinge
@export var open_offset := Vector3.ZERO                    ## e.g. drawer slides (0, 0, 0.4)
@export var duration := 0.45
@export var open_sound := "door"
@export var start_open := false

var is_open := false
var _closed_pos := Vector3.ZERO
var _closed_rot := Vector3.ZERO
var _tween: Tween


func _ready() -> void:
	if action_text == "Use":
		action_text = "Open"
	var part := get_body()
	_closed_pos = part.position
	_closed_rot = part.rotation
	if start_open:
		_set_open(true, true)


func get_prompt(_by: Node) -> String:
	return ("Close %s" if is_open else "Open %s") % display_name


func interact(by: Node) -> void:
	super(by)
	_set_open(not is_open, false)


func _set_open(open: bool, instant: bool) -> void:
	is_open = open
	var part := get_body()
	var pos := _closed_pos + (open_offset if open else Vector3.ZERO)
	var rot := _closed_rot + (open_rotation_degrees * (PI / 180.0) if open else Vector3.ZERO)
	if instant:
		part.position = pos
		part.rotation = rot
		return
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true).set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(part, "position", pos, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(part, "rotation", rot, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if open_sound != "":
		SoundBank.play(open_sound, part.global_position, -6.0, randf_range(1.1, 1.4))
