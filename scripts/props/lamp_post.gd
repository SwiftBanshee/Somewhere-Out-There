extends StaticBody3D
## Street lamp that switches on automatically in the evening.

const BULB_ON := preload("res://assets/materials/bulb_on.tres")
const BULB_OFF := preload("res://assets/materials/bulb_off.tres")

@onready var light: OmniLight3D = $Light
@onready var bulb: MeshInstance3D = $Bulb


func _ready() -> void:
	TimeManager.lights_changed.connect(_set_on)
	EventBus.lamps_flicker.connect(_flicker)
	EventBus.power_changed.connect(func(_on: bool) -> void: _set_on(TimeManager.should_lights_be_on()))
	_set_on(TimeManager.should_lights_be_on())


func _set_on(on: bool) -> void:
	on = on and EventBus.power_on
	light.visible = on
	bulb.material_override = BULB_ON if on else BULB_OFF


func _flicker() -> void:
	for i in 10:
		_set_on(i % 2 == 1)
		await get_tree().create_timer(randf_range(0.05, 0.25)).timeout
		if not is_inside_tree():
			return
	_set_on(TimeManager.should_lights_be_on())
