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
	"many_happy_returns": {"title": "Many Happy Returns", "hint": "Everyone has a special day. Friends know when."},
	"kindred": {"title": "Kindred Spirits", "hint": "Some friendships come with a keepsake."},
	"gnome_home": {"title": "Gnome Sweet Gnome", "hint": "Someone in town is missing a gnome."},
	"rude": {"title": "Not Very Neighbourly", "hint": "Villagers do not enjoy being hit with things."},
	"last_stop": {"title": "Last Stop", "hint": "Something is jammed shut at the old farm. Maybe there's another way in."},
	"angler": {"title": "Gone Fishing", "hint": "Somebody left a fishing rod somewhere safe."},
	"fashion": {"title": "Fashion Catch", "hint": "Not everything in the lake is a fish."},
	"saddle_up": {"title": "Saddle Up", "hint": "Somebody at Hollow Farm would love to stretch her legs."},
	"deep_water": {"title": "Out Past the Jetty", "hint": "Some fish never come near the shore."},
	"chef": {"title": "Campfire Chef", "hint": "Some things taste better roasted."},
	"soaked": {"title": "Making a Splash", "hint": "Buckets can be poured. On anything. Or anyone."},
	"oops": {"title": "Oops", "hint": "Some things are more fragile than they look."},
	"talk_of_town": {"title": "Talk of the Town", "hint": "Do something people will talk about. Good or bad."},
	"welcome_in": {"title": "Come On In", "hint": "Friends open their doors. Knock."},
	"good_boy": {"title": "Good Boy", "hint": "When a dog goes missing, someone has to find him."},
	"electrician": {"title": "Let There Be Light", "hint": "When the lights go out, somebody has to flip the big switch."},
	"festival": {"title": "Lantern Night", "hint": "Join the town when the lanterns are lit."},
	"visitor": {"title": "We Meet At Last", "hint": "After the signal is sent, someone comes to the hill at night."},
	"oh_deer": {"title": "Oh Deer", "hint": "Deer are shy. Food left on the ground, and patience, might change that."},
	"forever_home": {"title": "Forever Home", "hint": "Not every animal out here has someone. Yet."},
	"fox_den": {"title": "Finders Keepers", "hint": "Things left lying around at night have a habit of wandering off."},
	"bird_perch": {"title": "Living Statue", "hint": "Stand perfectly still near the birds. Perfectly."},
	"owl": {"title": "Who Goes There?", "hint": "Somebody keeps watch over the campsite at night."},
	"frog_prince": {"title": "Prince Charming", "hint": "Some frogs are waiting for true love's kiss."},
	"white_stag": {"title": "The White Stag", "hint": "At first light, something pale walks the northern woods."},
	"zoologist": {"title": "Field Guide", "hint": "Spot every kind of animal in the valley."},
	"florist": {"title": "Pressed for Time", "hint": "Six rare flowers grow in the valley. Some only open at night."},
	"postmaster": {"title": "Wish You Were Here", "hint": "Old postcards turn up in the strangest places."},
	"sky_pebbles": {"title": "Sky Pebbles", "hint": "Five strange blue stones fell from the sky. They glow at night."},
	"wanderer": {"title": "Off the Beaten Path", "hint": "Every visit, the wilds hide a few small surprises. Find them all."},
	"fairy_ring": {"title": "Lost Time", "hint": "Never step into a ring of mushrooms at night. Everyone knows that."},
	"observatory": {"title": "Stargazer's Perch", "hint": "Past the hidden cave, the trail keeps going up."},
	"landing": {"title": "Return Address", "hint": "What answered the beacon left something behind."},
	"homeowner": {"title": "Home Sweet Home", "hint": "The corner house has been for sale for a long time. Mabel handles the paperwork."},
	"decorator": {"title": "Interior Designer", "hint": "A home isn't a home until you've moved the furniture around."},
	"jack_of_all": {"title": "Jack of All Trades", "hint": "Get good at everything: fishing, cooking, foraging and animals."},
	"dressed_up": {"title": "Looking Sharp", "hint": "Mabel sells more than bread."},
	"over_the_hills": {"title": "Over the Hills", "hint": "The road past the farm doesn't stop at the farm."},
	"salty": {"title": "Salt of the Earth", "hint": "Get to know everyone who lives by the sea."},
	"all_aboard": {"title": "Route 0", "hint": "The bus does come back. For those who already know the way."},
	"pedal_power": {"title": "Pedal Power", "hint": "Mabel has something in the back with two wheels."},
	"skipper": {"title": "Ducks and Drakes", "hint": "Flat stones, deep water, a low throw. Five times."},
	"glimmerfin": {"title": "Something Glows Below", "hint": "Fish the sea at night. Be patient."},
	"seasoned_angler": {"title": "Seasoned Angler", "hint": "Catch eight different kinds of fish."},
	"under_stars": {"title": "Under the Stars", "hint": "Nell sells something for sleeping out."},
	"sea_views": {"title": "Sea Views", "hint": "There's a cottage for sale by the sea."},
	"rainy_day": {"title": "Rainy Day Person", "hint": "Everyone goes indoors when it rains. Not everyone has to."},
	"frog_weather": {"title": "Frog Weather", "hint": "Some creatures only come out by day when the weather turns."},
	"green_thumb": {"title": "Green Thumb", "hint": "Some things take more than one night to grow."},
	"home_cooking": {"title": "Home Cooking", "hint": "A campfire is fine. A kitchen is better."},
	"postie": {"title": "Neither Rain Nor Sleet", "hint": "Otis could use a hand with the round, once the post office is open again."},
	"harvest_fair": {"title": "Best in Show", "hint": "Every seventh day, the town judges what it's grown."},
	"signal_hut": {"title": "Static on the Line", "hint": "Somebody was listening to the lights long before Juniper. Look for a mast on a hill."},
	"agnes_workshop": {"title": "Where the Kind People Live", "hint": "The lighthouse keeper's grandmother rowed somewhere at night. Somewhere the gulls couldn't get at it."},
	"beryls_garden": {"title": "Something to Be Bad At", "hint": "Gerald's gnome came from somewhere. So did Gerald's love of being bad at things."},
	"bramble_picker": {"title": "Purple Fingers", "hint": "Some bushes by the paths are worth a closer look in summer and autumn."},
	"snowman": {"title": "Frosty Company", "hint": "When the snow lies thick, there's someone waiting to be built. Bring a carrot."},
	"rope_swing": {"title": "Geronimo", "hint": "Somebody tied a rope to a branch over Whispering Lake. It'd be rude not to."},
	"mushroom_hunter": {"title": "Under the Leaves", "hint": "When the woods turn gold, look down."},
	"fetch": {"title": "Good Throw", "hint": "Some friends love nothing more than chasing whatever you throw."},
	"high_flyer": {"title": "Go Fly a Kite", "hint": "Mabel sells kites. The best wind is at the top of Lookout Hill."},
	"golden_brown": {"title": "Golden Brown", "hint": "Mabel sells marshmallows. Campfires do the rest, if you're patient - but not too patient."},
	"on_thin_ice": {"title": "On Thin Ice", "hint": "Whispering Lake looks different in winter. Get a good run up."},
}

## Collectible sets: set id -> {title, secret, items: {item id: name}}.
const COLLECTIONS := {
	"flowers": {"title": "Pressed Flowers", "secret": "florist", "items": {
		"bluebell": "Bluebell", "moonpetal": "Moonpetal", "water_lily": "Water Lily",
		"mountain_star": "Mountain Star", "poppy": "Field Poppy", "ghost_orchid": "Ghost Orchid"}},
	"postcards": {"title": "Old Postcards", "secret": "postmaster", "items": {
		"pc_dot": "From Dot, 1962", "pc_j": "To R., from J.", "pc_m": "From little M.",
		"pc_bus": "The inspector's report", "pc_sam": "From Sam, at camp", "pc_ines": "From Ines, 1979"}},
	"stones": {"title": "Strange Stones", "secret": "sky_pebbles", "items": {
		"stone_ring": "Ring Stone", "stone_perch": "Perch Stone", "stone_lake": "Lake Stone",
		"stone_den": "Den Stone", "stone_summit": "Summit Stone"}},
}

signal item_collected(set_id: String, item_id: String)

var found: Dictionary = {}      ## secret id -> true
var locations: Dictionary = {}  ## location id -> title
var collected: Dictionary = {}  ## set id -> {item id: true}


func reset() -> void:
	found.clear()
	locations.clear()
	collected.clear()


## Adds an item to its collection. Completing a set unlocks its secret.
func collect(set_id: String, item_id: String) -> void:
	if not collected.has(set_id):
		collected[set_id] = {}
	var got: Dictionary = collected[set_id]
	if got.has(item_id):
		return
	got[item_id] = true
	var spec: Dictionary = COLLECTIONS[set_id]
	var total: int = (spec["items"] as Dictionary).size()
	EventBus.notify.emit("%s: %s  (%d / %d)" % [spec["title"], spec["items"][item_id], got.size(), total])
	SoundBank.play("chime", null, -10.0, 1.25)
	item_collected.emit(set_id, item_id)
	if got.size() >= total:
		find_secret(spec["secret"])


func collected_count(set_id: String) -> int:
	return (collected.get(set_id, {}) as Dictionary).size()


func has_item(set_id: String, item_id: String) -> bool:
	return (collected.get(set_id, {}) as Dictionary).has(item_id)


## Unlocks a secret. Returns true the first time, false if already found.
func find_secret(id: String) -> bool:
	if id == "" or found.has(id):
		return false
	if not SECRETS.has(id):
		push_warning("Unknown secret id: %s" % id)
		return false
	found[id] = true
	var title: String = SECRETS[id]["title"]
	var is_set := false
	for s in COLLECTIONS:
		if COLLECTIONS[s]["secret"] == id:
			is_set = true
	if is_set:
		EventBus.achievement.emit(title, "Collection complete", "achievement")
	else:
		EventBus.achievement.emit(title, "A little secret, just for you", "secret")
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
