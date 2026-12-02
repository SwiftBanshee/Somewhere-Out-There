class_name POI
extends Marker3D
## A "point of interest" villagers can go to: a spot by the fountain, behind
## a shop counter, the end of the dock... The marker's forward direction
## (-Z, the way the arrow points) is where the villager faces on arrival.
##
## Put a POI inside a Building (as its child) and villagers will use the
## door to get to it. Benches/seats don't need POIs - the NPCManager finds
## every Seat automatically.

## What kind of place this is. Used by activities:
## visit, garden, shop, fish, stargaze, bell, work_store, stall_vendor, home_<id>
@export var kind := "visit"
## Which area it belongs to: town, lake, camp, hill. Empty = work it out from position.
@export var area := ""
## Optional: something to use on arrival (e.g. the bell).
@export var target_path: NodePath
## Optional: things a villager might say when they get here.
@export var arrive_lines: PackedStringArray = []

var seat: Seat = null          ## Set for automatic bench POIs.
var reserved_by: Node = null


func _ready() -> void:
	if seat == null:
		add_to_group("poi")


func get_building() -> Building:
	var p := get_parent()
	return p as Building


func get_seat() -> Seat:
	return seat


## Where to walk to (for seats: just in front of the seat).
func get_approach_point() -> Vector3:
	if seat:
		var t := seat.get_sit_transform()
		var fwd := t.basis.z
		fwd.y = 0.0
		return t.origin + fwd.normalized() * 0.75 - Vector3(0, 0.45, 0)
	return global_position


func get_facing() -> Vector3:
	return -global_basis.z


func is_available(for_npc: Node) -> bool:
	if reserved_by != null and reserved_by != for_npc and is_instance_valid(reserved_by):
		return false
	if seat and seat.occupant != null and seat.occupant != for_npc:
		return false
	var b := get_building()
	if b and b.open_hour >= 0.0 and not TimeManager.is_between(b.open_hour, b.close_hour):
		return kind.begins_with("work")  # staff can be inside out of hours
	return true
