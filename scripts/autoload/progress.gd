extends Node
## Everything you own and how good you've got at things (autoload "Progress"):
## coins, the bag, skills, homes, furniture, and your outfit.
## SaveGame stores all of it with to_dict() / from_dict().
##
## TO ADD A SHOP ITEM: add it to ITEMS (things you can carry and bag), FURNITURE,
## HATS or JACKETS. Mabel's shop lists whatever is in these tables.

signal changed  ## coins, bag, furniture or outfit changed (UI refreshes)

## Carryable items: which scene makes one, how to turn a fresh one into it
## (baked apples are apples that `become` baked), what Mabel pays for it,
## and what she sells it for (0 = not for sale).
const ITEMS := {
	"apple": {"scene": "res://scenes/props/apple.tscn", "sell": 2, "buy": 2},
	"baked_apple": {"scene": "res://scenes/props/apple.tscn", "name": "Baked Apple", "tint": Color(0.55, 0.25, 0.12), "sell": 5, "cooked": true},
	"carrot": {"scene": "res://scenes/props/carrot.tscn", "sell": 2, "buy": 2},
	"bread": {"scene": "res://scenes/props/bread.tscn", "sell": 2, "buy": 3},
	"fish": {"scene": "res://scenes/props/fish.tscn", "sell": 6},
	"cooked_fish": {"scene": "res://scenes/props/fish.tscn", "name": "Cooked Fish", "tint": Color(0.7, 0.45, 0.25), "sell": 9, "cooked": true},
	"boot": {"scene": "res://scenes/props/boot.tscn", "sell": 1},
	"firewood": {"scene": "res://scenes/props/firewood.tscn", "sell": 1},
	"key_corner_house": {"scene": "res://scenes/props/key.tscn", "sell": 0},
	"fishing_rod": {"scene": "res://scenes/props/fishing_rod.tscn", "sell": 0},
	"fragment": {"scene": "res://scenes/props/strange_fragment.tscn", "sell": 0},
	"bucket": {"scene": "res://scenes/props/bucket.tscn", "sell": 0},
	"bucket_water": {"scene": "res://scenes/props/bucket.tscn", "name": "Bucket of Water", "show": "Water", "sell": 0},
	"flat_stone": {"scene": "res://scenes/props/flat_stone.tscn", "sell": 0},
	"bedroll": {"scene": "res://scenes/props/bedroll.tscn", "sell": 4, "buy": 15, "vendor": "nell"},
	# Picked from the bramble bushes along the paths in summer and autumn.
	"berries": {"scene": "res://scenes/props/berries.tscn", "name": "Wild Berries", "sell": 3},
	"bramble_pie": {"scene": "res://scenes/props/dish.tscn", "name": "Bramble Pie", "tint": Color(0.45, 0.18, 0.4), "sell": 19, "cooked": true},
	# Found under the trees in autumn.
	"mushrooms": {"scene": "res://scenes/props/mushrooms.tscn", "name": "Chanterelles", "sell": 4},
	"mushroom_soup": {"scene": "res://scenes/props/dish.tscn", "name": "Mushroom Soup", "tint": Color(0.72, 0.56, 0.36), "sell": 16, "cooked": true},
	# For windy days on Lookout Hill: hold it and press F to let it fly.
	"kite": {"scene": "res://scenes/props/kite.tscn", "name": "Kite", "sell": 4, "buy": 12},
	# Roast it over a campfire: carry it to the fire, E to hold it in, E again to pull it out.
	"marshmallow": {"scene": "res://scenes/props/marshmallow.tscn", "name": "Marshmallow on a Stick", "sell": 0, "buy": 1},
	# A tin of worms: in your bag while you cast, it's used up for quicker bites, no boots, rarer fish.
	"bait": {"scene": "res://scenes/props/seed_packet.tscn", "name": "Bait Worms", "tint": Color(0.45, 0.3, 0.22), "sell": 0, "buy": 2, "vendor": "nell"},
	# Farming (Milestone 15): seeds from Mabel, crops from your farm beds.
	"seeds_carrot": {"scene": "res://scenes/props/seed_packet.tscn", "name": "Carrot Seeds", "tint": Color(0.95, 0.55, 0.15), "sell": 0, "buy": 1},
	"seeds_pumpkin": {"scene": "res://scenes/props/seed_packet.tscn", "name": "Pumpkin Seeds", "tint": Color(0.35, 0.6, 0.25), "sell": 0, "buy": 5},
	"pumpkin": {"scene": "res://scenes/props/crop_pumpkin.tscn", "sell": 9},
	"seeds_strawberry": {"scene": "res://scenes/props/seed_packet.tscn", "name": "Strawberry Runners", "tint": Color(0.85, 0.2, 0.25), "sell": 0, "buy": 3},
	"seeds_potato": {"scene": "res://scenes/props/seed_packet.tscn", "name": "Seed Potatoes", "tint": Color(0.62, 0.48, 0.3), "sell": 0, "buy": 2},
	"seeds_leek": {"scene": "res://scenes/props/seed_packet.tscn", "name": "Leek Seedlings", "tint": Color(0.5, 0.7, 0.45), "sell": 0, "buy": 2},
	"strawberries": {"scene": "res://scenes/props/berries.tscn", "name": "Strawberries", "tint": Color(0.88, 0.14, 0.17), "sell": 3},
	"potato": {"scene": "res://scenes/props/apple.tscn", "name": "Potato", "tint": Color(0.66, 0.5, 0.32), "sell": 2},
	"leek": {"scene": "res://scenes/props/carrot.tscn", "name": "Leek", "tint": Color(0.72, 0.85, 0.6), "sell": 4},
	"cherries": {"scene": "res://scenes/props/berries.tscn", "name": "Cherries", "tint": Color(0.55, 0.05, 0.12), "sell": 4},
	"pear": {"scene": "res://scenes/props/apple.tscn", "name": "Pear", "tint": Color(0.75, 0.8, 0.3), "sell": 3},
	"plum": {"scene": "res://scenes/props/apple.tscn", "name": "Plum", "tint": Color(0.38, 0.16, 0.45), "sell": 3},
	"orchard_jam": {"scene": "res://scenes/props/dish.tscn", "name": "Orchard Jam", "tint": Color(0.6, 0.1, 0.25), "sell": 14, "cooked": true},
	"strawberry_tart": {"scene": "res://scenes/props/dish.tscn", "name": "Strawberry Tart", "tint": Color(0.9, 0.3, 0.35), "sell": 16, "cooked": true},
	"leek_potato_soup": {"scene": "res://scenes/props/dish.tscn", "name": "Leek & Potato Soup", "tint": Color(0.86, 0.84, 0.66), "sell": 15, "cooked": true},
	"parcel": {"scene": "res://scenes/props/parcel.tscn", "sell": 0},
	"logbook": {"scene": "res://scenes/props/logbook.tscn", "sell": 0},
	# Home cooking (made in the farmhouse kitchen, see RECIPES).
	"carrot_soup": {"scene": "res://scenes/props/dish.tscn", "name": "Carrot Soup", "tint": Color(0.95, 0.5, 0.15), "sell": 9, "cooked": true},
	"fish_supper": {"scene": "res://scenes/props/dish.tscn", "name": "Fish Supper", "tint": Color(0.88, 0.75, 0.45), "sell": 17, "cooked": true},
	"apple_crumble": {"scene": "res://scenes/props/dish.tscn", "name": "Apple Crumble", "tint": Color(0.72, 0.48, 0.28), "sell": 12, "cooked": true},
	"pumpkin_pie": {"scene": "res://scenes/props/dish.tscn", "name": "Pumpkin Pie", "tint": Color(0.86, 0.46, 0.14), "sell": 22, "cooked": true},
}

## Farmhouse kitchen recipes: dish -> ingredients {item id: how many}.
const RECIPES := {
	"carrot_soup": {"carrot": 2},
	"apple_crumble": {"apple": 2, "bread": 1},
	"fish_supper": {"fish": 1, "carrot": 1},
	"pumpkin_pie": {"pumpkin": 1, "apple": 1},
	"bramble_pie": {"berries": 2, "bread": 1},
	"mushroom_soup": {"mushrooms": 2, "carrot": 1},
	"strawberry_tart": {"strawberries": 2, "bread": 1},
	"leek_potato_soup": {"leek": 1, "potato": 2},
	"orchard_jam": {"cherries": 1, "plum": 1, "pear": 1},
}

## Every fish you can catch. water: lake or sea. value: what it sells for.
## kg: weight range. chance: how common (relative). night: only bites after dark.
const FISH := {
	"Tiny Minnow": {"water": "lake", "value": 2, "kg": [0.05, 0.2], "chance": 3.0},
	"Silver Perch": {"water": "lake", "value": 5, "kg": [0.2, 1.0], "chance": 5.0},
	"Speckled Bream": {"water": "lake", "value": 6, "kg": [0.4, 1.5], "chance": 4.0},
	"Grumpy Carp": {"water": "lake", "value": 5, "kg": [1.0, 4.0], "chance": 4.0},
	"Lake Trout": {"water": "lake", "value": 7, "kg": [0.5, 2.5], "chance": 3.0},
	"Suspiciously Calm Pike": {"water": "lake", "value": 11, "kg": [2.0, 6.0], "chance": 1.2},
	"Old Whiskers the Catfish": {"water": "lake", "value": 16, "kg": [5.0, 9.0], "chance": 0.6, "night": true},
	"Mackerel": {"water": "sea", "value": 6, "kg": [0.3, 1.0], "chance": 5.0, "tint": Color(0.35, 0.5, 0.55)},
	"Grey Mullet": {"water": "sea", "value": 6, "kg": [0.5, 2.5], "chance": 4.0, "tint": Color(0.6, 0.62, 0.62)},
	"Plaice": {"water": "sea", "value": 7, "kg": [0.4, 1.8], "chance": 3.0, "tint": Color(0.65, 0.5, 0.35)},
	"Sea Bass": {"water": "sea", "value": 10, "kg": [1.0, 4.0], "chance": 2.5, "tint": Color(0.5, 0.55, 0.6)},
	"Silver Eel": {"water": "sea", "value": 11, "kg": [0.5, 2.0], "chance": 1.5, "night": true, "tint": Color(0.3, 0.32, 0.3)},
	"Glimmerfin": {"water": "sea", "value": 30, "kg": [0.3, 0.8], "chance": 0.4, "night": true, "tint": Color(0.4, 1.0, 0.9), "glow": true},
	# Deep water only: from the rowboat, well out in the bay.
	"Bay Cod": {"water": "sea", "deep": true, "value": 14, "kg": [2.0, 7.0], "chance": 3.0, "tint": Color(0.55, 0.5, 0.4)},
	"Old Gnasher the Conger": {"water": "sea", "deep": true, "value": 40, "kg": [8.0, 18.0], "chance": 0.35, "tint": Color(0.25, 0.27, 0.3)},
}

const FURNITURE := {
	"chair": {"name": "Chair", "scene": "res://scenes/props/chair.tscn", "price": 12},
	"table": {"name": "Table", "scene": "res://scenes/props/table.tscn", "price": 20},
	"table_lamp": {"name": "Table Lamp", "scene": "res://scenes/props/table_lamp.tscn", "price": 10},
	"armchair": {"name": "Armchair", "scene": "res://scenes/props/armchair.tscn", "price": 28},
	"bench": {"name": "Bench", "scene": "res://scenes/props/bench.tscn", "price": 18, "outdoor": true},
	"flower_box": {"name": "Flower Box", "scene": "res://scenes/props/flower_box.tscn", "price": 8, "outdoor": true},
	"shelf": {"name": "Shelf", "scene": "res://scenes/props/shelf.tscn", "price": 22},
	"bed": {"name": "Bed", "scene": "res://scenes/props/bed.tscn", "price": 35},
	"barrel": {"name": "Barrel", "scene": "res://scenes/props/barrel.tscn", "price": 6, "outdoor": true},
	# Garden pieces ("outdoor"): can go anywhere in a home's garden, not just inside.
	"picnic_table": {"name": "Picnic Table", "scene": "res://scenes/props/picnic_table.tscn", "price": 40, "outdoor": true},
	"lamp_post": {"name": "Garden Lamp", "scene": "res://scenes/props/lamp_post.tscn", "price": 30, "outdoor": true},
	"fence": {"name": "Fence Panel", "scene": "res://scenes/props/fence.tscn", "price": 5, "outdoor": true},
	"scarecrow": {"name": "Scarecrow", "scene": "res://scenes/props/scarecrow.tscn", "price": 25, "outdoor": true},
	"tent": {"name": "Garden Tent", "scene": "res://scenes/props/tent.tscn", "price": 45, "outdoor": true},
}

## Hats. "secret" ones can't be bought: they're rewards.
const HATS := {
	"beanie": {"name": "Red Beanie", "price": 0},
	"none": {"name": "No Hat", "price": 0},
	"cap": {"name": "Flat Cap", "price": 15},
	"sunhat": {"name": "Straw Sunhat", "price": 20},
	"top_hat": {"name": "Top Hat", "price": 35},
	"flower_crown": {"name": "Flower Crown", "price": 0, "reward": "florist"},
	"star_hat": {"name": "Starry Wizard Hat", "price": 0, "reward": "landing"},
	"rosette": {"name": "Prize Boater", "price": 0, "reward": "harvest_fair"},
	"sou_wester": {"name": "Sou'wester", "price": 18, "vendor": "nell"},
}

const BIKE_PRICE := 60
const HOMES_FOR_SALE := ["corner_house", "seaview"]

const JACKETS := {
	"yellow": {"name": "Sunny Yellow", "color": Color(0.93, 0.72, 0.2), "price": 0},
	"red": {"name": "Barn Red", "color": Color(0.75, 0.22, 0.18), "price": 8},
	"blue": {"name": "Lake Blue", "color": Color(0.25, 0.45, 0.75), "price": 8},
	"green": {"name": "Forest Green", "color": Color(0.27, 0.5, 0.3), "price": 8},
	"purple": {"name": "Twilight Purple", "color": Color(0.45, 0.3, 0.6), "price": 8},
	"cream": {"name": "Oatmeal", "color": Color(0.9, 0.85, 0.72), "price": 8},
	# Keepsakes from Good friends (Bonds): never sold.
	"mabel": {"name": "Mabel's Cardigan", "color": Color(0.78, 0.45, 0.52), "price": 0, "reward": "mabel"},
	"gerald": {"name": "Gerald's Lucky Coat", "color": Color(0.42, 0.45, 0.3), "price": 0, "reward": "gerald"},
	"hattie": {"name": "Hattie's Garden Smock", "color": Color(0.55, 0.68, 0.42), "price": 0, "reward": "hattie"},
	"otis": {"name": "Honorary Postie Jacket", "color": Color(0.75, 0.13, 0.12), "price": 0, "reward": "otis"},
	"juniper": {"name": "Juniper's Night Coat", "color": Color(0.16, 0.18, 0.36), "price": 0, "reward": "juniper"},
	"toby": {"name": "Toby's Camping Jacket", "color": Color(0.82, 0.48, 0.18), "price": 0, "reward": "toby"},
	"ada": {"name": "Ada's Oilskin", "color": Color(0.85, 0.75, 0.15), "price": 0, "reward": "ada"},
	"nell": {"name": "Penhallow Apron-Coat", "color": Color(0.22, 0.42, 0.45), "price": 0, "reward": "nell"},
	"wendell": {"name": "Keeper's Coat", "color": Color(0.12, 0.14, 0.18), "price": 0, "reward": "wendell"},
	"rowan": {"name": "Baker's Jacket", "color": Color(0.96, 0.93, 0.86), "price": 0, "reward": "rowan"},
	"silas": {"name": "Silas's Reefer Jacket", "color": Color(0.1, 0.16, 0.3), "price": 0, "reward": "silas"},
	"teddy": {"name": "Archivist's Coat", "color": Color(0.48, 0.32, 0.22), "price": 0, "reward": "teddy"},
	"dot": {"name": "Route 0 Driver's Jacket", "color": Color(0.2, 0.35, 0.62), "price": 0, "reward": "dot"},
	# Mastery rewards (Story.MASTERY): finishing the long lists.
	"m_naturalist": {"name": "Naturalist's Field Coat", "color": Color(0.36, 0.42, 0.24), "price": 0, "reward": "naturalist"},
	"m_angler": {"name": "Master Angler's Jacket", "color": Color(0.12, 0.38, 0.42), "price": 0, "reward": "angler"},
	"m_beloved": {"name": "Fernhollow Colours", "color": Color(0.7, 0.18, 0.22), "price": 0, "reward": "beloved"},
	"m_grower": {"name": "Grower's Smock", "color": Color(0.48, 0.55, 0.3), "price": 0, "reward": "grower"},
	"m_fernhollow": {"name": "Golden Hour Jacket", "color": Color(0.95, 0.72, 0.3), "price": 0, "reward": "fernhollow"},
}

const SKILLS := {
	"fishing": {"name": "Fishing", "perk": "Fish bite sooner; fewer boots."},
	"cooking": {"name": "Cooking", "perk": "Cooked food sells for more."},
	"foraging": {"name": "Foraging", "perk": "You find coins tucked away in small finds."},
	"animals": {"name": "Animal Friend", "perk": "Animals learn to trust you faster."},
}
const LEVEL_XP := [0, 6, 18, 36, 60]  ## XP needed for levels 1..5
const BAG_SIZE := 16

var coins := 20
var bag: Array = []             ## [{id, name}] one entry per item
var xp: Dictionary = {}         ## skill -> xp
var homes: Dictionary = {}      ## home id -> true
var furniture: Dictionary = {}  ## furniture id -> how many in storage
var placed: Array = []          ## [{id, home, pos: Vector3, rot: float}]
var hat := "beanie"
var rested_day := -1  ## the day you woke up from a proper night in a bed (walk a little faster till evening)
var hats: Array = ["beanie", "none"]
var jacket := "yellow"
var jackets: Array = ["yellow"]
var fish_log: Dictionary = {}   ## species -> {count, best (kg)}
var best_skips := 0
var bike: Dictionary = {}       ## {owned, pos: [x,y,z], rot}
var horse: Dictionary = {}      ## Clover: {pos: [x,y,z], rot, ridden}
var cozy: Dictionary = {}       ## CozySpots: {picked: {bush: day}, snowmen: {spot: stage}}
## Which body the player has: "male"/"female" (Casual A / B, imported models) or "classic".
var body := "male"
const BODY_NAMES := {"male": "Casual (A)", "female": "Casual (B)", "classic": "Classic (code-built)"}
## More bodies from the same character pack (assets/models/characters/), offered when the
## file is there. An entry with a "reward" secret id stays locked until that secret is found.
const EXTRA_BODIES := {
	"Casual2_Male": {"name": "Weekend (A)"},
	"Casual2_Female": {"name": "Weekend (B)"},
	"Casual3_Male": {"name": "Hiker (A)"},
	"Casual3_Female": {"name": "Hiker (B)"},
	"Cowboy_Male": {"name": "Ranch Hand (A)", "own_hat": true},
	"Cowboy_Female": {"name": "Ranch Hand (B)", "own_hat": true},
	"Cowboy_Hair": {"name": "Ranch Hand (C)"},
}


## Every body the player can pick right now: id -> display name.
func available_bodies() -> Dictionary:
	var out := BODY_NAMES.duplicate()
	for id in EXTRA_BODIES:
		var reward := String(EXTRA_BODIES[id].get("reward", ""))
		if (reward == "" or DiscoveryManager.has_secret(reward)) and CharacterModel.resolve(id) == id:
			out[id] = EXTRA_BODIES[id]["name"]
	return out


func is_well_rested() -> bool:
	return rested_day == TimeManager.day and TimeManager.get_hours() < 18.0


func reset() -> void:
	rested_day = -1
	body = "male"
	fish_log.clear()
	best_skips = 0
	bike = {}
	horse = {}
	cozy = {}
	coins = 20
	bag.clear()
	xp.clear()
	homes.clear()
	furniture.clear()
	placed.clear()
	hat = "beanie"
	hats = ["beanie", "none"]
	jacket = "yellow"
	jackets = ["yellow"]
	changed.emit()


func _ready() -> void:
	DiscoveryManager.secret_found.connect(_on_secret)


# --- Coins ------------------------------------------------------------------------

func add_coins(n: int) -> void:
	coins += n
	changed.emit()


func spend(n: int) -> bool:
	if coins < n:
		return false
	coins -= n
	SoundBank.play("click", null, -6.0, 1.6)
	changed.emit()
	return true


## What a shop pays. Fish are priced by species (pass the item's name).
func sell_price(item_id: String, item_name := "") -> int:
	var spec: Dictionary = ITEMS.get(item_id, {})
	var p := int(spec.get("sell", 0))
	var species := item_name.trim_prefix("Cooked ")
	if (item_id == "fish" or item_id == "cooked_fish") and FISH.has(species):
		p = int(FISH[species]["value"]) + (3 if item_id == "cooked_fish" else 0)
	if spec.get("cooked", false):
		p += level("cooking") - 1
	return p


# --- Fishing ----------------------------------------------------------------------

## Pick what bites: depends on the water, the time and your Fishing skill.
## `deep`: fishing far out from the boat, where the deep-water fish are (and fewer small ones).
func pick_fish(water: String, night: bool, deep := false, bait := false) -> String:
	var lv := level("fishing")
	var names: Array = []
	var weights: Array = []
	for f in FISH:
		var s: Dictionary = FISH[f]
		if s["water"] != water or (s.get("night", false) and not night) or (s.get("deep", false) and not deep):
			continue
		var w := float(s["chance"])
		if w < 2.0:
			w *= 1.0 + 0.2 * (lv - 1)  # better anglers land the rare ones more often
			if bait:
				w *= 1.8  # ...and so does a good worm
		names.append(f)
		weights.append(w)
	var total := 0.0
	for w in weights:
		total += w
	var r := randf() * total
	for i in names.size():
		r -= weights[i]
		if r <= 0.0:
			return names[i]
	return names[0]


## Note a catch in the fish log. Returns "new", "record" or "".
func log_fish(species: String, kg: float) -> String:
	var result := ""
	if not fish_log.has(species):
		fish_log[species] = {"count": 0, "best": 0.0}
		result = "new"
	var e: Dictionary = fish_log[species]
	e["count"] = int(e["count"]) + 1
	if kg > float(e["best"]):
		if result == "" and float(e["best"]) > 0.0:
			result = "record"
		e["best"] = snappedf(kg, 0.01)
	if fish_log.size() >= 8:
		DiscoveryManager.find_secret("seasoned_angler")
	if species == "Glimmerfin":
		DiscoveryManager.find_secret("glimmerfin")
	if result == "new" and float(FISH.get(species, {}).get("chance", 9.0)) < 1.0:  # the legends: the town hears
		EventBus.player_deed.emit("big_fish", {"target": species}, Vector3.ZERO)
	changed.emit()
	return result


# --- The bag ----------------------------------------------------------------------

func can_bag(c: Carryable) -> bool:
	return c != null and ITEMS.has(c.item_id) and c.get_rigid_body() != null and c.get_rigid_body().mass <= 3.0


func bag_full() -> bool:
	return bag.size() >= BAG_SIZE


## Put a carried item in the bag (the physical object disappears).
func put_in_bag(c: Carryable) -> bool:
	if not can_bag(c) or bag_full():
		return false
	bag.append({"id": c.item_id, "name": c.display_name})
	c.consume()
	SoundBank.play("pickup", null, -8.0, 0.8)
	changed.emit()
	return true


## `bought`: it came from a shop (your stall then sells it on at cost, not at a mark-up:
## otherwise buying apples from Mabel and stocking the stall would print money).
func add_to_bag(item_id: String, item_name := "", bought := false) -> void:
	var e := {"id": item_id, "name": item_name if item_name != "" else item_display_name(item_id)}
	if bought:
		e["bought"] = true
	bag.append(e)
	changed.emit()


## How many of an item are in the bag.
func bag_count(item_id: String) -> int:
	return bag.filter(func(e: Dictionary) -> bool: return e["id"] == item_id).size()


## Take `n` of an item out of the bag (returns false, and takes nothing, if there aren't enough).
func take_from_bag(item_id: String, n := 1) -> bool:
	if bag_count(item_id) < n:
		return false
	for k in n:
		for i in bag.size():
			if bag[i]["id"] == item_id:
				bag.remove_at(i)
				break
	changed.emit()
	return true


func can_cook(dish: String) -> bool:
	var need: Dictionary = RECIPES[dish]
	for ing in need:
		if bag_count(ing) < int(need[ing]):
			return false
	return true


## Cook a dish from what's in the bag. The dish goes into the bag.
func cook(dish: String) -> bool:
	if not can_cook(dish):
		return false
	var need: Dictionary = RECIPES[dish]
	for ing in need:
		take_from_bag(ing, int(need[ing]))
	add_to_bag(dish)
	add_xp("cooking", 4)
	DiscoveryManager.find_secret("home_cooking")
	return true


func remove_from_bag(index: int) -> Dictionary:
	if index < 0 or index >= bag.size():
		return {}
	var e: Dictionary = bag[index]
	bag.remove_at(index)
	changed.emit()
	return e


func item_display_name(item_id: String) -> String:
	var spec: Dictionary = ITEMS.get(item_id, {})
	if spec.has("name"):
		return spec["name"]
	return item_id.capitalize()


## Make a real object for an item id (and turn it into the right kind).
func spawn_item(item_id: String, item_name: String, parent: Node, at: Vector3) -> RigidBody3D:
	var spec: Dictionary = ITEMS.get(item_id, {})
	if spec.is_empty():
		return null
	var b := (load(String(spec["scene"])) as PackedScene).instantiate() as RigidBody3D
	parent.add_child(b)
	b.global_position = at
	restore_kind(Interactable.find_on(b) as Carryable, item_id, item_name)
	return b


## Something you've just caught, picked or dug up goes straight into the bag. If the bag's
## full it's set down at `at` instead (and you're told). Returns true if it was bagged.
func collect(item_id: String, item_name: String, parent: Node, at: Vector3) -> bool:
	if not bag_full():
		add_to_bag(item_id, item_name)
		SoundBank.play("pickup", null, -14.0, 1.25)
		return true
	spawn_item(item_id, item_name, parent, at)
	EventBus.notify.emit("Your bag's full, so it's on the ground by you.")
	return false


## Turn a fresh item into a particular kind (baked apple, bucket of water...).
func restore_kind(c: Carryable, item_id: String, item_name: String) -> void:
	if c == null:
		return
	var spec: Dictionary = ITEMS.get(item_id, {})
	if c.item_id != item_id:
		c.become(item_id, item_name if item_name != "" else item_display_name(item_id), String(spec.get("show", "")))
	if item_name != "":
		c.display_name = item_name
	if spec.has("tint"):
		c.tint(spec["tint"])
	if item_id == "fish" and FISH.has(item_name) and (FISH[item_name] as Dictionary).has("tint"):
		c.tint(FISH[item_name]["tint"])  # a fish from the bag keeps its colours


## Take an item out of the bag, straight into the player's hands.
func take_out(index: int, player: Player) -> bool:
	if player.interactor.is_carrying() or index < 0 or index >= bag.size():
		return false
	var e := remove_from_bag(index)
	var b := spawn_item(e["id"], e["name"], player.get_tree().current_scene, player.global_position + Vector3(0, 1.2, 0) + player.camera_rig.get_flat_basis() * Vector3.FORWARD * 0.8)
	if b == null:
		return false
	player.interactor.pick_up(Interactable.find_on(b) as Carryable)
	return true


# --- Skills -----------------------------------------------------------------------

func level(skill: String) -> int:
	var x := int(xp.get(skill, 0))
	var lv := 1
	for i in LEVEL_XP.size():
		if x >= LEVEL_XP[i]:
			lv = i + 1
	return lv


func add_xp(skill: String, amount: int) -> void:
	var before := level(skill)
	xp[skill] = int(xp.get(skill, 0)) + amount
	var after := level(skill)
	if after > before:
		EventBus.achievement.emit("%s - level %d" % [SKILLS[skill]["name"], after], String(SKILLS[skill]["perk"]), "achievement")
		SoundBank.play("chime", null, -8.0, 1.5)
		if after == LEVEL_XP.size():
			EventBus.player_deed.emit("master", {"target": ({"fishing": "angler", "cooking": "cook", "foraging": "forager", "animals": "friend to animals"} as Dictionary).get(skill, skill)}, Vector3.ZERO)
		if _all_skills_at_least(3):
			DiscoveryManager.find_secret("jack_of_all")


func _all_skills_at_least(n: int) -> bool:
	for s in SKILLS:
		if level(s) < n:
			return false
	return true


# --- Homes and furniture ---------------------------------------------------------------

func owns(home_id: String) -> bool:
	return homes.has(home_id)


func add_furniture(furn_id: String, n := 1) -> void:
	furniture[furn_id] = int(furniture.get(furn_id, 0)) + n
	if int(furniture[furn_id]) <= 0:
		furniture.erase(furn_id)
	changed.emit()


# --- Outfit -------------------------------------------------------------------------

func _on_secret(id: String) -> void:
	for h in HATS:
		if HATS[h].get("reward", "") == id and not hats.has(h):
			hats.append(h)
			EventBus.notify.emit("New hat unlocked: %s! Wear it from your bag (I)." % HATS[h]["name"])
	for b in EXTRA_BODIES:
		if EXTRA_BODIES[b].get("reward", "") == id and CharacterModel.resolve(b) == b:
			EventBus.notify.emit("Outfit unlocked: %s! Change in your bag (I)." % EXTRA_BODIES[b]["name"])


func set_body(new_body: String) -> void:
	if available_bodies().has(new_body):
		body = new_body
	wear(hat, jacket)


func wear(new_hat: String, new_jacket: String) -> void:
	if hats.has(new_hat):
		hat = new_hat
	if jackets.has(new_jacket):
		jacket = new_jacket
	changed.emit()
	var p := get_tree().get_first_node_in_group("player") as Player
	if p:
		apply_look(p)


## Dress the player's body: which body, hat shape and jacket colour.
func apply_look(player: Player) -> void:
	var pv := player.visual
	if pv == null:
		return
	pv.set_body(body)
	var hat_mesh := pv.hat_mesh()
	var pompom := pv.pompom_mesh()
	if not hat_mesh.has_meta("beanie_mesh"):
		hat_mesh.set_meta("beanie_mesh", hat_mesh.mesh)
	# Bodies with their own hat (the cowboys) don't get one on top.
	var own_hat := bool(EXTRA_BODIES.get(body, {}).get("own_hat", false))
	pompom.visible = hat == "beanie" and not own_hat
	hat_mesh.visible = hat != "none" and not own_hat
	hat_mesh.material_override = null
	hat_mesh.position.y = 0.13 if hat == "beanie" else 0.17
	pompom.position.y = 0.27
	if hat != "none":
		hat_mesh.mesh = _hat_mesh(hat)
	var col: Color = JACKETS[jacket]["color"]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.9
	pv.set_jacket_color(col, m)


func _hat_mesh(id: String) -> ArrayMesh:
	var kit := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	match id:
		"beanie":
			# A rounded knit hat with a folded cuff (the old flat-topped cone read as a lampshade).
			var r := Color(0.68, 0.16, 0.14)
			kit.cylinder(Vector3(0, -0.12, 0), 0.262, 0.262, 0.085, 14, r.darkened(0.12))  # the cuff
			var tiers := [[-0.04, 0.252, 0.236, 0.06], [0.02, 0.236, 0.2, 0.05], [0.07, 0.2, 0.145, 0.04], [0.11, 0.145, 0.0, 0.035]]
			for t in tiers:
				kit.cylinder(Vector3(0, t[0], 0), t[1], t[2], t[3], 14, r)
		"cap":
			var c := Color(0.42, 0.36, 0.3)
			kit.cylinder(Vector3(0, -0.06, 0), 0.235, 0.22, 0.12, 10, c)
			kit.box(Vector3(0, -0.04, -0.24), Vector3(0.3, 0.025, 0.16), c.darkened(0.2))
		"sunhat":
			var s := Color(0.92, 0.8, 0.5)
			kit.cylinder(Vector3(0, -0.06, 0), 0.42, 0.42, 0.02, 14, s)
			kit.cylinder(Vector3(0, -0.05, 0), 0.22, 0.18, 0.16, 10, s)
			kit.cylinder(Vector3(0, -0.02, 0), 0.225, 0.225, 0.04, 10, Color(0.85, 0.3, 0.3))
		"top_hat":
			var b := Color(0.12, 0.12, 0.14)
			kit.cylinder(Vector3(0, -0.06, 0), 0.33, 0.33, 0.02, 12, b)
			kit.cylinder(Vector3(0, -0.05, 0), 0.19, 0.2, 0.36, 12, b)
			kit.cylinder(Vector3(0, -0.02, 0), 0.205, 0.205, 0.05, 12, Color(0.55, 0.15, 0.2))
		"flower_crown":
			kit.cylinder(Vector3(0, -0.06, 0), 0.24, 0.24, 0.04, 12, Color(0.35, 0.55, 0.25))
			var cols := [Color(0.95, 0.4, 0.5), Color(1, 0.9, 0.3), Color(0.6, 0.6, 1.0), Color(1, 1, 1)]
			for i in 8:
				var a := TAU * i / 8.0
				kit.blob(Vector3(cos(a) * 0.24, -0.03, sin(a) * 0.24), Vector3(0.045, 0.035, 0.045), cols[i % cols.size()], rng, 0.1)
		"sou_wester":
			var y := Color(0.95, 0.78, 0.15)
			kit.cylinder(Vector3(0, -0.04, 0), 0.24, 0.2, 0.18, 10, y)
			kit.cylinder(Vector3(0, -0.06, 0.06), 0.36, 0.36, 0.02, 12, y, Basis(Vector3.RIGHT, -0.25))
		"rosette":
			# A straw boater with a big blue prize rosette pinned to the front.
			var straw := Color(0.9, 0.78, 0.48)
			kit.cylinder(Vector3(0, -0.06, 0), 0.34, 0.34, 0.02, 14, straw)
			kit.cylinder(Vector3(0, -0.05, 0), 0.21, 0.21, 0.12, 12, straw)
			kit.cylinder(Vector3(0, 0.0, 0), 0.215, 0.215, 0.035, 12, Color(0.2, 0.35, 0.75))
			kit.cylinder(Vector3(0, 0.0, -0.22), 0.07, 0.07, 0.02, 10, Color(0.2, 0.35, 0.8), Basis(Vector3.RIGHT, PI * 0.5))
			kit.cylinder(Vector3(0, 0.0, -0.235), 0.035, 0.035, 0.02, 8, Color(1, 0.85, 0.3), Basis(Vector3.RIGHT, PI * 0.5))
		"star_hat":
			var n := Color(0.2, 0.22, 0.5)
			kit.cylinder(Vector3(0, -0.06, 0), 0.36, 0.36, 0.02, 12, n)
			kit.cylinder(Vector3(0, -0.05, 0), 0.22, 0.0, 0.55, 10, n, Basis(Vector3.RIGHT, 0.2))
			for i in 5:
				kit.box(Vector3(rng.randf_range(-0.1, 0.1), rng.randf_range(0.05, 0.3), rng.randf_range(-0.12, 0.05)), Vector3(0.04, 0.04, 0.01), Color(1, 0.9, 0.4))
	return kit.commit()


# --- Saving -------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var pl: Array = []
	for p in placed:
		pl.append({"id": p["id"], "home": p["home"], "pos": [p["pos"].x, p["pos"].y, p["pos"].z], "rot": p["rot"]})
	return {"coins": coins, "bag": bag.duplicate(true), "xp": xp.duplicate(), "homes": homes.duplicate(),
		"furniture": furniture.duplicate(), "placed": pl, "hat": hat, "hats": hats.duplicate(), "rested_day": rested_day,
		"jacket": jacket, "jackets": jackets.duplicate(),
		"fish_log": fish_log.duplicate(true), "best_skips": best_skips, "bike": bike.duplicate(true), "horse": horse.duplicate(true), "cozy": cozy.duplicate(true), "body": body}


func from_dict(d: Dictionary) -> void:
	coins = int(d.get("coins", 20))
	bag = (d.get("bag", []) as Array).duplicate(true)
	xp = {}
	for k in (d.get("xp", {}) as Dictionary):
		xp[k] = int(d["xp"][k])
	homes = (d.get("homes", {}) as Dictionary).duplicate()
	furniture = {}
	for k in (d.get("furniture", {}) as Dictionary):
		furniture[k] = int(d["furniture"][k])
	placed = []
	for p in (d.get("placed", []) as Array):
		if not (p is Dictionary) or not FURNITURE.has(String(p.get("id", ""))):
			continue  # (a damaged or retired entry: skip it rather than crash)
		placed.append({"id": String(p["id"]), "home": String(p.get("home", "")), "pos": SaveGame.to_v(p.get("pos")), "rot": float(p.get("rot", 0.0))})
	hat = String(d.get("hat", "beanie"))
	rested_day = int(d.get("rested_day", -1))
	hats = (d.get("hats", ["beanie", "none"]) as Array).duplicate()
	jacket = String(d.get("jacket", "yellow"))
	jackets = (d.get("jackets", ["yellow"]) as Array).duplicate()
	fish_log = (d.get("fish_log", {}) as Dictionary).duplicate(true)
	best_skips = int(d.get("best_skips", 0))
	bike = (d.get("bike", {}) as Dictionary).duplicate(true)
	horse = (d.get("horse", {}) as Dictionary).duplicate(true)
	cozy = (d.get("cozy", {}) as Dictionary).duplicate(true)
	body = String(d.get("body", "male"))
	changed.emit()
