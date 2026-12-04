class_name CallbackInteract
extends Interactable
## An Interactable whose prompt and action are supplied as functions, for
## things built in code (farm beds, your market stall, the town board).
##   prompt_fn: func() -> String   ("" hides the prompt)
##   use_fn:    func(by: Node) -> void

var prompt_fn: Callable
var use_fn: Callable


func can_interact(by: Node) -> bool:
	return super(by) and (not prompt_fn.is_valid() or prompt_fn.call() != "")


func get_prompt(by: Node) -> String:
	return String(prompt_fn.call()) if prompt_fn.is_valid() else super(by)


func interact(by: Node) -> void:
	super(by)
	if use_fn.is_valid():
		use_fn.call(by)
