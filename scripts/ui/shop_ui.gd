extends MenuWindow
## Mabel's shop, at the General Store counter. Buy food, furniture, clothes
## and a house; sell things from your bag.

var _greeting := ""
## Who's selling: "mabel" (General Store) or "nell" (The Salty Kipper, fish only, pays more).
var vendor := "mabel"
const NELL_FISH_BONUS := 1.5


func _ready() -> void:
	_build("Thorn's General Store", ["Buy", "Sell", "Clothes", "Property"])


func open_vendor(v: String) -> void:
	vendor = v
	open()


func _unhandled_input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed("pause"):
		close_window()
		get_viewport().set_input_as_handled()


func _mabel() -> NPC:
	return get_tree().current_scene.get_node_or_null("Villagers/Mabel") as NPC


func _mabel_here() -> bool:
	var m := _mabel()
	return m != null and m.current_building != null and m.current_building.name == "GeneralStore" and not m.brain.is_asleep()


func open() -> void:
	if vendor == "nell":
		_title.text = "The Salty Kipper"
		var n := get_tree().current_scene.get_node_or_null("Villagers/Nell") as NPC
		var here := n != null and n.current_building != null and n.current_building.name == "SaltyKipper"
		_greeting = "Nell: \"%s\"" % ["Got any fish for me, love?", "Ooh, what've you caught?", "Fresh in? Let's see!"][randi() % 3] if here else "Nell's out. A slate says: LEAVE FISH, TAKE COINS. I TRUST YOU. (DON'T MAKE ME REGRET IT.)"
	else:
		_title.text = "Thorn's General Store"
		var greet := ["What can I get you, love?", "Back again! Lovely.", "Have a browse. Don't mind the cat."]
		_greeting = ("Mabel: \"%s\"" % greet[randi() % greet.size()]) if _mabel_here() else "Nobody's at the till. A sign says: HONOUR SYSTEM - COINS IN THE JAR."
	super()


func close_window() -> void:
	super()
	vendor = "mabel"


func _sells(spec: Dictionary) -> bool:
	return String(spec.get("vendor", "mabel")) == vendor


func _refresh() -> void:
	_line.text = "%s\nYou have %s." % [_greeting, UITheme.coins(Progress.coins)]
	var buy := _clear("Buy")
	_heading(buy, "FOR SALE  (goes in your bag)")
	for id in Progress.ITEMS:
		var price := int(Progress.ITEMS[id].get("buy", 0))
		if price > 0 and _sells(Progress.ITEMS[id]):
			_row(buy, "%s  -  %s" % [Progress.item_display_name(id), UITheme.coins(price)], "Buy", _buy_item.bind(String(id), price), Progress.coins >= price and not Progress.bag_full())
	if vendor == "nell":
		_note(buy, "Nell pays half as much again for fish as anyone else. See the Sell tab.")
		_refresh_sell()
		_refresh_clothes()
		_refresh_property()
		return
	_heading(buy, "GETTING ABOUT")
	if Progress.bike.get("owned", false):
		_note(buy, "Bicycle - yours already. (\"Treat her gently, she's older than me.\")")
	else:
		_row(buy, "Bicycle  -  %d coins  (left outside the shop)" % Progress.BIKE_PRICE, "Buy", _buy_bike, Progress.coins >= Progress.BIKE_PRICE)
	for outdoor in [false, true]:
		_heading(buy, "GARDEN  (anywhere round a home you own)" if outdoor else "FURNITURE  (for a home you own)")
		for f in Progress.FURNITURE:
			if bool(Progress.FURNITURE[f].get("outdoor", false)) != outdoor:
				continue
			var fp := int(Progress.FURNITURE[f]["price"])
			var have := int(Progress.furniture.get(f, 0))
			_row(buy, "%s  -  %d coins%s" % [Progress.FURNITURE[f]["name"], fp, ("   (%d in storage)" % have) if have > 0 else ""], "Buy", _buy_furniture.bind(String(f), fp), Progress.coins >= fp)
	_refresh_sell()
	_refresh_clothes()
	_refresh_property()


func _buy_item(item_id: String, price: int) -> void:
	if not Progress.bag_full() and Progress.spend(price):
		Progress.add_to_bag(item_id, "", true)
		_be_nice()


func _buy_bike() -> void:
	var pt := get_tree().get_first_node_in_group("pastimes") as Pastimes
	if pt and Progress.spend(Progress.BIKE_PRICE):
		pt.give_bike()
		_greeting = "Mabel: \"She's outside, leaning on the wall. Mind the brakes. Well. Brake.\""
		_refresh()


func _buy_furniture(furn_id: String, price: int) -> void:
	if Progress.spend(price):
		Progress.add_furniture(furn_id)
		EventBus.notify.emit("%s bought. It's in storage: open your bag (I) -> Home, in a home you own." % Progress.FURNITURE[furn_id]["name"])
		_be_nice()


func _be_nice() -> void:
	if _mabel_here() and _mabel().player_affinity < 0.5:
		_mabel().change_affinity(0.01)


func _refresh_sell() -> void:
	var list := _clear("Sell")
	var any := false
	for i in range(Progress.bag.size() - 1, -1, -1):
		var e: Dictionary = Progress.bag[i]
		var price := Progress.sell_price(e["id"], e["name"])
		if vendor == "nell":
			if not String(e["id"]).contains("fish"):
				continue
			price = int(ceil(price * NELL_FISH_BONUS))
		if price > 0:
			any = true
			_row(list, "%s  -  %s" % [e["name"], UITheme.coins(price)], "Sell", _sell.bind(i, price))
	if not any and vendor == "nell":
		_note(list, "No fish in your bag. Nell only buys fish (raw or cooked) - but she pays well. Catch some and bag them with Q.")
	elif not any:
		_note(list, "Nothing to sell. Mabel buys fish, cooking, carrots, apples, bread... even old boots. Bag things with Q, then come back.")
	else:
		_note(list, "Cooked food sells for more as your Cooking skill grows.")


func _sell(index: int, price: int) -> void:
	Progress.remove_from_bag(index)
	Progress.add_coins(price)
	SoundBank.play("click", null, -6.0, 1.8)


func _refresh_clothes() -> void:
	var list := _clear("Clothes")
	_heading(list, "HATS")
	for h in Progress.HATS:
		var spec: Dictionary = Progress.HATS[h]
		if spec.has("reward") or int(spec["price"]) <= 0 or not _sells(spec):
			continue
		if Progress.hats.has(h):
			_row(list, "%s  (yours)" % spec["name"], "", Callable())
		else:
			_row(list, "%s  -  %d coins" % [spec["name"], spec["price"]], "Buy & wear", _buy_hat.bind(String(h), int(spec["price"])), Progress.coins >= int(spec["price"]))
	if vendor == "nell":
		return
	_heading(list, "JACKETS")
	for j in Progress.JACKETS:
		var js: Dictionary = Progress.JACKETS[j]
		if js.has("reward"):
			continue
		if Progress.jackets.has(j):
			_row(list, "%s  (yours)" % js["name"], "", Callable())
		else:
			_row(list, "%s  -  %d coins" % [js["name"], js["price"]], "Buy & wear", _buy_jacket.bind(String(j), int(js["price"])), Progress.coins >= int(js["price"]))
	_note(list, "Change what you're wearing any time from your bag (I) -> Outfit.")


func _buy_hat(h: String, price: int) -> void:
	if Progress.spend(price):
		Progress.hats.append(h)
		Progress.wear(h, Progress.jacket)
		DiscoveryManager.find_secret("dressed_up")
		_be_nice()


func _buy_jacket(j: String, price: int) -> void:
	if Progress.spend(price):
		Progress.jackets.append(j)
		Progress.wear(Progress.hat, j)
		DiscoveryManager.find_secret("dressed_up")


func _refresh_property() -> void:
	var list := _clear("Property")
	for id in Progress.HOMES_FOR_SALE:
		var spec: Dictionary = Homes.HOMES[id]
		var price: int = spec["price"]
		_heading(list, String(spec["name"]).to_upper())
		if Progress.owns(id):
			_note(list, "Yours!")
		else:
			_note(list, String(spec["blurb"]))
			_row(list, "Price: %d coins" % price, "Buy it", _buy_house.bind(String(id)), Progress.coins >= price)
	_heading(list, "R.'S CABIN")
	_note(list, "Yours, as R. wanted." if Progress.owns("cabin") else "Not for sale. \"R. left it to whoever turned up next. Read the letter on the table.\"")


func _buy_house(home_id: String) -> void:
	var homes := get_tree().get_first_node_in_group("homes") as Homes
	if homes and homes.buy_house(home_id):
		_greeting = ("Mabel" if vendor == "mabel" else "Nell") + ": \"Oh, wonderful! Welcome home, love.\""
		_refresh()
