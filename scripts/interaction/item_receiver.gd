class_name ItemReceiver
extends Interactable
## Generic "use an item on me" slot. Lists which item_ids it accepts and
## forwards the actual effect to its body's script:
##     func on_item_used(by: Node, item: Carryable, receiver: ItemReceiver)
## The body may also define `can_receive(item: Carryable) -> bool` to
## accept items only sometimes (e.g. a campfire that must be lit).

@export var accepted_items: PackedStringArray = []
## Prompt while carrying an accepted item. %s = the item's name.
@export var item_prompt := "Use %s"
## Shown when interacting empty-handed. Leave empty to ignore empty hands.
@export_multiline var idle_message := ""
## Node whose script handles the item (default: this component's body).
@export var handler_path: NodePath


func can_interact(_by: Node) -> bool:
	return enabled and idle_message != ""


func interact(by: Node) -> void:
	super(by)
	EventBus.notify.emit(idle_message)


func accepts_item(item: Carryable) -> bool:
	if not enabled or not accepted_items.has(item.item_id):
		return false
	var handler := _handler()
	if handler.has_method("can_receive"):
		return handler.can_receive(item)
	return true


func get_item_prompt(item: Carryable) -> String:
	return item_prompt % item.display_name if item_prompt.contains("%s") else item_prompt


func use_item(by: Node, item: Carryable) -> void:
	var handler := _handler()
	if handler.has_method("on_item_used"):
		handler.on_item_used(by, item, self)


func _handler() -> Node:
	return get_node(handler_path) if not handler_path.is_empty() else get_body()
