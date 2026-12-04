class_name Seat
extends Interactable
## Something the player can sit on. The seat faces the body's +Z direction.

## Where the sitter's hips go, in the body's local space.
@export var sit_offset := Vector3(0, 0.5, 0)
## Optional secret granted after sitting for `patience_minutes` game minutes.
@export var patience_secret := ""
@export var patience_minutes := 60.0
@export_multiline var patience_message := ""

var occupant: Node = null
var _sat_at := 0.0
var _patience_done := false


func _ready() -> void:
	if action_text == "Use":
		action_text = "Sit on"


func can_interact(_by: Node) -> bool:
	return enabled and occupant == null


func interact(by: Node) -> void:
	super(by)
	if by.has_method("sit"):
		by.sit(self)
		if by is Player and Weather.is_raining():
			var q := PhysicsRayQueryParameters3D.create(get_body().global_position + Vector3(0, 1.5, 0), get_body().global_position + Vector3(0, 12, 0), 1)
			if (by as Player).get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				EventBus.notify.emit("You sit in the rain. It's surprisingly peaceful. Everyone else has gone in.")
				DiscoveryManager.find_secret("rainy_day")


func get_sit_transform() -> Transform3D:
	var b := get_body()
	return Transform3D(b.global_basis.orthonormalized(), b.global_transform * sit_offset)


func on_sat(by: Node) -> void:
	occupant = by
	_sat_at = TimeManager.total_minutes()


func on_stood(_by: Node) -> void:
	occupant = null


func _process(_delta: float) -> void:
	if occupant == null or patience_secret == "" or _patience_done:
		return
	if TimeManager.total_minutes() - _sat_at >= patience_minutes:
		_patience_done = true
		if patience_message != "":
			EventBus.notify.emit(patience_message)
		DiscoveryManager.find_secret(patience_secret)
