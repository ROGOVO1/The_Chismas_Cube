class_name Characters
extends RefCounted
## The story's people (the elves are in props.gd), built from simple shapes like the rest
## of the game. For now they only stand in the model room (model_room.gd).
##
## Each one: its feet at the origin, facing +Z (its right hand on the -X side), about
## 1.8 m tall. Each function returns its parts ({"node", "head", "arm_r", "elbow_r", ...})
## so that it can be posed or animated later (_reach() bends an arm toward a point).

const SKIN := [Color(0.87, 0.72, 0.6), Color(0.72, 0.53, 0.4), Color(0.45, 0.3, 0.2), Color(0.95, 0.82, 0.74)]
const HIP := 0.92    ## the hips' height
const HEAD := 1.64   ## the middle of the head
const ELBOW := -0.3  ## the elbow, below its shoulder (in the arm's pivot)
const HAND := -0.36  ## the middle of a hand, below its elbow (in the elbow's pivot)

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
## shoes, slicked-back hair, a thin mustache and an earpiece. He never smiles. He has the
## detailed body (a real face, fingers, a tapered chest) and stands like a bodyguard,
## his hands folded in front of him.
static func guard(parent: Node3D, pos: Vector3) -> Dictionary:
	var suit := Props.mat(Color(0.07, 0.07, 0.09), 0.45)
	var satin := Props.mat(Color(0.015, 0.015, 0.02), 0.15)
	var white := Props.mat(Color(0.95, 0.95, 0.93), 0.6)
	var tie := Props.mat(Color(0.42, 0.03, 0.07), 0.35)
	var hair := Color(0.03, 0.03, 0.035)
	var p := _human(parent, pos, {"skin": Color(0.86, 0.78, 0.72), "shirt": suit, "trousers": suit,
		"shoes": Props.mat(Color(0.02, 0.02, 0.02), 0.12, 0.3), "hand": white, "hair": hair, "brows": -14.0,
		"detailed": true, "eyes": Color(0.3, 0.36, 0.4)})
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
	# The shirt's collar around the neck, white cuffs under the sleeves
	Props.no_shadow(Props.cylinder(upper, 0.062, 0.066, 0.05, Vector3(0, 0.575, 0), white, Vector3.ZERO, 12))
	for elbow: Node3D in [p["elbow_r"], p["elbow_l"]]:
		Props.no_shadow(Props.cylinder(elbow, 0.046, 0.046, 0.025, Vector3(0, -0.3, 0), white, Vector3.ZERO, 10))
	# The hands folded in front of him, the elbows out
	for side in [-1, 1]:
		var arm: Node3D = p["arm_r"] if side < 0 else p["arm_l"]
		var elbow: Node3D = p["elbow_r"] if side < 0 else p["elbow_l"]
		_reach(arm, elbow, Vector3(side * 0.045, 0.02, 0.19), Vector3(side, 0, -0.6))
	# Slicked-back black hair, a thin mustache, and the earpiece's curly wire
	_hair(head, hair, "slick", false, 0.25)
	Props.no_shadow(Props.box(head, Vector3(0.045, 0.006, 0.008), Vector3(0, -0.044, 0.108), Props.mat(hair, 0.5)))
	Props.no_shadow(Props.sphere(head, 0.012, Vector3(-0.106, 0.0, 0.01), Props.mat(Color(0.1, 0.1, 0.1), 0.4)))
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
		"girth": 1.45, "hips": 0.13, "thick": 1.25, "lean": 12.0, "tilt": 15.0, "head_z": 0.07, "arms_out": 9.0, "elbows": 0.0})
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
	for elbow: Node3D in [p["elbow_r"], p["elbow_l"]]:
		Props.torus(elbow, 0.035, 0.075, Vector3(0, -0.28, 0), fur)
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
	var elbow_r: Node3D = p["elbow_r"]
	var hand := upper.transform * (arm_r.transform * (elbow_r.transform * Vector3(0, HAND, 0)))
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

## The lead investigator: a plain white t-shirt, jeans, white sneakers, long white hair,
## a gold badge on the belt, a watch, a notebook in the left hand.
static func lead_investigator(parent: Node3D, pos: Vector3) -> Dictionary:
	var tee := Props.mat(Color(0.96, 0.96, 0.95), 0.9)
	var white_hair := Color(0.94, 0.94, 0.96)
	var p := _human(parent, pos, {"skin": SKIN[0], "shirt": tee, "short_sleeves": true,
		"trousers": Props.mat(Color(0.17, 0.23, 0.36), 0.95), "shoes": Props.mat(Color(0.88, 0.88, 0.86), 0.7),
		"hair": white_hair, "brows": -4.0})
	var upper: Node3D = p["upper"]
	var head: Node3D = p["head"]
	var elbow_l: Node3D = p["elbow_l"]
	Props.no_shadow(Props.torus(upper, 0.05, 0.068, Vector3(0, 0.56, 0), tee))  # the crew neck
	var belt := Props.cylinder(upper, 0.195, 0.195, 0.035, Vector3(0, 0.07, 0), Props.mat(Color(0.25, 0.15, 0.08), 0.6),
		Vector3.ZERO, 16)
	belt.scale.z = 0.65
	Props.no_shadow(Props.box(upper, Vector3(0.045, 0.055, 0.008), Vector3(0.1, 0.07, 0.112),
		Props.mat(Props.GOLD, 0.3, 0.8), Vector3(0, 25, 0)))
	for leg: Node3D in [p["leg_r"], p["leg_l"]]:  # the sneakers' dark soles
		Props.no_shadow(Props.box(leg, Vector3(0.115, 0.025, 0.28), Vector3(0, 0.0125 - HIP, 0.04),
			Props.mat(Color(0.2, 0.2, 0.22), 0.8)))
	Props.no_shadow(Props.cylinder(elbow_l, 0.046, 0.046, 0.022, Vector3(0, -0.28, 0), Props.mat(Color(0.1, 0.1, 0.1), 0.5),
		Vector3.ZERO, 10))
	Props.no_shadow(Props.box(elbow_l, Vector3(0.006, 0.026, 0.026), Vector3(0.046, -0.28, 0),
		Props.mat(Color(0.8, 0.8, 0.82), 0.2, 0.9)))
	_hair(head, white_hair, "long")
	_hold(p, "notebook")
	return p


## Detective Hollis, sent by Santa the morning an elf collapsed (detective.gd): long dark
## hair, loose, down to the middle of the back; a long, loose white tee (long sleeves, down
## over the hips); light blue jeans, worn at the knees, rolled up at the ankles; dark
## sneakers; a gold badge hanging on a cord. A flashlight in the right hand, a notebook in
## the left. The detailed body (a real face, fingers). Its parts also give "lamp": a point
## at the flashlight's glass, its -Z along the beam (detective.gd puts a light there).
static func detective(parent: Node3D, pos: Vector3) -> Dictionary:
	var tee := Props.mat(Color(0.95, 0.95, 0.94), 0.92)
	var denim := Props.mat(Color(0.25, 0.39, 0.6), 0.95)
	var hair_color := Color(0.09, 0.065, 0.05)
	var hair := Props.mat(hair_color, 0.8)
	var p := _human(parent, pos, {"skin": SKIN[1], "shirt": tee, "trousers": denim, "thick": 1.08,
		"shoes": Props.mat(Color(0.16, 0.16, 0.18), 0.85), "hair": hair_color, "brows": 6.0,
		"detailed": true, "eyes": Color(0.3, 0.33, 0.36)})
	var upper: Node3D = p["upper"]
	var head: Node3D = p["head"]
	# The tee: long and loose, down over the hips; a crew neck, a hem, loose cuffs
	var long := Props.cylinder(upper, 0.186, 0.216, 0.34, Vector3(0, -0.03, 0), tee, Vector3.ZERO, 18)
	long.scale.z = 0.66
	var hem := Props.mat(Color(0.86, 0.86, 0.85), 0.92)
	var ring := Props.cylinder(upper, 0.222, 0.222, 0.022, Vector3(0, -0.189, 0), hem, Vector3.ZERO, 18)
	ring.scale.z = 0.66
	Props.no_shadow(Props.torus(upper, 0.05, 0.068, Vector3(0, 0.56, 0), tee))
	for fold: Vector3 in [Vector3(0.07, 0.1, 0.158), Vector3(-0.05, 0.02, 0.165)]:  # (a few creases)
		Props.no_shadow(Props.sphere(upper, 0.05, fold, hem, Vector3(1.6, 0.18, 0.2)))
	for elbow: Node3D in [p["elbow_r"], p["elbow_l"]]:
		Props.no_shadow(Props.torus(elbow, 0.036, 0.053, Vector3(0, -0.27, 0), tee))
	# The badge, on a black cord around the neck: gold, on a leather backing
	var cord := Props.mat(Color(0.05, 0.05, 0.05), 0.6)
	for side in [-1, 1]:
		var collar := Vector3(side * 0.06, 0.53, 0.122)
		Props.no_shadow(Props.limb(upper, Vector3(side * 0.055, 0.6, 0.04), collar, 0.004, cord))
		Props.no_shadow(Props.limb(upper, collar, Vector3(side * 0.02, 0.4, 0.124), 0.004, cord))
	Props.no_shadow(Props.box(upper, Vector3(0.07, 0.095, 0.006), Vector3(0, 0.36, 0.122), Props.mat(Color(0.18, 0.1, 0.06), 0.7)))
	Props.no_shadow(Props.box(upper, Vector3(0.05, 0.06, 0.006), Vector3(0, 0.365, 0.127), Props.mat(Props.GOLD, 0.3, 0.85)))
	# The jeans: a lighter seam down the outside of each leg, worn knees, rolled cuffs, and
	# the sneakers' white soles and laces
	var seam := Props.mat(Color(0.45, 0.55, 0.72), 0.9)
	var worn := Props.mat(Color(0.3, 0.44, 0.64), 0.95)
	var white := Props.mat(Color(0.92, 0.92, 0.9), 0.7)
	for i in 2:
		var leg: Node3D = [p["leg_r"], p["leg_l"]][i]
		var side := -1 if i == 0 else 1  # (the right leg is on the -X side)
		Props.no_shadow(Props.limb(leg, Vector3(side * 0.08, -0.04, 0), Vector3(side * 0.066, -0.76, 0), 0.0045, seam))
		Props.no_shadow(Props.sphere(leg, 0.05, Vector3(0, -0.45, 0.06), worn, Vector3(1.0, 2.2, 0.3)))
		Props.cylinder(leg, 0.071, 0.071, 0.05, Vector3(0, -0.78, 0), worn, Vector3.ZERO, 12)
		Props.box(leg, Vector3(0.118, 0.028, 0.285), Vector3(0, 0.014 - HIP, 0.04), white)
		for k in 3:
			Props.no_shadow(Props.box(leg, Vector3(0.06, 0.006, 0.01), Vector3(0, 0.083 - HIP, 0.075 + k * 0.03), white))
	# The hair, straight: close on the skull, falling on each side of the face down to the
	# jaw... and on down the back, in one fall (that part on the body, so that the head can
	# turn a little without dragging it along)
	Props.sphere(head, 0.116, Vector3(0, 0.03, -0.02), hair, Vector3(0.92, 0.95, 1.0))
	Props.sphere(head, 0.1, Vector3(0, -0.05, -0.07), hair, Vector3(1.0, 1.3, 0.6))
	for side in [-1, 1]:
		Props.sphere(head, 0.05, Vector3(side * 0.092, -0.04, 0.0), hair, Vector3(0.45, 2.6, 1.1))
	var fall := Props.cylinder(upper, 0.1, 0.09, 0.5, Vector3(0, 0.43, -0.135), hair, Vector3.ZERO, 14)
	fall.scale.z = 0.25
	Props.sphere(upper, 0.09, Vector3(0, 0.18, -0.135), hair, Vector3(1.0, 0.6, 0.25))
	_hold(p, "flashlight")
	_hold(p, "notebook")
	var lamp := Props.group(p["elbow_r"], Vector3(0, HAND - 0.22, 0.02))
	lamp.rotation_degrees.x = -90.0  # (its -Z down the forearm: along the beam)
	p["lamp"] = lamp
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
	var hand_r: Node3D = p["elbow_r"]  # (what a hand holds goes in its forearm's pivot)
	var hand_l: Node3D = p["elbow_l"]
	var upper: Node3D = p["upper"]
	var black := Props.mat(Color(0.06, 0.06, 0.07), 0.4, 0.3)
	match item:
		"notebook":
			left.rotation_degrees.x = -30.0
			Props.box(hand_l, Vector3(0.1, 0.14, 0.016), Vector3(0, HAND - 0.02, 0.05), Props.mat(Color(0.35, 0.12, 0.08), 0.7))
			Props.no_shadow(Props.box(hand_l, Vector3(0.085, 0.125, 0.004), Vector3(0, HAND - 0.02, 0.06),
				Props.mat(Color(0.93, 0.9, 0.82), 0.9)))
		"flashlight":
			right.rotation_degrees.x = -50.0  # (it points ahead, at the floor)
			Props.cylinder(hand_r, 0.022, 0.022, 0.2, Vector3(0, HAND - 0.08, 0.02), black, Vector3.ZERO, 10)
			Props.cylinder(hand_r, 0.032, 0.024, 0.05, Vector3(0, HAND - 0.19, 0.02), black, Vector3.ZERO, 10)
			Props.no_shadow(Props.cylinder(hand_r, 0.028, 0.028, 0.005, Vector3(0, HAND - 0.216, 0.02),
				Props.glow(Color(1.0, 0.95, 0.75), 4.0), Vector3.ZERO, 10))
		"camera":
			Props.box(upper, Vector3(0.13, 0.085, 0.07), Vector3(0, 0.32, 0.17), black)
			Props.cylinder(upper, 0.03, 0.03, 0.05, Vector3(0, 0.31, 0.225), black, Vector3(90, 0, 0), 12)
			Props.no_shadow(Props.cylinder(upper, 0.022, 0.022, 0.004, Vector3(0, 0.31, 0.251), Props.glass(), Vector3(90, 0, 0), 12))
			for side in [-1, 1]:  # the strap, around the neck
				Props.no_shadow(Props.limb(upper, Vector3(side * 0.06, 0.34, 0.15), Vector3(side * 0.07, 0.57, 0.02), 0.006, black))
			# and an evidence bag in the left hand, with its red label
			left.rotation_degrees.x = -15.0
			Props.no_shadow(Props.box(hand_l, Vector3(0.12, 0.16, 0.01), Vector3(0, HAND - 0.1, 0.03), Props.glass()))
			Props.no_shadow(Props.box(hand_l, Vector3(0.12, 0.03, 0.012), Vector3(0, HAND - 0.035, 0.03),
				Props.mat(Color(0.7, 0.08, 0.08), 0.7)))
		"clipboard":
			right.rotation_degrees.x = -20.0
			Props.box(hand_r, Vector3(0.2, 0.28, 0.012), Vector3(0, HAND - 0.1, 0.06), Props.mat(Color(0.45, 0.3, 0.17), 0.7))
			Props.no_shadow(Props.box(hand_r, Vector3(0.18, 0.24, 0.004), Vector3(0, HAND - 0.115, 0.068),
				Props.mat(Color(0.95, 0.95, 0.92), 0.9)))
			Props.no_shadow(Props.box(hand_r, Vector3(0.06, 0.025, 0.014), Vector3(0, HAND + 0.03, 0.07),
				Props.mat(Color(0.75, 0.75, 0.78), 0.3, 0.9)))
		"coffee":
			right.rotation_degrees.x = -35.0
			# The cup stays straight in the bent arm (the shoulder and the elbow both turn)
			var tilt := -(right.rotation_degrees.x + hand_r.rotation_degrees.x)
			var upright := Vector3(tilt, 0, 0)
			var up := Vector3(0, cos(deg_to_rad(tilt)), sin(deg_to_rad(tilt)))
			var cup := Vector3(0, HAND - 0.01, 0.045)
			Props.cylinder(hand_r, 0.042, 0.036, 0.11, cup, Props.mat(Color(0.95, 0.95, 0.93), 0.8), upright, 12)
			Props.no_shadow(Props.cylinder(hand_r, 0.044, 0.04, 0.04, cup, Props.mat(Color(0.5, 0.35, 0.22), 0.9), upright, 12))
			Props.no_shadow(Props.cylinder(hand_r, 0.045, 0.045, 0.012, cup + up * 0.06, black, upright, 12))


# --- The story's other people --------------------------------------------------------

## Mrs. Claus: a long dark green velvet dress with a white fur hem and a gold sash, a red
## shawl, a white lace collar, silver hair in a bun, gold spectacles, pale eyes, and an
## old lantern hanging from her hand (it really glows).
static func mrs_claus(parent: Node3D, pos: Vector3) -> Dictionary:
	var velvet := Props.mat(Color(0.06, 0.2, 0.12), 0.75)
	var fur := Props.mat(Color(0.92, 0.91, 0.88), 1.0)
	var gold := Props.mat(Props.GOLD, 0.3, 0.8)
	var silver := Color(0.82, 0.82, 0.85)
	var p := _human(parent, pos, {"skin": SKIN[3], "shirt": velvet, "trousers": velvet,
		"shoes": Props.mat(Color(0.1, 0.05, 0.04), 0.5), "hair": silver, "brows": 4.0,
		"girth": 0.95, "detailed": true, "eyes": Color(0.55, 0.62, 0.66)})
	var g: Node3D = p["node"]
	g.scale = Vector3.ONE * 0.96
	var upper: Node3D = p["upper"]
	var head: Node3D = p["head"]
	# The long skirt down to the floor, its fur hem; the gold sash at the waist
	var skirt := Props.cylinder(upper, 0.19, 0.34, 0.88, Vector3(0, -0.44, 0), velvet, Vector3.ZERO, 24)
	skirt.scale.z = 0.8
	var hem := Props.torus(upper, 0.3, 0.38, Vector3(0, -0.86, 0), fur)
	hem.scale.z = 0.8
	var sash := Props.cylinder(upper, 0.178, 0.178, 0.05, Vector3(0, 0.06, 0), gold, Vector3.ZERO, 20)
	sash.scale.z = 0.66
	# The red shawl over the shoulders, knotted in front; the lace collar
	var shawl := Props.mat(Color(0.5, 0.06, 0.07), 0.95)
	Props.sphere(upper, 0.24, Vector3(0, 0.48, -0.01), shawl, Vector3(1.08, 0.42, 0.72))
	Props.sphere(upper, 0.03, Vector3(0, 0.4, 0.13), shawl)
	Props.cylinder(upper, 0.02, 0.035, 0.14, Vector3(0.025, 0.31, 0.135), shawl, Vector3(0, 0, -8), 8)
	Props.no_shadow(Props.torus(upper, 0.05, 0.075, Vector3(0, 0.575, 0), fur))
	# Silver hair in a bun with a gold pin, gold spectacles
	_hair(head, silver, "slick", false, 0.6)
	Props.sphere(head, 0.055, Vector3(0, 0.075, -0.15), Props.mat(silver, 0.6))
	Props.no_shadow(Props.limb(head, Vector3(-0.075, 0.095, -0.14), Vector3(0.075, 0.07, -0.16), 0.004, gold))
	_glasses(head, Props.GOLD, 0.036, 0.115)
	# The lantern: it hangs straight down from her right hand
	var iron := Props.mat(Color(0.12, 0.11, 0.1), 0.6, 0.6)
	var lantern := Props.group(p["elbow_r"], Vector3(0, HAND - 0.2, 0))
	lantern.rotation_degrees = Vector3(8, 0, 6)  # (undoes the elbow's bend and the arm's angle)
	Props.torus(lantern, 0.035, 0.045, Vector3(0, 0.16, 0), iron, Vector3(0, 0, 90))  # the handle
	Props.cylinder(lantern, 0.0, 0.08, 0.06, Vector3(0, 0.12, 0), iron, Vector3.ZERO, 8)
	Props.cylinder(lantern, 0.08, 0.08, 0.015, Vector3(0, 0.09, 0), iron, Vector3.ZERO, 8)
	Props.box(lantern, Vector3(0.1, 0.14, 0.1), Vector3(0, 0.01, 0), Props.glow(Color(1.0, 0.75, 0.35), 2.5))
	for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
		var c := corner * 0.055
		Props.no_shadow(Props.limb(lantern, Vector3(c.x, -0.065, c.y), Vector3(c.x, 0.085, c.y), 0.008, iron))
	Props.cylinder(lantern, 0.075, 0.08, 0.025, Vector3(0, -0.075, 0), iron, Vector3.ZERO, 8)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.75, 0.4)
	light.light_energy = 0.8
	light.omni_range = 2.0
	lantern.add_child(light)
	return p


## Krampus, from the old Alpine tales: the dark, shaggy companion who comes for naughty
## children. Goat legs and cloven hooves, long curling horns, glowing eyes, a long red
## tongue and fangs, claws. Bells on his belt, a chain on his wrist, a birch switch in
## his hand, a wicker basket on his back. Hunched, about 2.15 m with his horns.
static func krampus(parent: Node3D, pos: Vector3) -> Dictionary:
	var g := Props.group(parent, pos)
	var fur := Props.mat(Color(0.12, 0.09, 0.07), 1.0)
	var hide := Props.mat(Color(0.26, 0.14, 0.12), 0.8)  # the bare skin of the face and the hands
	var horn := Props.mat(Color(0.22, 0.2, 0.18), 0.6)
	var hoof := Props.mat(Color(0.05, 0.04, 0.04), 0.4)
	var bone := Props.mat(Color(0.86, 0.82, 0.7), 0.5)
	var red := Props.mat(Color(0.6, 0.05, 0.08), 0.3)
	var gold := Props.mat(Props.GOLD, 0.3, 0.8)
	var twig := Props.mat(Color(0.3, 0.25, 0.2), 0.9)
	# Goat legs: the knee forward, the hock backward, cloven hooves
	for side in [-1, 1]:
		var x: float = side * 0.15
		var hip := Vector3(side * 0.14, 1.0, -0.05)
		var knee := Vector3(x, 0.66, 0.12)
		var hock := Vector3(x, 0.3, -0.12)
		var foot := Vector3(x, 0.07, -0.02)
		Props.sphere(g, 0.12, hip, fur, Vector3(0.85, 1.2, 0.95))
		Props.limb(g, hip, knee, 0.085, fur)
		Props.sphere(g, 0.075, knee, fur)
		Props.limb(g, knee, hock, 0.06, fur)
		Props.sphere(g, 0.05, hock, fur)
		Props.limb(g, hock, foot, 0.042, fur)
		for toe in [-1, 1]:
			Props.box(g, Vector3(0.04, 0.07, 0.1), Vector3(x + toe * 0.022, 0.035, 0.0), hoof)
	# The hunched body: hips, belly, a chest with a hump; shaggy fur hanging from the waist
	Props.sphere(g, 0.2, Vector3(0, 1.02, -0.05), fur, Vector3(1.1, 0.8, 0.85))
	Props.sphere(g, 0.24, Vector3(0, 1.32, 0.02), fur, Vector3(1.05, 1.15, 0.85))
	Props.sphere(g, 0.24, Vector3(0, 1.52, 0.1), fur, Vector3(1.25, 0.85, 0.85))
	for i in 12:
		var a := TAU * i / 12.0
		Props.cylinder(g, 0.055, 0.0, 0.22, Vector3(sin(a) * 0.18, 0.9, cos(a) * 0.14 - 0.05), fur, Vector3.ZERO, 6)
	# The belt and its bells
	var belt := Props.torus(g, 0.235, 0.265, Vector3(0, 1.08, -0.05), Props.mat(Color(0.2, 0.12, 0.07), 0.6))
	belt.scale.z = 0.75
	for i in 5:
		var a := deg_to_rad(-50.0 + i * 25.0)
		Props.sphere(g, 0.032, Vector3(sin(a) * 0.265, 1.03, -0.05 + cos(a) * 0.265 * 0.75), gold)
	# Long arms, clawed hands
	for side in [-1, 1]:
		var shoulder := Vector3(side * 0.3, 1.6, 0.1)
		var elbow := Vector3(side * 0.4, 1.25, 0.12)
		var wrist := Vector3(side * 0.38, 0.95, 0.3)
		Props.sphere(g, 0.1, shoulder, fur)
		Props.limb(g, shoulder, elbow, 0.07, fur)
		Props.sphere(g, 0.065, elbow, fur)
		Props.limb(g, elbow, wrist, 0.055, fur)
		Props.sphere(g, 0.06, wrist, hide, Vector3(1.0, 1.1, 0.8))
		for c in 4:
			Props.no_shadow(Props.cylinder(g, 0.012, 0.0, 0.07, wrist + Vector3((c - 1.5) * 0.022, -0.07, 0.02), bone,
				Vector3.ZERO, 6))
	# The birch switch in the right hand, tied with a red ribbon
	var grip := Vector3(-0.38, 0.95, 0.3)
	for i in 7:
		var spread := Vector3((i - 3) * 0.035, 0.0, (i % 3 - 1) * 0.03)
		Props.no_shadow(Props.limb(g, grip + Vector3(0, -0.05, 0), grip + Vector3(-0.08, 0.62, 0.22) + spread, 0.006, twig))
	Props.torus(g, 0.02, 0.035, grip + Vector3(-0.01, 0.06, 0.02), red, Vector3(20, 0, 10))
	# A shackle and a chain on the left wrist
	Props.torus(g, 0.058, 0.075, Vector3(0.383, 1.0, 0.27), Props.mat(Color(0.32, 0.31, 0.3), 0.5, 0.8), Vector3(-31, 0, 0))
	Props.chain(g, Vector3(0.458, 0.99, 0.27), 0.55)
	# The wicker basket on his back (for the naughty ones), birch twigs sticking out
	var wicker := Props.mat(Color(0.5, 0.36, 0.2), 1.0)
	var band := Props.mat(Color(0.36, 0.25, 0.13), 1.0)
	var basket := Props.group(g, Vector3(0, 1.42, -0.31))
	basket.rotation_degrees.x = 12.0  # (leaning on the hunched back)
	Props.cylinder(basket, 0.2, 0.17, 0.46, Vector3.ZERO, wicker, Vector3.ZERO, 16)
	for y in [-0.15, 0.0, 0.15]:
		var r: float = 0.185 + y * 0.03 / 0.46
		Props.no_shadow(Props.torus(basket, r - 0.005, r + 0.02, Vector3(0, y, 0), band))
	for i in 4:
		var at := Vector3(-0.09 + i * 0.06, 0.2, -0.04 + (i % 2) * 0.07)
		Props.no_shadow(Props.limb(basket, at, at + Vector3((i - 1.5) * 0.06, 0.3, -0.05), 0.006, twig))
	for side in [-1, 1]:  # the straps, over the shoulders
		var over := Vector3(side * 0.19, 1.73, 0.08)
		Props.no_shadow(Props.limb(g, Vector3(side * 0.14, 1.64, -0.2), over, 0.015, band))
		Props.no_shadow(Props.limb(g, over, Vector3(side * 0.21, 1.6, 0.235), 0.015, band))
	# The neck and the head, low and forward: it stares down at you
	Props.limb(g, Vector3(0, 1.6, 0.15), Vector3(0, 1.74, 0.28), 0.08, fur)
	var head := Props.group(g, Vector3(0, 1.76, 0.3))
	head.rotation_degrees.x = 10.0
	Props.sphere(head, 0.13, Vector3(0, 0.03, -0.02), fur, Vector3(0.9, 1.0, 1.0))
	Props.sphere(head, 0.12, Vector3(0, 0.0, -0.1), fur, Vector3(1.1, 1.2, 0.9))  # the mane
	Props.sphere(head, 0.09, Vector3(0, -0.04, 0.11), hide, Vector3(0.75, 0.75, 1.4))  # the snout
	Props.sphere(head, 0.03, Vector3(0, -0.02, 0.23), hoof)  # the nose
	Props.sphere(head, 0.065, Vector3(0, -0.11, 0.1), Props.mat(Color(0.15, 0.03, 0.04), 0.5), Vector3(0.8, 0.5, 1.3))
	Props.sphere(head, 0.06, Vector3(0, -0.14, 0.08), hide, Vector3(0.8, 0.45, 1.3))  # the lower jaw, hanging open
	Props.limb(head, Vector3(0, -0.11, 0.15), Vector3(0.02, -0.36, 0.25), 0.02, red)  # the tongue
	Props.sphere(head, 0.024, Vector3(0.02, -0.36, 0.25), red)
	Props.cylinder(head, 0.05, 0.0, 0.16, Vector3(0, -0.24, 0.04), fur, Vector3.ZERO, 8)  # the goatee
	var eyes := Props.glow(Color(1.0, 0.55, 0.1), 3.0)
	var curl := [Vector3(0.06, 0.13, 0.0), Vector3(0.12, 0.28, -0.06), Vector3(0.21, 0.38, -0.18),
		Vector3(0.29, 0.36, -0.32), Vector3(0.33, 0.25, -0.38), Vector3(0.33, 0.15, -0.31)]
	var thickness := [0.045, 0.038, 0.03, 0.023, 0.016]
	for side in [-1, 1]:
		Props.no_shadow(Props.sphere(head, 0.024, Vector3(side * 0.06, 0.06, 0.095), eyes))
		Props.no_shadow(Props.box(head, Vector3(0.06, 0.02, 0.03), Vector3(side * 0.06, 0.09, 0.085), hide,
			Vector3(0, 0, side * 20)))  # the frowning brow
		Props.no_shadow(Props.cylinder(head, 0.012, 0.0, 0.05, Vector3(side * 0.035, -0.1, 0.19), bone, Vector3.ZERO, 6))
		Props.cylinder(head, 0.0, 0.045, 0.18, Vector3(side * 0.16, 0.05, -0.03), fur, Vector3(0, 0, -side * 75), 8)
		var flip := Vector3(side, 1, 1)
		for i in 5:  # the horn, curling back
			var a: Vector3 = curl[i] * flip
			var b: Vector3 = curl[i + 1] * flip
			var r: float = thickness[i]
			Props.limb(head, a, b, r, horn)
			Props.sphere(head, r, a, horn)
	return {"node": g, "head": head}


## A young reporter, out in the snow for the story: a puffy yellow parka (its hood down,
## with grey fur), a teal knitted beanie and scarf, long brown hair, jeans, snow boots, a
## press card, and a microphone held out to whoever she is talking to.
static func reporter(parent: Node3D, pos: Vector3) -> Dictionary:
	var parka_color := Color(0.95, 0.72, 0.1)
	var parka := Props.mat(parka_color, 0.7)
	var seam := Props.mat(parka_color.darkened(0.25), 0.8)
	var fur := Props.mat(Color(0.7, 0.66, 0.6), 1.0)
	var knit := Props.mat(Color(0.1, 0.45, 0.5), 1.0)
	var black := Props.mat(Color(0.06, 0.06, 0.07), 0.4, 0.3)
	var hair := Color(0.28, 0.16, 0.09)
	var p := _human(parent, pos, {"skin": SKIN[0], "shirt": parka, "trousers": Props.mat(Color(0.2, 0.26, 0.4), 0.95),
		"shoes": Props.mat(Color(0.3, 0.2, 0.12), 0.8), "hair": hair, "brows": 6.0, "girth": 1.18,
		"detailed": true, "eyes": Color(0.3, 0.45, 0.3)})
	var g: Node3D = p["node"]
	g.scale = Vector3.ONE * 0.95
	var upper: Node3D = p["upper"]
	var head: Node3D = p["head"]
	# The puffy parka: quilted rings, down to mid-thigh; the hood down behind the neck
	for y: float in [0.15, 0.27, 0.39]:
		var r := 0.2018 + 0.0336 * (y - 0.05) / 0.5  # (the body's width there)
		var ring := Props.torus(upper, r - 0.004, r + 0.012, Vector3(0, y, 0), seam)
		ring.scale.z = 0.62
	var skirt := Props.cylinder(upper, 0.215, 0.235, 0.26, Vector3(0, -0.08, 0), parka, Vector3.ZERO, 18)
	skirt.scale.z = 0.7
	Props.sphere(upper, 0.12, Vector3(0, 0.6, -0.12), parka, Vector3(1.25, 0.7, 0.8))
	Props.torus(upper, 0.08, 0.12, Vector3(0, 0.63, -0.09), fur, Vector3(-55, 0, 0))
	for arm: Node3D in [p["arm_r"], p["arm_l"]]:
		Props.no_shadow(Props.torus(arm, 0.05, 0.068, Vector3(0, -0.15, 0), seam))
	for forearm: Node3D in [p["elbow_r"], p["elbow_l"]]:
		Props.no_shadow(Props.torus(forearm, 0.043, 0.06, Vector3(0, -0.15, 0), seam))
	# The scarf, the press card on its red cord
	Props.torus(upper, 0.05, 0.085, Vector3(0, 0.585, 0.01), knit)
	Props.box(upper, Vector3(0.06, 0.2, 0.02), Vector3(0.06, 0.45, 0.152), knit, Vector3(-3, 0, 5))
	var cord := Props.mat(Color(0.7, 0.08, 0.08), 0.7)
	for side in [-1, 1]:
		Props.no_shadow(Props.limb(upper, Vector3(side * 0.045, 0.57, 0.135), Vector3(-0.04 + side * 0.012, 0.35, 0.153), 0.003, cord))
	Props.no_shadow(Props.box(upper, Vector3(0.055, 0.075, 0.004), Vector3(-0.04, 0.31, 0.152), Props.mat(Color.WHITE, 0.6)))
	Props.text(upper, "PRESS", 32, Color(0.7, 0.08, 0.08), Vector3(-0.04, 0.325, 0.155), 0.0005, true)
	# Snow boots with a fur cuff
	for leg: Node3D in [p["leg_r"], p["leg_l"]]:
		Props.cylinder(leg, 0.085, 0.08, 0.3, Vector3(0, 0.15 - HIP, 0), Props.mat(Color(0.3, 0.2, 0.12), 0.8), Vector3.ZERO, 12)
		Props.torus(leg, 0.07, 0.11, Vector3(0, 0.3 - HIP, 0), fur)
	# The microphone, held out in her right hand; its cube is for channel 24
	var mic := Vector3(-0.1, 0.4, 0.3)
	_reach(p["arm_r"], p["elbow_r"], mic, Vector3(-1, -0.5, -0.3))
	Props.cylinder(upper, 0.017, 0.014, 0.17, mic + Vector3(0, 0.03, 0.01), black, Vector3(-15, 0, 0), 10)
	Props.box(upper, Vector3(0.06, 0.05, 0.06), mic + Vector3(0, 0.07, -0.005), Props.mat(Color(0.75, 0.1, 0.1), 0.5),
		Vector3(-15, 0, 0))
	Props.text(upper, "24", 48, Color.WHITE, mic + Vector3(0, 0.07, 0.027), 0.0007, true, Vector3(-15, 0, 0))
	Props.sphere(upper, 0.036, mic + Vector3(0, 0.141, -0.02), Props.mat(Color(0.25, 0.25, 0.27), 1.0))
	# Long brown hair under the beanie (with its folded band and pompom)
	_hair(head, hair, "long", true)
	Props.sphere(head, 0.1, Vector3(0, 0.06, -0.03), knit, Vector3(1.1, 1.0, 1.25))
	var fold := Props.torus(head, 0.095, 0.125, Vector3(0, 0.035, -0.02), knit, Vector3(-20, 0, 0))
	fold.scale.z = 1.1
	Props.sphere(head, 0.04, Vector3(0, 0.165, -0.04), Props.mat(Color(0.92, 0.92, 0.9), 1.0))
	return p


## A chimney sweep, the lucky man of winter tales: tall and thin, all in sooty black, a
## battered top hat, a red neckerchief, a coil of rope across his chest, soot on his face,
## and his long round brush over his shoulder.
static func chimney_sweep(parent: Node3D, pos: Vector3) -> Dictionary:
	var coat := Props.mat(Color(0.1, 0.1, 0.11), 1.0)
	var soot := Props.mat(Color(0.04, 0.04, 0.04), 1.0)
	var ash := Props.mat(Color(0.36, 0.35, 0.34), 1.0)
	var red := Props.mat(Color(0.65, 0.08, 0.06), 0.8)
	var p := _human(parent, pos, {"skin": SKIN[1], "shirt": coat, "trousers": Props.mat(Color(0.14, 0.13, 0.13), 1.0),
		"shoes": Props.mat(Color(0.06, 0.05, 0.05), 0.7), "hair": Color(0.08, 0.06, 0.05), "girth": 0.9,
		"brows": -3.0, "detailed": true, "eyes": Color(0.25, 0.3, 0.38)})
	var g: Node3D = p["node"]
	g.scale = Vector3.ONE * 1.04
	var upper: Node3D = p["upper"]
	var head: Node3D = p["head"]
	# The coat, down to the knees, its brass buttons; ash on it
	var tails := Props.cylinder(upper, 0.17, 0.2, 0.42, Vector3(0, -0.17, 0), coat, Vector3.ZERO, 16)
	tails.scale.z = 0.66
	for side in [-1, 1]:
		for y in [0.18, 0.3, 0.42]:
			Props.no_shadow(Props.sphere(upper, 0.01, Vector3(side * 0.05, y, 0.106), Props.mat(Color(0.7, 0.55, 0.25), 0.4, 0.7)))
	for s: Vector3 in [Vector3(0.09, 0.22, 0.09), Vector3(-0.12, 0.4, 0.085), Vector3(0.05, -0.2, 0.122)]:
		Props.no_shadow(Props.sphere(upper, 0.035, s, ash, Vector3(1.0, 0.8, 0.25)))
	# The red neckerchief, the coil of rope slung across the chest
	Props.torus(upper, 0.05, 0.08, Vector3(0, 0.575, 0), red)
	Props.sphere(upper, 0.025, Vector3(0, 0.545, 0.115), red)
	Props.no_shadow(Props.box(upper, Vector3(0.05, 0.05, 0.01), Vector3(0, 0.5, 0.116), red, Vector3(0, 0, 45)))
	var rope := Props.torus(upper, 0.235, 0.265, Vector3(0, 0.33, 0), Props.mat(Color(0.5, 0.4, 0.25), 1.0), Vector3(0, 0, 40))
	rope.scale.z = 0.5
	# The brush: its long pole held in the right hand, over the shoulder
	var bottom := Vector3(-0.18, 0.2, 0.24)
	var top := Vector3(-0.26, 1.35, -0.18)
	_reach(p["arm_r"], p["elbow_r"], bottom.lerp(top, 0.3043), Vector3(-0.3, -1, 0.1))
	Props.limb(upper, bottom, top, 0.015, Props.mat(Props.WOOD, 0.8))
	var brush := Props.group(upper, top)
	brush.basis = _pointing(bottom - top)  # (its +Y axis along the pole, away from the hand)
	Props.sphere(brush, 0.14, Vector3.ZERO, soot, Vector3(1.0, 0.25, 1.0))
	for i in 10:
		var a := TAU * i / 10.0
		Props.no_shadow(Props.cylinder(brush, 0.0, 0.012, 0.1, Vector3(sin(a) * 0.19, 0, cos(a) * 0.19), soot,
			Vector3(90, rad_to_deg(a), 0), 5))
	# Soot on his face, short hair under a battered top hat
	for s: Vector3 in [Vector3(0.055, -0.02, 0.093), Vector3(-0.03, 0.065, 0.084), Vector3(-0.06, -0.035, 0.076)]:
		Props.no_shadow(Props.sphere(head, 0.018, s, soot, Vector3(1.3, 0.8, 0.3)))
	_hair(head, Color(0.08, 0.06, 0.05), "slick")  # (the ears showing under the hat)
	var hat := Props.group(head, Vector3(0, 0.1, -0.03))
	hat.rotation_degrees = Vector3(-3, 0, 5)
	Props.cylinder(hat, 0.15, 0.15, 0.012, Vector3.ZERO, soot, Vector3.ZERO, 24)
	Props.cylinder(hat, 0.092, 0.1, 0.22, Vector3(0, 0.11, 0), soot, Vector3(0, 0, -3), 18)  # (a little crooked)
	Props.no_shadow(Props.cylinder(hat, 0.102, 0.102, 0.03, Vector3(0, 0.02, 0), Props.mat(Color(0.3, 0.06, 0.05), 0.8),
		Vector3.ZERO, 18))
	return p


## A courier, bringing a parcel to the warehouse: an orange high-visibility jacket with
## reflective stripes, a navy cap, work trousers and boots, the parcel held in both hands.
static func courier(parent: Node3D, pos: Vector3) -> Dictionary:
	var hivis := Props.mat(Color(1.0, 0.42, 0.04), 0.7)
	var stripe := Props.glow(Color(0.85, 0.87, 0.9), 0.6)
	var p := _human(parent, pos, {"skin": SKIN[2], "shirt": hivis, "trousers": Props.mat(Color(0.22, 0.24, 0.2), 0.95),
		"shoes": Props.mat(Color(0.08, 0.07, 0.06), 0.8), "hair": Color(0.04, 0.03, 0.03), "girth": 1.08,
		"detailed": true, "eyes": Color(0.18, 0.12, 0.08)})
	var upper: Node3D = p["upper"]
	var head: Node3D = p["head"]
	# The jacket's hem below the belt; reflective stripes round the body and the arms
	var hem := Props.cylinder(upper, 0.2, 0.205, 0.12, Vector3(0, 0.0, 0), hivis, Vector3.ZERO, 16)
	hem.scale.z = 0.66
	for y: float in [0.15, 0.27]:
		var r := 0.1847 + 0.0308 * (y - 0.05) / 0.5
		var ring := Props.torus(upper, r - 0.003, r + 0.01, Vector3(0, y, 0), stripe)
		ring.scale.z = 0.62
	for arm: Node3D in [p["arm_r"], p["arm_l"]]:
		Props.no_shadow(Props.torus(arm, 0.049, 0.062, Vector3(0, -0.2, 0), stripe))
	# The parcel, held in both hands, with its tape and its label
	var parcel := Vector3(0, 0.06, 0.33)
	for side in [-1, 1]:
		var arm: Node3D = p["arm_r"] if side < 0 else p["arm_l"]
		var elbow: Node3D = p["elbow_r"] if side < 0 else p["elbow_l"]
		_reach(arm, elbow, parcel + Vector3(side * 0.19, -0.02, -0.01), Vector3(side, -0.3, -0.5))
	Props.box(upper, Vector3(0.36, 0.26, 0.28), parcel, Props.mat(Color(0.62, 0.47, 0.3), 0.9))
	Props.no_shadow(Props.box(upper, Vector3(0.06, 0.004, 0.285), parcel + Vector3(0, 0.131, 0), Props.mat(Color(0.75, 0.6, 0.4), 0.4)))
	Props.no_shadow(Props.box(upper, Vector3(0.13, 0.08, 0.003), parcel + Vector3(0.06, 0.02, 0.141), Props.mat(Color.WHITE, 0.7)))
	Props.text(upper, "FRAGILE", 32, Color(0.75, 0.08, 0.08), parcel + Vector3(0.06, 0.035, 0.143), 0.0009, true)
	Props.text(upper, "NORTH POLE", 24, Color(0.1, 0.1, 0.12), parcel + Vector3(0.06, 0.005, 0.143), 0.0008, true)
	# Short black hair under a navy cap
	_hair(head, Color(0.04, 0.03, 0.03), "slick")  # (showing a little under the cap, the ears free)
	_baseball_cap(head, Color(0.1, 0.13, 0.25))
	return p


# --- The Naughty List ----------------------------------------------------------------

## The rules written on the Naughty List's first page.
const NAUGHTY_RULES := ("I. A name written here is never forgiven.\n"
	+ "II. It must be written in red ink, before the bells ring midnight on the 24th.\n"
	+ "III. For every name, the one who writes it owes Santa one solved cube.\n"
	+ "IV. A debt not paid by dawn is paid with the writer's own name.\n"
	+ "V. The list cannot be burned or torn. It always comes back, under the tree.")
## Names on the right page; the ones starting with "-" are crossed out in red.
const NAUGHTY_NAMES := ["Tommy G.", "-Ellie M.", "Oskar P.", "Ruby T.", "-Felix W.", "Hana S.", "Leo D.",
	"-Maya R.", "Arthur B.", "Nina V.", "the new cube elf"]

## Santa's Naughty List: a cursed book, open on its lectern. Its rules on the left page,
## names on the right one (some crossed out in red, the last one is yours), a quill put
## down beside it. The list spills out of it down to the floor; a pot of red ink has tipped over.
static func naughty_list(parent: Node3D, pos: Vector3) -> Node3D:
	var g := Props.group(parent, pos)
	var wood := Props.mat(Props.WOOD_DARK, 0.8)
	var leather := Props.mat(Color(0.45, 0.05, 0.06), 0.65)
	var paper := Props.mat(Color(0.9, 0.85, 0.72), 0.95)
	var gold := Props.mat(Props.GOLD, 0.3, 0.8)
	var ink := Color(0.12, 0.05, 0.04)
	var red_ink := Props.mat(Color(0.55, 0.02, 0.03), 0.3)
	# The lectern, its top tilted toward the reader, a ledge holding the book
	Props.box(g, Vector3(0.45, 0.05, 0.4), Vector3(0, 0.025, 0), wood)
	Props.cylinder(g, 0.04, 0.05, 0.95, Vector3(0, 0.5, 0), wood, Vector3.ZERO, 10)
	var top := Props.group(g, Vector3(0, 1.0, 0))
	top.rotation_degrees.x = 25.0
	Props.box(top, Vector3(0.56, 0.03, 0.42), Vector3.ZERO, wood)
	Props.box(top, Vector3(0.56, 0.03, 0.03), Vector3(0, 0.03, 0.21), wood)
	# The book: red leather, gold corners, two thick blocks of pages, a black ribbon
	Props.box(top, Vector3(0.46, 0.02, 0.32), Vector3(0, 0.025, 0), leather)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
		Props.no_shadow(Props.box(top, Vector3(0.03, 0.022, 0.03), Vector3(corner.x * 0.215, 0.026, corner.y * 0.145), gold))
	var pages: Array[Node3D] = []
	for side in [-1, 1]:
		pages.append(Props.box(top, Vector3(0.21, 0.025, 0.3), Vector3(side * 0.108, 0.043, 0), paper, Vector3(0, 0, side * 3)))
	Props.no_shadow(Props.box(top, Vector3(0.012, 0.004, 0.36), Vector3(0, 0.052, 0.03), Props.mat(Color(0.05, 0.05, 0.05), 0.6)))
	# The left page: the title and the rules
	var down := Vector3(-90, 0, 0)  # (lying on the page, read from the front)
	Props.text(pages[0], "THE NAUGHTY LIST", 36, Color(0.5, 0.02, 0.03), Vector3(0, 0.0135, -0.12), 0.0005, true, down)
	Props.no_shadow(Props.box(pages[0], Vector3(0.15, 0.001, 0.0015), Vector3(0, 0.0135, -0.105), red_ink))
	var rules := Props.text(pages[0], NAUGHTY_RULES, 18, ink, Vector3(0, 0.0135, 0.01), 0.0005, true, down)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.width = 380.0
	rules.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	# The right page: names, some crossed out
	for i in NAUGHTY_NAMES.size():
		var entry: String = NAUGHTY_NAMES[i]
		var crossed := entry.begins_with("-")
		var who := entry.trim_prefix("-")
		var z := -0.12 + i * 0.022
		var last := i == NAUGHTY_NAMES.size() - 1
		Props.text(pages[1], who, 24, Color(0.55, 0.02, 0.03) if last else ink, Vector3(0, 0.0135, z), 0.0005, true, down)
		if crossed:
			Props.no_shadow(Props.box(pages[1], Vector3(who.length() * 0.0065, 0.001, 0.0015), Vector3(0, 0.0135, z), red_ink))
	# The quill, put down beside the book
	var quill := Props.group(top, Vector3(0.25, 0.02, -0.01))
	quill.rotation_degrees.y = 5.0
	Props.no_shadow(Props.sphere(quill, 0.1, Vector3(0, 0, -0.03), Props.mat(Color(0.95, 0.94, 0.9), 0.9), Vector3(0.18, 0.05, 1.0)))
	Props.no_shadow(Props.limb(quill, Vector3(0, 0, -0.13), Vector3(0, 0, 0.1), 0.003, Props.mat(Color(0.85, 0.8, 0.65), 0.5)))
	Props.no_shadow(Props.cylinder(quill, 0.0, 0.004, 0.02, Vector3(0, 0, 0.11), red_ink, Vector3(90, 0, 0), 6))
	# The list, spilling out of the book over the ledge, down to the floor, a roll at its end
	Props.box(top, Vector3(0.08, 0.002, 0.105), Vector3(0.1, 0.048, 0.1725), paper)
	Props.box(g, Vector3(0.08, 0.949, 0.002), Vector3(0.1, 0.475, 0.2655), paper, Vector3(-4.8, 0, 0))
	Props.box(g, Vector3(0.08, 0.002, 0.36), Vector3(0.1, 0.002, 0.485), paper)
	Props.cylinder(g, 0.025, 0.025, 0.08, Vector3(0.1, 0.025, 0.69), paper, Vector3(0, 0, 90), 12)
	for i in 9:
		Props.no_shadow(Props.box(g, Vector3(0.03 + (i * 7 % 4) * 0.008, 0.001, 0.003),
			Vector3(0.09, 0.0035, 0.33 + i * 0.035), Props.mat(ink, 0.9)))
	# The tipped pot of red ink (its mouth toward the puddle) on the floor
	Props.cylinder(g, 0.035, 0.04, 0.06, Vector3(-0.3, 0.04, 0.24), Props.mat(Color(0.08, 0.08, 0.1), 0.15, 0.2),
		Vector3(0, 0, -90), 12)
	var puddle := Props.cylinder(g, 0.09, 0.09, 0.002, Vector3(-0.22, 0.001, 0.28), red_ink, Vector3.ZERO, 16)
	puddle.scale = Vector3(1.0, 1.0, 0.7)
	return g


# --- A body, hair, hats ------------------------------------------------------------------

## A person: legs, body, arms, a head with a face. look:
##   "skin": Color; "shirt": Material (the body); "sleeve": Material (default: the shirt);
##   "short_sleeves": bool (bare forearms); "hand": Material (default: skin, or gloves);
##   "trousers", "shoes": Material; "hair": Color (the eyebrows); "brows": deg (> 0 sad,
##   < 0 stern); "girth": the body's width (1 = normal); "hips": half the space between
##   the legs; "thick": the legs' thickness; "lean": deg (the upper body bends forward);
##   "tilt": deg (the head looks down); "head_z": the head juts forward; "arms_out": deg;
##   "elbows": deg (how much the forearms bend forward, 8 by default); "detailed": true for
##   a more human body (a real face, see _detailed_face(), fingers, a chest wider than the
##   waist, rounded shoes), "eyes": the irises' color (detailed only).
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
	var detailed: bool = look.get("detailed", false)
	var legs: Array[Node3D] = []
	for side in [-1, 1]:
		var hip := Props.group(g, Vector3(side * hips, HIP, 0))
		Props.cylinder(hip, 0.075 * thick, 0.058 * thick, 0.84, Vector3(0, -0.42, 0), trousers, Vector3.ZERO, 10)
		Props.box(hip, Vector3(0.11, 0.08, 0.27), Vector3(0, 0.04 - HIP, 0.04), shoes)
		if detailed:
			Props.sphere(hip, 0.055, Vector3(0, 0.035 - HIP, 0.15), shoes, Vector3(1.0, 0.65, 1.1))  # a rounded toe
		legs.append(hip)
	# The upper body bends at the hips
	var upper := Props.group(g, Vector3(0, HIP, 0))
	upper.rotation_degrees.x = look.get("lean", 0.0)
	var w := 0.19 * girth
	var pelvis := Props.cylinder(upper, w * 0.95, w * 0.95, 0.16, Vector3(0, 0.03, 0), trousers, Vector3.ZERO, 16)
	pelvis.scale.z = 0.66
	var chest: float = w * 1.05 if detailed else w  # (detailed: the chest wider than the waist)
	var torso := Props.cylinder(upper, chest, w * 0.9 if detailed else w, 0.5, Vector3(0, 0.3, 0), shirt, Vector3.ZERO, 16)
	torso.scale.z = 0.62
	Props.sphere(upper, chest, Vector3(0, 0.55, 0), shirt, Vector3(1.0, 0.25, 0.62))  # the shoulders
	var head_z: float = look.get("head_z", 0.0)
	Props.limb(upper, Vector3(0, 0.54, 0), Vector3(0, 0.68, head_z), 0.053, skin)  # the neck
	# Arms, in pivots at the shoulders, the forearms in pivots at the elbows
	var arms: Array[Node3D] = []
	var elbows: Array[Node3D] = []
	var out: float = look.get("arms_out", 6.0)
	var bend: float = look.get("elbows", 8.0)
	var short: bool = look.get("short_sleeves", false)
	for side in [-1, 1]:
		var arm := Props.group(upper, Vector3(side * (chest + 0.045), 0.52, 0))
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
		var elbow := Props.group(arm, Vector3(0, ELBOW, 0))
		elbow.rotation_degrees.x = -bend
		Props.sphere(elbow, 0.049, Vector3.ZERO, forearm)
		Props.cylinder(elbow, 0.048, 0.042, 0.3, Vector3(0, -0.15, 0), forearm, Vector3.ZERO, 10)
		if detailed:
			_hand(elbow, hand, side)
		else:
			Props.sphere(elbow, 0.048, Vector3(0, HAND, 0), hand, Vector3(0.75, 1.15, 0.6))
		arms.append(arm)
		elbows.append(elbow)
	# The head, in a pivot: eyes, eyebrows, ears, nose, mouth
	var head := Props.group(upper, Vector3(0, HEAD - HIP, head_z))
	head.rotation_degrees.x = look.get("tilt", 0.0)
	var brows := Props.mat(look.get("hair", Color(0.2, 0.14, 0.1)), 0.9)
	var angle: float = look.get("brows", 0.0)
	if detailed:
		_detailed_face(head, skin, brows, angle, look.get("eyes", Color(0.28, 0.2, 0.13)))
		return {"node": g, "upper": upper, "head": head, "arm_r": arms[0], "arm_l": arms[1],
			"elbow_r": elbows[0], "elbow_l": elbows[1], "leg_r": legs[0], "leg_l": legs[1]}
	Props.sphere(head, 0.11, Vector3.ZERO, skin, Vector3(0.9, 1.08, 1.0))
	var dark := Props.mat(Color(0.04, 0.03, 0.03), 0.3)
	for side in [-1, 1]:
		Props.no_shadow(Props.sphere(head, 0.016, Vector3(side * 0.038, 0.015, 0.098), dark))
		Props.no_shadow(Props.box(head, Vector3(0.042, 0.009, 0.01), Vector3(side * 0.04, 0.045, 0.093), brows,
			Vector3(0, 0, -side * angle)))
		Props.no_shadow(Props.sphere(head, 0.026, Vector3(side * 0.097, 0.0, 0.0), skin, Vector3(0.45, 1.0, 0.8)))
	Props.no_shadow(Props.sphere(head, 0.02, Vector3(0, -0.012, 0.106), skin, Vector3(0.8, 1.0, 1.2)))
	Props.no_shadow(Props.box(head, Vector3(0.04, 0.006, 0.008), Vector3(0, -0.05, 0.098),
		Props.mat(Color(0.4, 0.17, 0.15), 0.8)))
	return {"node": g, "upper": upper, "head": head, "arm_r": arms[0], "arm_l": arms[1],
		"elbow_r": elbows[0], "elbow_l": elbows[1], "leg_r": legs[0], "leg_l": legs[1]}


## A more human head than the simple one: a skull and a jaw, a chin, cheekbones and a brow
## ridge; eyes with their whites, irises, pupils and heavy upper lids; a nose with its
## bridge and nostrils; two lips; ears with their hollow.
static func _detailed_face(head: Node3D, skin: StandardMaterial3D, brows: Material, angle: float, iris: Color) -> void:
	Props.sphere(head, 0.11, Vector3(0, 0.01, -0.005), skin, Vector3(0.88, 1.0, 1.0))  # the skull
	Props.sphere(head, 0.088, Vector3(0, -0.045, 0.012), skin, Vector3(0.92, 0.95, 1.05))  # the jaw
	Props.sphere(head, 0.032, Vector3(0, -0.1, 0.07), skin, Vector3(1.1, 0.8, 0.9))  # the chin
	Props.no_shadow(Props.sphere(head, 0.06, Vector3(0, 0.04, 0.075), skin, Vector3(1.3, 0.35, 0.45)))  # the brow ridge
	var white := Props.mat(Color(0.93, 0.92, 0.88), 0.3)
	var iris_mat := Props.mat(iris, 0.3)
	var pupil := Props.mat(Color(0.02, 0.02, 0.02), 0.1)
	var shade := Props.mat(skin.albedo_color.darkened(0.25), 0.8)
	var lips := Props.mat(skin.albedo_color.darkened(0.2).lerp(Color(0.62, 0.32, 0.3), 0.35), 0.55)
	for side in [-1, 1]:
		var eye := Vector3(side * 0.036, 0.015, 0.092)
		Props.no_shadow(Props.sphere(head, 0.016, eye, white, Vector3(1.15, 0.8, 0.6)))
		Props.no_shadow(Props.sphere(head, 0.0075, eye + Vector3(0, -0.001, 0.0085), iris_mat, Vector3(1.0, 1.0, 0.45)))
		Props.no_shadow(Props.sphere(head, 0.0035, eye + Vector3(0, -0.001, 0.0105), pupil))
		Props.no_shadow(Props.sphere(head, 0.017, eye + Vector3(0, 0.007, -0.001), skin, Vector3(1.2, 0.55, 0.65)))  # the lid
		Props.no_shadow(Props.box(head, Vector3(0.04, 0.008, 0.008), Vector3(side * 0.038, 0.042, 0.1), brows,
			Vector3(0, 0, -side * angle)))
		Props.no_shadow(Props.sphere(head, 0.03, Vector3(side * 0.052, -0.012, 0.068), skin, Vector3(1.0, 0.8, 0.8)))  # cheekbone
		Props.no_shadow(Props.sphere(head, 0.01, Vector3(side * 0.013, -0.028, 0.108), skin))  # nostril
		Props.sphere(head, 0.028, Vector3(side * 0.094, 0.005, -0.005), skin, Vector3(0.35, 1.0, 0.7))  # ear
		Props.no_shadow(Props.sphere(head, 0.014, Vector3(side * 0.1, 0.003, 0.0), shade, Vector3(0.3, 1.0, 0.7)))
	Props.no_shadow(Props.box(head, Vector3(0.016, 0.045, 0.018), Vector3(0, 0.0, 0.103), skin, Vector3(-12, 0, 0)))  # nose
	Props.no_shadow(Props.sphere(head, 0.016, Vector3(0, -0.025, 0.117), skin))
	Props.no_shadow(Props.sphere(head, 0.014, Vector3(0, -0.052, 0.103), lips, Vector3(1.7, 0.45, 0.6)))
	Props.no_shadow(Props.sphere(head, 0.014, Vector3(0, -0.061, 0.101), lips, Vector3(1.5, 0.5, 0.65)))


## A hand with a palm, four fingers and a thumb (in the elbow's pivot). Hanging, the palm
## faces the leg and the thumb points forward.
static func _hand(elbow: Node3D, material: Material, side: int) -> void:
	var h := Props.group(elbow, Vector3(0, HAND, 0))
	Props.box(h, Vector3(0.03, 0.085, 0.075), Vector3(0, 0.005, 0), material)  # the palm
	for i in 4:
		var z := -0.027 + i * 0.018
		var length := 0.07 - absf(z) * 0.4  # (the middle fingers are the longest)
		Props.no_shadow(Props.cylinder(h, 0.009, 0.008, length, Vector3(0, -0.0375 - length / 2.0, z), material,
			Vector3.ZERO, 6))
	Props.no_shadow(Props.cylinder(h, 0.011, 0.009, 0.05, Vector3(-side * 0.008, -0.02, 0.05), material,
		Vector3(-35, 0, 0), 6))  # the thumb


## Bends an arm (made by _human()) so that its hand reaches `target`, a point in the upper
## body's space: the shoulder and the elbow turn, the elbow pointing toward `pole`.
static func _reach(arm: Node3D, elbow: Node3D, target: Vector3, pole: Vector3) -> void:
	var a := -ELBOW  # the upper arm's length
	var b := -HAND   # from the elbow to the middle of the hand
	var shoulder := arm.position
	var to := target - shoulder
	var d := clampf(to.length(), absf(a - b) + 0.01, a + b - 0.001)
	var u := to.normalized()
	var cos_a := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var n := (pole - u * pole.dot(u)).normalized()
	var e := shoulder + (u * cos_a + n * sqrt(1.0 - cos_a * cos_a)) * a  # the elbow
	arm.basis = _pointing(e - shoulder)
	elbow.basis = _pointing(arm.basis.inverse() * (shoulder + u * d - e))


## A basis whose -Y axis (the way an arm hangs) goes along `dir`.
static func _pointing(dir: Vector3) -> Basis:
	var y := -dir.normalized()
	var x := y.cross(Vector3.BACK)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	return Basis(x, y, x.cross(y))


## Hair: "short" (a cap of hair, the ears showing), "ponytail", "messy" (tufts on top),
## "long" (down to the shoulders), "slick" (combed back, for _detailed_face()'s skull),
## "bald" (a fringe around the back). under_hat: lower, so that it stays under the hat.
static func _hair(head: Node3D, color: Color, style := "short", under_hat := false, roughness := 0.85) -> void:
	var m := Props.mat(color, roughness)
	if style == "bald":
		Props.sphere(head, 0.1, Vector3(0, -0.005, -0.03), m, Vector3(1.03, 0.55, 0.95))
		return
	if style == "slick":
		Props.sphere(head, 0.115, Vector3(0, 0.055, -0.03), m, Vector3(0.9, 0.94, 1.0))
		return
	Props.sphere(head, 0.118, Vector3(0, 0.02 if under_hat else 0.045, -0.025), m, Vector3(0.9, 1.0, 1.0))
	if style == "ponytail":
		Props.sphere(head, 0.05, Vector3(0, 0.0, -0.145), m, Vector3(0.75, 1.7, 0.75))
		Props.no_shadow(Props.cylinder(head, 0.026, 0.026, 0.02, Vector3(0, 0.06, -0.14), Props.mat(Color(0.1, 0.1, 0.12), 0.6),
			Vector3(-20, 0, 0), 10))
	elif style == "long":
		Props.sphere(head, 0.1, Vector3(0, -0.06, -0.09), m, Vector3(1.0, 1.3, 0.55))  # down the back of the head
		Props.sphere(head, 0.1, Vector3(0, -0.24, -0.135), m, Vector3(0.95, 0.9, 0.3))  # spread on the upper back
		for side in [-1, 1]:  # on each side of the face, over the ears, down to the shoulders
			Props.sphere(head, 0.05, Vector3(side * 0.095, -0.07, -0.02), m, Vector3(0.5, 2.4, 1.0))
		if not under_hat:
			Props.sphere(head, 0.05, Vector3(0.03, 0.1, 0.075), m, Vector3(1.3, 0.6, 0.7))  # the fringe, swept aside
			Props.sphere(head, 0.04, Vector3(-0.045, 0.11, 0.07), m, Vector3(1.2, 0.6, 0.7))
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


## Round glasses. x: the eyes' distance from the middle; z: how far in front the lenses
## are (0.036 and 0.115 for _detailed_face()).
static func _glasses(head: Node3D, color := Color(0.08, 0.08, 0.09), x := 0.038, z := 0.112) -> void:
	var m := Props.mat(color, 0.4, 0.5)
	for side in [-1, 1]:
		Props.no_shadow(Props.torus(head, 0.017, 0.022, Vector3(side * x, 0.015, z), m, Vector3(90, 0, 0)))
		Props.no_shadow(Props.limb(head, Vector3(side * (x + 0.024), 0.02, z), Vector3(side * 0.11, 0.02, 0.0), 0.003, m))
	Props.no_shadow(Props.box(head, Vector3(2.0 * x - 0.039, 0.005, 0.005), Vector3(0, 0.02, z), m))


## A baseball cap, its peak forward. Made for _detailed_face() and "slick" hair.
static func _baseball_cap(head: Node3D, color: Color) -> void:
	var cap := Props.group(head, Vector3(0, 0.07, -0.03))
	var m := Props.mat(color, 0.9)
	Props.sphere(cap, 0.12, Vector3.ZERO, m, Vector3(0.92, 0.8, 1.0))
	Props.box(cap, Vector3(0.15, 0.01, 0.1), Vector3(0, -0.01, 0.16), m, Vector3(8, 0, 0))  # the peak
	Props.no_shadow(Props.sphere(cap, 0.012, Vector3(0, 0.096, 0), m))


static func _mustache(head: Node3D, color: Color) -> void:
	var m := Props.mat(color, 0.9)
	for side in [-1, 1]:
		Props.no_shadow(Props.sphere(head, 0.026, Vector3(side * 0.022, -0.033, 0.103), m, Vector3(1.3, 0.55, 0.7)))
