extends MenuWindow
## The farmhouse stove: cook dishes from what's in your bag (Progress.RECIPES).

const BLURBS := {
	"carrot_soup": "Two carrots, a pinch of salt, a lot of stirring. Warms the whole house.",
	"apple_crumble": "Two apples and a loaf for the crumbly top. Everyone's favourite.",
	"fish_supper": "Any fish and a carrot. Like the cove used to do it.",
	"pumpkin_pie": "A pumpkin and an apple. Wins prizes. Possibly wars.",
	"bramble_pie": "Two handfuls of wild berries and a loaf for the crust. Stains everything purple.",
	"mushroom_soup": "Chanterelles and a carrot, slow-cooked. Tastes like a walk in the woods.",
}


func _ready() -> void:
	_build("The Stove", ["Recipes"])


func _unhandled_input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed("pause"):
		close_window()
		get_viewport().set_input_as_handled()


func _refresh() -> void:
	_line.text = "Cook with what's in your bag. Dishes sell for far more than their ingredients, people love them as gifts, and the best win prizes at the town fair (every seventh day)."
	var list := _clear("Recipes")
	for dish in Progress.RECIPES:
		var need: Dictionary = Progress.RECIPES[dish]
		var parts: Array = []
		for ing in need:
			parts.append("%s (you have %d)" % [UITheme.count_of(int(need[ing]), Progress.item_display_name(ing).to_lower()), Progress.bag_count(ing)])
		var id := String(dish)
		_row(list, "%s  -  sells for %d" % [Progress.item_display_name(id), Progress.sell_price(id)], "Cook", func() -> void:
			if Progress.cook(id):
				SoundBank.play("static", null, -14.0, 1.6)
				EventBus.notify.emit("%s, ready. It's in your bag." % Progress.item_display_name(id))
			_refresh(), Progress.can_cook(id))
		_note(list, "      Needs %s. %s" % [", ".join(parts), BLURBS.get(id, "")])
