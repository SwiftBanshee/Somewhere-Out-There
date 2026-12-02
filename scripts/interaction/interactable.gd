class_name Interactable
extends Node
## Base component that makes an object interactable.
##
## HOW TO USE: add a Node as a child of any physics body (StaticBody3D,
## RigidBody3D, AnimatableBody3D...) and give it this script (or one of the
## specialised versions: Carryable, Door, Seat, Readable, ...). When the
## player aims at the body and presses E, `interact()` runs.
##
## ITEMS: while the player carries something, aiming at an object whose
## Interactable returns true from `accepts_item()` lets them press E to use
## the carried item on it (key on a door, bucket on a well...).

signal interacted(by: Node)

@export var display_name := "Object"
@export var action_text := "Use"
@export var enabled := true
## Optional: a secret id (see DiscoveryManager.SECRETS) unlocked on first use.
@export var secret_id := ""


## The physics body this component belongs to.
func get_body() -> Node3D:
	return get_parent() as Node3D


func can_interact(_by: Node) -> bool:
	return enabled


## Text shown on screen, e.g. "Open Door". Override for dynamic prompts.
func get_prompt(_by: Node) -> String:
	return "%s %s" % [action_text, display_name]


func interact(by: Node) -> void:
	if secret_id != "":
		DiscoveryManager.find_secret(secret_id)
	interacted.emit(by)


## Override: return true if the carried `item` can be used on this object.
func accepts_item(_item: Carryable) -> bool:
	return false


## Override: prompt shown when aiming at this with an accepted item.
func get_item_prompt(item: Carryable) -> String:
	return "Use %s on %s" % [item.display_name, display_name]


## Override: what happens when the item is used on this object.
func use_item(_by: Node, _item: Carryable) -> void:
	pass


## Finds the first enabled Interactable on a collider (or its parent).
static func find_on(node: Object) -> Interactable:
	var n := node as Node
	for depth in 2:
		if n == null:
			return null
		for c in n.get_children():
			if c is Interactable and c.enabled:
				return c
		n = n.get_parent()
	return null


## Finds an Interactable on a collider (or its parent) that accepts `item`.
static func find_receiver(node: Object, item: Carryable) -> Interactable:
	var n := node as Node
	for depth in 2:
		if n == null:
			return null
		for c in n.get_children():
			if c is Interactable and c.enabled and c.accepts_item(item):
				return c
		n = n.get_parent()
	return null
