extends Node
## Procedural sound effects (autoload "SoundBank").
##
## There are no audio files yet, so every sound is synthesised from sine waves
## and filtered noise when the game starts. To replace one with a real
## recording later, just put an AudioStream into `_streams[name]` instead.
##
## Usage: SoundBank.play("chime")                  -> plays flat (UI) sound
##        SoundBank.play("thud", some_position)    -> plays in 3D at a point

const RATE := 22050

var _streams: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _last_played := {}   ## name -> [msec, position]
var _playing := {}       ## name -> how many are sounding now
const MAX_SAME := 5


func _ready() -> void:
	_rng.seed = 4242
	_streams["chime"] = _wav(_chime())
	_streams["bell"] = _wav(_tone(330.0, 3.0, 1.4, [[1.0, 1.0], [2.0, 0.5], [2.76, 0.35], [5.4, 0.15], [0.5, 0.3]], 0.35))
	_streams["pickup"] = _wav(_sweep(520.0, 900.0, 0.08, 30.0, 0.35))
	_streams["thud"] = _wav(_thud(110.0, 50.0, 0.25))
	_streams["knock"] = _wav(_concat([_thud(170.0, 120.0, 0.14), _silence(0.08), _thud(170.0, 120.0, 0.14)]))
	_streams["whoosh"] = _wav(_noise_burst(0.32, 0.12, true))
	_streams["splash"] = _wav(_splash())
	_streams["door"] = _wav(_creak())
	_streams["click"] = _wav(_noise_burst(0.025, 0.9, false, 0.5))
	_streams["boing"] = _wav(_boing())
	_streams["quack"] = _wav(_concat([_quack(), _silence(0.07), _quack()]))
	_streams["plip"] = _wav(_sweep(1400.0, 650.0, 0.14, 22.0, 0.4))
	_streams["static"] = _wav(_noise_burst(0.7, 0.85, false, 0.22))
	_streams["paper"] = _wav(_concat([_noise_burst(0.09, 0.6, true, 0.25), _noise_burst(0.12, 0.5, true, 0.2)]))
	_streams["chirp"] = _wav(_concat([_sweep(2800.0, 4200.0, 0.06, 20.0, 0.25), _silence(0.04), _sweep(3000.0, 4400.0, 0.05, 20.0, 0.22), _silence(0.05), _sweep(3200.0, 3900.0, 0.07, 18.0, 0.2)]))
	_streams["hoot"] = _wav(_concat([_soft_tone(380.0, 0.35), _silence(0.12), _soft_tone(360.0, 0.5)]))
	_streams["step_grass"] = _wav(_noise_burst(0.09, 0.25, true, 0.3))
	_streams["step_gravel"] = _wav(_concat([_noise_burst(0.03, 0.7, false, 0.3), _noise_burst(0.07, 0.55, true, 0.25)]))
	_streams["step_wood"] = _wav(_thud(190.0, 140.0, 0.09))
	_streams["step_water"] = _wav(_noise_burst(0.16, 0.35, true, 0.3))
	_streams["smash"] = _wav(_smash())
	# Animals (Milestone 6)
	_streams["meow"] = _wav(_voiced(0.55, func(t: float) -> float: return 520.0 + 260.0 * sin(PI * minf(t / 0.4, 1.0)) - 200.0 * t, 0.22, 3))
	_streams["purr"] = _wav(_purr())
	_streams["bark"] = _wav(_concat([_voiced(0.13, func(t: float) -> float: return 380.0 - 900.0 * t, 0.35, 6), _silence(0.12), _voiced(0.12, func(t: float) -> float: return 400.0 - 900.0 * t, 0.3, 6)]))
	_streams["yip"] = _wav(_concat([_voiced(0.09, func(t: float) -> float: return 900.0 + 3000.0 * t, 0.2, 4), _silence(0.08), _voiced(0.12, func(t: float) -> float: return 1100.0 - 1500.0 * t, 0.2, 4)]))
	_streams["ribbit"] = _wav(_concat([_ribbit(), _silence(0.05), _ribbit()]))
	_streams["snort"] = _wav(_noise_burst(0.22, 0.35, false, 0.4))
	_streams["flutter"] = _wav(_flutter())
	_streams["munch"] = _wav(_concat([_noise_burst(0.06, 0.5, true, 0.25), _silence(0.06), _noise_burst(0.06, 0.45, true, 0.22), _silence(0.07), _noise_burst(0.05, 0.5, true, 0.2)]))
	_streams["festival_tune"] = _wav(_festival_tune(), true)
	_streams["hum"] = _wav(_hum_loop(), true)
	_streams["wind"] = _wav(_wind_loop(), true)
	_streams["crickets"] = _wav(_cricket_loop(), true)
	_streams["rain"] = _wav(_rain_loop(), true)
	_streams["waves"] = _wav(_waves_loop(), true)
	# Achievement: a bright little rising fanfare. Secret: a soft, sparkly twinkle.
	var bell := [[1.0, 1.0], [2.0, 0.4], [3.0, 0.15]]
	_streams["achieve"] = _wav(_concat([_tone(523.0, 0.11, 6.0, bell, 0.3), _tone(659.0, 0.11, 6.0, bell, 0.3), _tone(784.0, 0.11, 6.0, bell, 0.3), _tone(1047.0, 0.7, 3.0, bell, 0.34)]))
	var glass := [[1.0, 1.0], [2.76, 0.3]]
	_streams["secret"] = _wav(_concat([_tone(1568.0, 0.14, 9.0, glass, 0.16), _tone(2093.0, 0.14, 9.0, glass, 0.14), _tone(1760.0, 0.5, 5.0, glass, 0.15)]))
	# A safety net on the master bus: nothing (sounds + music + voices together) can clip.
	var has_limiter := false
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) is AudioEffectHardLimiter:
			has_limiter = true
	if not has_limiter:
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -1.5
		AudioServer.add_bus_effect(0, lim)
	if "--soundcheck" in OS.get_cmdline_user_args():  # (DevTools isn't loaded yet)
		for k in _streams:
			print("SOUND %-14s gain %5.1f dB" % [k, float((_streams[k] as AudioStream).get_meta("gain_db", 0.0))])


# --- Babble (villager voices) -------------------------------------------------

## Vowel formants (F1, F2 in Hz) - what makes an "ah" sound different from an "ee".
const VOWELS := {"a": Vector2(730, 1090), "e": Vector2(530, 1840), "i": Vector2(300, 2250), "o": Vector2(570, 840), "u": Vector2(320, 870)}
const VOWEL_OF := {"a": "a", "e": "e", "i": "i", "y": "i", "o": "o", "u": "u", "w": "u"}


## Each villager's voice is its own little instrument, built from their profile:
##   voice_pitch   how high (also sets the speaking note)
##   voice_timbre  vocal-tract size: < 1 big and hollow, > 1 small and bright
##   voice_bright  how buzzy (low = mellow and round, high = nasal and sharp)
##   voice_breath  air in the voice (0 clean .. 1 raspy whisper)
##   voice_wobble  vibrato (old, nervous or theatrical voices)
##   voice_length  syllable length (< 1 clipped, > 1 drawled)
##   voice_lilt    how much the pitch hops between syllables (sing-song)
var _voices: Dictionary = {}  ## profile id -> {vowel: [plain, with click]}


## Build a villager's voice ahead of time (at load), so their first words don't stutter.
func warm_voice(p: NPCProfile) -> void:
	_voice_set(p)


func _voice_set(p: NPCProfile) -> Dictionary:
	if not _voices.has(p.id):
		var vset := {}
		for v in VOWELS:
			var f: Vector2 = VOWELS[v]
			vset[v] = [_wav(_syllable(p, f, false)), _wav(_syllable(p, f, true))]
		_voices[p.id] = vset
	return _voices[p.id]


## One babble syllable in this voice, shaped towards a vowel (formants F1/F2).
func _syllable(p: NPCProfile, formants: Vector2, click: bool) -> PackedFloat32Array:
	var dur := 0.085 * p.voice_length
	var f0 := 220.0 * p.voice_pitch
	var f1 := formants.x * p.voice_timbre
	var f2 := formants.y * p.voice_timbre
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var type := p.voice_type
	# The instrument: which harmonics, and how the voice is shaped.
	#   hum     soft and round, almost a sine        buzz   bright sawtooth buzz
	#   reed    odd harmonics only: nasal, oboe-ish  growl  low buzz with a rumbling flutter
	#   croak   very low, gravelly pulses            whistle  pure airy tone, no vowels
	#   chirp   plinky, each syllable swoops up      warble  sung, with a big vibrato
	var count := int(clampf(4500.0 / f0, 4.0, 28.0))
	if type == "hum" or type == "whistle":
		count = 3
	var weights: Array[float] = []
	var total := 0.0
	var rolloff := lerpf(1.1, 0.35, p.voice_bright)
	var formant_amt := 0.0 if type == "whistle" else (0.4 if type == "hum" else 1.0)
	for h in range(1, count + 1):
		var hf := f0 * h
		var shape := pow(h, -rolloff)
		if type == "reed" and h % 2 == 0:
			shape *= 0.08  # odd harmonics only
		elif type == "hum" or type == "whistle":
			shape = pow(h, -2.5)
		var w := shape * lerpf(1.0, exp(-pow((hf - f1) / 140.0, 2.0)) + 0.7 * exp(-pow((hf - f2) / 220.0, 2.0)) + 0.05, formant_amt)
		weights.append(w)
		total += w
	var glide := p.voice_glide + (0.55 if type == "chirp" else 0.0)
	var phase := 0.0
	var noise := 0.0
	for i in n:
		var t := float(i) / RATE
		var u := t / dur
		var vib := 1.0 + (p.voice_wobble + (0.6 if type == "warble" else 0.0)) * 0.05 * sin(TAU * 6.5 * t)
		var bend := 1.0 + glide * (u - 0.3)  # each syllable swoops up (glide > 0) or sags down (< 0)
		phase += TAU * f0 * vib * bend / RATE
		var s := 0.0
		for h in weights.size():
			s += sin(phase * (h + 1)) * weights[h]
		s /= total
		match type:
			"growl":
				s *= 0.55 + 0.45 * sin(TAU * 32.0 * t)  # rumbling flutter
			"croak":
				s *= 1.0 if fmod(t * 38.0 + _rng.randf() * 0.15, 1.0) < 0.45 else 0.15  # gravelly pulses
		# Breath: filtered noise riding on the voice.
		noise = lerpf(noise, _rng.randf_range(-1.0, 1.0), 0.6 if type == "whistle" else 0.35)
		var breath := p.voice_breath + (0.25 if type == "whistle" else 0.0)
		s = s * (1.0 - breath * 0.45) + noise * breath * 0.35
		var env: float
		if type == "chirp":
			env = minf(t / 0.004, 1.0) * exp(-u * 4.0)  # plinky: quick attack, fast fade
		elif type == "warble" or type == "hum":
			env = sin(PI * minf(u, 1.0))  # smooth swell
		else:
			env = minf(t / 0.012, 1.0) * pow(maxf(1.0 - u, 0.0), 0.6)
		out[i] = s * env * 0.6
		if click and t < 0.008:
			out[i] += _rng.randf_range(-0.25, 0.25) * (1.0 - t / 0.008)
	return out


func _vowel_at(text: String, index: int) -> String:
	for k in range(index, mini(index + 6, text.length())):
		var c := text[k].to_lower()
		if VOWEL_OF.has(c):
			return VOWEL_OF[c]
	return "a"


## A syllable's pitch: the voice's own lilt, plus a lift near a question mark.
func _syllable_pitch(text: String, index: int, p: NPCProfile) -> float:
	var q := text.find("?", index)
	var lift := 1.12 if q != -1 and q - index < 6 else 1.0
	return (1.0 + _rng.randf_range(-p.voice_lilt, p.voice_lilt)) * lift


## Render a whole babbled line to samples (for previews / --voicesample), the
## same way it sounds in game: one syllable per few letters, pauses at punctuation.
func render_babble(text: String, p: NPCProfile) -> PackedFloat32Array:
	var vset := _voice_set(p)
	var out := PackedFloat32Array()
	var cursor := 0.0
	var parts: Array = []
	var i := 0
	while i < text.length():
		var c := text[i]
		if c in ".,!?;:-":
			cursor += 0.12
		elif c != " ":
			var w: AudioStreamWAV = vset[_vowel_at(text, i)][1 if _rng.randf() < 0.45 else 0]
			parts.append([cursor, w, _syllable_pitch(text, i, p)])
			cursor += _rng.randf_range(0.85, 1.2) / p.voice_speed
		i += 3
	out.resize(int((cursor + 0.4) * RATE))
	for prt in parts:
		var data: PackedByteArray = (prt[1] as AudioStreamWAV).data
		var src := PackedFloat32Array()
		src.resize(data.size() / 2)
		for s in src.size():
			src[s] = data.decode_s16(s * 2) / 32000.0
		var start := int(float(prt[0]) * RATE)
		var ratio: float = prt[2]
		for j in int(src.size() / ratio):
			var sp := j * ratio
			var a := int(sp)
			if start + j < out.size():
				out[start + j] += lerpf(src[a], src[mini(a + 1, src.size() - 1)], sp - a)
	return out


func save_wav(samples: PackedFloat32Array, path: String) -> void:
	_wav(samples).save_to_wav(path)


## Say one syllable of `text` (the vowel nearest `index` picks the sound) in a
## villager's voice. `at` = Vector3 for a voice out in the world, null for the
## dialogue window.
func babble(text: String, index: int, p: NPCProfile, at: Variant = null, volume_db := -4.0) -> void:
	var s: AudioStream = _voice_set(p)[_vowel_at(text, index)][1 if _rng.randf() < 0.45 else 0]
	var pitch := _syllable_pitch(text, index, p)
	if at is Vector3:
		var p3 := AudioStreamPlayer3D.new()
		p3.bus = "Voices"
		p3.stream = s
		p3.volume_db = volume_db
		p3.pitch_scale = pitch
		p3.unit_size = 5.0
		p3.max_distance = 30.0
		add_child(p3)
		p3.global_position = at
		p3.finished.connect(p3.queue_free)
		p3.play()
	else:
		var p2 := AudioStreamPlayer.new()
		p2.bus = "Voices"
		p2.stream = s
		p2.volume_db = volume_db
		p2.pitch_scale = pitch
		add_child(p2)
		p2.finished.connect(p2.queue_free)
		p2.play()

## Play a sound by name. Pass a Vector3 as `at` for a positional 3D sound.
func play(sound_name: String, at: Variant = null, volume_db := 0.0, pitch := 1.0) -> void:
	var s: AudioStream = _streams.get(sound_name)
	if s == null:
		push_warning("SoundBank: unknown sound '%s'" % sound_name)
		return
	# The same sound twice in a blink (or too many at once) just adds up to a loud mess.
	var now := Time.get_ticks_msec()
	var last: Array = _last_played.get(sound_name, [-1000, null])
	if now - int(last[0]) < 45 and (at == null or last[1] == null or (at as Vector3).distance_to(last[1]) < 4.0):
		return
	if int(_playing.get(sound_name, 0)) >= MAX_SAME:
		return
	_last_played[sound_name] = [now, at]
	_playing[sound_name] = int(_playing.get(sound_name, 0)) + 1
	volume_db += float(s.get_meta("gain_db", 0.0))
	if at is Vector3:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Effects"
		p.stream = s
		p.volume_db = volume_db
		p.pitch_scale = pitch
		p.unit_size = 8.0
		p.max_distance = 90.0
		add_child(p)
		p.global_position = at
		p.finished.connect(_done.bind(p, sound_name))
		p.play()
	else:
		var p2 := AudioStreamPlayer.new()
		p2.bus = "Effects"
		p2.stream = s
		p2.volume_db = volume_db
		p2.pitch_scale = pitch
		add_child(p2)
		p2.finished.connect(_done.bind(p2, sound_name))
		p2.play()


func _done(p: Node, sound_name: String) -> void:
	_playing[sound_name] = maxi(int(_playing.get(sound_name, 1)) - 1, 0)
	p.queue_free()


func get_stream(sound_name: String) -> AudioStream:
	return _streams.get(sound_name)


# --- Synthesis helpers -----------------------------------------------------

func _wav(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var gain_db := _loudness_gain(samples, loop)
	if loop and gain_db < 0.0:
		# Loops are played by their own players (ambience, rain, hums): bake the level in.
		var k := db_to_linear(gain_db)
		for i in samples.size():
			samples[i] *= k
		gain_db = 0.0
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	w.set_meta("gain_db", gain_db)
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w


## Keep everything at a comfortable level: measure how loud a sound is (RMS over
## its audible part) and turn the loud ones down to a common level, never up.
## Peaks are kept below -3 dB so nothing clips.
const TARGET_RMS_DB := -21.0
const TARGET_LOOP_DB := -25.0


func _loudness_gain(samples: PackedFloat32Array, loop: bool) -> float:
	var sum := 0.0
	var n := 0
	var peak := 0.0
	for v in samples:
		var a := absf(v)
		peak = maxf(peak, a)
		if a > 0.01:
			sum += v * v
			n += 1
	if n == 0 or peak <= 0.0:
		return 0.0
	var rms_db := 10.0 * log(sum / n) / log(10.0)
	var peak_db := 20.0 * log(minf(peak, 1.0)) / log(10.0)
	var g := minf(0.0, (TARGET_LOOP_DB if loop else TARGET_RMS_DB) - rms_db)
	return minf(g, -3.0 - peak_db)


func _silence(dur: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(dur * RATE))
	return out


func _concat(parts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for p in parts:
		out.append_array(p)
	return out


func _tone(freq: float, dur: float, decay: float, partials: Array, vol: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var s := 0.0
		for p in partials:
			s += sin(TAU * freq * float(p[0]) * t) * float(p[1])
		out[i] = s * minf(t / 0.004, 1.0) * exp(-t * decay) * vol
	return out


func _soft_tone(freq: float, dur: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var env := sin(PI * t / dur)
		out[i] = (sin(TAU * freq * t) + 0.2 * sin(TAU * freq * 2.0 * t)) * env * 0.3
	return out


func _sweep(f0: float, f1: float, dur: float, decay: float, vol: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := lerpf(f0, f1, t / dur)
		phase += TAU * f / RATE
		out[i] = sin(phase) * minf(t / 0.003, 1.0) * exp(-t * decay) * vol
	return out


func _chime() -> PackedFloat32Array:
	var out := _silence(1.5)
	var notes := [1046.5, 1318.5, 1568.0]
	for k in notes.size():
		var start := int(k * 0.11 * RATE)
		var note := _tone(notes[k], 1.2, 4.0, [[1.0, 1.0], [2.0, 0.25]], 0.22)
		for i in note.size():
			if start + i < out.size():
				out[start + i] += note[i]
	return out


func _thud(f0: float, f1: float, dur: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * lerpf(f0, f1, t / dur) / RATE
		var click := _rng.randf_range(-1.0, 1.0) * exp(-t * 300.0) * 0.3
		out[i] = (sin(phase) * exp(-t * 18.0) * 0.7) + click
	return out


## Filtered noise. `bright` 0..1 controls the low-pass filter.
func _noise_burst(dur: float, bright: float, hump: bool, vol := 0.35) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var y := 0.0
	for i in n:
		var t := float(i) / RATE
		y += bright * (_rng.randf_range(-1.0, 1.0) - y)
		var env := sin(PI * t / dur) if hump else exp(-t * 6.0 / dur)
		out[i] = y * env * vol
	return out


func _splash() -> PackedFloat32Array:
	var dur := 0.7
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var y := 0.0
	for i in n:
		var t := float(i) / RATE
		var a := lerpf(0.6, 0.05, t / dur)
		y += a * (_rng.randf_range(-1.0, 1.0) - y)
		var bubble := sin(TAU * (600.0 + 400.0 * sin(t * 40.0)) * t) * 0.08 * exp(-t * 5.0)
		out[i] = (y * 0.6 + bubble) * minf(t / 0.01, 1.0) * exp(-t * 4.5)
	return out


func _creak() -> PackedFloat32Array:
	var dur := 0.55
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := 170.0 + 50.0 * sin(t * 9.0) + 30.0 * t
		phase += TAU * f / RATE
		var saw := fmod(phase / TAU, 1.0) * 2.0 - 1.0
		out[i] = saw * sin(PI * t / dur) * 0.12
	return out


func _boing() -> PackedFloat32Array:
	var dur := 0.5
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := 160.0 * (1.0 + 2.6 * t / dur) + sin(t * 45.0) * 25.0
		phase += TAU * f / RATE
		out[i] = sin(phase) * exp(-t * 4.0) * 0.4
	return out


func _quack() -> PackedFloat32Array:
	var dur := 0.18
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var y := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * lerpf(420.0, 300.0, t / dur) / RATE
		var sq := 1.0 if sin(phase) > 0.0 else -1.0
		y += 0.35 * (sq - y)
		out[i] = y * sin(PI * t / dur) * 0.25
	return out


## A "voice": a buzzy tone with a few harmonics whose pitch follows `pitch_at(t)`.
func _voiced(dur: float, pitch_at: Callable, vol: float, harmonics: int) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * float(pitch_at.call(t)) / RATE
		var s := 0.0
		for h in range(1, harmonics + 1):
			s += sin(phase * h) / h
		var env := minf(t / 0.02, 1.0) * minf((dur - t) / 0.05, 1.0)
		out[i] = s * env * vol
	return out


func _purr() -> PackedFloat32Array:
	var dur := 1.2
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var y := 0.0
	for i in n:
		var t := float(i) / RATE
		y += 0.08 * (_rng.randf_range(-1.0, 1.0) - y)
		var am := 0.5 + 0.5 * sin(TAU * 24.0 * t)
		out[i] = (y * 3.0 + sin(TAU * 48.0 * t) * 0.3) * am * sin(PI * t / dur) * 0.35
	return out


func _ribbit() -> PackedFloat32Array:
	var dur := 0.14
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var pulses := 0.5 + 0.5 * signf(sin(TAU * 70.0 * t))
		out[i] = sin(TAU * 260.0 * t) * pulses * sin(PI * t / dur) * 0.35
	return out


func _flutter() -> PackedFloat32Array:
	var dur := 0.4
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var y := 0.0
	for i in n:
		var t := float(i) / RATE
		y += 0.4 * (_rng.randf_range(-1.0, 1.0) - y)
		var beats := maxf(sin(TAU * 18.0 * t), 0.0)
		out[i] = y * beats * exp(-t * 3.0) * 0.35
	return out


## A jaunty little folk tune for Lantern Night (loops seamlessly).
## Plucked melody over a simple oom-pah bass, in C major.
func _festival_tune() -> PackedFloat32Array:
	var bpm := 132.0
	var beat := 60.0 / bpm
	# Melody: [semitones above C5 (-99 = rest), length in beats]
	var melody := [[0, 1], [4, 1], [7, 1], [4, 1], [5, 1], [9, 1], [7, 2],
		[4, 1], [5, 1], [7, 1], [9, 1], [7, 1], [4, 1], [2, 2],
		[0, 1], [4, 1], [7, 1], [12, 1], [11, 1], [9, 1], [7, 2],
		[5, 1], [4, 1], [2, 1], [4, 1], [0, 2], [-99, 2]]
	var bass := [0, 7, 5, 7, 0, 7, 5, 7, 0, 7, 5, 7, 5, 7, 0, 0]  # one per 2 beats
	var total_beats := 32.0
	var n := int(total_beats * beat * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var t0 := 0.0
	for note in melody:
		var semis: int = note[0]
		var length: float = float(note[1]) * beat
		if semis != -99:
			var f := 523.25 * pow(2.0, semis / 12.0)
			var start := int(t0 * RATE)
			var count := int(length * RATE)
			for i in count:
				if start + i >= n:
					break
				var t := float(i) / RATE
				var env := minf(t / 0.005, 1.0) * exp(-t * 5.0)
				out[start + i] += (sin(TAU * f * t) + 0.3 * sin(TAU * f * 2.0 * t)) * env * 0.16
		t0 += length
	for bi in bass.size():
		var f2 := 130.81 * pow(2.0, int(bass[bi]) / 12.0)
		for half in 2:
			var start2 := int((bi * 2 + half) * beat * RATE)
			var freq := f2 if half == 0 else f2 * 1.5
			for i in int(beat * 0.9 * RATE):
				if start2 + i >= n:
					break
				var t := float(i) / RATE
				out[start2 + i] += sin(TAU * freq * t) * exp(-t * 7.0) * 0.14
	return out


## Pottery breaking: a sharp crack of noise plus a few tinkly bits.
func _smash() -> PackedFloat32Array:
	var dur := 0.6
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var y := 0.0
	var tinkles: Array = []
	for i in 5:
		tinkles.append([_rng.randf_range(0.02, 0.35), _rng.randf_range(2500.0, 5000.0)])
	for i in n:
		var t := float(i) / RATE
		y += 0.8 * (_rng.randf_range(-1.0, 1.0) - y)
		var s := y * exp(-t * 18.0) * 0.6
		for tk in tinkles:
			var st: float = tk[0]
			if t > st:
				s += sin(TAU * float(tk[1]) * (t - st)) * exp(-(t - st) * 40.0) * 0.12
		out[i] = s
	return out


func _hum_loop() -> PackedFloat32Array:
	var dur := 2.0
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var am := 0.75 + 0.25 * sin(TAU * 0.5 * t)
		out[i] = (sin(TAU * 110.0 * t) + 0.5 * sin(TAU * 165.0 * t) + 0.25 * sin(TAU * 220.0 * t)) * am * 0.18
	return out


func _wind_loop() -> PackedFloat32Array:
	var dur := 4.0
	var fade := 0.5
	var total := int((dur + fade) * RATE)
	var raw := PackedFloat32Array()
	raw.resize(total)
	var y := 0.0
	var y2 := 0.0
	for i in total:
		var t := float(i) / RATE
		var a := 0.02 + 0.015 * sin(TAU * t / dur)
		y += a * (_rng.randf_range(-1.0, 1.0) - y)
		y2 += 0.5 * (y - y2)
		raw[i] = y2 * (3.5 + 1.5 * sin(TAU * t / dur))
	var n := int(dur * RATE)
	var f := int(fade * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = raw[i]
	for i in f:
		var k := float(i) / f
		out[i] = raw[i] * k + raw[n + i] * (1.0 - k)
	return out


## Steady rain: bright filtered noise with soft random drips on top. Loops seamlessly.
func _rain_loop() -> PackedFloat32Array:
	var dur := 3.0
	var n := int(dur * RATE)
	var fade := int(0.3 * RATE)
	var raw := PackedFloat32Array()
	raw.resize(n + fade)
	var y := 0.0
	for i in n + fade:
		y += 0.55 * (_rng.randf_range(-1.0, 1.0) - y)
		var drip := 0.0
		if _rng.randf() < 0.0009:
			drip = _rng.randf_range(0.2, 0.5)
		raw[i] = y * 0.28 + drip
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = raw[i]
	for i in fade:
		var k := float(i) / fade
		out[i] = raw[i] * k + raw[n + i] * (1.0 - k)
	return out


## Waves on the shore: slow swells of low noise.
func _waves_loop() -> PackedFloat32Array:
	var dur := 8.0
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var y := 0.0
	var y2 := 0.0
	for i in n:
		var t := float(i) / RATE
		y += 0.08 * (_rng.randf_range(-1.0, 1.0) - y)
		y2 += 0.3 * (y - y2)
		var swell := pow(0.5 + 0.5 * sin(TAU * t / dur * 2.0 - PI / 2), 2.0)
		out[i] = y2 * (1.0 + swell * 5.0) * 0.5
	return out


func _cricket_loop() -> PackedFloat32Array:
	var dur := 2.0
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var chirp_starts := [0.0, 0.55, 1.2, 1.5]
	for i in n:
		var t := float(i) / RATE
		var env := 0.0
		for s in chirp_starts:
			for p in 3:
				var st: float = s + p * 0.035
				if t >= st and t < st + 0.022:
					env = sin(PI * (t - st) / 0.022)
		out[i] = sin(TAU * 4400.0 * t) * env * 0.12
	return out
