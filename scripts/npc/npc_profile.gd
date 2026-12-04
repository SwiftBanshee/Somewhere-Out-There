class_name NPCProfile
extends Resource
## Everything that makes a villager who they are. One .tres file per villager
## lives in data/npcs/ - open one in Godot to edit it in the Inspector.
##
## SCHEDULE FORMAT - one line per time block, "from-to activity[@area]:weight ...":
##   "8-18 work"                       -> do their job all day
##   "18-21 socialize:3 sit@lake:2"    -> pick between chatting (more likely)
##                                        and sitting somewhere by the lake
## Activities: sleep, work, wander, sit, socialize, shop, fish, garden,
##             stargaze, deliver, ring_bell
## Areas: town, lake, camp, hill (leave out to mean "anywhere sensible")

@export var id := "villager"
@export var npc_name := "Villager"
## How the player refers to them before being introduced ("the shopkeeper").
@export var title := "a villager"
@export_multiline var bio := ""
## Optional secret unlocked the first time the player talks to them.
@export var meet_secret := ""

@export_group("Look")
## Animated body, as a wish list: the first one that exists is used, e.g.
## "OldClassy_Female,female" (extra bodies live in assets/models/characters/).
## Empty = the old code-built body. Colours below tint the shirt, trousers,
## hair and skin; hair_style adds a hat, cap, bun or beard on top.
@export var model := ""
@export var skin_color := Color(0.96, 0.78, 0.62)
@export var shirt_color := Color(0.4, 0.55, 0.75)
@export var pants_color := Color(0.25, 0.27, 0.35)
@export var hair_color := Color(0.35, 0.22, 0.12)
@export_enum("hair", "hat", "bun", "bald", "cap") var hair_style := "hair"
@export var hat_color := Color(0.5, 0.3, 0.2)
@export var beard := false
@export_range(0.8, 1.2) var height := 1.0
@export_range(0.8, 1.3) var build := 1.0

@export_group("Voice")
## The kind of voice: hum, buzz, reed (nasal), growl, croak, whistle, chirp, warble.
@export_enum("buzz", "hum", "reed", "growl", "croak", "whistle", "chirp", "warble") var voice_type := "buzz"
## Each syllable swoops up (> 0) or sags down (< 0).
@export_range(-0.5, 0.6) var voice_glide := 0.0
## Babble voice: pitch (0.6 deep .. 1.4 high) and how quickly they gabble (syllables a second).
@export_range(0.5, 1.6) var voice_pitch := 1.0
@export_range(5.0, 16.0) var voice_speed := 11.0
## Vocal-tract size (0.7 big and hollow .. 1.3 small and bright).
@export_range(0.7, 1.3) var voice_timbre := 1.0
## Mellow (0) .. buzzy and nasal (1).
@export_range(0.0, 1.0) var voice_bright := 0.5
## Clean (0) .. raspy and breathy (1).
@export_range(0.0, 1.0) var voice_breath := 0.1
## Vibrato: 0 steady .. 1 wobbly.
@export_range(0.0, 1.0) var voice_wobble := 0.0
## Syllable length: 0.6 clipped .. 1.6 drawled.
@export_range(0.6, 1.6) var voice_length := 1.0
## How much the pitch hops about between syllables (sing-song).
@export_range(0.0, 0.35) var voice_lilt := 0.07

@export_group("Personality")
@export_range(0.0, 1.0) var sociable := 0.5
@export_range(0.0, 1.0) var curious := 0.5
@export_range(0.0, 1.0) var lazy := 0.5
@export_range(0.0, 1.0) var grumpy := 0.2
@export_range(0.0, 1.0) var cheerful := 0.5

@export_group("Life")
## Name of their house node in world.tscn (e.g. "HouseA"). Empty = see home_poi_kind.
@export var home_building := ""
## For villagers without a house: POI kind where they "go to bed" (e.g. a tent).
@export var home_poi_kind := ""
## POI kind they go to for the "work" activity (e.g. "work_store").
@export var work_kind := ""
@export var schedule: PackedStringArray = ["0-7 sleep", "7-21 wander:2 sit:1 socialize:2", "21-24 sleep"]
@export var walk_speed := 1.5
## Starting feelings towards other villagers by id, -1 (dislike) .. 1 (adore).
@export var relationships: Dictionary = {}

@export_group("Dialogue")
@export_multiline var greeting_first := "Oh! Hello there. You must be new."
@export var greetings: PackedStringArray = ["Hello again."]
@export_multiline var about_me := ""
@export var town_tips: PackedStringArray = []
@export var rumors: PackedStringArray = []
## Rumours used once the player has lit the stone beacon.
@export var rumors_late: PackedStringArray = []
## Things they mutter to themselves (speech bubbles).
@export var mutters: PackedStringArray = []
## item_id -> [response text, friendship change, consume item?]
@export var gift_reactions: Dictionary = {}
