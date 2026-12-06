class_name Species
extends RefCounted
## Data for every kind of animal, plus code that builds their low-poly bodies.
##
## TO ADD A NEW ANIMAL: add an entry to DATA (copy a similar one), write a
## `_build_<id>()` function below (or reuse `_quadruped`), and place it from
## Wildlife.gd's SPAWNS list. The Animal script reads everything else from here.
##
## Fields:
##   name        field-guide name            short    name in prompts ("the Deer")
##   speed/run   walking / fleeing speed     wander   how far from home it roams
##   flee        how close a RUNNING player may get before it bolts
##   walk_fear   fraction of `flee` that still scares it when you WALK
##   still_fear  ... when you stand still
##   diet        item_ids it eats            fav      favourite (bigger trust boost)
##   hand_trust  trust (0..1) needed before it takes food from your hand (>1 = never)
##   awake       [from_hour, to_hour] or [] = always
##   hide_asleep true = goes into a burrow/nest (invisible) while asleep
##   habitat     "ground", "water", "air" (hops on the ground, flies away), "perch"
##   hop         hops instead of walking     radius   collision size

const DATA := {
	"rabbit": {"name": "Rabbit", "short": "Rabbit", "speed": 1.4, "run": 7.0, "wander": 12.0, "flee": 9.0,
		"walk_fear": 0.12, "still_fear": 0.0, "diet": ["carrot", "apple"], "fav": "carrot", "hand_trust": 0.2,
		"awake": [], "hide_asleep": false, "habitat": "ground", "hop": true, "radius": 0.3},
	"duck": {"name": "Mallard Duck", "short": "Duck", "speed": 0.8, "run": 2.5, "wander": 16.0, "flee": 5.0,
		"walk_fear": 0.3, "still_fear": 0.0, "diet": ["bread", "apple"], "fav": "bread", "hand_trust": 0.0,
		"awake": [], "hide_asleep": false, "habitat": "water", "hop": false, "radius": 0.35},
	"deer": {"name": "Red Deer", "short": "Deer", "speed": 1.2, "run": 8.0, "wander": 14.0, "flee": 18.0,
		"walk_fear": 0.45, "still_fear": 0.3, "diet": ["apple", "carrot", "baked_apple"], "fav": "apple", "hand_trust": 0.5,
		"awake": [], "hide_asleep": false, "habitat": "ground", "hop": false, "radius": 0.6},
	"fox": {"name": "Red Fox", "short": "Fox", "speed": 1.7, "run": 7.5, "wander": 18.0, "flee": 12.0,
		"walk_fear": 0.55, "still_fear": 0.15, "diet": ["fish", "cooked_fish"], "fav": "cooked_fish", "hand_trust": 0.5,
		"awake": [18.0, 7.5], "hide_asleep": true, "habitat": "ground", "hop": false, "radius": 0.35},
	"bird": {"name": "Songbird", "short": "Bird", "speed": 0.9, "run": 7.0, "wander": 5.0, "flee": 7.0,
		"walk_fear": 0.45, "still_fear": 0.0, "diet": ["bread", "apple", "baked_apple"], "fav": "bread", "hand_trust": 9.0,
		"awake": [5.5, 20.5], "hide_asleep": true, "habitat": "air", "hop": true, "radius": 0.15},
	"cat": {"name": "Cat", "short": "Cat", "speed": 0.9, "run": 5.0, "wander": 6.0, "flee": 4.0,
		"walk_fear": 0.0, "still_fear": 0.0, "diet": ["fish", "cooked_fish"], "fav": "cooked_fish", "hand_trust": 0.0,
		"awake": [6.0, 23.0], "hide_asleep": false, "habitat": "ground", "hop": false, "radius": 0.3},
	"dog": {"name": "Dog", "short": "Dog", "speed": 1.5, "run": 6.0, "wander": 9.0, "flee": 7.0,
		"walk_fear": 0.25, "still_fear": 0.0, "diet": ["cooked_fish", "fish", "baked_apple", "bread"], "fav": "cooked_fish", "hand_trust": 0.25,
		"awake": [6.0, 23.0], "hide_asleep": false, "habitat": "ground", "hop": false, "radius": 0.35},
	"frog": {"name": "Common Frog", "short": "Frog", "speed": 1.6, "run": 3.0, "wander": 4.0, "flee": 3.0,
		"walk_fear": 0.0, "still_fear": 0.0, "diet": [], "fav": "", "hand_trust": 9.0,
		"awake": [19.0, 7.0], "hide_asleep": true, "habitat": "ground", "hop": true, "radius": 0.15},
	"owl": {"name": "Tawny Owl", "short": "Owl", "speed": 0.0, "run": 0.0, "wander": 0.0, "flee": 0.0,
		"walk_fear": 0.0, "still_fear": 0.0, "diet": [], "fav": "", "hand_trust": 9.0,
		"awake": [19.5, 6.0], "hide_asleep": true, "habitat": "perch", "hop": false, "radius": 0.3},
	"squirrel": {"name": "Red Squirrel", "short": "Squirrel", "speed": 1.6, "run": 6.5, "wander": 9.0, "flee": 8.0,
		"walk_fear": 0.35, "still_fear": 0.0, "diet": ["apple", "bread", "baked_apple"], "fav": "apple", "hand_trust": 0.35,
		"awake": [6.0, 19.5], "hide_asleep": true, "habitat": "ground", "hop": true, "radius": 0.18},
	"stag": {"name": "White Stag", "short": "White Stag", "speed": 1.0, "run": 9.0, "wander": 8.0, "flee": 0.0,
		"walk_fear": 0.0, "still_fear": 0.0, "diet": [], "fav": "", "hand_trust": 9.0,
		"awake": [], "hide_asleep": false, "habitat": "ground", "hop": false, "radius": 0.6},
}

## The field guide lists these, in this order.
const GUIDE := ["rabbit", "duck", "deer", "fox", "bird", "cat", "dog", "frog", "owl", "squirrel"]

const BLACK := Color(0.05, 0.05, 0.06)
const WHITE := Color(0.95, 0.94, 0.9)


static func get_spec(id: String) -> Dictionary:
	return DATA.get(id, DATA["rabbit"])


static func build_visual(id: String, variant := "") -> Node3D:
	var model := AnimalModel.build(id, variant)  # the imported body, if its file is there
	if model:
		return model
	match id:
		"deer":
			return _build_deer(variant, false)
		"stag":
			return _build_deer("stag", true)
		"fox":
			return _quadruped({"col": Color(0.85, 0.42, 0.16), "col2": WHITE, "leg_col": Color(0.2, 0.12, 0.08),
				"body": Vector3(0.24, 0.24, 0.6), "leg": 0.26, "head": Vector3(0.2, 0.18, 0.2), "snout": 0.16,
				"ears": "pointy", "tail": "bushy", "tail_tip": WHITE})
		"cat":
			var c := Color(0.92, 0.55, 0.22) if variant != "pudding" else Color(0.55, 0.56, 0.6)
			return _quadruped({"col": c, "col2": WHITE, "leg_col": c, "body": Vector3(0.2, 0.2, 0.46), "leg": 0.2,
				"head": Vector3(0.19, 0.17, 0.17), "snout": 0.04, "ears": "pointy", "tail": "thin_up", "whiskers": true})
		"dog":
			return _quadruped({"col": Color(0.55, 0.52, 0.47), "col2": Color(0.8, 0.77, 0.7), "leg_col": Color(0.45, 0.42, 0.38),
				"body": Vector3(0.28, 0.28, 0.62), "leg": 0.3, "head": Vector3(0.22, 0.22, 0.22), "snout": 0.14,
				"ears": "floppy", "tail": "thin_up", "scruffy": true})
		"squirrel":
			var red := Color(0.72, 0.3, 0.12)
			var sq := _quadruped({"col": red, "col2": Color(0.93, 0.86, 0.74), "leg_col": red.darkened(0.2),
				"body": Vector3(0.13, 0.14, 0.24), "leg": 0.07, "leg_w": 0.028, "head": Vector3(0.11, 0.11, 0.11), "snout": 0.03,
				"ears": "tufted", "tail": "plume"})
			var head := sq.get_node("Head") as Node3D
			head.position += Vector3(0, -0.035, 0.05)  # tuck the head onto the shoulders
			return sq
		"bird":
			return _build_bird(variant)
		"frog":
			return _build_frog()
		"owl":
			return _build_owl()
	return Node3D.new()


# --- Building blocks ----------------------------------------------------------

static func _mesh(parent: Node3D, kit: MeshKit, node_name := "Mesh") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = kit.commit()
	parent.add_child(mi)
	return mi


static func _pivot(parent: Node3D, node_name: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = node_name
	n.position = pos
	parent.add_child(n)
	return n


static func _rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 1234
	return r


## A generic four-legged animal. Forward is -Z. Parts: Head, Tail, Leg*, Mouth.
static func _quadruped(p: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Visual"
	var col: Color = p["col"]
	var col2: Color = p.get("col2", col)
	var leg_col: Color = p.get("leg_col", col)
	var body: Vector3 = p["body"]
	var leg: float = p["leg"]
	var rng := _rng()
	var body_y := leg + body.y * 0.35
	var kit := MeshKit.new()
	kit.blob(Vector3(0, body_y, 0), body * 0.5 * Vector3(1, 1, 1), col, rng, 0.06, true)
	kit.blob(Vector3(0, body_y - body.y * 0.22, 0), body * 0.5 * Vector3(0.75, 0.55, 0.8), col2, rng, 0.04)
	if p.get("scruffy", false):
		for i in 6:
			kit.box(Vector3(rng.randf_range(-0.1, 0.1), body_y + body.y * 0.42, rng.randf_range(-0.25, 0.25)), Vector3(0.05, 0.05, 0.08), col.darkened(0.15), Basis(Vector3.UP, rng.randf() * PI))
	_mesh(root, kit, "Body")
	# Legs (pivot at the hip, hanging down).
	var lx := body.x * 0.32
	var lz := body.z * 0.36
	for l in [["LegFL", -lx, -lz], ["LegFR", lx, -lz], ["LegBL", -lx, lz], ["LegBR", lx, lz]]:
		var piv := _pivot(root, l[0], Vector3(l[1], leg + 0.02, l[2]))
		var lk := MeshKit.new()
		var w: float = p.get("leg_w", clampf(body.x * 0.22, 0.04, 0.08))
		lk.box(Vector3(0, -leg * 0.5, 0), Vector3(w, leg + 0.04, w), leg_col)
		lk.box(Vector3(0, -leg + 0.02, -0.015), Vector3(w * 1.1, 0.04, w * 1.4), leg_col.darkened(0.3))
		_mesh(piv, lk)
	# Head.
	var hs: Vector3 = p["head"]
	var head := _pivot(root, "Head", Vector3(0, body_y + body.y * 0.45, -body.z * 0.5))
	var hk := MeshKit.new()
	hk.blob(Vector3(0, hs.y * 0.2, -hs.z * 0.25), hs * 0.5, col, rng, 0.05, true)
	var snout: float = p.get("snout", 0.1)
	if snout > 0.05:
		hk.box(Vector3(0, hs.y * 0.05, -hs.z * 0.5 - snout * 0.4), Vector3(hs.x * 0.45, hs.y * 0.4, snout), col2)
		hk.box(Vector3(0, hs.y * 0.18, -hs.z * 0.5 - snout * 0.9), Vector3(0.04, 0.035, 0.03), BLACK)
	else:
		hk.box(Vector3(0, hs.y * 0.08, -hs.z * 0.72), Vector3(0.025, 0.02, 0.02), Color(0.9, 0.5, 0.55))
	for s in [-1.0, 1.0]:
		hk.box(Vector3(s * hs.x * 0.24, hs.y * 0.32, -hs.z * 0.68), Vector3(0.03, 0.035, 0.02), BLACK)
		match String(p.get("ears", "pointy")):
			"pointy":
				hk.cylinder(Vector3(s * hs.x * 0.3, hs.y * 0.62, -hs.z * 0.2), hs.x * 0.16, 0.0, hs.y * 0.55, 4, col, Basis(Vector3.BACK, s * -0.25))
			"floppy":
				hk.box(Vector3(s * hs.x * 0.52, hs.y * 0.15, -hs.z * 0.15), Vector3(0.05, hs.y * 0.6, 0.1), leg_col, Basis(Vector3.BACK, s * 0.3))
			"tufted":  # squirrel ears, with the little tufts on top
				hk.cylinder(Vector3(s * hs.x * 0.3, hs.y * 0.55, -hs.z * 0.1), hs.x * 0.14, 0.0, hs.y * 0.5, 4, col, Basis(Vector3.BACK, s * -0.15))
				hk.box(Vector3(s * hs.x * 0.34, hs.y * 0.86, -hs.z * 0.1), Vector3(0.012, 0.03, 0.012), col.darkened(0.35))
		if p.get("whiskers", false):
			hk.box(Vector3(s * 0.08, hs.y * 0.02, -hs.z * 0.72), Vector3(0.1, 0.005, 0.005), WHITE)
	_mesh(head, hk)
	_pivot(head, "Mouth", Vector3(0, -0.02, -hs.z * 0.5 - snout))
	# Tail.
	var tail := _pivot(root, "Tail", Vector3(0, body_y + body.y * 0.2, body.z * 0.48))
	var tk := MeshKit.new()
	match String(p.get("tail", "thin_up")):
		"bushy":
			tk.blob(Vector3(0, -0.04, 0.2), Vector3(0.08, 0.08, 0.22), col, rng, 0.08)
			tk.blob(Vector3(0, -0.06, 0.4), Vector3(0.06, 0.06, 0.07), p.get("tail_tip", col), rng, 0.05)
		"thin_up":
			tk.cylinder(Vector3.ZERO, 0.025, 0.018, body.z * 0.6, 5, col, Basis(Vector3.RIGHT, 0.6))
		"stub":
			tk.blob(Vector3(0, 0, 0.03), Vector3(0.05, 0.06, 0.04), col2, rng, 0.05)
		"plume":  # a big bushy S curling up over the back
			for k in 6:  # overlapping puffs, so it reads as one fluffy tail
				var u := k / 5.0
				var pos := Vector3(0, 0.02 + u * 0.24, 0.05 + sin(u * PI) * 0.09 - u * 0.02)
				var r := 0.045 + sin(u * PI) * 0.025
				tk.blob(pos, Vector3(r * 0.9, r, r), col.lightened(u * 0.08), rng, 0.05)
	_mesh(tail, tk)
	return root


static func _build_deer(variant: String, white: bool) -> Node3D:
	var root := Node3D.new()
	root.name = "Visual"
	var rng := _rng()
	var col := Color(0.58, 0.38, 0.22) if not white else Color(0.96, 0.96, 0.98)
	var belly := Color(0.86, 0.78, 0.66) if not white else Color(1, 1, 1)
	var leg_col := col.darkened(0.15)
	var kit := MeshKit.new()
	kit.blob(Vector3(0, 0.95, 0), Vector3(0.22, 0.25, 0.55), col, rng, 0.05, true)
	kit.blob(Vector3(0, 0.82, 0), Vector3(0.17, 0.13, 0.42), belly, rng, 0.03)
	kit.blob(Vector3(0, 0.98, 0.5), Vector3(0.14, 0.15, 0.06), belly, rng, 0.03)  # white rump
	# neck
	kit.cylinder(Vector3(0, 1.05, -0.42), 0.12, 0.085, 0.5, 6, col, Basis(Vector3.RIGHT, -0.55))
	if variant == "fawn":
		for i in 8:
			kit.box(Vector3(rng.randf_range(-0.16, 0.16), 1.17, rng.randf_range(-0.35, 0.35)), Vector3(0.05, 0.02, 0.05), WHITE)
	_mesh(root, kit, "Body")
	for l in [["LegFL", -0.12, -0.38], ["LegFR", 0.12, -0.38], ["LegBL", -0.12, 0.38], ["LegBR", 0.12, 0.38]]:
		var piv := _pivot(root, l[0], Vector3(l[1], 0.82, l[2]))
		var lk := MeshKit.new()
		lk.box(Vector3(0, -0.41, 0), Vector3(0.06, 0.84, 0.07), leg_col)
		lk.box(Vector3(0, -0.8, -0.01), Vector3(0.065, 0.06, 0.08), BLACK)
		_mesh(piv, lk)
	var head := _pivot(root, "Head", Vector3(0, 1.45, -0.66))
	var hk := MeshKit.new()
	hk.blob(Vector3(0, 0, 0), Vector3(0.11, 0.12, 0.13), col, rng, 0.04, true)
	hk.box(Vector3(0, -0.04, -0.16), Vector3(0.1, 0.1, 0.18), col)
	hk.box(Vector3(0, -0.03, -0.26), Vector3(0.06, 0.05, 0.03), BLACK)
	for s in [-1.0, 1.0]:
		hk.box(Vector3(s * 0.08, 0.04, -0.09), Vector3(0.03, 0.04, 0.03), BLACK)
		hk.box(Vector3(s * 0.13, 0.11, 0.02), Vector3(0.12, 0.05, 0.07), col, Basis(Vector3.BACK, s * 0.4))
		if variant == "stag" or white:
			var ac := Color(0.82, 0.74, 0.6) if not white else Color(0.85, 0.95, 1.0)
			var base := Vector3(s * 0.05, 0.12, 0.02)
			hk.cylinder(base, 0.02, 0.012, 0.42, 4, ac, Basis(Vector3.BACK, s * -0.45) * Basis(Vector3.RIGHT, 0.2))
			hk.cylinder(base + Vector3(s * 0.1, 0.17, -0.02), 0.012, 0.006, 0.2, 4, ac, Basis(Vector3.RIGHT, -0.7))
			hk.cylinder(base + Vector3(s * 0.15, 0.3, 0.0), 0.012, 0.006, 0.18, 4, ac, Basis(Vector3.BACK, s * 0.5))
	_mesh(head, hk)
	_pivot(head, "Mouth", Vector3(0, -0.07, -0.28))
	var tail := _pivot(root, "Tail", Vector3(0, 1.08, 0.56))
	var tk := MeshKit.new()
	tk.blob(Vector3(0, -0.05, 0.02), Vector3(0.05, 0.07, 0.03), WHITE, rng, 0.05)
	_mesh(tail, tk)
	if variant == "fawn":
		root.scale = Vector3.ONE * 0.62
	if white:
		root.scale = Vector3.ONE * 1.12
	return root


static func _build_bird(variant: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Visual"
	var rng := _rng()
	var back := Color(0.52, 0.38, 0.25)
	var breast := Color(0.85, 0.76, 0.62)
	var head_col := Color(0.45, 0.33, 0.22)
	match variant:
		"robin":
			back = Color(0.45, 0.38, 0.28)
			breast = Color(0.92, 0.42, 0.16)
			head_col = back
		"bluetit":
			back = Color(0.45, 0.6, 0.35)
			breast = Color(0.95, 0.85, 0.25)
			head_col = Color(0.25, 0.5, 0.85)
	var kit := MeshKit.new()
	kit.blob(Vector3(0, 0.07, 0), Vector3(0.05, 0.05, 0.075), back, rng, 0.05)
	kit.blob(Vector3(0, 0.06, -0.025), Vector3(0.042, 0.04, 0.05), breast, rng, 0.04)
	kit.box(Vector3(0, 0.08, 0.09), Vector3(0.04, 0.012, 0.07), back.darkened(0.2), Basis(Vector3.RIGHT, 0.4))
	kit.box(Vector3(-0.015, 0.015, -0.005), Vector3(0.008, 0.03, 0.008), Color(0.4, 0.3, 0.2))
	kit.box(Vector3(0.015, 0.015, -0.005), Vector3(0.008, 0.03, 0.008), Color(0.4, 0.3, 0.2))
	_mesh(root, kit, "Body")
	var head := _pivot(root, "Head", Vector3(0, 0.115, -0.05))
	var hk := MeshKit.new()
	hk.blob(Vector3.ZERO, Vector3(0.035, 0.035, 0.035), head_col, rng, 0.04)
	hk.cylinder(Vector3(0, 0, -0.03), 0.01, 0.0, 0.03, 4, Color(0.25, 0.2, 0.15), Basis(Vector3.RIGHT, -PI / 2))
	hk.box(Vector3(-0.025, 0.01, -0.02), Vector3(0.008, 0.01, 0.01), BLACK)
	hk.box(Vector3(0.025, 0.01, -0.02), Vector3(0.008, 0.01, 0.01), BLACK)
	_mesh(head, hk)
	for s in [-1.0, 1.0]:
		var w := _pivot(root, "WingL" if s < 0 else "WingR", Vector3(s * 0.045, 0.085, 0.0))
		var wk := MeshKit.new()
		wk.box(Vector3(s * 0.04, 0, 0.01), Vector3(0.08, 0.01, 0.07), back.darkened(0.1))
		_mesh(w, wk)
	_pivot(head, "Mouth", Vector3(0, 0, -0.05))
	root.scale = Vector3.ONE * 1.7  # a touch bigger than life, so you can actually see them
	return root


static func _build_frog() -> Node3D:
	var root := Node3D.new()
	root.name = "Visual"
	var rng := _rng()
	var g := Color(0.35, 0.55, 0.22)
	var kit := MeshKit.new()
	kit.blob(Vector3(0, 0.045, 0), Vector3(0.06, 0.04, 0.075), g, rng, 0.06)
	kit.blob(Vector3(0, 0.035, -0.01), Vector3(0.045, 0.025, 0.06), Color(0.85, 0.82, 0.55), rng, 0.03)
	for s in [-1.0, 1.0]:
		kit.blob(Vector3(s * 0.032, 0.085, -0.045), Vector3(0.018, 0.018, 0.018), g, rng, 0.02)
		kit.box(Vector3(s * 0.036, 0.09, -0.06), Vector3(0.012, 0.012, 0.008), BLACK)
		kit.box(Vector3(s * 0.065, 0.02, 0.04), Vector3(0.03, 0.025, 0.07), g.darkened(0.15))
		kit.box(Vector3(s * 0.05, 0.015, -0.05), Vector3(0.015, 0.03, 0.015), g.darkened(0.15))
	_mesh(root, kit, "Body")
	_pivot(root, "Head", Vector3(0, 0.06, -0.05))
	return root


static func _build_owl() -> Node3D:
	var root := Node3D.new()
	root.name = "Visual"
	var rng := _rng()
	var brown := Color(0.5, 0.36, 0.22)
	var kit := MeshKit.new()
	kit.blob(Vector3(0, 0.16, 0), Vector3(0.12, 0.17, 0.11), brown, rng, 0.05, true)
	kit.blob(Vector3(0, 0.14, -0.05), Vector3(0.08, 0.12, 0.07), Color(0.78, 0.66, 0.48), rng, 0.04)
	kit.box(Vector3(-0.04, 0.0, -0.06), Vector3(0.04, 0.02, 0.05), Color(0.8, 0.65, 0.3))
	kit.box(Vector3(0.04, 0.0, -0.06), Vector3(0.04, 0.02, 0.05), Color(0.8, 0.65, 0.3))
	for s in [-1.0, 1.0]:
		kit.box(Vector3(s * 0.12, 0.17, 0.01), Vector3(0.03, 0.22, 0.13), brown.darkened(0.2))
	_mesh(root, kit, "Body")
	var head := _pivot(root, "Head", Vector3(0, 0.36, 0))
	var hk := MeshKit.new()
	hk.blob(Vector3.ZERO, Vector3(0.11, 0.09, 0.1), brown, rng, 0.04, true)
	hk.blob(Vector3(0, -0.005, -0.06), Vector3(0.08, 0.06, 0.04), Color(0.82, 0.72, 0.55), rng, 0.02)
	for s in [-1.0, 1.0]:
		hk.cylinder(Vector3(s * 0.038, 0.01, -0.095), 0.028, 0.028, 0.01, 8, Color(0.98, 0.72, 0.15), Basis(Vector3.RIGHT, PI / 2))
		hk.box(Vector3(s * 0.038, 0.01, -0.107), Vector3(0.018, 0.018, 0.005), BLACK)
		hk.cylinder(Vector3(s * 0.07, 0.06, 0.0), 0.02, 0.0, 0.06, 4, brown, Basis(Vector3.BACK, s * -0.4))
	hk.cylinder(Vector3(0, -0.02, -0.1), 0.012, 0.0, 0.035, 4, Color(0.35, 0.3, 0.2), Basis(Vector3.RIGHT, -PI * 0.6))
	_mesh(head, hk)
	root.scale = Vector3.ONE * 1.4
	return root
