class_name Characters
extends RefCounted
## The story's people (the elves are in props.gd), built from simple shapes like the rest
## of the game. For now they only stand in the model room (model_room.gd).
##
## Each one: its feet at the origin, facing +Z (its right hand on the -X side), about
## 1.8 m tall. Each function returns its parts ({"node", "head", "arm_r", "arm_l", ...})
## so that it can be posed or animated later.

const SKIN := [Color(0.87, 0.72, 0.6), Color(0.72, 0.53, 0.4), Color(0.45, 0.3, 0.2), Color(0.95, 0.82, 0.74)]
const HIP := 0.92    ## the hips' height
const HEAD := 1.64   ## the middle of the head
const HAND := -0.66  ## the middle of a hand, below its shoulder (in the arm's pivot)

## The common investigators: a name, then how they look (see investigator()).
const INVESTIGATORS := [
	["Investigator", {"coat": Color(0.7, 0.6, 0.43), "trousers": Color(0.28, 0.22, 0.17), "skin": 0,
		"hair": Color(0.22, 0.14, 0.08), "hat": "fedora", "hat_color": Color(0.3, 0.22, 0.15), "item": "notebook"}],
	["Investigator with a flashlight", {"coat": Color(0.3, 0.31, 0.33), "trousers": Color(0.08, 0.08, 0.09),
		"skin": 3, "hair": Color(0.62, 0.27, 0.1), "style": "ponytail", "glasses": true, "item": "flashlight"}],
	["Forensic investigator", {"suit": true, "skin": 1, "hair": Color(0.1, 0.07, 0.05), "item": "camera"}],
	["Senior investigator", {"coat": Color(0.13, 0.16, 0.26), "trousers": Color(0.35, 0.35, 0.37), "skin": 1,
		"hair": Color(0.62, 0.62, 0.6), "hat": "cap", "hat_color": Color(0.25, 0.25, 0.27), "mustache": true,
		"brows": -6.0, "item": "clipboard"}],
	["Rookie investigator", {"coat": Color(0.3, 0.33, 0.2), "trousers": Color(0.12, 0.12, 0.14), "skin": 2,
		"hair": Color(0.05, 0.04, 0.04), "brows": 6.0, "item": "coffee"}],
]


# --- The guard ----------------------------------------------------------------------

## The guard of the gate, out of its hut: a tall man in a fancy black suit, white shirt,
## dark red tie, a red flower on the lapel, a gold pocket square, white gloves, polished
## shoes, slicked-back hair, a thin mustache and an earpiece. He never smiles.
static func guard(parent: Node3D, pos: Vector3) -> Dictionary:
	var suit := Props.mat(Color(0.07, 0.07, 0.09), 0.45)
	var satin := Props.mat(Color(0.015, 0.015, 0.02), 0.15)
	var white := Props.mat(Color(0.95, 0.95, 0.93), 0.6)
	var tie := Props.mat(Color(0.42, 0.03, 0.07), 0.35)
	var hair := Color(0.03, 0.03, 0.035)
	var p := _human(parent, pos, {"skin": Color(0.86, 0.8, 0.76), "shirt": suit, "trousers": suit,
		"shoes": Props.mat(Color(0.02, 0.02, 0.02), 0.12, 0.3), "hand": white, "hair": hair, "brows": -14.0})
	var g: Node3D = p["node"]
	g.scale = Vector3.ONE * 1.06  # (taller than everyone)
	var upper: Node3D = p["upper"]
	var head: Node3D = p["head"]
	# The jacket: its tails over the hips, pocket flaps, two buttons
	var tails := Props.cylinder(upper, 0.2, 0.205, 0.14, Vector3.ZERO, suit, Vector3.ZERO, 16)
	tails.scale.z = 0.66
	for side in [-1, 1]:
		Props.no_shadow(Props.box(upper, Vector3(0.1, 0.02, 0.03), Vector3(side * 0.15, 0.04, 0.09), suit,
			Vector3(0, side * 35, 0)))
	for y in [0.16, 0.25]:
		Props.no_shadow(Props.sphere(upper, 0.012, Vector3(0, y, 0.12), satin))
	# The shirt and the tie, in the V of the satin lapels
	Props.no_shadow(Props.box(upper, Vector3(0.09, 0.2, 0.008), Vector3(0, 0.44, 0.12), white))
	Props.no_shadow(Props.box(upper, Vector3(0.035, 0.19, 0.012), Vector3(0, 0.42, 0.123), tie))
	Props.no_shadow(Props.box(upper, Vector3(0.045, 0.035, 0.016), Vector3(0, 0.525, 0.125), tie))
	for side in [-1, 1]:
		Props.box(upper, Vector3(0.06, 0.25, 0.05), Vector3(side * 0.065, 0.43, 0.107), satin,
			Vector3(0, 0, -side * 18))
	# A red flower on the left lapel, a gold silk square in the breast pocket
	Props.no_shadow(Props.sphere(upper, 0.018, Vector3(0.09, 0.5, 0.14), Props.mat(Color(0.7, 0.04, 0.06), 0.6)))
	Props.no_shadow(Props.box(upper, Vector3(0.028, 0.01, 0.01), Vector3(0.072, 0.485, 0.137),
		Props.mat(Props.PINE, 0.7), Vector3(0, 0, 30)))
	Props.no_shadow(Props.box(upper, Vector3(0.06, 0.03, 0.02), Vector3(0.13, 0.36, 0.09),
		Props.mat(Color(0.8, 0.62, 0.2), 0.3, 0.2), Vector3(0, 35, 0)))
	# White shirt cuffs under the sleeves
	for arm: Node3D in [p["arm_r"], p["arm_l"]]:
		Props.no_shadow(Props.cylinder(arm, 0.046, 0.046, 0.025, Vector3(0, -0.6, 0), white, Vector3.ZERO, 10))
	# Slicked-back black hair, a thin mustache, and the earpiece's curly wire
	_hair(head, hair, "short", false, 0.25)
	Props.no_shadow(Props.box(head, Vector3(0.05, 0.008, 0.01), Vector3(0, -0.032, 0.106), Props.mat(hair, 0.5)))
	Props.no_shadow(Props.sphere(head, 0.012, Vector3(-0.104, -0.005, 0.01), Props.mat(Color(0.1, 0.1, 0.1), 0.4)))
	Props.no_shadow(Props.limb(head, Vector3(-0.1, -0.02, 0.0), Vector3(-0.075, -0.12, -0.045), 0.0025,
		Props.mat(Color(0.75, 0.72, 0.65), 0.4)))
	return p


# --- Santa ---------------------------------------------------------------------------

## Santa as nobody imagines him: a stained, patched coat, its fur gone grey, a tarnished
## buckle, scuffed boots, a crumpled hat, a dirty scraggly beard, a red nose, bags under
## half-closed eyes. Hunched, his head low, an empty sack dragging at his feet.
static func santa(parent: Node3D, pos: Vector3) -> Dictionary:
	var coat := Props.mat(Color(0.42, 0.08, 0.07), 1.0)
	var fur := Props.mat(Color(0.64, 0.6, 0.5), 1.0)
	var grime := Props.mat(Color(0.17, 0.1, 0.06), 1.0)
	var boot := Props.mat(Color(0.07, 0.06, 0.05), 0.9)
	var beard_color := Color(0.68, 0.66, 0.6)
	var beard := Props.mat(beard_color, 1.0)
	var skin := Color(0.84, 0.7, 0.64)
	var p := _human(parent, pos, {"skin": skin, "shirt": coat, "trousers": Props.mat(Color(0.33, 0.07, 0.06), 1.0),
		"shoes": boot, "hand": Props.mat(Color(0.1, 0.08, 0.07), 0.95), "hair": beard_color, "brows": 20.0,
		"girth": 1.45, "hips": 0.13, "thick": 1.25, "lean": 12.0, "tilt": 15.0, "head_z": 0.07, "arms_out": 9.0})
	var g: Node3D = p["node"]
	g.scale = Vector3.ONE * 1.04
	var upper: Node3D = p["upper"]
	var head: Node3D = p["head"]
	# The big belly, the belt and its tarnished buckle
	Props.sphere(upper, 0.3, Vector3(0, 0.2, 0.06), coat, Vector3(1.0, 0.95, 0.85))
	var belt := Props.cylinder(upper, 0.315, 0.315, 0.07, Vector3(0, 0.06, 0.04),
		Props.mat(Color(0.06, 0.05, 0.04), 0.8), Vector3.ZERO, 20)
	belt.scale.z = 0.95
	Props.box(upper, Vector3(0.13, 0.1, 0.02), Vector3(0, 0.06, 0.345), Props.mat(Color(0.5, 0.42, 0.22), 0.7, 0.4))
	Props.no_shadow(Props.box(upper, Vector3(0.08, 0.05, 0.022), Vector3(0, 0.06, 0.347), Props.mat(Color(0.06, 0.05, 0.04), 0.8)))
	# The coat's skirt, its fur hem gone grey, a few loose threads hanging from it
	var skirt := Props.cylinder(upper, 0.31, 0.35, 0.28, Vector3(0, -0.1, 0.02), coat, Vector3.ZERO, 20)
	skirt.scale.z = 0.8
	var hem := Props.torus(upper, 0.31, 0.39, Vector3(0, -0.24, 0.02), fur)
	hem.scale.z = 0.8
	for t: Vector3 in [Vector3(0.12, -0.28, 0.28), Vector3(-0.2, -0.28, 0.25), Vector3(0.26, -0.28, 0.2)]:
		Props.no_shadow(Props.limb(upper, t, t + Vector3(0.01, -0.09, 0.0), 0.004, fur))
	# Stains on the belly, a patch sewn on the chest
	for s: Vector3 in [Vector3(0.09, 0.143, 0.294), Vector3(-0.14, 0.27, 0.27), Vector3(0.05, -0.12, 0.282)]:
		Props.no_shadow(Props.sphere(upper, 0.05, s, grime, Vector3(1.0, 0.7, 0.25)))
	Props.no_shadow(Props.box(upper, Vector3(0.09, 0.09, 0.01), Vector3(-0.15, 0.45, 0.143),
		Props.mat(Color(0.35, 0.22, 0.15), 1.0), Vector3(0, -25, 5)))
	# Grey fur at the wrists; worn boots with a fur top
	for arm: Node3D in [p["arm_r"], p["arm_l"]]:
		Props.torus(arm, 0.035, 0.075, Vector3(0, -0.58, 0), fur)
	for leg: Node3D in [p["leg_r"], p["leg_l"]]:
		Props.cylinder(leg, 0.1, 0.094, 0.36, Vector3(0, 0.18 - HIP, 0), boot, Vector3.ZERO, 12)
		Props.box(leg, Vector3(0.17, 0.1, 0.3), Vector3(0, 0.05 - HIP, 0.05), boot)
		Props.torus(leg, 0.08, 0.125, Vector3(0, 0.36 - HIP, 0), fur)
	# The face: a red nose, bags under heavy eyelids, a drooping mustache
	Props.no_shadow(Props.sphere(head, 0.03, Vector3(0, -0.01, 0.112), Props.mat(Color(0.72, 0.3, 0.27), 0.6)))
	for side in [-1, 1]:
		Props.no_shadow(Props.sphere(head, 0.016, Vector3(side * 0.04, -0.006, 0.097),
			Props.mat(Color(0.5, 0.38, 0.42), 0.9), Vector3(1.3, 0.55, 0.6)))
		Props.no_shadow(Props.box(head, Vector3(0.036, 0.012, 0.012), Vector3(side * 0.038, 0.026, 0.108),
			Props.mat(skin, 0.7), Vector3(0, 0, -side * 12)))
		var whisker := Props.sphere(head, 0.03, Vector3(side * 0.03, -0.038, 0.128), beard, Vector3(1.5, 0.6, 0.8))
		whisker.rotation_degrees.z = -side * 25
		Props.sphere(head, 0.04, Vector3(side * 0.085, -0.05, 0.02), beard)  # sideburns
		Props.sphere(head, 0.045, Vector3(side * 0.09, -0.02, -0.06), beard, Vector3(0.7, 1.3, 0.9))  # long grey hair
	Props.no_shadow(Props.sphere(head, 0.02, Vector3(-0.05, 0.06, 0.088), grime, Vector3(1.2, 0.8, 0.3)))  # soot
	_hair(head, beard_color, "bald")
	Props.sphere(head, 0.05, Vector3(0, -0.04, -0.1), beard, Vector3(1.0, 1.2, 0.8))
	# The beard: under the chin, then lying on the chest, a few dirty strands down the belly
	Props.sphere(head, 0.1, Vector3(0, -0.14, 0.1), beard, Vector3(1.0, 1.2, 0.8))
	Props.sphere(upper, 0.1, Vector3(0, 0.44, 0.215), beard, Vector3(1.0, 1.3, 0.5))
	for strand: Vector3 in [Vector3(-0.05, 0.329, 0.296), Vector3(0.0, 0.31, 0.305), Vector3(0.055, 0.335, 0.292)]:
		Props.no_shadow(Props.cylinder(upper, 0.02, 0.0, 0.13, strand, beard, Vector3(-31, 0, 0), 6))
	# The crumpled hat, tilted back, its tip flopping down on one side
	var hat := Props.group(head, Vector3.ZERO)
	hat.rotation_degrees.x = -10.0
	Props.torus(hat, 0.085, 0.13, Vector3(0, 0.06, 0), fur)
	Props.cylinder(hat, 0.06, 0.11, 0.16, Vector3(0, 0.16, 0), coat, Vector3.ZERO, 14)
	var flop := Props.group(hat, Vector3(0, 0.235, 0))
	flop.rotation_degrees.z = 105.0
	Props.cylinder(flop, 0.02, 0.058, 0.2, Vector3(0, 0.1, 0), coat, Vector3.ZERO, 12)
	Props.sphere(flop, 0.04, Vector3(0, 0.2, 0), fur)
	# The empty sack lying by his right foot; he still holds its rope
	var sack := Props.mat(Color(0.36, 0.3, 0.22), 1.0)
	Props.sphere(g, 0.22, Vector3(-0.45, 0.12, 0.3), sack, Vector3(1.1, 0.55, 0.9))
	Props.cylinder(g, 0.035, 0.06, 0.08, Vector3(-0.42, 0.25, 0.22), sack, Vector3(-30, 0, 0), 10)
	var arm_r: Node3D = p["arm_r"]
	var hand := upper.transform * (arm_r.transform * Vector3(0, HAND, 0))
	Props.no_shadow(Props.limb(g, hand, Vector3(-0.42, 0.28, 0.2), 0.01, Props.mat(Color(0.5, 0.42, 0.3), 1.0)))
	return p


# --- The reindeer --------------------------------------------------------------------

## The reindeer that drives the car (Props.reindeer_driver()), out of it: on its four legs,
## the same head, the same red scarf, with a little gold bell. About 2.1 m with its antlers.
static func reindeer(parent: Node3D, pos: Vector3, rot_y := 0.0) -> Dictionary:
	var g := Props.group(parent, pos, rot_y)
	var fur := Props.mat(Color(0.45, 0.29, 0.17), 0.95)
	var light_fur := Props.mat(Color(0.82, 0.72, 0.58), 0.95)
	var dark := Props.mat(Color(0.05, 0.04, 0.04), 0.3)
	var antler := Props.mat(Color(0.86, 0.8, 0.66), 0.7)
	var scarf := Props.mat(Props.RED, 0.9)
	# The body: a long barrel, a strong chest, a pale belly, a pale mane under the neck, a white tail
	Props.sphere(g, 0.35, Vector3(0, 0.95, -0.05), fur, Vector3(0.8, 0.85, 1.7))
	Props.sphere(g, 0.28, Vector3(0, 1.0, 0.35), fur, Vector3(0.95, 1.05, 1.0))
	Props.sphere(g, 0.3, Vector3(0, 0.8, -0.02), light_fur, Vector3(0.72, 0.55, 1.45))
	Props.sphere(g, 0.13, Vector3(0, 1.04, 0.58), light_fur, Vector3(0.9, 1.3, 0.75))
	Props.sphere(g, 0.07, Vector3(0, 1.1, -0.66), Props.mat(Color(0.92, 0.9, 0.85), 1.0), Vector3(0.8, 1.2, 0.6))
	# The legs: straight in front, the hocks bent backward behind
	for side in [-1, 1]:
		var x: float = side * 0.17
		var f_knee := Vector3(x, 0.45, 0.4)
		var f_hoof := Vector3(x, 0.08, 0.38)
		Props.limb(g, Vector3(x, 0.88, 0.38), f_knee, 0.06, fur)
		Props.sphere(g, 0.055, f_knee, fur)
		Props.limb(g, f_knee, f_hoof, 0.042, fur)
		Props.cylinder(g, 0.05, 0.062, 0.08, Vector3(x, 0.04, f_hoof.z + 0.01), dark, Vector3.ZERO, 10)
		Props.sphere(g, 0.15, Vector3(side * 0.15, 0.9, -0.42), fur, Vector3(0.6, 1.15, 0.95))  # the thigh
		var h_knee := Vector3(x, 0.55, -0.36)
		var hock := Vector3(x, 0.32, -0.5)
		var h_hoof := Vector3(x, 0.08, -0.47)
		Props.limb(g, Vector3(x, 0.88, -0.44), h_knee, 0.07, fur)
		Props.sphere(g, 0.06, h_knee, fur)
		Props.limb(g, h_knee, hock, 0.05, fur)
		Props.sphere(g, 0.045, hock, fur)
		Props.limb(g, hock, h_hoof, 0.04, fur)
		Props.cylinder(g, 0.05, 0.062, 0.08, Vector3(x, 0.04, h_hoof.z + 0.01), dark, Vector3.ZERO, 10)
	# The neck, its red scarf (two tails hanging in front) and a gold bell
	Props.limb(g, Vector3(0, 1.12, 0.45), Vector3(0, 1.44, 0.7), 0.1, fur)
	Props.torus(g, 0.1, 0.165, Vector3(0, 1.24, 0.544), scarf, Vector3(38, 0, 0))
	Props.box(g, Vector3(0.08, 0.28, 0.025), Vector3(0.07, 1.06, 0.7), scarf, Vector3(12, 0, 8))
	Props.box(g, Vector3(0.08, 0.22, 0.025), Vector3(-0.01, 1.08, 0.71), scarf, Vector3(10, 0, -6))
	Props.no_shadow(Props.sphere(g, 0.03, Vector3(-0.07, 1.16, 0.68), Props.mat(Props.GOLD, 0.3, 0.8)))
	# The head (the driver's, a little bigger), in a pivot so it can turn
	var head := Props.group(g, Vector3(0, 1.5, 0.76))
	head.scale = Vector3.ONE * 1.3
	head.rotation_degrees.x = 8.0  # (it looks a little down, at the visitors)
	Props.sphere(head, 0.13, Vector3(0, 0.04, 0.02), fur, Vector3(0.85, 0.9, 1.1))
	Props.sphere(head, 0.08, Vector3(0, -0.01, 0.15), light_fur, Vector3(0.85, 0.75, 1.2))
	Props.sphere(head, 0.035, Vector3(0, 0.0, 0.245), dark)
	for side in [-1, 1]:
		Props.sphere(head, 0.026, Vector3(side * 0.07, 0.07, 0.115), dark)
		Props.no_shadow(Props.sphere(head, 0.009, Vector3(side * 0.078, 0.082, 0.137), Props.mat(Color.WHITE, 0.2)))
		var ear := Props.sphere(head, 0.05, Vector3(side * 0.12, 0.1, -0.02), fur, Vector3(0.5, 1.2, 0.3))
		ear.rotation_degrees.z = -side * 50
		# Antlers: a beam that bends back then up, and three tines
		var base := Vector3(side * 0.06, 0.13, -0.01)
		var bend := Vector3(side * 0.17, 0.3, -0.07)
		var top := Vector3(side * 0.24, 0.46, 0.01)
		Props.limb(head, base, bend, 0.018, antler)
		Props.sphere(head, 0.018, bend, antler)
		Props.limb(head, bend, top, 0.015, antler)
		Props.limb(head, base.lerp(bend, 0.4), Vector3(side * 0.08, 0.26, 0.06), 0.012, antler)
		Props.limb(head, bend, Vector3(side * 0.28, 0.33, -0.05), 0.012, antler)
		Props.limb(head, bend.lerp(top, 0.6), Vector3(side * 0.16, 0.48, 0.07), 0.011, antler)
	return {"node": g, "head": head}


# --- The investigators ---------------------------------------------------------------

## The lead investigator: a plain white t-shirt, jeans, white sneakers, messy white hair,
## a gold badge on the belt, a watch, a notebook in the left hand.
static func lead_investigator(parent: Node3D, pos: Vector3) -> Dictionary:
	var tee := Props.mat(Color(0.96, 0.96, 0.95), 0.9)
	var white_hair := Color(0.94, 0.94, 0.96)
	var p := _human(parent, pos, {"skin": SKIN[0], "shirt": tee, "short_sleeves": true,
		"trousers": Props.mat(Color(0.17, 0.23, 0.36), 0.95), "shoes": Props.mat(Color(0.88, 0.88, 0.86), 0.7),
		"hair": white_hair, "brows": -4.0})
	var upper: Node3D = p["upper"]
	var head: Node3D = p["head"]
	var arm_l: Node3D = p["arm_l"]
	Props.no_shadow(Props.torus(upper, 0.05, 0.068, Vector3(0, 0.56, 0), tee))  # the crew neck
	var belt := Props.cylinder(upper, 0.195, 0.195, 0.035, Vector3(0, 0.07, 0), Props.mat(Color(0.25, 0.15, 0.08), 0.6),
		Vector3.ZERO, 16)
	belt.scale.z = 0.65
	Props.no_shadow(Props.box(upper, Vector3(0.045, 0.055, 0.008), Vector3(0.1, 0.07, 0.112),
		Props.mat(Props.GOLD, 0.3, 0.8), Vector3(0, 25, 0)))
	for leg: Node3D in [p["leg_r"], p["leg_l"]]:  # the sneakers' dark soles
		Props.no_shadow(Props.box(leg, Vector3(0.115, 0.025, 0.28), Vector3(0, 0.0125 - HIP, 0.04),
			Props.mat(Color(0.2, 0.2, 0.22), 0.8)))
	Props.no_shadow(Props.cylinder(arm_l, 0.046, 0.046, 0.022, Vector3(0, -0.58, 0), Props.mat(Color(0.1, 0.1, 0.1), 0.5),
		Vector3.ZERO, 10))
	Props.no_shadow(Props.box(arm_l, Vector3(0.006, 0.026, 0.026), Vector3(0.046, -0.58, 0), Props.mat(Color(0.8, 0.8, 0.82), 0.2, 0.9)))
	_hair(head, white_hair, "messy")
	_hold(p, "notebook")
	return p


## A common investigator. look (see INVESTIGATORS):
##   "coat", "trousers": Color (a belted trench coat), or "suit": true (the forensic team's
##   white suit, hood, mask and blue gloves); "skin": an index in SKIN; "hair": Color;
##   "style": "short", "ponytail", "messy"; "hat": "fedora" or "cap", "hat_color": Color;
##   "glasses", "mustache": bool; "brows": deg; "item": "notebook", "flashlight", "camera",
##   "clipboard" or "coffee".
static func investigator(parent: Node3D, pos: Vector3, look: Dictionary) -> Dictionary:
	var skin: Color = SKIN[int(look.get("skin", 0))]
	var hair: Color = look.get("hair", Color(0.15, 0.1, 0.07))
	var hat: String = look.get("hat", "")
	var p: Dictionary
	if look.get("suit", false):
		var white := Props.mat(Color(0.93, 0.94, 0.95), 0.95)
		p = _human(parent, pos, {"skin": skin, "shirt": white, "trousers": white, "girth": 1.06, "hair": hair,
			"shoes": Props.mat(Color(0.55, 0.7, 0.9), 0.8), "hand": Props.mat(Color(0.25, 0.45, 0.85), 0.5)})
		var head: Node3D = p["head"]
		Props.sphere(head, 0.135, Vector3(0, 0.01, -0.035), white)  # the hood
		Props.no_shadow(Props.box(head, Vector3(0.1, 0.065, 0.04), Vector3(0, -0.035, 0.112),
			Props.mat(Color(0.82, 0.88, 0.95), 0.9)))  # the mask
	else:
		var coat_color: Color = look["coat"]
		var coat := Props.mat(coat_color, 0.9)
		p = _human(parent, pos, {"skin": skin, "shirt": coat, "trousers": Props.mat(look["trousers"], 0.9),
			"shoes": Props.mat(Color(0.1, 0.07, 0.05), 0.5), "hair": hair, "brows": look.get("brows", 0.0)})
		_trench_coat(p["upper"], coat, coat_color)
		var head: Node3D = p["head"]
		_hair(head, hair, look.get("style", "short"), hat != "")
		if hat == "fedora":
			_fedora(head, look["hat_color"])
		elif hat == "cap":
			_flat_cap(head, look["hat_color"])
	if look.get("glasses", false):
		_glasses(p["head"])
	if look.get("mustache", false):
		_mustache(p["head"], hair)
	_hold(p, look.get("item", ""))
	return p


## A trench coat down to the knees, belted, its collar turned up (over _human()'s body).
static func _trench_coat(upper: Node3D, coat: Material, color: Color) -> void:
	var skirt := Props.cylinder(upper, 0.2, 0.25, 0.5, Vector3(0, -0.2, 0), coat, Vector3.ZERO, 18)
	skirt.scale.z = 0.7
	var dark := Props.mat(color.darkened(0.35), 0.8)
	var belt := Props.cylinder(upper, 0.197, 0.197, 0.045, Vector3(0, 0.1, 0), dark, Vector3.ZERO, 18)
	belt.scale.z = 0.64
	Props.no_shadow(Props.box(upper, Vector3(0.05, 0.04, 0.012), Vector3(0, 0.1, 0.13), dark))  # the buckle
	for side in [-1, 1]:
		for y in [0.2, 0.32, 0.44]:
			Props.no_shadow(Props.sphere(upper, 0.012, Vector3(side * 0.055, y, 0.116), dark))
		Props.box(upper, Vector3(0.09, 0.11, 0.02), Vector3(side * 0.085, 0.6, 0.06), coat,
			Vector3(-10, side * 30, -side * 15))


## What an investigator holds: in the left hand a notebook, in the right one a lit
## flashlight, a clipboard or a cup of coffee; a camera hangs on the chest.
static func _hold(p: Dictionary, item: String) -> void:
	var right: Node3D = p["arm_r"]
	var left: Node3D = p["arm_l"]
	var upper: Node3D = p["upper"]
	var black := Props.mat(Color(0.06, 0.06, 0.07), 0.4, 0.3)
	match item:
		"notebook":
			left.rotation_degrees.x = -30.0
			Props.box(left, Vector3(0.1, 0.14, 0.016), Vector3(0, HAND - 0.02, 0.05), Props.mat(Color(0.35, 0.12, 0.08), 0.7))
			Props.no_shadow(Props.box(left, Vector3(0.085, 0.125, 0.004), Vector3(0, HAND - 0.02, 0.06),
				Props.mat(Color(0.93, 0.9, 0.82), 0.9)))
		"flashlight":
			right.rotation_degrees.x = -50.0  # (it points ahead, at the floor)
			Props.cylinder(right, 0.022, 0.022, 0.2, Vector3(0, HAND - 0.08, 0.02), black, Vector3.ZERO, 10)
			Props.cylinder(right, 0.032, 0.024, 0.05, Vector3(0, HAND - 0.19, 0.02), black, Vector3.ZERO, 10)
			Props.no_shadow(Props.cylinder(right, 0.028, 0.028, 0.005, Vector3(0, HAND - 0.216, 0.02),
				Props.glow(Color(1.0, 0.95, 0.75), 4.0), Vector3.ZERO, 10))
		"camera":
			Props.box(upper, Vector3(0.13, 0.085, 0.07), Vector3(0, 0.32, 0.17), black)
			Props.cylinder(upper, 0.03, 0.03, 0.05, Vector3(0, 0.31, 0.225), black, Vector3(90, 0, 0), 12)
			Props.no_shadow(Props.cylinder(upper, 0.022, 0.022, 0.004, Vector3(0, 0.31, 0.251), Props.glass(), Vector3(90, 0, 0), 12))
			for side in [-1, 1]:  # the strap, around the neck
				Props.no_shadow(Props.limb(upper, Vector3(side * 0.06, 0.34, 0.15), Vector3(side * 0.07, 0.57, 0.02), 0.006, black))
			# and an evidence bag in the left hand, with its red label
			left.rotation_degrees.x = -15.0
			Props.no_shadow(Props.box(left, Vector3(0.12, 0.16, 0.01), Vector3(0, HAND - 0.1, 0.03), Props.glass()))
			Props.no_shadow(Props.box(left, Vector3(0.12, 0.03, 0.012), Vector3(0, HAND - 0.035, 0.03),
				Props.mat(Color(0.7, 0.08, 0.08), 0.7)))
		"clipboard":
			right.rotation_degrees.x = -20.0
			Props.box(right, Vector3(0.2, 0.28, 0.012), Vector3(0, HAND - 0.1, 0.06), Props.mat(Color(0.45, 0.3, 0.17), 0.7))
			Props.no_shadow(Props.box(right, Vector3(0.18, 0.24, 0.004), Vector3(0, HAND - 0.115, 0.068),
				Props.mat(Color(0.95, 0.95, 0.92), 0.9)))
			Props.no_shadow(Props.box(right, Vector3(0.06, 0.025, 0.014), Vector3(0, HAND + 0.03, 0.07),
				Props.mat(Color(0.75, 0.75, 0.78), 0.3, 0.9)))
		"coffee":
			right.rotation_degrees.x = -35.0
			var upright := Vector3(35, 0, 0)  # (the cup stays straight in the bent arm)
			var up := Vector3(0, cos(deg_to_rad(35.0)), sin(deg_to_rad(35.0)))
			var cup := Vector3(0, HAND - 0.01, 0.045)
			Props.cylinder(right, 0.042, 0.036, 0.11, cup, Props.mat(Color(0.95, 0.95, 0.93), 0.8), upright, 12)
			Props.no_shadow(Props.cylinder(right, 0.044, 0.04, 0.04, cup, Props.mat(Color(0.5, 0.35, 0.22), 0.9), upright, 12))
			Props.no_shadow(Props.cylinder(right, 0.045, 0.045, 0.012, cup + up * 0.06, black, upright, 12))


# --- A body, hair, hats ------------------------------------------------------------------

## A person: legs, body, arms, a head with a face. look:
##   "skin": Color; "shirt": Material (the body); "sleeve": Material (default: the shirt);
##   "short_sleeves": bool (bare forearms); "hand": Material (default: skin, or gloves);
##   "trousers", "shoes": Material; "hair": Color (the eyebrows); "brows": deg (> 0 sad,
##   < 0 stern); "girth": the body's width (1 = normal); "hips": half the space between
##   the legs; "thick": the legs' thickness; "lean": deg (the upper body bends forward);
##   "tilt": deg (the head looks down); "head_z": the head juts forward; "arms_out": deg.
static func _human(parent: Node3D, pos: Vector3, look: Dictionary) -> Dictionary:
	var g := Props.group(parent, pos)
	var skin := Props.mat(look.get("skin", SKIN[0]), 0.7)
	var shirt: Material = look["shirt"]
	var sleeve: Material = look.get("sleeve", shirt)
	var hand: Material = look.get("hand", skin)
	var trousers: Material = look["trousers"]
	var shoes: Material = look["shoes"]
	var girth: float = look.get("girth", 1.0)
	var hips: float = look.get("hips", 0.1)
	var thick: float = look.get("thick", 1.0)
	var legs: Array[Node3D] = []
	for side in [-1, 1]:
		var hip := Props.group(g, Vector3(side * hips, HIP, 0))
		Props.cylinder(hip, 0.075 * thick, 0.058 * thick, 0.84, Vector3(0, -0.42, 0), trousers, Vector3.ZERO, 10)
		Props.box(hip, Vector3(0.11, 0.08, 0.27), Vector3(0, 0.04 - HIP, 0.04), shoes)
		legs.append(hip)
	# The upper body bends at the hips
	var upper := Props.group(g, Vector3(0, HIP, 0))
	upper.rotation_degrees.x = look.get("lean", 0.0)
	var w := 0.19 * girth
	var pelvis := Props.cylinder(upper, w * 0.95, w * 0.95, 0.16, Vector3(0, 0.03, 0), trousers, Vector3.ZERO, 16)
	pelvis.scale.z = 0.66
	var torso := Props.cylinder(upper, w, w, 0.5, Vector3(0, 0.3, 0), shirt, Vector3.ZERO, 16)
	torso.scale.z = 0.62
	Props.sphere(upper, w, Vector3(0, 0.55, 0), shirt, Vector3(1.0, 0.25, 0.62))  # the shoulders
	var head_z: float = look.get("head_z", 0.0)
	Props.limb(upper, Vector3(0, 0.54, 0), Vector3(0, 0.68, head_z), 0.053, skin)  # the neck
	# Arms, in pivots at the shoulders
	var arms: Array[Node3D] = []
	var out: float = look.get("arms_out", 6.0)
	var short: bool = look.get("short_sleeves", false)
	for side in [-1, 1]:
		var arm := Props.group(upper, Vector3(side * (w + 0.045), 0.52, 0))
		arm.rotation_degrees.z = side * out
		Props.sphere(arm, 0.066, Vector3.ZERO, sleeve)
		if short:
			Props.cylinder(arm, 0.064, 0.06, 0.17, Vector3(0, -0.085, 0), sleeve, Vector3.ZERO, 10)
			Props.cylinder(arm, 0.05, 0.047, 0.15, Vector3(0, -0.23, 0), skin, Vector3.ZERO, 10)
		else:
			Props.cylinder(arm, 0.058, 0.05, 0.31, Vector3(0, -0.155, 0), sleeve, Vector3.ZERO, 10)
		var forearm: Material = sleeve
		if short:
			forearm = skin
		Props.cylinder(arm, 0.048, 0.042, 0.3, Vector3(0, -0.45, 0), forearm, Vector3.ZERO, 10)
		Props.sphere(arm, 0.048, Vector3(0, HAND, 0), hand, Vector3(0.75, 1.15, 0.6))
		arms.append(arm)
	# The head, in a pivot: eyes, eyebrows, ears, nose, mouth
	var head := Props.group(upper, Vector3(0, HEAD - HIP, head_z))
	head.rotation_degrees.x = look.get("tilt", 0.0)
	Props.sphere(head, 0.11, Vector3.ZERO, skin, Vector3(0.9, 1.08, 1.0))
	var dark := Props.mat(Color(0.04, 0.03, 0.03), 0.3)
	var brows := Props.mat(look.get("hair", Color(0.2, 0.14, 0.1)), 0.9)
	var angle: float = look.get("brows", 0.0)
	for side in [-1, 1]:
		Props.no_shadow(Props.sphere(head, 0.016, Vector3(side * 0.038, 0.015, 0.098), dark))
		Props.no_shadow(Props.box(head, Vector3(0.042, 0.009, 0.01), Vector3(side * 0.04, 0.045, 0.093), brows,
			Vector3(0, 0, -side * angle)))
		Props.no_shadow(Props.sphere(head, 0.026, Vector3(side * 0.097, 0.0, 0.0), skin, Vector3(0.45, 1.0, 0.8)))
	Props.no_shadow(Props.sphere(head, 0.02, Vector3(0, -0.012, 0.106), skin, Vector3(0.8, 1.0, 1.2)))
	Props.no_shadow(Props.box(head, Vector3(0.04, 0.006, 0.008), Vector3(0, -0.05, 0.098),
		Props.mat(Color(0.4, 0.17, 0.15), 0.8)))
	return {"node": g, "upper": upper, "head": head, "arm_r": arms[0], "arm_l": arms[1],
		"leg_r": legs[0], "leg_l": legs[1]}


## Hair: "short" (a cap of hair, the ears showing), "ponytail", "messy" (tufts on top),
## "bald" (a fringe around the back). under_hat: lower, so that it stays under the hat.
static func _hair(head: Node3D, color: Color, style := "short", under_hat := false, roughness := 0.85) -> void:
	var m := Props.mat(color, roughness)
	if style == "bald":
		Props.sphere(head, 0.1, Vector3(0, -0.005, -0.03), m, Vector3(1.03, 0.55, 0.95))
		return
	Props.sphere(head, 0.118, Vector3(0, 0.02 if under_hat else 0.045, -0.025), m, Vector3(0.9, 1.0, 1.0))
	if style == "ponytail":
		Props.sphere(head, 0.05, Vector3(0, 0.0, -0.145), m, Vector3(0.75, 1.7, 0.75))
		Props.no_shadow(Props.cylinder(head, 0.026, 0.026, 0.02, Vector3(0, 0.06, -0.14), Props.mat(Color(0.1, 0.1, 0.12), 0.6),
			Vector3(-20, 0, 0), 10))
	elif style == "messy":
		for tuft: Vector3 in [Vector3(0.04, 0.15, 0.02), Vector3(-0.05, 0.145, -0.01), Vector3(0.0, 0.16, -0.05),
				Vector3(0.06, 0.12, 0.06), Vector3(-0.04, 0.125, 0.07), Vector3(0.02, 0.115, 0.09), Vector3(-0.07, 0.1, -0.07)]:
			Props.sphere(head, 0.045, tuft, m, Vector3(1.0, 0.8, 1.0))


static func _fedora(head: Node3D, color: Color) -> void:
	var hat := Props.group(head, Vector3(0, 0.095, -0.005))
	hat.rotation_degrees.x = -6.0
	var felt := Props.mat(color, 0.85)
	Props.cylinder(hat, 0.17, 0.17, 0.012, Vector3.ZERO, felt, Vector3.ZERO, 24)
	Props.cylinder(hat, 0.092, 0.105, 0.11, Vector3(0, 0.06, 0), felt, Vector3.ZERO, 20)
	Props.no_shadow(Props.cylinder(hat, 0.107, 0.107, 0.024, Vector3(0, 0.018, 0), Props.mat(Color(0.08, 0.06, 0.05), 0.7),
		Vector3.ZERO, 20))  # the band


static func _flat_cap(head: Node3D, color: Color) -> void:
	var cap := Props.group(head, Vector3(0, 0.085, 0))
	cap.rotation_degrees.x = 6.0  # (pulled down a little over the eyes)
	var m := Props.mat(color, 0.95)
	Props.sphere(cap, 0.12, Vector3(0, 0, -0.005), m, Vector3(0.95, 0.42, 1.05))
	Props.box(cap, Vector3(0.15, 0.012, 0.07), Vector3(0, -0.01, 0.115), m, Vector3(8, 0, 0))  # the peak


static func _glasses(head: Node3D) -> void:
	var m := Props.mat(Color(0.08, 0.08, 0.09), 0.4, 0.5)
	for side in [-1, 1]:
		Props.no_shadow(Props.torus(head, 0.017, 0.022, Vector3(side * 0.038, 0.015, 0.112), m, Vector3(90, 0, 0)))
		Props.no_shadow(Props.limb(head, Vector3(side * 0.062, 0.02, 0.112), Vector3(side * 0.11, 0.02, 0.0), 0.003, m))
	Props.no_shadow(Props.box(head, Vector3(0.022, 0.005, 0.005), Vector3(0, 0.02, 0.112), m))


static func _mustache(head: Node3D, color: Color) -> void:
	var m := Props.mat(color, 0.9)
	for side in [-1, 1]:
		Props.no_shadow(Props.sphere(head, 0.026, Vector3(side * 0.022, -0.033, 0.103), m, Vector3(1.3, 0.55, 0.7)))
