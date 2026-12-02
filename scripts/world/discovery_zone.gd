class_name DiscoveryZone
extends Area3D
## Trigger area: when the player walks in, it can reveal a location title,
## unlock a secret and/or show a message. Fires once per game.

@export var location_id := ""
@export var title := ""
@export var subtitle := ""
@export var secret_id := ""
@export_multiline var message := ""

var _done := false


func _ready() -> void:
	collision_layer = 16
	collision_mask = 2
	monitorable = false
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if _done or not body.is_in_group("player"):
		return
	_done = true
	if location_id != "":
		DiscoveryManager.discover_location(location_id, title, subtitle)
	if message != "":
		EventBus.notify.emit(message)
	if secret_id != "":
		DiscoveryManager.find_secret(secret_id)
