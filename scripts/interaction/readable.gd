class_name Readable
extends Interactable
## Notes, signs, letters and books. Opens the reading panel.

@export var title := "Note"
@export_multiline var text := ""


func _ready() -> void:
	if action_text == "Use":
		action_text = "Read"
	if display_name == "Object":
		display_name = "Note"


func interact(by: Node) -> void:
	super(by)
	EventBus.show_reading.emit(title, text)
	SoundBank.play("paper", null, -6.0)
