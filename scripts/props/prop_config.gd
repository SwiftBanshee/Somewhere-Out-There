extends Node3D
## Small helper placed on the ROOT of reusable prop scenes (notes, signs,
## benches...) so each copy in the world can have its own text/settings
## without editing the inner nodes. Fill in the fields in the Inspector.

@export var title := ""
@export_multiline var text := ""
@export var label_text := ""
@export var secret_id := ""
@export var patience_secret := ""
@export_multiline var patience_message := ""


func _ready() -> void:
	for c in get_children():
		if c is Readable:
			if title != "":
				c.title = title
			if text != "":
				c.text = text
			if secret_id != "":
				c.secret_id = secret_id
		elif c is Seat and patience_secret != "":
			c.patience_secret = patience_secret
			c.patience_message = patience_message
		elif c is Label3D and label_text != "":
			c.text = label_text
