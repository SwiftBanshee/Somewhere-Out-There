extends Node3D
## Put on the ROOT of a lever/valve scene so each copy in the world can
## control different things. Fill in the Inspector; settings are passed to
## the inner Switch node when the game starts.
## Target paths are relative to THIS node (e.g. "../Fountain").

@export var targets: Array[NodePath] = []
@export var display_name := ""
@export var one_way := false
@export_multiline var on_message := ""
@export_multiline var off_message := ""


func _ready() -> void:
	var sw := get_node_or_null("Switch") as Switch
	if sw == null:
		return
	var fixed: Array[NodePath] = []
	for p in targets:
		fixed.append(NodePath("../" + str(p)))
	if not fixed.is_empty():
		sw.targets = fixed
	if display_name != "":
		sw.display_name = display_name
	if on_message != "":
		sw.on_message = on_message
	if off_message != "":
		sw.off_message = off_message
	sw.one_way = one_way or sw.one_way
	if sw.is_on:
		sw._apply(true)  # push the starting state to the (new) targets
