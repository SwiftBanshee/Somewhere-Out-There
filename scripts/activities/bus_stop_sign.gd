class_name BusStopSign
extends Interactable
## The Route 0 bus stop sign. See Pastimes.ride_bus.

var stop_id := "fernhollow"
var pastimes: Pastimes


func get_prompt(_by: Node) -> String:
	if not pastimes.bus_ready():
		return "Read the bus timetable"
	return "Catch the bus to %s (%d coins)" % [Pastimes.STOPS[pastimes.other_stop(stop_id)]["name"], Pastimes.FARE]


func interact(by: Node) -> void:
	super(by)
	if by is Player:
		pastimes.ride_bus(stop_id, by as Player)
