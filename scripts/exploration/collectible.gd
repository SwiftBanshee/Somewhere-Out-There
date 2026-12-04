class_name Collectible
extends Interactable
## Something for your collection: a rare flower, an old postcard, a strange
## stone. Pressing E adds it to DiscoveryManager.collected and removes it from
## the world. Lives on a small StaticBody3D built by Exploration.

@export var set_id := "flowers"
@export var item_id := ""
## Postcards: shown in the reading panel when picked up.
@export var reading_title := ""
@export_multiline var reading_text := ""
## Only there at night (the moonpetal).
@export var night_only := false
## Glows at night (strange stones; brighter once the beacon is lit).
@export var night_glow := false

var _mat: StandardMaterial3D
var _time := 0.0


func _ready() -> void:
	add_to_group("collectibles")
	if action_text == "Use":
		action_text = {"flowers": "Pick the", "postcards": "Take the", "stones": "Pick up the"}.get(set_id, "Take the")
	var mesh := get_body().get_node_or_null("Mesh") as MeshInstance3D
	if mesh:
		_mat = mesh.material_override as StandardMaterial3D


func can_interact(by: Node) -> bool:
	return super(by) and get_body().visible


func interact(by: Node) -> void:
	super(by)
	if reading_text != "":
		EventBus.show_reading.emit(reading_title, reading_text)
		SoundBank.play("paper", null, -6.0)
	DiscoveryManager.collect(set_id, item_id)
	Progress.add_xp("foraging", 2)
	get_body().queue_free()


func _process(delta: float) -> void:
	_time += delta
	var body := get_body()
	if night_only:
		var show := TimeManager.is_between(20.0, 5.5)
		if body.visible != show:
			body.visible = show
			(body as CollisionObject3D).collision_layer = 8 if show else 0
	if _mat:
		var night := TimeManager.is_night()
		var target := 0.25 + 0.15 * sin(_time * 2.0)
		if night_glow:
			target = (2.2 if DiscoveryManager.has_secret("beacon") else 0.9) * (0.8 + 0.2 * sin(_time * 1.5)) if night else 0.05
		elif night:
			target *= 2.0
		_mat.emission_energy_multiplier = target
