class_name AnimalInteract
extends Interactable
## What pressing E on an animal does: pet it, feed it from your hand (while
## carrying food it likes), adopt it, tell your pet to stay or come along...
## and a few sillier things for particular species. Added automatically by Animal.

const PET_LINES := {
	"rabbit": ["The rabbit's nose twitches approvingly.", "The rabbit tolerates you. High praise, from a rabbit.", "Soft. Very soft."],
	"duck": ["Quack.", "The duck quacks back. You've made a friend. Possibly.", "QUACK. (The duck is done talking to you.)"],
	"deer": ["The deer lets you stroke its neck. Its coat is warm and coarse.", "The deer leans into your hand, just slightly."],
	"fox": ["The fox lets you scratch behind one ear. Then it pretends that didn't happen.", "The fox sniffs your pockets for fish."],
	"cat": ["Purrrrrrrr.", "The cat headbutts your hand, then flops over. It's a trap. You know it's a trap.", "The cat accepts exactly three strokes. Then it leaves."],
	"dog": ["The dog's whole back end wags.", "Good dog. The best dog. Possibly the best dog ever.", "The dog offers you a paw. You shake it, solemnly."],
	"bird": ["The bird regards you with one beady eye."],
	"squirrel": ["The squirrel checks your hands for apples. No apples. It is visibly disappointed.", "The squirrel lets you touch its tail exactly once.", "The squirrel chatters at you. You're fairly sure it's swearing."],
}

## Set while the owl is showing off.
var spin_time := 0.0
var _kisses := 0
var _quacks := 0


func _ready() -> void:
	var a := animal()
	display_name = a.display_name()


func animal() -> Animal:
	return get_parent() as Animal


func can_interact(_by: Node) -> bool:
	var a := animal()
	return enabled and not a.is_hidden() and a.species != "stag"


func get_prompt(_by: Node) -> String:
	var a := animal()
	var n := a.the_name()
	if a.is_pet:
		return ("Tell %s to stay" % n) if a.pet_following else ("Call %s along" % n)
	if a.is_friend and a.adoptable:
		return "Adopt %s" % n
	match a.species:
		"owl":
			return "Look at the Owl"
		"frog":
			return "Kiss the Frog"
		"duck":
			return "Quack at the Duck"
	if a.is_asleep():
		return "Pet the sleeping %s" % a.display_name() if a.animal_name == "" else "Pet sleeping %s" % n
	return "Pet %s" % n


func interact(by: Node) -> void:
	super(by)
	var a := animal()
	if a.is_pet:
		a.toggle_follow()
		return
	if a.is_friend and a.adoptable:
		a.adopt()
		return
	match a.species:
		"owl":
			spin_time = 1.6
			SoundBank.play("hoot", a.global_position, -4.0, 0.95)
			DiscoveryManager.find_secret("owl")
			EventBus.notify.emit("The owl turns its head all the way round. Then back. Then it stares at you as if YOU did something weird.")
			return
		"frog":
			_kisses += 1
			SoundBank.play("ribbit", a.global_position, -4.0)
			DiscoveryManager.find_secret("frog_prince")
			var lines := ["You kiss the frog. Nothing happens. The frog looks as disappointed as you are.",
				"Still a frog.", "The frog would like you to stop now.", "Definitely still a frog. Some stories are just stories."]
			EventBus.notify.emit(lines[mini(_kisses - 1, lines.size() - 1)])
			return
		"duck":
			_quacks += 1
			SoundBank.play("quack", a.global_position, -4.0, randf_range(0.95, 1.1))
			var dl: Array = PET_LINES["duck"]
			EventBus.notify.emit(dl[mini(_quacks - 1, dl.size() - 1)])
			return
	if a.is_asleep():
		EventBus.notify.emit("%s is fast asleep. You give it the gentlest pat." % a.the_name().capitalize())
		if a.species == "cat":
			SoundBank.play("purr", a.global_position, -6.0)
		return
	var lines2: Array = PET_LINES.get(a.species, ["It lets you pet it."])
	var line: String = lines2[randi() % lines2.size()]
	if a.animal_name != "":
		line = line.replace("The cat", a.animal_name).replace("The dog", a.animal_name).replace("the cat", a.animal_name).replace("the dog", a.animal_name)
	if a.owner_note != "" and a.trust > 0.5 and randf() < 0.5:
		line = a.owner_note
	EventBus.notify.emit(line)
	SoundBank.play("purr" if a.species == "cat" else a.call("_voice"), a.global_position, -8.0)
	if a.species == "rabbit":
		DiscoveryManager.find_secret("rabbit")
	a.add_trust(0.05)


func accepts_item(item: Carryable) -> bool:
	var a := animal()
	return enabled and not a.is_hidden() and not a.is_asleep() and a.likes(item.item_id)


func get_item_prompt(item: Carryable) -> String:
	return "Offer the %s to %s" % [item.display_name, animal().the_name()]


func use_item(_by: Node, item: Carryable) -> void:
	var a := animal()
	var need := float(a.spec["hand_trust"])
	if need > 1.0:
		EventBus.notify.emit("%s won't take food from a hand. Try putting it down nearby and stepping back." % a.the_name().capitalize())
		return
	if a.trust + 0.001 < need and not a.is_friend:
		EventBus.notify.emit("%s sniffs the %s... then skitters back. Too close for comfort. Maybe leave it on the ground and step away?" % [a.the_name().capitalize(), item.display_name.to_lower()])
		a.add_trust(-0.03)
		a.call("_start_flee", (a.global_position - (get_viewport().get_camera_3d().global_position if get_viewport().get_camera_3d() else a.global_position + Vector3.FORWARD)))
		return
	var fav: bool = item.item_id == a.spec["fav"]
	item.consume()
	SoundBank.play("munch", a.global_position, -6.0)
	EventBus.notify.emit(a.call("_eat_line", true))
	if a.species == "deer":
		DiscoveryManager.find_secret("oh_deer")
	a.add_trust(0.6 if fav else 0.45)
