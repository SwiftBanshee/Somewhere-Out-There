extends RigidBody3D
## A garden gnome that relocates itself when nobody is looking.

@export var spots_path: NodePath
@export var check_interval := 12.0
@export var move_chance := 0.3

@onready var carry: Carryable = $Carryable
@onready var notifier: VisibleOnScreenNotifier3D = $VisibleOnScreenNotifier3D

var _timer := 0.0
var _seen := false


func _ready() -> void:
	carry.picked_up.connect(_on_picked_up)
	notifier.screen_entered.connect(func() -> void: _seen = true)


func _on_picked_up(_by: Node) -> void:
	if DiscoveryManager.find_secret("gnome_caught"):
		EventBus.notify.emit("You've caught the gnome. It looks... smug.")


func _physics_process(delta: float) -> void:
	_timer += delta
	if _timer < check_interval:
		return
	_timer = 0.0
	if not _seen or carry.is_carried() or notifier.is_on_screen() or randf() > move_chance:
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or player.global_position.distance_to(global_position) < 14.0:
		return
	var spots := get_node_or_null(spots_path)
	if spots == null or spots.get_child_count() == 0:
		return
	var spot := spots.get_child(randi() % spots.get_child_count()) as Node3D
	if spot.global_position.distance_to(player.global_position) < 14.0:
		return
	global_position = spot.global_position + Vector3(0, 0.3, 0)
	rotation = Vector3(0, randf() * TAU, 0)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_seen = false
