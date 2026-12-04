extends Node
## Gentle music that composes itself as you play (autoload "Music").
##
## A few instruments are synthesised once at startup (a plucked kalimba, a
## soft pad, a bell, a bass). Then, beat by beat, a little melody wanders over
## a scale and chords change every bar. The MOOD - scale, speed, instrument -
## follows the time of day, the weather and where you are. Like many cosy
## games, it plays for a while, then lets the world be quiet for a while.
##
## TO ADD A MOOD: add an entry to MOODS and return its name from _pick_mood().

const RATE := 22050
const BASE_HZ := 220.0  ## every instrument is rendered at A3, then pitched

## scale: semitones from the root. root: semitones from A3. chords: chord roots
## (semitones from the root), one per bar. density: chance of a melody note per beat.
const MOODS := {
	"title": {"scale": [0, 2, 4, 6, 7, 11, 12, 14], "root": 3, "bpm": 66, "lead": "bell", "chords": [0, 2, 0, 7], "density": 0.35, "pad": true},
	"day": {"scale": [0, 2, 4, 7, 9, 12, 14, 16], "root": 3, "bpm": 84, "lead": "pluck", "chords": [0, 9, 5, 7], "density": 0.55, "pad": false},
	"evening": {"scale": [0, 3, 5, 7, 10, 12, 15], "root": 0, "bpm": 70, "lead": "pluck", "chords": [0, 8, 3, 10], "density": 0.4, "pad": true},
	"night": {"scale": [0, 2, 3, 5, 7, 9, 10, 12], "root": 5, "bpm": 56, "lead": "bell", "chords": [0, 10, 3, 5], "density": 0.25, "pad": true},
	"rain": {"scale": [0, 3, 5, 7, 10, 12], "root": -2, "bpm": 60, "lead": "pluck", "chords": [0, 5, 3, 7], "density": 0.3, "pad": true},
	"cove": {"scale": [0, 2, 4, 5, 7, 9, 10, 12, 14], "root": -2, "bpm": 96, "lead": "pluck", "chords": [0, 10, 5, 0], "density": 0.6, "pad": false, "shanty": true},
}

var mood := "title"
var enabled := true
var _samples: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0
var _beat_timer := 0.0
var _beat := 0
var _melody_i := 3
var _session := 0.0        ## seconds left playing (or resting, if negative)
var _fade := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_samples["pluck"] = _wav(_render_pluck())
	_samples["bell"] = _wav(_render_bell())
	_samples["pad"] = _wav(_render_pad())
	_samples["bass"] = _wav(_render_bass())
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		add_child(p)
		_players.append(p)
	_session = 120.0


func _process(delta: float) -> void:
	if not enabled or DisplayServer.get_name() == "headless":
		return
	var want := _pick_mood()
	if want != mood:
		mood = want
		_beat = 0
	# Play for a couple of minutes, then rest - the world has its own music.
	if mood != "title":
		_session -= delta
		if _session < -randf_range(30.0, 70.0):
			_session = randf_range(90.0, 160.0)
	var playing := mood == "title" or _session > 0.0
	_fade = move_toward(_fade, 1.0 if playing and not _hushed() else 0.0, delta * 0.3)
	if _fade <= 0.01:
		return
	var spec: Dictionary = MOODS[mood]
	_beat_timer -= delta
	if _beat_timer > 0.0:
		return
	_beat_timer += 60.0 / float(spec["bpm"])
	_on_beat(spec)


func _pick_mood() -> String:
	var scene := get_tree().current_scene
	if scene == null or not scene.has_node("Player"):
		return "title"
	var p := scene.get_node("Player") as Node3D
	if p.global_position.x > 200.0 and not TimeManager.is_night():
		return "cove"
	if TimeManager.is_night():
		return "night"
	if Weather.rain > 0.5:
		return "rain"
	if TimeManager.is_between(17.0, 20.5):
		return "evening"
	return "day"


## Quiet down for things that bring their own music (Lantern Night in the square).
func _hushed() -> bool:
	var scene := get_tree().current_scene
	if scene == null or not scene.has_node("Player"):
		return false
	var fin := scene.get_node_or_null("Finale")
	if fin and fin.get("_orb") != null:
		return true  # the light is here: let the hum have the moment
	var ev := scene.get_node_or_null("TownEvents") as TownEvents
	if ev and ev.is_active("festival") and TimeManager.get_hours() >= 19.0:
		var p := (scene.get_node("Player") as Node3D).global_position
		return Vector2(p.x, p.z - 15.0).length() < 70.0
	return false


func _on_beat(spec: Dictionary) -> void:
	var scale: Array = spec["scale"]
	var root: int = spec["root"]
	var chords: Array = spec["chords"]
	var bar := int(_beat / 4) % chords.size()
	var in_bar := _beat % 4
	var chord: int = chords[bar]
	if in_bar == 0:
		_note("bass", root + chord - 12, -10.0)
		if spec["pad"]:
			_note("pad", root + chord, -16.0)
			_note("pad", root + chord + 7, -19.0)
	elif spec.get("shanty", false) and in_bar == 2:
		_note("bass", root + chord - 5, -13.0)
	if randf() < float(spec["density"]):
		_melody_i = clampi(_melody_i + [-2, -1, -1, 1, 1, 2, 0][randi() % 7], 0, scale.size() - 1)
		var vel := -8.0 if in_bar == 0 else -11.0
		_note(String(spec["lead"]), root + int(scale[_melody_i]) + 12, vel)
		# Now and then, a quick little grace note.
		if randf() < 0.12 and _melody_i + 1 < scale.size():
			get_tree().create_timer(60.0 / float(spec["bpm"]) * 0.5).timeout.connect(func() -> void:
				_note(String(spec["lead"]), root + int(scale[_melody_i + 1]) + 12, vel - 4.0))
	_beat += 1


func _note(instrument: String, semitones: int, db: float) -> void:
	var p := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = _samples[instrument]
	p.pitch_scale = pow(2.0, semitones / 12.0)
	p.volume_db = db + linear_to_db(maxf(_fade, 0.0001))
	p.play()


# --- Instruments --------------------------------------------------------------------

func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	return w


func _render_pluck() -> PackedFloat32Array:
	var n := int(2.2 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var f := BASE_HZ
		var s := sin(TAU * f * t) + 0.35 * sin(TAU * 2.0 * f * t) * exp(-t * 6.0) + 0.15 * sin(TAU * 3.98 * f * t) * exp(-t * 10.0)
		out[i] = s * minf(t / 0.004, 1.0) * exp(-t * 2.4) * 0.32
	return out


func _render_bell() -> PackedFloat32Array:
	var n := int(3.5 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var f := BASE_HZ
		var s := sin(TAU * f * t) + 0.5 * sin(TAU * 2.76 * f * t) * exp(-t * 2.0) + 0.25 * sin(TAU * 5.4 * f * t) * exp(-t * 4.0)
		out[i] = s * minf(t / 0.003, 1.0) * exp(-t * 1.3) * 0.26
	return out


func _render_pad() -> PackedFloat32Array:
	var dur := 5.0
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var f := BASE_HZ * (1.0 + 0.003 * sin(TAU * 4.5 * t))
		var s := sin(TAU * f * t) + 0.4 * sin(TAU * 2.0 * f * t) + 0.15 * sin(TAU * 3.0 * f * t) + 0.3 * sin(TAU * f * 1.003 * t)
		var env := smoothstep(0.0, 1.2, t) * (1.0 - smoothstep(2.8, dur, t))
		out[i] = s * env * 0.16
	return out


func _render_bass() -> PackedFloat32Array:
	var n := int(1.8 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var f := BASE_HZ
		var s := sin(TAU * f * t) + 0.3 * sin(TAU * 2.0 * f * t) * exp(-t * 4.0)
		out[i] = s * minf(t / 0.01, 1.0) * exp(-t * 2.0) * 0.4
	return out
