extends RigidBody3D
## The Project Lantern survey logbook from the Signal Hut. Carry it, press F to read.

const TEXT := "VALLEY DISTRICT COUNCIL - SURVEY POST 7 - PROJECT LANTERN\n\n3 Oct 1977. Lights over the hill again. Eleven. Counted twice. Recorded on the reel.\n\n9 Oct. Mr Harrow at the farm says his grandmother saw them in 1958 and 'they're polite'. Noted.\n\n14 Oct. HQ wants the anomaly 'resolved'. Their suggestion: if nobody lives here, nobody sees anything. Recommend 'managed decline'. Close the school first.\n\n15 Oct. I said no. They said it wasn't a question.\n\n21 Oct. Report filed. My name is on it. I'm sorry, Fernhollow.\n\n- T. Vale, junior surveyor"


func on_use(_player: Node) -> void:
	EventBus.show_reading.emit("Survey Logbook", TEXT)
	SoundBank.play("paper", null, -6.0)
