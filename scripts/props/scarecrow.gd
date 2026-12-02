extends StaticBody3D
## The farm scarecrow. Throw things at him. He'll wobble. Eventually he forgives.

const LINES := [
	"The scarecrow wobbles. It looks mildly offended.",
	"Bonk. A crow somewhere laughs.",
	"The scarecrow spins. Its button eyes seem sadder now.",
	"Thwack! Straw goes everywhere.",
]

@onready var pivot: Node3D = $Pivot
@onready var hit_area: Area3D = $HitArea

var hits := 0
var _tween: Tween


func _ready() -> void:
	hit_area.body_entered.connect(_on_hit)


func _on_hit(body: Node3D) -> void:
	if not body is RigidBody3D:
		return
	var rb := body as RigidBody3D
	if rb.linear_velocity.length() < 3.5:
		return
	hits += 1
	SoundBank.play("thud", global_position, 0.0, 0.8)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(pivot, "rotation:z", 0.35, 0.1)
	_tween.tween_property(pivot, "rotation:z", -0.25, 0.2)
	_tween.tween_property(pivot, "rotation:z", 0.1, 0.2)
	_tween.tween_property(pivot, "rotation:z", 0.0, 0.2)
	if hits == 5:
		EventBus.notify.emit("The scarecrow sighs a straw-filled sigh. You are forgiven. This time.")
		DiscoveryManager.find_secret("scarecrow")
	elif hits < 5:
		EventBus.notify.emit(LINES[(hits - 1) % LINES.size()])
