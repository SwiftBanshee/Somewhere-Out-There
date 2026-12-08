class_name Finale
extends CanvasLayer
## Chapter 6's last scene: at the standing stones, after the radio sang, the
## lights come down and you choose - stay in Fernhollow, or go with them for a
## while. Then the epilogue and The End (Epilogue); after that you can keep playing,
## and people remember which you chose.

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


var _orb: Node3D
var _busy := false


func begin() -> void:
	if _panel.visible or _busy:
		return
	_busy = true
	EventBus.input_locked = true
	# The light comes down: a warm orb sinks out of the sky over the stones while
	# the camera looks up at it, and only then does R. speak.
	var stones := get_tree().current_scene.get_node_or_null("Locations/LookoutHill/StandingStones") as Node3D
	var player := get_tree().get_first_node_in_group("player") as Player
	if stones:
		_orb = _make_orb()
		get_tree().current_scene.add_child(_orb)
		_orb.global_position = stones.global_position + Vector3(0, 60, 0)
		if player:
			player.camera_rig.focus_on(_orb)
		SoundBank.play("swell", null, -2.0, 0.6)
		var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(_orb, "global_position", stones.global_position + Vector3(0, 7, 0), 5.0)
		await tw.finished
		SoundBank.play("bell", null, -6.0, 1.5)
		await get_tree().create_timer(0.8).timeout
	_busy = false
	if Story.flags.has("ending"):
		return  # already decided (e.g. by a test) while the light was coming down
	_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## A glowing ball of light with a soft halo, its own light and a slow pulse.
func _make_orb() -> Node3D:
	var root := Node3D.new()
	root.name = "TheLight"
	for layer in [[1.0, 6.0, 1.0], [2.6, 2.0, 0.35], [5.0, 1.0, 0.12]]:
		var s := SphereMesh.new()
		s.radius = layer[0]
		s.height = layer[0] * 2.0
		s.radial_segments = 16
		s.rings = 8
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(1.0, 0.85, 0.55, layer[2])
		m.emission_enabled = true
		m.emission = Color(1.0, 0.8, 0.5)
		m.emission_energy_multiplier = layer[1]
		s.material = m
		var mi := MeshInstance3D.new()
		mi.mesh = s
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.82, 0.55)
	l.light_energy = 6.0
	l.omni_range = 40.0
	root.add_child(l)
	var pulse := root.create_tween().set_loops()
	pulse.tween_property(root, "scale", Vector3.ONE * 1.12, 1.4).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(root, "scale", Vector3.ONE, 1.4).set_trans(Tween.TRANS_SINE)
	return root


## After the choice, the light either lifts away gently (stay) or swallows the screen (go).
func _send_off_orb(which: String) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if _orb == null:
		return
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	if which == "stay":
		tw.tween_property(_orb, "global_position", _orb.global_position + Vector3(0, 90, 0), 6.0).set_ease(Tween.EASE_IN)
	else:
		tw.tween_property(_orb, "scale", Vector3.ONE * 8.0, 1.2).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if player:
			player.camera_rig.focus_on(null)
		_orb.queue_free()
		_orb = null)


var _which := ""


## The choice is made: say what happened, then (on Continue) the epilogue and The End.
func _choose(which: String) -> void:
	_which = which
	Story.flags["ending_" + which] = true
	_send_off_orb(which)
	if which == "stay":
		Story.flags["festival_next"] = true
		if not Progress.hats.has("star_hat"):
			Progress.hats.append("star_hat")
	Story.set_flag("ending")
	# Same panel, new words, one button.
	var v := _panel.get_child(0) as VBoxContainer
	(v.get_child(0) as Label).text = "You Stayed" if which == "stay" else "You Went"
	_text.text = STAY if which == "stay" else GO
	var row := v.get_child(v.get_child_count() - 1) as HBoxContainer
	for b in row.get_children():
		b.queue_free()
	var go_on := Button.new()
	go_on.text = "Continue"
	go_on.custom_minimum_size = Vector2(320, 52)
	go_on.pressed.connect(finish)
	row.add_child(go_on)
	go_on.grab_focus.call_deferred()


## Off to the epilogue. Going away takes three days; you come back to the bus stop.
func finish() -> void:
	_panel.visible = false
	if _which == "go":
		TimeManager.advance(TimeManager.MINUTES_PER_DAY * 2.0)
		var world := get_tree().current_scene
		var p := world.get_node("Player") as Player
		var sp := (world.get_node("SpawnPoint") as Node3D).global_position
		p.spawn_at(sp + Vector3(0, 0.5, 0), 0.0)
	var ep := get_tree().get_first_node_in_group("epilogue") as Epilogue
	if ep:
		ep.play(_which)
	else:
		EventBus.input_locked = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
