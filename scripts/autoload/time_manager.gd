extends Node
## World clock (autoload "TimeManager").
##
## Everything time-based (sun, lamps, NPC schedules later, shop hours later)
## reads from here or listens to its signals. Weather/seasons can later hook
## into `day_changed` without touching anything else.

signal hour_changed(hour: int)
signal day_changed(day: int)
signal lights_changed(on: bool)
signal period_changed(period: String)
## Emitted when time jumps forward a lot at once (sleeping), so systems like
## villagers can "catch up" instead of walking for hours.
signal time_skipped(minutes: float)

const MINUTES_PER_DAY := 1440.0
const LIGHTS_ON_HOUR := 19.5
const LIGHTS_OFF_HOUR := 6.5
const WARP_MULTIPLIER := 40.0

## How long one in-game day lasts in real seconds (1200 = 20 minutes).
@export var real_seconds_per_day := 1200.0

var minutes := 8.0 * 60.0  ## Minutes since midnight (0..1440).
var day := 1
var time_scale := 1.0
var running := false

var _last_hour := -1
var _lights := false
var _period := ""


func reset(start_hour := 8.0) -> void:
	minutes = start_hour * 60.0
	day = 1
	time_scale = 1.0
	_sync(true)


func _process(delta: float) -> void:
	if not running:
		return
	var speed := time_scale
	if Input.is_action_pressed("time_warp") and not EventBus.input_locked:
		speed *= WARP_MULTIPLIER
	advance(delta * MINUTES_PER_DAY / real_seconds_per_day * speed)


## How fast time is currently running compared to normal (1 = normal, 40 = holding T).
func effective_speed() -> float:
	if not running:
		return 0.0
	var speed := time_scale
	if Input.is_action_pressed("time_warp") and not EventBus.input_locked:
		speed *= WARP_MULTIPLIER
	return speed


## Move the clock forward by some in-game minutes.
func advance(by_minutes: float) -> void:
	if by_minutes > 20.0:
		time_skipped.emit.call_deferred(by_minutes)
	minutes += by_minutes
	while minutes >= MINUTES_PER_DAY:
		minutes -= MINUTES_PER_DAY
		day += 1
		day_changed.emit(day)
	_sync(false)


## Jump forward to the next time the clock shows `hour` (e.g. 7.0 = 07:00).
func skip_to_hour(hour: float) -> void:
	var delta_min := hour * 60.0 - minutes
	if delta_min <= 0.0:
		delta_min += MINUTES_PER_DAY
	advance(delta_min)


func _sync(force: bool) -> void:
	var h := get_hour()
	if force or h != _last_hour:
		_last_hour = h
		hour_changed.emit(h)
	var on := should_lights_be_on()
	if force or on != _lights:
		_lights = on
		lights_changed.emit(on)
	var p := get_period()
	if force or p != _period:
		_period = p
		period_changed.emit(p)


func get_hours() -> float:
	return minutes / 60.0


func get_hour() -> int:
	return int(minutes / 60.0)


func get_minute() -> int:
	return int(minutes) % 60


## Total minutes since the game started - handy for "how long has X lasted".
func total_minutes() -> float:
	return (day - 1) * MINUTES_PER_DAY + minutes


# --- Seasons: a year is four 7-day seasons (day 1-7 spring, 8-14 summer...) ---

const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
const SEASON_DAYS := 7


func season() -> int:
	return int((day - 1) / SEASON_DAYS) % 4


func season_name(s := -1) -> String:
	return SEASONS[season() if s < 0 else s]


## Where we are in the year as a smooth value: 0..4 (2.5 = halfway through autumn).
## The last day of each season blends into the next.
func season_blend() -> float:
	var days := total_minutes() / MINUTES_PER_DAY
	var pos := fmod(days / SEASON_DAYS, 4.0)
	var whole := floorf(pos)
	return whole + smoothstep(1.0 - 1.0 / SEASON_DAYS, 1.0, pos - whole)


func get_clock_text() -> String:
	return "%02d:%02d" % [get_hour(), get_minute()]


func is_night() -> bool:
	var h := get_hours()
	return h >= 20.5 or h < 5.5


func should_lights_be_on() -> bool:
	var h := get_hours()
	return h >= LIGHTS_ON_HOUR or h < LIGHTS_OFF_HOUR


func is_between(from_hour: float, to_hour: float) -> bool:
	var h := get_hours()
	if from_hour <= to_hour:
		return h >= from_hour and h < to_hour
	return h >= from_hour or h < to_hour


func get_period() -> String:
	var h := get_hours()
	if h >= 5.0 and h < 7.0:
		return "Dawn"
	if h >= 7.0 and h < 12.0:
		return "Morning"
	if h >= 12.0 and h < 17.0:
		return "Afternoon"
	if h >= 17.0 and h < 20.5:
		return "Evening"
	return "Night"
