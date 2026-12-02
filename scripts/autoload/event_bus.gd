extends Node
## Global signal hub (autoload "EventBus").
##
## Systems announce things here instead of holding direct references to each
## other. Example: a door doesn't need to know the HUD exists - it just emits
## EventBus.notify and whatever UI is listening shows the message.

## Small toast message in the corner of the screen.
signal notify(text: String)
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

## True while a full-screen UI (a note, a fade) is open: player input pauses.
var input_locked := false
