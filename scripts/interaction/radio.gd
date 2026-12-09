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
	if Story.is_active("radio_sings") and String(Story.current_step("radio_sings").get("goal", "")) == "flag:radio_sang" and not Story.flags.has("radio_sang") and TimeManager.is_between(0.0, 4.0):
		SoundBank.play("swell", get_body().global_position, -4.0, 1.5)
		EventBus.show_reading.emit("The Radio Is Singing", "Every station is the same station.\n\nNot words. Not music, exactly. A chord that keeps opening, like a door down a long corridor, and under it, very faint, a voice you've only ever read:\n\n\"Hello again. I told them about you. About the town. They'd like to meet you properly. Come up the hill while the lights are low. You can come with us, or you can stay - both are brave. - R.\"")
		Story.set_flag("radio_sang")
		return
	if _station == 2 and TimeManager.is_between(0.0, 4.0):
		EventBus.notify.emit("Radio: " + NUMBERS)
		DiscoveryManager.find_secret("numbers")
	else:
		EventBus.notify.emit("Radio: " + STATIONS[_station])
