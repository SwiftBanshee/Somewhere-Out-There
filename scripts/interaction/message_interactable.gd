class_name MessageInteractable
extends Interactable
## Shows a short message (and optionally plays a sound) when used.
## Great for flavour: talking to scarecrows, poking things, petting animals.

@export var messages: PackedStringArray = []
@export var random_order := false
@export var sound := ""

var _index := 0


func interact(by: Node) -> void:
	super(by)
	if messages.is_empty():
		return
	var msg := messages[randi() % messages.size()] if random_order else messages[_index % messages.size()]
	_index += 1
	EventBus.notify.emit(msg)
	if sound != "":
		SoundBank.play(sound, get_body().global_position, 0.0, randf_range(0.9, 1.1))
