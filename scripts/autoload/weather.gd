extends Node
## The weather (autoload "Weather"): clear, cloudy, rain or fog.
##
## Twice a day (6:00 and 14:00) the weather picks what comes next and slowly
## blends into it. Anything can read the current amounts:
##   Weather.cloud, Weather.rain, Weather.fog   (each 0..1)
## The sky, fog, rain particles and sounds (WeatherView), villagers (they stay
## in when it pours), birds (they hide), frogs (they come out!) and fish (they
## bite more) all react.

signal changed(kind: String)

const KINDS := ["clear", "cloudy", "rain", "fog"]
const DRY_DAYS := 4  ## no rain or fog until day 5 (the first days of a new game)
## How likely each kind is to follow the current one.
const NEXT := {
	"clear": {"clear": 5.0, "cloudy": 3.0, "rain": 1.0, "fog": 0.6},
	"cloudy": {"clear": 2.5, "cloudy": 2.0, "rain": 2.5, "fog": 0.8},
	"rain": {"clear": 1.5, "cloudy": 3.0, "rain": 1.5, "fog": 0.5},
	"fog": {"clear": 3.0, "cloudy": 2.0, "rain": 0.5, "fog": 0.5},
}
## Seasons tilt the odds: showery springs, bright summers, misty autumns, grey winters.
const SEASON_BIAS := [
	{"rain": 1.3, "clear": 1.0},
	{"clear": 1.7, "rain": 0.5, "fog": 0.5},
	{"fog": 1.6, "rain": 1.3, "clear": 0.8},
	{"cloudy": 1.5, "fog": 1.8, "clear": 0.7},
]
const TARGETS := {
	"clear": [0.1, 0.0, 0.0], "cloudy": [0.75, 0.0, 0.1],
	"rain": [0.95, 1.0, 0.25], "fog": [0.55, 0.0, 1.0],
}
## How fast the weather blends, per in-game minute.
const BLEND := 1.0 / 45.0

var kind := "clear"
var cloud := 0.1
var rain := 0.0
var fog := 0.0
## 0..1 how much snow is lying on the ground (set by WeatherView; it only snows in winter).
var snow_cover := 0.0
## The last day it rained (or snowed): a long dry spell ends in rain, and winter opens with snow.
var last_rain_day := 0
const MAX_DRY := 5


## Rain in winter falls as snow.
func is_snowing() -> bool:
	return rain > 0.05 and TimeManager.season() == 3
var _last_hour := -1
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	TimeManager.hour_changed.connect(_on_hour)


func reset() -> void:
	snow_cover = 0.0
	last_rain_day = 0
	set_now("clear")
	_last_hour = TimeManager.get_hour()


## Jump straight to a kind of weather (loading a save, testing).
func set_now(k: String) -> void:
	kind = k
	var t: Array = TARGETS[k]
	cloud = t[0]
	rain = t[1]
	fog = t[2]
	changed.emit(kind)


func is_raining() -> bool:
	return rain > 0.45


func _on_hour(h: int) -> void:
	if h == _last_hour:
		return
	_last_hour = h
	if h == 6 or h == 14:
		if TimeManager.day == 1:
			return  # the first day is always fine: a proper welcome
		var day := TimeManager.day
		var season_start := day - ((day - 1) % TimeManager.SEASON_DAYS)
		var first_snow := TimeManager.season() == 3 and last_rain_day < season_start and h == 14
		var dry_spell := day - maxi(last_rain_day, DRY_DAYS) >= MAX_DRY and h == 14
		if day > DRY_DAYS and kind != "rain" and (first_snow or dry_spell):
			_become("rain")  # every season gets its showers; winter opens with snow
			return
		var options: Dictionary = (NEXT[kind] as Dictionary).duplicate()
		if TimeManager.day <= DRY_DAYS:
			options.erase("rain")  # settling-in days: clouds at most, no rain or fog yet
			options.erase("fog")
		var bias: Dictionary = SEASON_BIAS[TimeManager.season()]
		for k in options:
			options[k] = float(options[k]) * float(bias.get(k, 1.0))
		var total := 0.0
		for k in options:
			total += float(options[k])
		var r := _rng.randf() * total
		for k in options:
			r -= float(options[k])
			if r <= 0.0:
				if k != kind:
					_become(k)
				elif k == "rain":
					last_rain_day = TimeManager.day
				break


func _become(k: String) -> void:
	kind = k
	if k == "rain":
		last_rain_day = TimeManager.day
	changed.emit(kind)
	var lines := {"clear": "The clouds are clearing.", "cloudy": "Clouds are rolling in.", "rain": "It's starting to snow." if TimeManager.season() == 3 else "It's starting to rain.", "fog": "A soft fog is settling over the valley."}
	EventBus.notify.emit(lines[kind])


func _process(delta: float) -> void:
	if not TimeManager.running:
		return
	var minutes := delta * TimeManager.MINUTES_PER_DAY / TimeManager.real_seconds_per_day * TimeManager.effective_speed()
	var step := minf(BLEND * minutes, 1.0)
	var t: Array = TARGETS[kind]
	cloud = move_toward(cloud, t[0], step)
	rain = move_toward(rain, t[1], step)
	fog = move_toward(fog, t[2], step)


func to_dict() -> Dictionary:
	return {"kind": kind, "cloud": cloud, "rain": rain, "fog": fog, "last_rain": last_rain_day}


func from_dict(d: Dictionary) -> void:
	kind = String(d.get("kind", "clear"))
	if not KINDS.has(kind):
		kind = "clear"
	cloud = float(d.get("cloud", 0.1))
	rain = float(d.get("rain", 0.0))
	fog = float(d.get("fog", 0.0))
	last_rain_day = int(d.get("last_rain", TimeManager.day))  # (older saves: count the dry spell from now)
	changed.emit(kind)
