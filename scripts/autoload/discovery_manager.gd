extends Node
## Tracks secrets and discovered places (autoload "DiscoveryManager").
##
## To add a new secret: add an entry to SECRETS, then call
## DiscoveryManager.find_secret("your_id") from anywhere (or set the
## `secret_id` field on any Interactable / DiscoveryZone in the editor).

signal secret_found(id: String)
signal location_discovered(id: String)

const SECRETS := {
	"one_way_ticket": {"title": "One Way Ticket", "hint": "Where did you arrive, and how?"},
	"duck_home": {"title": "A Duck's Dream", "hint": "Some ducks belong in fountains."},
	"gnome_caught": {"title": "Gotcha!", "hint": "Something in a garden won't stay put."},
	"stones_listen": {"title": "They Were Listening", "hint": "Visit the stones while the world sleeps."},
	"bell_13": {"title": "Unlucky Number", "hint": "Some bells shouldn't be rung that many times."},
	"scarecrow": {"title": "Scarecrow's Forgiveness", "hint": "Hit him with your best shot. Several times."},
	"wishing_well": {"title": "Wishing Well", "hint": "Wells accept offerings."},
	"well_diver": {"title": "Bad Idea", "hint": "Wells are for buckets, not people."},
	"boing": {"title": "Boing", "hint": "Some mushrooms are very springy."},
	"patience": {"title": "Patience", "hint": "Sit by the lake for a long while."},
	"edge": {"title": "Edge of the Map", "hint": "Walk until you can't."},
	"numbers": {"title": "Numbers Station", "hint": "Late-night radio is strange out here."},
	"rabbit": {"title": "Gentle Soul", "hint": "Approach the wildlife slowly. Don't run."},
	"lights": {"title": "Somewhere Out There", "hint": "Watch the night sky. Really watch it."},
	"summit": {"title": "Top of the World", "hint": "Climb the highest hill and read what's left there."},
	"letter": {"title": "Return to Sender", "hint": "Somebody never collected their mail."},
	"bonfire": {"title": "Fuel for the Fire", "hint": "Campfires like firewood."},
	"sleepy": {"title": "Sweet Dreams", "hint": "Sleep through a night."},
	"corner_house": {"title": "Viewing Arranged", "hint": "The corner house is for sale. Somebody must have a key."},
	"fire_safety": {"title": "Fire Safety", "hint": "Water beats fire."},
	"hidden_cave": {"title": "It Is Not There", "hint": "The notice board warns about a trail that doesn't exist."},
	"fragment": {"title": "Not From Around Here", "hint": "Something in the dark is warm to the touch."},
	"beacon": {"title": "Signal Sent", "hint": "Some things belong in stone, when the stones are awake."},
	"local": {"title": "Practically a Local", "hint": "Introduce yourself to everyone in Fernhollow."},
	"generous": {"title": "Thoughtful", "hint": "Villagers appreciate a little gift."},
	"gnome_home": {"title": "Gnome Sweet Gnome", "hint": "Someone in town is missing a gnome."},
	"rude": {"title": "Not Very Neighbourly", "hint": "Villagers do not enjoy being hit with things."},
	"last_stop": {"title": "Last Stop", "hint": "Something is jammed shut at the old farm. Maybe there's another way in."},
	"angler": {"title": "Gone Fishing", "hint": "Somebody left a fishing rod somewhere safe."},
	"fashion": {"title": "Fashion Catch", "hint": "Not everything in the lake is a fish."},
	"chef": {"title": "Campfire Chef", "hint": "Some things taste better roasted."},
	"soaked": {"title": "Making a Splash", "hint": "Buckets can be poured. On anything. Or anyone."},
	"oops": {"title": "Oops", "hint": "Some things are more fragile than they look."},
	"talk_of_town": {"title": "Talk of the Town", "hint": "Do something people will talk about. Good or bad."},
	"welcome_in": {"title": "Come On In", "hint": "Friends open their doors. Knock."},
	"good_boy": {"title": "Good Boy", "hint": "When a dog goes missing, someone has to find him."},
	"electrician": {"title": "Let There Be Light", "hint": "When the lights go out, somebody has to flip the big switch."},
	"festival": {"title": "Lantern Night", "hint": "Join the town when the lanterns are lit."},
	"visitor": {"title": "We Meet At Last", "hint": "After the signal is sent, someone comes to the hill at night."},
}

var found: Dictionary = {}      ## secret id -> true
var locations: Dictionary = {}  ## location id -> title


func reset() -> void:
	found.clear()
	locations.clear()


## Unlocks a secret. Returns true the first time, false if already found.
func find_secret(id: String) -> bool:
	if id == "" or found.has(id):
		return false
	if not SECRETS.has(id):
		push_warning("Unknown secret id: %s" % id)
		return false
	found[id] = true
	var title: String = SECRETS[id]["title"]
	EventBus.notify.emit("Secret found: %s   (%d / %d)" % [title, found.size(), SECRETS.size()])
	SoundBank.play("chime", null, -4.0)
	secret_found.emit(id)
	return true


func has_secret(id: String) -> bool:
	return found.has(id)


func discover_location(id: String, title: String, subtitle := "") -> void:
	if id == "" or locations.has(id):
		return
	locations[id] = title
	EventBus.big_title.emit(title, subtitle)
	location_discovered.emit(id)


func secret_count() -> int:
	return found.size()


func secret_total() -> int:
	return SECRETS.size()
