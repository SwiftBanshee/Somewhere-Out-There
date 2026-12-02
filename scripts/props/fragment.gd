extends RigidBody3D
## The Strange Fragment: a warm, humming piece of metal found in the cave.
## It belongs somewhere. (See standing_stones.gd.)

@onready var carry: Carryable = $Carryable
@onready var hum: AudioStreamPlayer3D = $Hum


func _ready() -> void:
	hum.stream = SoundBank.get_stream("hum")
	hum.play()
	carry.picked_up.connect(func(_by: Node) -> void:
		if DiscoveryManager.find_secret("fragment"):
			EventBus.notify.emit("It's warm, and it hums - louder when you face Lookout Hill."))
