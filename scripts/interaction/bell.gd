class_name Bell
extends Interactable
## The town bell. Ring it. But maybe not thirteen times.

@export var bell_mesh: NodePath = ^"../BellPivot"

var rings := 0
var _tween: Tween


func _ready() -> void:
	if display_name == "Object":
		display_name = "Town Bell"
	if action_text == "Use":
		action_text = "Ring"


func interact(by: Node) -> void:
	super(by)
	rings += 1
	var pivot := get_node_or_null(bell_mesh) as Node3D
	if pivot:
		if _tween:
			_tween.kill()
		_tween = create_tween()
		_tween.tween_property(pivot, "rotation:z", 0.5, 0.15)
		_tween.tween_property(pivot, "rotation:z", -0.35, 0.3)
		_tween.tween_property(pivot, "rotation:z", 0.15, 0.3)
		_tween.tween_property(pivot, "rotation:z", 0.0, 0.3)
	SoundBank.play("bell", get_body().global_position, 0.0, 0.85 if rings == 13 else 1.0)
	if rings == 13:
		EventBus.notify.emit("The thirteenth toll echoes for far too long. Somewhere, a dog stops barking.")
		EventBus.lamps_flicker.emit()
		DiscoveryManager.find_secret("bell_13")
		EventBus.player_deed.emit("bell13", {}, get_body().global_position)
	elif rings == 7:
		EventBus.notify.emit("DONG. A window slams shut somewhere nearby.")
	elif rings % 4 == 1:
		EventBus.notify.emit("DONG.")
