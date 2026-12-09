extends MenuWindow
## The farmhouse stove: cook dishes from what's in your bag (Progress.RECIPES).
## Each recipe is a little card: the dish, what goes in it (with how many you have),
## and a Cook button. The ones you can cook right now come first.

const BLURBS := {
	"carrot_soup": "Two carrots, a pinch of salt, a lot of stirring. Warms the whole house.",
	"apple_crumble": "Two apples and a loaf for the crumbly top. Everyone's favourite.",
	"fish_supper": "Any fish and a carrot. Like the cove used to do it.",
	"pumpkin_pie": "A pumpkin and an apple. Wins prizes. Possibly wars.",
	"bramble_pie": "Two handfuls of wild berries and a loaf for the crust. Stains everything purple.",
	"mushroom_soup": "Chanterelles and a carrot, slow-cooked. Tastes like a walk in the woods.",
	"strawberry_tart": "Strawberries on a crust made from a loaf. Summer, in one bite.",
	"leek_potato_soup": "A leek and two potatoes. The soup for snowed-in evenings.",
	"orchard_jam": "A cherry, a plum and a pear from your own trees, boiled down with patience.",
}
const INK := Color(0.22, 0.14, 0.09)
const HAVE := Color(0.18, 0.5, 0.2)
const MISSING := Color(0.72, 0.2, 0.15)


func _ready() -> void:
	_build("The Stove", ["Recipes"])
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tabs.tabs_visible = false  # (one page: no tab bar)
	var iron := StyleBoxFlat.new()  # a black-iron range with a copper trim
	iron.bg_color = Color(0.17, 0.13, 0.12, 0.98)
	iron.set_corner_radius_all(14)
	iron.set_border_width_all(3)
	iron.border_color = Color(0.78, 0.47, 0.25, 0.85)
	iron.set_content_margin_all(24)
	iron.shadow_color = Color(0, 0, 0, 0.5)
	iron.shadow_size = 18
	_panel.add_theme_stylebox_override("panel", iron)
	_panel.offset_left = -470
	_panel.offset_right = 470
	_panel.offset_top = -340
	_panel.offset_bottom = 340


func _unhandled_input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed("pause"):
		close_window()
		get_viewport().set_input_as_handled()


func _refresh() -> void:
	_line.text = "Cook with what's in your bag. Dishes sell for more than what goes in them, and make lovely presents."
	var list := _clear("Recipes")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_child(grid)
	var dishes: Array = Progress.RECIPES.keys()
	dishes.sort_custom(func(a: String, b: String) -> bool:  # ready to cook first, then the nearest to ready
		var ra := _readiness(a)
		var rb := _readiness(b)
		return ra > rb if ra != rb else Progress.sell_price(a) < Progress.sell_price(b))
	for dish in dishes:
		_card(grid, String(dish))


## 1.0 if you can cook it; otherwise the share of its ingredients you have.
func _readiness(dish: String) -> float:
	if Progress.can_cook(dish):
		return 1.0
	var need: Dictionary = Progress.RECIPES[dish]
	var got := 0.0
	var total := 0.0
	for ing in need:
		got += minf(Progress.bag_count(ing), int(need[ing]))
		total += int(need[ing])
	return got / maxf(total, 1.0) * 0.99


func _card(grid: GridContainer, dish: String) -> void:
	var can := Progress.can_cook(dish)
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var paper := StyleBoxFlat.new()  # a recipe card
	paper.bg_color = Color(0.97, 0.92, 0.8) if can else Color(0.82, 0.77, 0.68)
	paper.set_corner_radius_all(8)
	paper.set_content_margin_all(10)
	paper.border_color = Color(0.9, 0.62, 0.3) if can else Color(0.55, 0.45, 0.35)
	paper.set_border_width_all(2)
	card.add_theme_stylebox_override("panel", paper)
	grid.add_child(card)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	card.add_child(h)
	var pic := PixelIcons.rect(dish, 64)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not can:
		pic.modulate = Color(1, 1, 1, 0.55)
	h.add_child(pic)
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 2)
	h.add_child(mid)
	var name_l := _ink(Progress.item_display_name(dish), 20)
	mid.add_child(name_l)
	# What goes in: a picture of each ingredient and "have / need".
	var ings := HBoxContainer.new()
	ings.add_theme_constant_override("separation", 6)
	mid.add_child(ings)
	var need: Dictionary = Progress.RECIPES[dish]
	for ing in need:
		var have := Progress.bag_count(ing)
		var n := int(need[ing])
		var chip := HBoxContainer.new()
		chip.add_theme_constant_override("separation", 1)
		chip.tooltip_text = Progress.item_display_name(ing)
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		chip.add_child(PixelIcons.rect(ing, 28))
		var c := _ink("%d/%d" % [mini(have, 99), n], 15)
		c.add_theme_color_override("font_color", HAVE if have >= n else MISSING)
		c.tooltip_text = chip.tooltip_text
		chip.add_child(c)
		ings.add_child(chip)
	var blurb := _ink(BLURBS.get(dish, ""), 13)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.custom_minimum_size.x = 220
	blurb.modulate = Color(1, 1, 1, 0.75)
	mid.add_child(blurb)
	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(right)
	var price := _ink(UITheme.coins(Progress.sell_price(dish)), 14)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(price)
	var cook := Button.new()
	cook.text = "Cook"
	cook.custom_minimum_size = Vector2(86, 38)
	cook.disabled = not can
	cook.tooltip_text = "" if can else "You need more of what's in red."
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = {"normal": Color(0.86, 0.45, 0.17), "hover": Color(0.95, 0.55, 0.22), "pressed": Color(0.7, 0.35, 0.12), "focus": Color(0.86, 0.45, 0.17)}[st]
		sb.set_corner_radius_all(8)
		cook.add_theme_stylebox_override(st, sb)
	cook.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	cook.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	cook.pressed.connect(func() -> void:
		if Progress.cook(dish):
			SoundBank.play("sizzle", null, -10.0)
			EventBus.notify.emit("%s, ready. It's in your bag." % Progress.item_display_name(dish))
		_refresh())
	right.add_child(cook)


func _ink(text: String, size: int) -> Label:
	var l := UITheme.make_label(text, size)
	l.add_theme_color_override("font_color", INK)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	return l
