class_name Radio
extends Interactable
## An old radio. Cycle stations. Something odd plays late at night.

const STATIONS := [
	"Static... then, faintly, a polka.",
	"\"...and the weather for Fernhollow: probably fine. Back to you, Gerald.\"",
	"A man is reading a soup recipe. Very slowly. With great feeling.",
	"Soft piano. Someone hums along, slightly off-key.",
	"You switch the radio off. The quiet is nice too.",
]
const NUMBERS := "\"...seven... four... one... the lights return on the eighth night... seven... four...\"  A chill runs down your spine."

var _station := -1


func _ready() -> void:
	if display_name == "Object":
		display_name = "Radio"
	if action_text == "Use":
		action_text = "Tune"


func interact(by: Node) -> void:
	super(by)
	_station = (_station + 1) % STATIONS.size()
	SoundBank.play("static", get_body().global_position, -10.0)
	if _station == 2 and TimeManager.is_between(0.0, 4.0):
		EventBus.notify.emit("Radio: " + NUMBERS)
		DiscoveryManager.find_secret("numbers")
	else:
		EventBus.notify.emit("Radio: " + STATIONS[_station])
