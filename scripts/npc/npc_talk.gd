class_name NPCTalk
extends Interactable
## Lets the player talk to a villager (E) or give them something they're
## carrying. Lives as a child of the NPC.

func get_npc() -> NPC:
	return get_parent() as NPC


func can_interact(_by: Node) -> bool:
	var n := get_npc()
	return enabled and n.can_talk() and not (n.talk_partner is Player)


func get_prompt(_by: Node) -> String:
	var n := get_npc()
	if not n.memory["met"]:
		return "Say hello to %s" % n.profile.title
	return "Talk to %s" % n.profile.npc_name


func interact(by: Node) -> void:
	super(by)
	EventBus.start_dialogue.emit(get_npc())


func accepts_item(item: Carryable) -> bool:
	return get_npc().accepts_gift(item)


func get_item_prompt(item: Carryable) -> String:
	return "Give %s to %s" % [item.display_name, get_npc().display_label()]


func use_item(_by: Node, item: Carryable) -> void:
	get_npc().receive_gift(item)
