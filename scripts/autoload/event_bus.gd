extends Node
## Global signal hub (autoload "EventBus").
##
## Systems announce things here instead of holding direct references to each
## other. Example: a door doesn't need to know the HUD exists - it just emits
## EventBus.notify and whatever UI is listening shows the message.

## Small toast message in the corner of the screen.
signal notify(text: String)
## A card at the top of the screen with its own sound, one at a time.
## kind: "achievement" (favours done, sets completed, prizes) or "secret".
signal achievement(title: String, detail: String, kind: String)
## Big centred title, e.g. when entering a new area.
signal big_title(title: String, subtitle: String)
## Open the reading panel (notes, signs, letters).
signal show_reading(title: String, body: String)
## Fade the screen to black, call `midpoint`, then fade back in (used by beds).
signal fade_transition(midpoint: Callable)
## Something hit something else hard. Future NPCs/animals can react to this.
signal physics_impact(position: Vector3, strength: float, source: Node)
## Every street lamp flickers (spooky easter egg hook).
signal lamps_flicker
## Open a conversation with a villager.
signal start_dialogue(npc: Node)
## The player did something villagers might gossip about ("gift", "hit", "gnome"...).
signal player_deed(kind: String, data: Dictionary, position: Vector3)
## A small extra hint under the interaction prompt ("[X] Pack up the chair"). "" hides it.
signal side_hint(text: String)
## Mains power on/off (the power cut event). Lamps and windows listen to this.
signal power_changed(on: bool)

var power_on := true
## Where someone is scattering bread for the ducks right now (ducks swim over).
var duck_food_point := Vector3.ZERO
var duck_food_until := 0

## True while a full-screen UI (a note, a fade) is open: player input pauses.
var input_locked := false
