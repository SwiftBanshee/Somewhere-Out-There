class_name LightSwitch
extends Interactable
## Toggles a light (and an optional glowing bulb mesh) on and off.

const BULB_ON := preload("res://assets/materials/bulb_on.tres")
const BULB_OFF := preload("res://assets/materials/bulb_off.tres")

@export var light_node: NodePath = ^"../Light"
@export var bulb_node: NodePath = ^"../Bulb"
@export var start_on := false

var is_on := false


func _ready() -> void:
	if display_name == "Object":
		display_name = "Lamp"
	is_on = start_on
	_apply()


func get_prompt(_by: Node) -> String:
	return ("Turn off %s" if is_on else "Turn on %s") % display_name


func interact(by: Node) -> void:
	super(by)
	is_on = not is_on
	_apply()
	SoundBank.play("click", get_body().global_position)


func _apply() -> void:
	var light := get_node_or_null(light_node) as Light3D
	if light:
		light.visible = is_on
	var bulb := get_node_or_null(bulb_node) as GeometryInstance3D
	if bulb:
		bulb.material_override = BULB_ON if is_on else BULB_OFF
