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
## Paper and other flat things: once you come near (so the area around it is awake and
## solid), drop it onto whatever is up to half a metre under it - nothing hovers.
@export var settle := false

var _settle_wait := 0.0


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
	set_physics_process(settle)


func _physics_process(delta: float) -> void:
	_settle_wait -= delta
	if _settle_wait > 0.0:
		return
	_settle_wait = 1.0
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p == null or p.global_position.distance_to(global_position) > 30.0:
		return
	settle_now()


func settle_now() -> void:
	set_physics_process(false)
	if global_basis.y.normalized().dot(Vector3.UP) < 0.9:
		return  # pinned up on something, not lying flat
	var from := global_position + Vector3(0, 0.05, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from - Vector3(0, 0.6, 0), 1 | 4)
	var me: Object = self
	if me is CollisionObject3D:
		q.exclude = [(me as CollisionObject3D).get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		global_position.y = (hit["position"] as Vector3).y + 0.003
