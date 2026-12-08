class_name Bed
extends Interactable
## Sleep to skip the night (or take a short nap during the day).

func _ready() -> void:
	add_to_group("bed")
	if action_text == "Use":
		action_text = "Sleep in"
	if display_name == "Object":
		display_name = "Bed"


func get_prompt(_by: Node) -> String:
	if TimeManager.is_between(19.0, 6.0):
		return "Sleep until morning"
	return "Take a nap"


func interact(by: Node) -> void:
	super(by)
	var night := TimeManager.is_between(19.0, 6.0)
	EventBus.fade_transition.emit(func() -> void:
		if night:
			TimeManager.skip_to_hour(7.0)
			Progress.rested_day = TimeManager.day
		else:
			TimeManager.advance(120.0)
		if SaveGame.save_game():
			EventBus.notify.emit("Game saved.")
	)
	if night:
		EventBus.notify.emit("You wake up to birdsong. Day %d. Well rested: a spring in your step until evening." % (TimeManager.day + 1))
		DiscoveryManager.find_secret("sleepy")
	else:
		EventBus.notify.emit("You stare at the ceiling for two hours. Very restful, in its way.")
