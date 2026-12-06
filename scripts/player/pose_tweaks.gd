class_name PoseTweaks
extends SkeletonModifier3D
## Small fixes and extra poses on top of the imported animations:
##   - jump_lock: the pack's Jump animation lifts the whole body by itself; the
##     physics already does the jumping, so keep the body at its normal height
##     (dips for crouching and landing still show).
##   - swim (0..1): a procedural breaststroke when `moving`, treading water when
##     not. The pack has no swim animation, so limbs are aimed directly: each
##     bone is turned so it points where the stroke wants it, whatever its axes.

var jump_lock := false
var swim := 0.0       ## how much of the swim pose to apply
var moving := false   ## stroke (true) or tread water (false)
var phase := 0.0      ## 0..1 through the stroke cycle

var _rest_body_y := INF


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if jump_lock:
		var b := sk.find_bone("Body")
		if b >= 0:
			if _rest_body_y == INF:
				_rest_body_y = sk.get_bone_rest(b).origin.y
			var pose := sk.get_bone_pose(b)
			pose.origin.y = minf(pose.origin.y, _rest_body_y)
			pose.origin.z = sk.get_bone_rest(b).origin.z
			sk.set_bone_pose(b, pose)
	if swim > 0.01:
		_swim_pose(sk)
	if ik_w > 0.01 and not ik.is_empty():
		_ik_pose(sk)
	elif pedal > 0.01:
		_pedal_pose(sk)
	if gesture > 0.01:
		_gesture_pose(sk)


# --- Pedalling: feet go round the cranks, hands on the handlebars -----------------

var pedal := 0.0        ## 0..1 how much of the pedalling pose
var crank := 0.0        ## crank angle (radians)
var saddle := false     ## on horseback instead: legs astride, hands on the reins
var trot := 0.0         ## 0..1 bounce in the stirrups


func _pedal_pose(sk: Skeleton3D) -> void:
	if saddle:
		_saddle_pose(sk)
		return
	for side in ["L", "R"]:
		var hip := sk.find_bone("UpperLeg." + side)
		var knee := sk.find_bone("LowerLeg." + side)
		var foot := sk.find_bone("Foot." + side)
		if hip < 0 or knee < 0 or foot < 0:
			continue
		var hp := sk.get_bone_global_pose(hip).origin
		var s := signf(hp.x)
		var l1 := hp.distance_to(sk.get_bone_global_pose(knee).origin)
		var l2 := sk.get_bone_global_pose(knee).origin.distance_to(sk.get_bone_global_pose(foot).origin)
		var reach := l1 + l2
		# The pedal goes round in a circle in front of and below the hips; the two feet are opposite.
		var a := crank + (0.0 if s > 0.0 else PI)
		var target := hp + Vector3(s * 0.04, -0.6 + 0.2 * sin(a), 0.5 + 0.2 * cos(a)) * reach
		var knee_pos := _two_bone_knee(hp, target, l1, l2, Vector3(0, 0.6, 1.0))
		_aim(sk, "UpperLeg." + side, "LowerLeg." + side, knee_pos - hp, pedal)
		_aim(sk, "LowerLeg." + side, "Foot." + side, target - knee_pos, pedal)
		# Hands forward and down onto the handlebars.
		_aim(sk, "UpperArm." + side, "LowerArm." + side, Vector3(s * 0.22, -0.9, 0.75), pedal)
		_aim(sk, "LowerArm." + side, "Fist." + side, Vector3(s * 0.05, -0.55, 1.0), pedal)


## Astride a horse: thighs out round its back, shins hanging down its flanks,
## feet a little back (in the stirrups), hands low and forward holding the reins.
func _saddle_pose(sk: Skeleton3D) -> void:
	for side in ["L", "R"]:
		var hip := sk.find_bone("UpperLeg." + side)
		if hip < 0:
			continue
		var s := signf(sk.get_bone_global_pose(hip).origin.x)
		_aim(sk, "UpperLeg." + side, "LowerLeg." + side, Vector3(s * 0.75, -0.45, 0.55), pedal)
		_aim(sk, "LowerLeg." + side, "Foot." + side, Vector3(s * 0.25, -1.0, -0.15 - trot * 0.15), pedal)
		_aim(sk, "UpperArm." + side, "LowerArm." + side, Vector3(s * 0.2, -0.85, 0.55), pedal)
		_aim(sk, "LowerArm." + side, "Fist." + side, Vector3(s * -0.1, -0.15 + trot * 0.2, 1.0), pedal)


## --- Reaching for real things: pedals, handlebars, reins, oars -------------------
## Whatever you're on (bike, horse, boat) hands over world-space targets each frame:
##   "feet": [a, b], "hands": [a, b]   (any order: each limb takes the one on its side)
##   "knee", "elbow": which way those joints bend (world direction)
##   "lean": where the chest should point (world direction, optional)
var ik: Dictionary = {}
var ik_w := 0.0     ## 0..1 blend in/out


func _ik_pose(sk: Skeleton3D) -> void:
	var inv := sk.global_transform.affine_inverse()
	var w := ik_w
	if ik.has("lean"):
		_aim(sk, "Abdomen", "Torso", inv.basis * (ik["lean"] as Vector3), w)
	var knee: Vector3 = inv.basis * (ik.get("knee", Vector3.UP) as Vector3)
	var elbow: Vector3 = inv.basis * (ik.get("elbow", Vector3.DOWN) as Vector3)
	for side in ["L", "R"]:
		var hip := sk.find_bone("UpperLeg." + side)
		if hip < 0:
			continue
		var s := signf(sk.get_bone_global_pose(hip).origin.x)
		var out := Vector3(s, 0, 0)
		if ik.has("feet"):
			_reach(sk, "UpperLeg." + side, "LowerLeg." + side, "Foot." + side, _pick(inv, ik["feet"], s), knee + out * 0.25, w)
		if ik.has("hands"):
			_reach(sk, "UpperArm." + side, "LowerArm." + side, "Fist." + side, _pick(inv, ik["hands"], s), elbow + out * 0.6, w)


## Of two world points, the one on this limb's side (skeleton space).
func _pick(inv: Transform3D, pts: Array, s: float) -> Vector3:
	var a: Vector3 = inv * (pts[0] as Vector3)
	var b: Vector3 = inv * (pts[1] as Vector3)
	return a if (a.x - b.x) * s >= 0.0 else b


## Two-bone reach: bend the middle joint towards `bend` so `end` lands on `target` (skeleton space).
func _reach(sk: Skeleton3D, upper: String, lower: String, end: String, target: Vector3, bend: Vector3, w: float) -> void:
	var u := sk.find_bone(upper)
	var l := sk.find_bone(lower)
	var e := sk.find_bone(end)
	if u < 0 or l < 0 or e < 0:
		return
	var hp := sk.get_bone_global_pose(u).origin
	var lp := sk.get_bone_global_pose(l).origin
	var l1 := hp.distance_to(lp)
	var l2 := lp.distance_to(sk.get_bone_global_pose(e).origin)
	var mid := _two_bone_knee(hp, target, l1, l2, bend)
	_aim(sk, upper, lower, mid - hp, w)
	_aim(sk, lower, end, target - sk.get_bone_global_pose(l).origin, w)


## Where the knee goes for a hip -> foot reach with these bone lengths, bending towards `bend`.
func _two_bone_knee(hip: Vector3, foot: Vector3, l1: float, l2: float, bend: Vector3) -> Vector3:
	var to := foot - hip
	var d := clampf(to.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
	var dir := to.normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)  # distance along hip->foot to the knee's foot-point
	var h := sqrt(maxf(l1 * l1 - a * a, 0.0))
	var side := (bend - dir * bend.dot(dir)).normalized()
	return hip + dir * a + side * h


# --- Talking: villagers move their hands about while they speak --------------------

var gesture := 0.0      ## 0..1 how much they're gesturing
var gesture_t := 0.0    ## time, drives which hand moves and how


func _gesture_pose(sk: Skeleton3D) -> void:
	var beat := floori(gesture_t / 1.3)
	var k := fmod(gesture_t, 1.3) / 1.3
	var lift := sin(k * PI)                    # each gesture rises and settles
	var lead := 1.0 if beat % 2 == 0 else -1.0 # alternate hands; sometimes both
	var both := beat % 3 == 2
	for side in ["L", "R"]:
		var up := sk.find_bone("UpperArm." + side)
		if up < 0:
			continue
		var s := signf(sk.get_bone_global_pose(up).origin.x)
		var active := both or signf(s) == lead
		var w := gesture * lift * (1.0 if active else 0.25)
		# Elbow out a little, forearm up and forward: "you know what I mean?"
		_aim(sk, "UpperArm." + side, "LowerArm." + side, Vector3(s * 0.35, -0.8, 0.35), w)
		_aim(sk, "LowerArm." + side, "Fist." + side, Vector3(s * (0.15 + 0.2 * sin(gesture_t * 2.3)), 0.25, 1.0), w)


func _swim_pose(sk: Skeleton3D) -> void:
	var t := phase * TAU
	for side in ["L", "R"]:
		var up := sk.find_bone("UpperArm." + side)
		if up < 0:
			continue
		var s := signf(sk.get_bone_global_pose(up).origin.x)  # which way is "outwards" for this side
		var arm_up: Vector3
		var arm_low: Vector3
		var leg_up: Vector3
		var leg_low: Vector3
		if moving:
			# Breaststroke (model space: +Y is towards the head, +Z the front of the body).
			# Glide with arms forward, sweep them out and back, tuck the hands in, shoot forward again.
			var c := fmod(phase, 1.0)
			if c < 0.25:
				arm_up = Vector3(s * 0.15, 1.0, 0.25)
				arm_low = arm_up
			elif c < 0.55:
				var k := (c - 0.25) / 0.3
				arm_up = Vector3(s * lerpf(0.15, 1.0, k), lerpf(1.0, 0.25, k), 0.3)
				arm_low = arm_up.lerp(Vector3(s * 0.4, 0.3, 1.0), k)
			else:
				var k2 := (c - 0.55) / 0.45
				arm_up = Vector3(s * lerpf(1.0, 0.15, k2), lerpf(0.25, 1.0, k2), lerpf(0.3, 0.6, sin(k2 * PI)))
				arm_low = Vector3(s * lerpf(-0.3, 0.15, k2), lerpf(0.4, 1.0, k2), 0.8 - k2 * 0.55)
			# Frog kick: knees out and heels up while the arms recover, then snap the legs together.
			var bend := smoothstep(0.45, 0.8, c) * (1.0 - smoothstep(0.85, 1.0, c))
			leg_up = Vector3(s * (0.08 + bend * 0.45), -1.0, -bend * 0.3)
			leg_low = Vector3(s * (0.05 + bend * 0.5), lerpf(-1.0, -0.2, bend), -bend * 1.0)
		else:
			# Treading water: arms out to the sides sculling back and forth, legs cycling slowly.
			var scull := sin(t)
			arm_up = Vector3(s * 1.0, -0.25, 0.25 + scull * 0.25)
			arm_low = Vector3(s * 0.85, -0.2, 0.55 + scull * 0.45)
			var cyc := sin(t + (0.0 if s > 0.0 else PI))
			leg_up = Vector3(s * 0.12, -1.0, 0.25 + cyc * 0.3)
			leg_low = Vector3(s * 0.08, -1.0, -0.35 + cyc * 0.35)
		_aim(sk, "UpperArm." + side, "LowerArm." + side, arm_up)
		_aim(sk, "LowerArm." + side, "Fist." + side, arm_low)
		_aim(sk, "UpperLeg." + side, "LowerLeg." + side, leg_up)
		_aim(sk, "LowerLeg." + side, "Foot." + side, leg_low)


## Turn `bone` (blended by `swim`) so the line to `child` points along `dir` (model space).
func _aim(sk: Skeleton3D, bone: String, child: String, dir: Vector3, weight := -1.0) -> void:
	var b := sk.find_bone(bone)
	var c := sk.find_bone(child)
	if b < 0 or c < 0:
		return
	var pose := sk.get_bone_global_pose(b)
	var from := (sk.get_bone_global_pose(c).origin - pose.origin).normalized()
	var to := dir.normalized()
	if from.length_squared() < 0.5 or from.dot(to) > 0.9999:
		return
	var q := Quaternion(from, to)
	q = Quaternion.IDENTITY.slerp(q, clampf(swim if weight < 0.0 else weight, 0.0, 1.0))
	pose.basis = Basis(q) * pose.basis
	sk.set_bone_global_pose(b, pose)
