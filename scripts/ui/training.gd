class_name Training
extends CanvasLayer
## A new game's first minute: three small lessons at the bottom of the screen, one at a
## time, each ticked off by doing it - walk, jump, then step into first person.
## You start in third person (so the intro shows you); V switches. Shown once per save.

const STEPS := [
	["Walk around", "W A S D"],
	["Jump", "Space"],
	["See through your own eyes", "V   (press it again any time to switch back)"],
]

var _player: Player
var _step := -1
var _start_pos := Vector3.ZERO
var _start_fp := false
var _panel: PanelContainer
var _title: Label
var _keys: Label
var _count: Label
var _done_t := -1.0


func _ready() -> void:
	layer = 6
	_player = get_tree().get_first_node_in_group("player") as Player
	if _player:
		_player.camera_rig._set_first_person(false, false)  # the intro shows you; you'll learn V in a moment (setting kept)
	var hud := get_tree().current_scene.get_node_or_null("HUD")
	if hud and hud.has_method("hide_hint"):
		hud.call("hide_hint")  # (the long controls list would crowd the lessons)
	var root := Control.new()
	root.theme = UITheme.get_theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.07, 0.06, 0.72)
	sb.border_color = Color(1.0, 0.8, 0.4, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(14)
	_panel.add_theme_stylebox_override("panel", sb)
	root.add_child(_panel)
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -260
	_panel.offset_right = 260
	_panel.offset_top = -150
	_panel.offset_bottom = -40
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	_panel.add_child(v)
	_count = UITheme.make_label("", 14)
	_count.modulate = Color(1.0, 0.82, 0.45)
	_title = UITheme.make_label("", 26, true)
	_keys = UITheme.make_label("", 18)
	_keys.modulate = Color(0.9, 0.95, 1.0)
	for l in [_count, _title, _keys]:
		(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	_panel.visible = false


func _process(delta: float) -> void:
	if _player == null:
		queue_free()
		return
	var cs := get_tree().current_scene.get_node_or_null("Cutscene")
	var busy: bool = EventBus.input_locked or (cs != null and bool(cs.call("is_running")))
	_panel.visible = not busy
	if busy:
		return
	if _done_t >= 0.0:
		_done_t -= delta
		if _done_t <= 0.0:
			var tw := create_tween()
			tw.tween_property(_panel, "modulate:a", 0.0, 0.8)
			tw.tween_callback(queue_free)
			_done_t = 999.0
		return
	if _step < 0:
		_next()
		return
	var done := false
	match _step:
		0: done = _player.global_position.distance_to(_start_pos) > 3.0
		1: done = not _player.is_on_floor() and _player.velocity.y > 1.5
		2: done = _player.camera_rig.first_person != _start_fp
	if done:
		SoundBank.play("chime", null, -14.0, 1.4)
		_next()


func _next() -> void:
	_step += 1
	_start_pos = _player.global_position
	_start_fp = _player.camera_rig.first_person
	if _step >= STEPS.size():
		Story.flags["trained"] = true
		_count.text = ""
		_title.text = "You've got it."
		_keys.text = "Every control is in the pause menu (Esc)."
		_done_t = 4.0
		return
	_count.text = "%d / %d" % [_step + 1, STEPS.size()]
	_title.text = STEPS[_step][0]
	_keys.text = STEPS[_step][1]
	var tw := create_tween()  # a little pop for each new lesson
	_panel.scale = Vector2.ONE
	_panel.modulate.a = 0.0
	tw.tween_property(_panel, "modulate:a", 1.0, 0.3)


## For tests: which lesson is showing (0..2, 3 = finished).
func step() -> int:
	return _step
