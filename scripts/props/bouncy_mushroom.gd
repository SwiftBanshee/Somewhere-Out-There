extends StaticBody3D
## A giant springy mushroom. Jump on it.

@export var bounce_speed := 15.0

@onready var cap: Node3D = $Cap
@onready var bounce_area: Area3D = $BounceArea

var _tween: Tween


func _ready() -> void:
	bounce_area.body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		var p := body as Player
		if p.velocity.y > 1.0:
			return
		p.launch(Vector3(0, bounce_speed, 0))
		DiscoveryManager.find_secret("boing")
	elif body is RigidBody3D:
		var rb := body as RigidBody3D
		rb.linear_velocity.y = bounce_speed * 0.8
	else:
		return
	SoundBank.play("boing", global_position, 0.0, randf_range(0.9, 1.15))
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(cap, "scale", Vector3(1.25, 0.6, 1.25), 0.07)
	_tween.tween_property(cap, "scale", Vector3(0.9, 1.15, 0.9), 0.12)
	_tween.tween_property(cap, "scale", Vector3.ONE, 0.2)
