class_name Finale
extends CanvasLayer
## Chapter 6's last scene: at the standing stones, after the radio sang, the
## lights come down and you choose - stay in Fernhollow, or go with them for a
## while. Both endings keep the game going; people remember which you chose.

const ASK := "The stones are humming one long note. Above the hill the lights have come down low - lower than you've ever seen - and one of them is close enough to touch, warm as a kitchen window.\n\nA voice you've only ever read, out loud at last:\n\n\"Hello. I'm R. Sorry about the bus. And the letter. And the year.\n\nThey go round, you see. Collecting people who are ready to see further. I went. I don't regret it. But before I left I looked at Fernhollow and thought: somebody should stay, too. Somebody who'd make it better. So I picked you.\n\nYou did. You actually did.\n\nSo now they're asking you what they asked me. Come with us for a while - or stay, and be the reason the lights come back to look.\""
const STAY := "You stay.\n\nR. laughs - a real laugh, surprised and glad. \"Good. Honestly? Good. Someone has to keep Juniper honest.\"\n\nThe light brushes the top of the centre stone and lifts away, slow as a held breath, until it's a star again. Then two stars. Then all of them.\n\nWhen you walk back down into town it's nearly dawn, and every window in Fernhollow is lit. Nobody can explain why they all woke up at once. Nobody minds.\n\nTomorrow night, Mabel declares, there will be lanterns."
const GO := "You go.\n\nIt doesn't feel like flying. It feels like being remembered by something very large and very kind.\n\nYou see the valley from above - the fountain, your farm, the lighthouse beam tilting up to wave. You see further. You see a great deal further.\n\n...\n\nYou wake on the bench at the bus stop, three days later by the clock and much longer by the feeling. There's sand in your boots that isn't from any beach on Earth.\n\nThe road into Fernhollow is lit all the way up. Someone's hung a banner: WELCOME BACK. (Mabel spelled it right on the third try.)"

var _panel: PanelContainer
var _text: Label


func _ready() -> void:
	add_to_group("finale")
	layer = 9
	var root := Control.new()
	root.theme = UITheme.get_theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	root.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(820, 0)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	_panel.add_child(v)
	v.add_child(UITheme.make_label("Where the Hill Meets the Sky", 32, true))
	_text = UITheme.make_label(ASK, 19)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 780
	v.add_child(_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	v.add_child(row)
	for opt in [["Stay in Fernhollow", _choose.bind("stay")], ["Go with them, for a while", _choose.bind("go")]]:
		var b := Button.new()
		b.text = opt[0]
		b.custom_minimum_size = Vector2(320, 52)
		b.pressed.connect(opt[1])
		row.add_child(b)
	_panel.visible = false


## Can the finale happen right now (radio has sung, it's night)?
static func ready_now() -> bool:
	return Story.is_active("radio_sings") and Story.flags.has("radio_sang") and TimeManager.is_night()


func begin() -> void:
	if _panel.visible:
		return
	_panel.visible = true
	EventBus.input_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	SoundBank.play("hum", null, -2.0, 0.7)


func _choose(which: String) -> void:
	_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	EventBus.input_locked = false
	Story.flags["ending_" + which] = true
	if which == "stay":
		Story.flags["festival_next"] = true
		if not Progress.hats.has("star_hat"):
			Progress.hats.append("star_hat")
		EventBus.show_reading.emit("You Stayed", STAY)
	else:
		EventBus.fade_transition.emit(func() -> void:
			TimeManager.advance(TimeManager.MINUTES_PER_DAY * 3.0 - fmod(TimeManager.minutes, TimeManager.MINUTES_PER_DAY) + 7.5 * 60.0 - TimeManager.MINUTES_PER_DAY)
			var world := get_tree().current_scene
			var p := world.get_node("Player") as Player
			var sp := (world.get_node("SpawnPoint") as Node3D).global_position
			p.spawn_at(sp + Vector3(0, 0.5, 0), 0.0)
			EventBus.show_reading.emit("You Went", GO))
	Story.set_flag("ending")
