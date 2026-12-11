class_name LastNightCast
extends RefCounted
## The people of the last night (last_night.gd). That night, a team of investigators
## cornered Noel Ashgrove, the one who solved the cubes here before the player, in the
## warehouse. He had a notebook that could wrap people up for good: the Christmas Note,
## lent to him by the Yule Shade. At one minute to midnight the clock stopped... and
## nobody has moved since.
##
## Original characters. Each plays one of the parts a cat-and-mouse thriller ends with:
##   Noel Ashgrove ......... the culprit, the "Snow Judge", smiling, a pen in his hand;
##   Wren .................. the child genius who caught him, sitting on the floor with
##                           a cube, a tower of solved cubes beside her;
##   Ambrose Vane .......... the culprit's zealous follower, a choirmaster writing names
##                           in the Christmas Note;
##   Ivo Halvard, Solveig Rask, Corwin Hale ... Wren's agents (Hale holds a second,
##                           identical note: one of the two is a fake);
##   Benji Pell, Dorian Krell, Ida Moss, Tobias Mogg ... the police task force (the
##                           rookie aimed a revolver at the culprit; Ambrose never finished
##                           writing his name, so he is the only one who walked out: he
##                           waits at the warehouse's door now, benji.gd);
##   the Yule Shade ........ the spirit who owns the note, crouched on a crate.
##
## Built like the story's other people (characters.gd, whose helpers they use): their
## feet at the origin, facing +Z (the right hand on the -X side), about 1.8 m tall. Each
## function returns its parts ({"node", "head", ...}).

const HAND := Characters.HAND

## The Christmas Note: its cover, its pages, its rules and the names written in it.
const NOTE_COVER := Color(0.05, 0.17, 0.09)
const NOTE_PAGE := Color(0.93, 0.9, 0.8)
const NOTE_INK := Color(0.08, 0.2, 0.1)  ## (green ink: rule II)
const NOTE_RULES := [
	"The one whose name is written in this note will be wrapped up before morning, and never unwrapped.",
	"Write the name in green ink, by candlelight. A name written in the dark comes back to the one who wrote it.",
	"Every name rings a bell. The Yule Shade counts the bells.",
	"Whoever keeps this note stops feeling the cold. Then, slowly, everything else.",
	"The note cannot be burned. Thrown into the fire, it comes back warm, under the tree.",
	"On the last night, the Shade comes back for its note, and for one last name.",
]
## The names on the last page, in Ambrose's hand. He stopped in the middle of the last
## one. Under them, the name in red was written by someone else.
const NOTE_NAMES := ["Ivo Halvard", "Solveig Rask", "Corwin Hale", "Dorian Krell", "Ida Moss",
	"Tobias Mogg", "Benji Pe"]
const NOTE_LAST_NAME := "Noel Ashgrove"


## The rules, numbered.
static func note_rules_text() -> String:
	var numerals := ["I", "II", "III", "IV", "V", "VI"]
	var lines := PackedStringArray()
	for i in NOTE_RULES.size():
		lines.append("%s. %s" % [numerals[i], NOTE_RULES[i]])
	return "\n".join(lines)


# --- The culprit, his follower, the spirit ---------------------------------------------

## Noel Ashgrove, the "Snow Judge": a long crimson coat with a white fur hem, gold buttons
## and a black belt, a white shirt and a green tie, polished shoes, neat chestnut hair.
## He leans back a little, his chin up, grinning; a candy-cane pen raised in his right hand,
## a torn page in his left one.
static func noel(parent: Node3D, pos: Vector3) -> Dictionary:
	var coat_color := Color(0.4, 0.04, 0.06)
	var coat := Props.mat(coat_color, 0.6)
	var white := Props.mat(Color(0.95, 0.94, 0.9), 0.6)
	var fur := Props.mat(Color(0.93, 0.92, 0.88), 1.0)
	var gold := Props.mat(Props.GOLD, 0.3, 0.8)
	var black := Props.mat(Color(0.03, 0.03, 0.03), 0.4)
	var hair := Color(0.36, 0.19, 0.09)
	var p := Characters._human(parent, pos, {"skin": Color(0.93, 0.8, 0.7), "shirt": coat,
		"trousers": Props.mat(Color(0.08, 0.08, 0.09), 0.6), "shoes": Props.mat(Color(0.03, 0.03, 0.03), 0.15, 0.3),
		"hair": hair, "brows": -16.0, "detailed": true, "eyes": Color(0.62, 0.3, 0.08), "lean": -4.0, "tilt": -6.0})
	var g: Node3D = p["node"]
	g.scale = Vector3.ONE * 1.02
	var upper: Node3D = p["upper"]
	var head: Node3D = p["head"]
	# The coat's skirt down to the knees, its white fur hem, the belt and its buckle
	var skirt := Props.cylinder(upper, 0.2, 0.26, 0.5, Vector3(0, -0.2, 0), coat, Vector3.ZERO, 18)
	skirt.scale.z = 0.7
	var hem := Props.torus(upper, 0.235, 0.285, Vector3(0, -0.44, 0), fur)
	hem.scale.z = 0.7
	var belt := Props.cylinder(upper, 0.197, 0.197, 0.05, Vector3(0, 0.1, 0), black, Vector3.ZERO, 18)
	belt.scale.z = 0.64
	Props.no_shadow(Props.box(upper, Vector3(0.05, 0.04, 0.012), Vector3(0, 0.1, 0.13), gold))
	for y in [0.2, 0.29, 0.38]:
		Props.no_shadow(Props.sphere(upper, 0.012, Vector3(0, y, 0.122), gold))
	# The white shirt and the green tie in the V of the lapels; the collar
	Props.no_shadow(Props.box(upper, Vector3(0.09, 0.2, 0.008), Vector3(0, 0.44, 0.12), white))
	var tie := Props.mat(Color(0.05, 0.3, 0.13), 0.4)
	Props.no_shadow(Props.box(upper, Vector3(0.035, 0.19, 0.012), Vector3(0, 0.42, 0.123), tie))
	Props.no_shadow(Props.box(upper, Vector3(0.045, 0.035, 0.016), Vector3(0, 0.525, 0.125), tie))
	var lapel := Props.mat(coat_color.darkened(0.3), 0.5)
	for side in [-1, 1]:
		Props.box(upper, Vector3(0.06, 0.25, 0.05), Vector3(side * 0.065, 0.43, 0.107), lapel, Vector3(0, 0, -side * 18))
	Props.no_shadow(Props.cylinder(upper, 0.062, 0.066, 0.05, Vector3(0, 0.575, 0), white, Vector3.ZERO, 12))
	# White fur at the cuffs
	for elbow: Node3D in [p["elbow_r"], p["elbow_l"]]:
		Props.torus(elbow, 0.035, 0.062, Vector3(0, -0.27, 0), fur)
	# Neat chestnut hair, its fringe swept to one side
	Characters._hair(head, hair, "slick", false, 0.5)
	var hm := Props.mat(hair, 0.5)
	Props.sphere(head, 0.05, Vector3(0.035, 0.105, 0.07), hm, Vector3(1.5, 0.55, 0.8))
	Props.sphere(head, 0.035, Vector3(-0.04, 0.1, 0.075), hm, Vector3(1.2, 0.5, 0.7))
	# The grin: wide open, its corners pulled up, the teeth showing
	var dark := Props.mat(Color(0.12, 0.03, 0.03), 0.6)
	Props.no_shadow(Props.box(head, Vector3(0.046, 0.012, 0.006), Vector3(0, -0.056, 0.11), dark))
	Props.no_shadow(Props.box(head, Vector3(0.04, 0.005, 0.004), Vector3(0, -0.052, 0.1135), white))
	for side in [-1, 1]:
		Props.no_shadow(Props.box(head, Vector3(0.016, 0.005, 0.006), Vector3(side * 0.028, -0.05, 0.106), dark,
			Vector3(0, 0, side * 30)))
	# The pen raised in the right hand, the torn page in the left one
	Characters._reach(p["arm_r"], p["elbow_r"], Vector3(-0.1, 0.42, 0.3), Vector3(-1, -0.6, 0))
	Characters._reach(p["arm_l"], p["elbow_l"], Vector3(0.12, 0.3, 0.3), Vector3(1, -0.6, 0))
	var elbow_r: Node3D = p["elbow_r"]
	for i in 5:
		var stripe := Props.mat(Color(0.8, 0.06, 0.08) if i % 2 == 0 else Color(0.96, 0.95, 0.92), 0.35)
		Props.no_shadow(Props.cylinder(elbow_r, 0.007, 0.007, 0.03, Vector3(0, HAND - 0.02 - i * 0.03, 0.035), stripe,
			Vector3.ZERO, 8))
	var elbow_l: Node3D = p["elbow_l"]
	var page := Props.group(elbow_l, Vector3(0.02, HAND - 0.07, 0.03))
	Props.no_shadow(Props.box(page, Vector3(0.004, 0.13, 0.1), Vector3.ZERO, Props.mat(NOTE_PAGE, 0.9)))
	for i in 4:  # a few lines of green ink
		Props.no_shadow(Props.box(page, Vector3(0.005, 0.003, 0.06 - (i % 2) * 0.02), Vector3(0, 0.04 - i * 0.022, -0.005),
			Props.mat(NOTE_INK, 0.6)))
	return p


## Ambrose Vane, the choirmaster: a long black coat buttoned up to its standing collar with
## small red buttons, a red choir scarf hanging down his chest, black gloves, rimless
## glasses, black hair combed back into a short tail. His head down, he writes in the
## Christmas Note, held open in his left hand. ["note"]: the note.
static func ambrose(parent: Node3D, pos: Vector3) -> Dictionary:
	var black := Props.mat(Color(0.035, 0.035, 0.04), 0.55)
	var red := Props.mat(Color(0.5, 0.03, 0.05), 0.7)
	var hair := Color(0.04, 0.035, 0.035)
	var p := Characters._human(parent, pos, {"skin": Color(0.9, 0.82, 0.76), "shirt": black, "trousers": black,
		"shoes": Props.mat(Color(0.02, 0.02, 0.02), 0.15, 0.3), "hand": Props.mat(Color(0.02, 0.02, 0.02), 0.4),
		"hair": hair, "brows": -12.0, "detailed": true, "eyes": Color(0.3, 0.3, 0.32), "tilt": 26.0, "lean": 6.0})
	var g: Node3D = p["node"]
	g.scale = Vector3.ONE * 1.03
	var upper: Node3D = p["upper"]
	var head: Node3D = p["head"]
	# The coat down to the shins, a row of small red buttons, the standing collar
	var skirt := Props.cylinder(upper, 0.2, 0.28, 0.72, Vector3(0, -0.31, 0), black, Vector3.ZERO, 20)
	skirt.scale.z = 0.72
	for i in 8:
		var y := 0.5 - i * 0.055
		var z := (0.171 + (y - 0.05) * 0.057) * 0.62 + 0.004  # (the front of the body, at that height)
		Props.no_shadow(Props.sphere(upper, 0.009, Vector3(0, y, z), red))
	Props.no_shadow(Props.cylinder(upper, 0.066, 0.07, 0.07, Vector3(0, 0.585, 0), black, Vector3.ZERO, 12))
	# The red scarf around the neck, its two ends hanging down the chest
	Props.no_shadow(Props.torus(upper, 0.06, 0.085, Vector3(0, 0.56, -0.005), red))
	for side in [-1, 1]:
		Props.no_shadow(Props.box(upper, Vector3(0.05, 0.42, 0.01), Vector3(side * 0.06, 0.33, 0.123), red,
			Vector3(-3, 0, side * 2)))
		Props.no_shadow(Props.box(upper, Vector3(0.05, 0.012, 0.012), Vector3(side * 0.06, 0.125, 0.125),
			Props.mat(Props.GOLD, 0.3, 0.8)))  # a gold stripe at each end
	# Black hair combed back, a short tail; rimless glasses
	Characters._hair(head, hair, "slick", false, 0.35)
	Props.sphere(head, 0.035, Vector3(0, -0.06, -0.12), Props.mat(hair, 0.35), Vector3(0.8, 1.6, 0.8))
	Characters._glasses(head, Color(0.75, 0.75, 0.8), 0.036, 0.115)
	# The note, open in front of his chest (read from his side), and his hands on it
	var note := christmas_note_open(upper, Vector3(0.02, 0.3, 0.3), Vector3(35, 180, 0))
	Characters._reach(p["arm_l"], p["elbow_l"], Vector3(0.1, 0.27, 0.29), Vector3(1, -0.6, 0))
	Characters._reach(p["arm_r"], p["elbow_r"], Vector3(-0.05, 0.33, 0.3), Vector3(-1, -0.6, 0))
	var elbow_r: Node3D = p["elbow_r"]
	Props.no_shadow(Props.cylinder(elbow_r, 0.006, 0.006, 0.13, Vector3(0, HAND - 0.04, 0.035),
		Props.mat(Color(0.02, 0.02, 0.02), 0.2, 0.5), Vector3.ZERO, 8))  # a black fountain pen
	Props.no_shadow(Props.cylinder(elbow_r, 0.006, 0.0, 0.02, Vector3(0, HAND - 0.115, 0.035),
		Props.mat(Props.GOLD, 0.3, 0.8), Vector3.ZERO, 6))
	p["note"] = note
	return p


## The Yule Shade, the spirit who owns the Christmas Note, crouched on a crate like a
## gargoyle: a gaunt black body, like burnt pine, with a mantle of needles on its
## shoulders; long twig fingers hanging over the edge, a half-eaten candy cane hooked on
## them; ragged wings of red and green wrapping paper; for a head, a cracked red Christmas
## bauble with hollow eyes, pale blue lights deep inside them, a wide jagged grin, and a
## crown of holly. About 2.8 m high with its crate (1 m). ["head"]: a pivot that can turn.
static func yule_shade(parent: Node3D, pos: Vector3) -> Dictionary:
	var g := Props.group(parent, pos)
	Props.crate(g, Vector3.ZERO, 1.0)
	var s := Props.group(g, Vector3(0, 1.015, 0))  # on the crate's top band
	var bark := Props.mat(Color(0.05, 0.045, 0.04), 0.9)
	var needles := Props.mat(Color(0.04, 0.12, 0.07), 0.95)
	var paper_red := Props.two_sided(Color(0.42, 0.04, 0.06), 0.7, 0.0)
	var paper_green := Props.two_sided(Color(0.06, 0.22, 0.1), 0.7, 0.0)
	var glass_red := Props.mat(Color(0.4, 0.02, 0.05), 0.12, 0.7)
	var gold := Props.mat(Props.GOLD, 0.3, 0.8)
	var hollow := Props.mat(Color(0.0, 0.0, 0.0), 1.0)
	var teeth := Props.mat(Color(0.92, 0.9, 0.82), 0.4)
	# The legs folded up: the knees as high as the elbows, the feet gripping the edge
	for side in [-1, 1]:
		var hip := Vector3(side * 0.13, 0.36, -0.22)
		var knee := Vector3(side * 0.34, 0.66, 0.2)
		var ankle := Vector3(side * 0.24, 0.07, 0.16)
		Props.sphere(s, 0.09, hip, bark)
		Props.limb(s, hip, knee, 0.07, bark)
		Props.sphere(s, 0.065, knee, bark)
		Props.limb(s, knee, ankle, 0.05, bark)
		Props.sphere(s, 0.05, ankle, bark)
		for t in 3:  # three long toes, their claws hooked over the crate's edge
			var x: float = side * 0.24 + (t - 1) * 0.05
			var knuckle := Vector3(x, 0.02, 0.47)
			Props.limb(s, ankle, knuckle, 0.018, bark)
			Props.no_shadow(Props.limb(s, knuckle, Vector3(x, -0.07, 0.53), 0.012, bark))
	# The thin body bending forward, the chest, the mantle of pine needles
	Props.sphere(s, 0.15, Vector3(0, 0.38, -0.22), bark, Vector3(1.1, 0.8, 0.9))
	Props.limb(s, Vector3(0, 0.38, -0.22), Vector3(0, 0.95, 0.02), 0.1, bark)
	Props.sphere(s, 0.17, Vector3(0, 0.88, 0.0), bark, Vector3(1.25, 0.9, 0.7))
	for i in 14:
		var a := TAU * i / 14.0
		var at := Vector3(sin(a) * 0.24, 0.89, 0.02 + cos(a) * 0.16)
		Props.cylinder(s, 0.035, 0.0, 0.26, at, needles, Vector3(-cos(a) * 18.0, 0, sin(a) * 18.0), 5)
	# Long arms, the elbows resting on the knees, twig fingers hanging down
	for side in [-1, 1]:
		var shoulder := Vector3(side * 0.27, 0.98, 0.04)
		var elbow := Vector3(side * 0.4, 0.68, 0.3)
		var wrist := Vector3(side * 0.3, 0.42, 0.6)
		Props.sphere(s, 0.065, shoulder, bark)
		Props.limb(s, shoulder, elbow, 0.045, bark)
		Props.sphere(s, 0.045, elbow, bark)
		Props.limb(s, elbow, wrist, 0.035, bark)
		Props.sphere(s, 0.04, wrist, bark, Vector3(1.0, 1.2, 0.8))
		for f in 4:
			var x: float = side * 0.3 + (f - 1.5) * 0.025
			var mid := Vector3(x, 0.28, 0.68)
			Props.no_shadow(Props.limb(s, wrist, mid, 0.01, bark))
			Props.no_shadow(Props.limb(s, mid, Vector3(x, 0.12, 0.65), 0.008, bark))
	# The candy cane hooked on its right hand's fingers: its crook, then the stick (bitten off)
	var cane_red := Props.mat(Color(0.8, 0.06, 0.08), 0.35)
	var cane_white := Props.mat(Color(0.96, 0.95, 0.92), 0.35)
	var hook := [Vector3(-0.3, 0.12, 0.62), Vector3(-0.3, 0.17, 0.66), Vector3(-0.3, 0.14, 0.71), Vector3(-0.3, 0.08, 0.72)]
	for i in hook.size() - 1:
		var a: Vector3 = hook[i]
		var b: Vector3 = hook[i + 1]
		Props.no_shadow(Props.limb(s, a, b, 0.012, cane_red if i % 2 == 0 else cane_white))
	for i in 6:
		var top := Vector3(-0.3, 0.08 - i * 0.045, 0.72)
		Props.no_shadow(Props.limb(s, top, top + Vector3(0, -0.045, 0), 0.012, cane_white if i % 2 == 0 else cane_red))
	# The wings: two bones from each shoulder blade, fingers spreading out, torn paper between them
	for side in [-1, 1]:
		var root := Vector3(side * 0.14, 1.0, -0.1)
		var joint := Vector3(side * 0.45, 1.35, -0.3)
		var tips := [Vector3(side * 0.6, 1.95, -0.4), Vector3(side * 1.0, 1.75, -0.45),
			Vector3(side * 1.22, 1.3, -0.4), Vector3(side * 1.05, 0.8, -0.3)]
		Props.limb(s, root, joint, 0.03, bark)
		Props.sphere(s, 0.035, joint, bark)
		for i in tips.size():
			var tip: Vector3 = tips[i]
			Props.limb(s, joint, tip, 0.015, bark)
			if i + 1 < tips.size():
				var next: Vector3 = tips[i + 1]
				var torn := tip.lerp(next, 0.5).lerp(joint, 0.35)  # (the paper is torn between the fingers)
				var paper := paper_red if i % 2 == 0 else paper_green
				Props.polygon(s, PackedVector3Array([joint, tip, torn]), paper)
				Props.polygon(s, PackedVector3Array([joint, torn, next]), paper)
		var low: Vector3 = tips[3]
		Props.polygon(s, PackedVector3Array([root, joint, low.lerp(root, 0.45)]), paper_green)
	# The neck, and the head: a cracked Christmas bauble
	Props.limb(s, Vector3(0, 0.98, 0.05), Vector3(0, 1.12, 0.22), 0.04, bark)
	var head := Optimize.moving(Props.group(s, Vector3(0, 1.2, 0.27)))  # (it turns: last_night.gd)
	Props.sphere(head, 0.17, Vector3.ZERO, glass_red)
	Props.cylinder(head, 0.045, 0.05, 0.05, Vector3(0, 0.18, 0), gold, Vector3.ZERO, 12)  # its cap...
	Props.torus(head, 0.012, 0.022, Vector3(0, 0.22, 0), gold, Vector3(90, 0, 0))  # ...and the ring to hang it
	var eyes := Props.glow(Color(0.55, 0.85, 1.0), 4.0)
	for side in [-1, 1]:
		Props.no_shadow(Props.sphere(head, 0.042, Vector3(side * 0.06, 0.04, 0.152), hollow, Vector3(1.0, 1.25, 0.5)))
		Props.no_shadow(Props.sphere(head, 0.012, Vector3(side * 0.06, 0.035, 0.162), eyes))
	# The grin: an arc of black, upper teeth pointing down, lower teeth pointing up
	for i in 9:
		var t := (i - 4) / 4.0
		var x := t * 0.1
		var y := -0.05 + t * t * 0.04
		var z := sqrt(0.17 * 0.17 - x * x - y * y) - 0.004
		Props.no_shadow(Props.box(head, Vector3(0.026, 0.032, 0.012), Vector3(x, y, z), hollow, Vector3(0, t * 36.0, 0)))
		Props.no_shadow(Props.cylinder(head, 0.008, 0.0, 0.02, Vector3(x, y + 0.008, z + 0.004), teeth, Vector3.ZERO, 5))
		Props.no_shadow(Props.cylinder(head, 0.0, 0.007, 0.016, Vector3(x + 0.011, y - 0.01, z + 0.004), teeth,
			Vector3.ZERO, 5))
	# Cracks across the glass ([angle around, angle up] of each point), and a chipped hole
	var crack := Props.mat(Color(0.08, 0.0, 0.01), 0.5)
	for line: Array in [[Vector2(-30, 62), Vector2(-20, 42), Vector2(-36, 26), Vector2(-24, 10)],
			[Vector2(48, 30), Vector2(64, 18), Vector2(57, 0), Vector2(74, -16)],
			[Vector2(-70, -10), Vector2(-58, -28), Vector2(-75, -40)]]:
		for i in line.size() - 1:
			Props.no_shadow(Props.limb(head, _on_ball(line[i], 0.171), _on_ball(line[i + 1], 0.171), 0.0025, crack))
	Props.no_shadow(Props.sphere(head, 0.035, _on_ball(Vector2(82, 38), 0.16), hollow, Vector3(1.0, 1.0, 0.6)))
	# The crown of holly around the cap: leaves and red berries
	var leaf := Props.mat(Color(0.05, 0.3, 0.12), 0.5)
	var berry := Props.mat(Color(0.75, 0.04, 0.05), 0.3)
	for i in 8:
		var a := TAU * i / 8.0
		var l := Props.sphere(head, 0.035, Vector3(cos(a) * 0.1, 0.14, sin(a) * 0.1), leaf, Vector3(1.6, 0.3, 0.7))
		l.rotation.y = -a
		if i % 2 == 0:
			Props.no_shadow(Props.sphere(head, 0.014, Vector3(cos(a + 0.4) * 0.11, 0.16, sin(a + 0.4) * 0.11), berry))
	return {"node": g, "head": head}


## A point on a ball of this radius: angles in degrees, around (from +Z toward +X) and up.
static func _on_ball(angles: Vector2, radius: float) -> Vector3:
	var a := deg_to_rad(angles.x)
	var b := deg_to_rad(angles.y)
	return Vector3(sin(a) * cos(b), sin(b), cos(a) * cos(b)) * radius


# --- Wren and her agents ----------------------------------------------------------------

## Wren, nine years old, the genius who caught him: sitting on the floor, her legs out in
## front of her, in an oversized green Christmas sweater (white and red bands), striped red
## socks, a black bob with a straight fringe, big round glasses. Her head down, she turns
## a scrambled cube in her hands. Beside her, a tower of solved cubes; a few more around.
static func wren(parent: Node3D, pos: Vector3) -> Dictionary:
	var root := Props.group(parent, pos)
	root.scale = Vector3.ONE * 0.64
	var sweater := Props.mat(Color(0.1, 0.33, 0.18), 1.0)
	var white := Props.mat(Color(0.95, 0.94, 0.9), 1.0)
	var red := Props.mat(Color(0.7, 0.08, 0.1), 1.0)
	var hair := Color(0.03, 0.03, 0.035)
	# (sitting: the hips just above the floor)
	var p := Characters._human(root, Vector3(0, -(Characters.HIP - 0.07), 0), {"skin": Characters.SKIN[3],
		"shirt": sweater, "trousers": Props.mat(Color(0.2, 0.2, 0.22), 1.0), "shoes": red, "hair": hair,
		"brows": 0.0, "detailed": true, "eyes": Color(0.2, 0.22, 0.25), "girth": 0.95, "lean": 14.0, "tilt": 24.0})
	var upper: Node3D = p["upper"]
	var head: Node3D = p["head"]
	# The legs out in front of her, a little apart (the feet point up)
	for leg: Node3D in [p["leg_r"], p["leg_l"]]:
		leg.rotation_degrees = Vector3(-90, signf(leg.position.x) * 12.0, 0)
		for i in 3:  # white stripes on the red socks
			Props.no_shadow(Props.box(leg, Vector3(0.115, 0.012, 0.085), Vector3(0, 0.07 - Characters.HIP + i * 0.025, 0.04), white))
	# The sweater: two bands across the chest, a rolled collar, big cuffs
	for band: Array in [[0.34, white], [0.42, red]]:
		var ring := Props.cylinder(upper, 0.19, 0.19, 0.025, Vector3(0, band[0], 0), band[1], Vector3.ZERO, 16)
		ring.scale.z = 0.64
	Props.torus(upper, 0.05, 0.08, Vector3(0, 0.565, 0), sweater)
	for elbow: Node3D in [p["elbow_r"], p["elbow_l"]]:
		Props.torus(elbow, 0.035, 0.065, Vector3(0, -0.27, 0), sweater)
	# The black bob: down to the jaw on each side, a straight fringe; big round glasses
	Characters._hair(head, hair, "slick", false, 0.6)
	var hm := Props.mat(hair, 0.6)
	for side in [-1, 1]:
		Props.sphere(head, 0.06, Vector3(side * 0.08, -0.035, -0.02), hm, Vector3(0.6, 1.35, 1.2))
	Props.box(head, Vector3(0.17, 0.035, 0.06), Vector3(0, 0.078, 0.07), hm)
	Characters._glasses(head, Color(0.1, 0.1, 0.12), 0.036, 0.115)
	# The cube in her hands
	var rng := RandomNumberGenerator.new()
	rng.seed = 2359
	Characters._reach(p["arm_r"], p["elbow_r"], Vector3(-0.065, 0.27, 0.27), Vector3(-1, -0.4, -0.3))
	Characters._reach(p["arm_l"], p["elbow_l"], Vector3(0.065, 0.27, 0.27), Vector3(1, -0.4, -0.3))
	mini_cube(upper, Vector3(0, 0.29, 0.29), 0.11, 3, rng, true, Vector3(20, 35, 0))
	# The tower of solved cubes beside her, and a few scrambled ones around
	for i in 6:
		mini_cube(root, Vector3(0.45, 0.05 + i * 0.1, 0.25), 0.1, 3, rng, false, Vector3(0, i * 17.0, 0))
	for at: Vector3 in [Vector3(-0.4, 0.05, 0.5), Vector3(0.55, 0.05, 0.7), Vector3(-0.15, 0.05, 1.05)]:
		mini_cube(root, at, 0.1, 3, rng, true, Vector3(0, at.x * 300.0, 0))
	p["node"] = root
	return p


## A little cube puzzle: a black core, n x n stickers on each face (the colors of the game's
## cubes, rubik_cube.gd). scrambled: each sticker gets a random color.
static func mini_cube(parent: Node3D, pos: Vector3, size: float, n: int, rng: RandomNumberGenerator,
		scrambled := false, rot := Vector3.ZERO) -> Node3D:
	var g := Props.group(parent, pos)
	g.rotation_degrees = rot
	Props.box(g, Vector3.ONE * size, Vector3.ZERO, Props.mat(Color(0.04, 0.04, 0.05), 0.5))
	var cell := size / n
	var sticker := cell * 0.84
	var half := size / 2.0 + 0.001
	for face in 6:
		var axis := floori(face / 2.0)  # 0: x, 1: y, 2: z
		var out := 1.0 if face % 2 == 0 else -1.0
		for i in n:
			for j in n:
				var u := (i - (n - 1) / 2.0) * cell
				var v := (j - (n - 1) / 2.0) * cell
				var at := Vector3(out * half, u, v)
				var dims := Vector3(0.002, sticker, sticker)
				if axis == 1:
					at = Vector3(u, out * half, v)
					dims = Vector3(sticker, 0.002, sticker)
				elif axis == 2:
					at = Vector3(u, v, out * half)
					dims = Vector3(sticker, sticker, 0.002)
				var color: Color = RubikCube.STICKER_COLORS[rng.randi() % 6 if scrambled else face]
				Props.no_shadow(Props.box(g, dims, at, Props.mat(color, 0.4)))
	return g


## Commander Ivo Halvard, at the head of Wren's agents: tall, a navy greatcoat down to the
## knees with two rows of brass buttons, epaulettes, its collar up; black gloves, a silver
## crew cut, pale eyes, a scar on the cheek. His right hand raised, palm out: "Wait."
static func halvard(parent: Node3D, pos: Vector3) -> Dictionary:
	var coat_color := Color(0.07, 0.09, 0.15)
	var coat := Props.mat(coat_color, 0.8)
	var brass := Props.mat(Color(0.78, 0.6, 0.28), 0.3, 0.8)
	var silver := Color(0.72, 0.72, 0.7)
	var p := Characters._human(parent, pos, {"skin": Color(0.84, 0.7, 0.6), "shirt": coat, "trousers": coat,
		"shoes": Props.mat(Color(0.03, 0.03, 0.03), 0.2, 0.3), "hand": Props.mat(Color(0.05, 0.04, 0.04), 0.5),
		"hair": silver, "brows": -12.0, "detailed": true, "eyes": Color(0.45, 0.58, 0.68), "girth": 1.08})
	var g: Node3D = p["node"]
	g.scale = Vector3.ONE * 1.05
	var upper: Node3D = p["upper"]
	var head: Node3D = p["head"]
	var skirt := Props.cylinder(upper, 0.215, 0.27, 0.5, Vector3(0, -0.2, 0), coat, Vector3.ZERO, 18)
	skirt.scale.z = 0.7
	for side in [-1, 1]:
		for y in [0.18, 0.3, 0.42]:
			var r: float = 0.1847 + (y - 0.05) * 0.0616  # (the body's radius at that height)
			Props.no_shadow(Props.sphere(upper, 0.013, Vector3(side * 0.07, y, 0.62 * sqrt(r * r - 0.0049) + 0.004), brass))
		# The collar, turned up; an epaulette on each shoulder, with a brass edge
		Props.box(upper, Vector3(0.1, 0.12, 0.02), Vector3(side * 0.09, 0.62, 0.06), coat, Vector3(-10, side * 30, -side * 15))
		Props.box(upper, Vector3(0.12, 0.02, 0.1), Vector3(side * 0.19, 0.585, 0), coat, Vector3(0, 0, side * 12))
		Props.no_shadow(Props.box(upper, Vector3(0.012, 0.022, 0.1), Vector3(side * 0.245, 0.575, 0), brass,
			Vector3(0, 0, side * 12)))
	Characters._hair(head, silver, "slick", false, 0.95)
	Props.no_shadow(Props.box(head, Vector3(0.004, 0.035, 0.004), Vector3(0.056, -0.012, 0.09),
		Props.mat(Color(0.62, 0.4, 0.38), 0.7), Vector3(0, 0, 20)))  # the scar
	Characters._reach(p["arm_r"], p["elbow_r"], Vector3(-0.2, 0.62, 0.42), Vector3(-1, -1, 0))
	return p


## Agent Solveig Rask: a charcoal trench coat, belted, a red scarf, black boots, auburn hair
## in a low bun. She points a flashlight at the culprit; it still shines (a real light).
static func rask(parent: Node3D, pos: Vector3) -> Dictionary:
	var coat_color := Color(0.17, 0.17, 0.19)
	var coat := Props.mat(coat_color, 0.85)
	var red := Props.mat(Color(0.6, 0.05, 0.07), 0.9)
	var black := Props.mat(Color(0.06, 0.06, 0.07), 0.4, 0.3)
	var hair := Color(0.46, 0.16, 0.06)
	var p := Characters._human(parent, pos, {"skin": Characters.SKIN[3], "shirt": coat,
		"trousers": Props.mat(Color(0.05, 0.05, 0.06), 0.8), "shoes": Props.mat(Color(0.04, 0.03, 0.03), 0.4),
		"hair": hair, "brows": -6.0, "detailed": true, "eyes": Color(0.3, 0.5, 0.32), "girth": 0.92})
	var g: Node3D = p["node"]
	g.scale = Vector3.ONE * 0.97
	var upper: Node3D = p["upper"]
	var head: Node3D = p["head"]
	Characters._trench_coat(upper, coat, coat_color)
	Props.torus(upper, 0.05, 0.085, Vector3(0, 0.57, 0), red)  # the scarf, one end hanging
	Props.no_shadow(Props.box(upper, Vector3(0.06, 0.24, 0.015), Vector3(0.05, 0.43, 0.125), red, Vector3(0, 0, 6)))
	# Auburn hair, pulled back into a low bun
	Characters._hair(head, hair, "slick", false, 0.6)
	var hm := Props.mat(hair, 0.6)
	Props.sphere(head, 0.05, Vector3(0, -0.02, -0.14), hm)
	Props.sphere(head, 0.045, Vector3(0.05, 0.1, 0.07), hm, Vector3(1.4, 0.5, 0.7))
	# The flashlight, held out at shoulder height, and its beam
	Characters._reach(p["arm_r"], p["elbow_r"], Vector3(-0.1, 0.5, 0.52), Vector3(-1, -0.6, 0))
	var hand: Node3D = p["elbow_r"]
	Props.cylinder(hand, 0.022, 0.022, 0.2, Vector3(0, HAND - 0.08, 0.02), black, Vector3.ZERO, 10)
	Props.cylinder(hand, 0.032, 0.024, 0.05, Vector3(0, HAND - 0.19, 0.02), black, Vector3.ZERO, 10)
	Props.no_shadow(Props.cylinder(hand, 0.028, 0.028, 0.005, Vector3(0, HAND - 0.216, 0.02),
		Props.glow(Color(1.0, 0.95, 0.75), 4.0), Vector3.ZERO, 10))
	var beam := SpotLight3D.new()
	beam.light_color = Color(1.0, 0.94, 0.78)
	beam.light_energy = 2.0
	beam.spot_range = 8.0
	beam.spot_angle = 14.0
	beam.position = Vector3(0, HAND - 0.225, 0.02)
	beam.rotation_degrees.x = -90.0  # (a spot shines along its -Z: here, down the forearm)
	hand.add_child(beam)
	return p


## Agent Corwin Hale: slim, a black suit over a black turtleneck, black gloves, black hair
## parted on the side. He holds a second Christmas Note, closed, exactly like the first.
static func hale(parent: Node3D, pos: Vector3) -> Dictionary:
	var black := Props.mat(Color(0.05, 0.05, 0.06), 0.5)
	var hair := Color(0.03, 0.03, 0.03)
	var p := Characters._human(parent, pos, {"skin": Characters.SKIN[1], "shirt": black, "trousers": black,
		"shoes": Props.mat(Color(0.02, 0.02, 0.02), 0.15, 0.3), "hand": Props.mat(Color(0.02, 0.02, 0.02), 0.4),
		"hair": hair, "brows": -8.0, "detailed": true, "eyes": Color(0.15, 0.1, 0.07), "girth": 0.92})
	var upper: Node3D = p["upper"]
	var head: Node3D = p["head"]
	# The jacket's lapels over the turtleneck, its high collar around the neck
	var satin := Props.mat(Color(0.02, 0.02, 0.025), 0.2)
	for side in [-1, 1]:
		Props.box(upper, Vector3(0.05, 0.24, 0.04), Vector3(side * 0.06, 0.43, 0.1), satin, Vector3(0, 0, -side * 16))
	Props.cylinder(upper, 0.06, 0.062, 0.09, Vector3(0, 0.6, 0), Props.mat(Color(0.04, 0.04, 0.045), 0.9), Vector3.ZERO, 12)
	Characters._hair(head, hair, "slick", false, 0.3)
	Props.sphere(head, 0.045, Vector3(0.045, 0.1, 0.065), Props.mat(hair, 0.3), Vector3(1.3, 0.5, 0.7))
	# The second note, held flat in both hands
	christmas_note(upper, Vector3(0, 0.215, 0.27), Vector3(0, 0, 0))
	Characters._reach(p["arm_r"], p["elbow_r"], Vector3(-0.07, 0.2, 0.26), Vector3(-1, -0.4, -0.3))
	Characters._reach(p["arm_l"], p["elbow_l"], Vector3(0.07, 0.2, 0.26), Vector3(1, -0.4, -0.3))
	return p


# --- The task force ------------------------------------------------------------------

## Benji Pell, the rookie: an open brown jacket over a white shirt, his tie loosened and
## askew, messy brown hair, his eyebrows up. armed (that night): sweat on his forehead,
## both arms out, he aims a revolver at the culprit. Calm (now, at the warehouse's door,
## benji.gd): the revolver in a holster on his hip, a cube in both hands.
static func benji(parent: Node3D, pos: Vector3, armed := true) -> Dictionary:
	var jacket := Props.mat(Color(0.33, 0.27, 0.2), 0.9)
	var white := Props.mat(Color(0.92, 0.92, 0.9), 0.7)
	var hair := Color(0.3, 0.18, 0.08)
	var p := Characters._human(parent, pos, {"skin": Characters.SKIN[0], "shirt": jacket,
		"trousers": Props.mat(Color(0.25, 0.21, 0.16), 0.9), "shoes": Props.mat(Color(0.12, 0.08, 0.05), 0.5),
		"hair": hair, "brows": 12.0 if armed else 7.0, "detailed": true, "eyes": Color(0.35, 0.25, 0.15),
		"lean": -3.0 if armed else 0.0, "tilt": 0.0 if armed else 6.0})
	var upper: Node3D = p["upper"]
	var head: Node3D = p["head"]
	# The open jacket: the white shirt between its two fronts, the tie pulled down
	Props.no_shadow(Props.box(upper, Vector3(0.12, 0.42, 0.01), Vector3(0, 0.33, 0.118), white))
	var tie := Props.mat(Color(0.45, 0.08, 0.1), 0.6)
	Props.no_shadow(Props.box(upper, Vector3(0.035, 0.2, 0.012), Vector3(0.012, 0.33, 0.126), tie, Vector3(0, 0, 10)))
	Props.no_shadow(Props.box(upper, Vector3(0.045, 0.035, 0.016), Vector3(0, 0.45, 0.127), tie))
	# Messy hair; drops of sweat
	Characters._hair(head, hair, "slick", false, 0.8)
	var hm := Props.mat(hair, 0.8)
	for tuft: Vector3 in [Vector3(0.04, 0.14, 0.03), Vector3(-0.05, 0.135, 0.0), Vector3(0.0, 0.15, -0.05),
			Vector3(0.06, 0.11, 0.07), Vector3(-0.04, 0.115, 0.08)]:
		Props.sphere(head, 0.04, tuft, hm, Vector3(1.0, 0.8, 1.0))
	var drops := [Vector3(0.06, 0.05, 0.085)]
	if armed:
		drops = [Vector3(-0.05, 0.06, 0.09), Vector3(0.07, 0.03, 0.08)]
	for drop: Vector3 in drops:
		Props.no_shadow(Props.sphere(head, 0.006, drop, Props.glass(), Vector3(1.0, 1.4, 1.0)))
	var metal := Props.mat(Color(0.12, 0.12, 0.13), 0.35, 0.8)
	var wood := Props.mat(Color(0.25, 0.15, 0.08), 0.6)
	if not armed:
		# Both hands on a little cube, in front of his belly; the revolver in its holster
		var rng := RandomNumberGenerator.new()
		rng.seed = 1225
		mini_cube(upper, Vector3(0, 0.235, 0.3), 0.06, 3, rng, true, Vector3(-25, 15, 0))
		Characters._reach(p["arm_r"], p["elbow_r"], Vector3(-0.045, 0.2, 0.3), Vector3(-1, -1, -0.2))
		Characters._reach(p["arm_l"], p["elbow_l"], Vector3(0.045, 0.2, 0.3), Vector3(1, -1, -0.2))
		var leather := Props.mat(Color(0.16, 0.09, 0.05), 0.55)
		var belt := Props.cylinder(upper, 0.178, 0.178, 0.035, Vector3(0, 0.09, 0), leather, Vector3.ZERO, 16)
		belt.scale.z = 0.68
		Props.box(upper, Vector3(0.045, 0.13, 0.08), Vector3(-0.2, -0.02, -0.02), leather, Vector3(0, 0, -6))
		Props.box(upper, Vector3(0.024, 0.06, 0.035), Vector3(-0.205, 0.07, -0.03), wood, Vector3(-15, 0, -6))  # the grip
		Props.cylinder(upper, 0.017, 0.017, 0.035, Vector3(-0.202, 0.05, 0.005), metal, Vector3(0, 0, -6), 10)
		return p
	# Both arms out, the hands together on the revolver
	Characters._reach(p["arm_r"], p["elbow_r"], Vector3(-0.02, 0.46, 0.56), Vector3(-1, -1, 0))
	Characters._reach(p["arm_l"], p["elbow_l"], Vector3(0.03, 0.44, 0.53), Vector3(1, -1, 0))
	var gun := Props.group(p["elbow_r"], Vector3(0, HAND, 0))
	Props.box(gun, Vector3(0.022, 0.06, 0.03), Vector3.ZERO, wood)  # the grip
	Props.cylinder(gun, 0.018, 0.018, 0.035, Vector3(0, -0.05, 0.03), metal, Vector3.ZERO, 10)  # the cylinder
	Props.cylinder(gun, 0.007, 0.007, 0.12, Vector3(0, -0.11, 0.04), metal, Vector3.ZERO, 8)  # the barrel
	return p


## Inspector Dorian Krell: a brown suit, a dark green tie, dark hair going grey at the
## temples, a thick mustache, his brows knitted. He leans forward, handcuffs hanging from his
## right hand.
static func krell(parent: Node3D, pos: Vector3) -> Dictionary:
	var suit := Props.mat(Color(0.3, 0.2, 0.13), 0.85)
	var white := Props.mat(Color(0.9, 0.9, 0.86), 0.7)
	var hair := Color(0.12, 0.1, 0.08)
	var p := Characters._human(parent, pos, {"skin": Characters.SKIN[0], "shirt": suit, "trousers": suit,
		"shoes": Props.mat(Color(0.15, 0.09, 0.05), 0.5), "hair": hair, "brows": -16.0, "detailed": true,
		"eyes": Color(0.25, 0.18, 0.1), "lean": 4.0, "girth": 1.05})
	var upper: Node3D = p["upper"]
	var head: Node3D = p["head"]
	Props.no_shadow(Props.box(upper, Vector3(0.09, 0.2, 0.008), Vector3(0, 0.44, 0.122), white))
	Props.no_shadow(Props.box(upper, Vector3(0.035, 0.19, 0.012), Vector3(0, 0.42, 0.126), Props.mat(Color(0.08, 0.2, 0.12), 0.5)))
	for side in [-1, 1]:
		Props.box(upper, Vector3(0.06, 0.25, 0.05), Vector3(side * 0.068, 0.43, 0.11), suit, Vector3(0, 0, -side * 18))
	Characters._hair(head, hair, "slick", false, 0.8)
	var grey := Props.mat(Color(0.55, 0.55, 0.53), 0.9)
	for side in [-1, 1]:
		Props.sphere(head, 0.03, Vector3(side * 0.088, 0.035, -0.03), grey, Vector3(0.5, 1.0, 1.2))  # the grey temples
		Props.no_shadow(Props.sphere(head, 0.02, Vector3(side * 0.02, -0.037, 0.112), Props.mat(hair, 0.9),
			Vector3(1.4, 0.55, 0.6)))  # the mustache
	# The handcuffs, hanging from the right hand
	var arm_r: Node3D = p["arm_r"]
	arm_r.rotation_degrees.x = -20.0
	var steel := Props.mat(Color(0.7, 0.7, 0.72), 0.25, 0.9)
	var hand: Node3D = p["elbow_r"]
	Props.no_shadow(Props.torus(hand, 0.028, 0.036, Vector3(0, HAND - 0.05, 0.03), steel, Vector3(90, 0, 0)))
	Props.no_shadow(Props.limb(hand, Vector3(0, HAND - 0.086, 0.03), Vector3(0, HAND - 0.12, 0.03), 0.004, steel))
	Props.no_shadow(Props.torus(hand, 0.028, 0.036, Vector3(0, HAND - 0.156, 0.03), steel, Vector3(90, 30, 0)))
	return p


## Detective Ida Moss: a grey suit, short black hair, black glasses. She holds a radio up
## to her mouth; its red light is on.
static func ida(parent: Node3D, pos: Vector3) -> Dictionary:
	var suit := Props.mat(Color(0.4, 0.41, 0.43), 0.85)
	var white := Props.mat(Color(0.92, 0.92, 0.9), 0.7)
	var hair := Color(0.05, 0.04, 0.04)
	var p := Characters._human(parent, pos, {"skin": Characters.SKIN[2], "shirt": suit, "trousers": suit,
		"shoes": Props.mat(Color(0.04, 0.04, 0.04), 0.3), "hair": hair, "brows": 0.0, "detailed": true,
		"eyes": Color(0.15, 0.1, 0.06), "girth": 0.92})
	var g: Node3D = p["node"]
	g.scale = Vector3.ONE * 0.95
	var upper: Node3D = p["upper"]
	var head: Node3D = p["head"]
	Props.no_shadow(Props.box(upper, Vector3(0.09, 0.18, 0.008), Vector3(0, 0.45, 0.112), white))
	for side in [-1, 1]:
		Props.box(upper, Vector3(0.055, 0.24, 0.045), Vector3(side * 0.06, 0.43, 0.1), suit, Vector3(0, 0, -side * 18))
	Characters._hair(head, hair, "slick", false, 0.7)
	Props.sphere(head, 0.045, Vector3(-0.04, 0.1, 0.07), Props.mat(hair, 0.7), Vector3(1.4, 0.5, 0.7))
	Characters._glasses(head, Color(0.05, 0.05, 0.05), 0.036, 0.115)
	# The radio, up to her mouth
	Characters._reach(p["arm_r"], p["elbow_r"], Vector3(-0.06, 0.63, 0.17), Vector3(-1, -0.4, -0.2))
	var hand: Node3D = p["elbow_r"]
	var black := Props.mat(Color(0.05, 0.05, 0.06), 0.5)
	Props.box(hand, Vector3(0.04, 0.11, 0.025), Vector3(0, HAND - 0.01, 0.035), black)
	Props.no_shadow(Props.limb(hand, Vector3(0.01, HAND + 0.04, 0.035), Vector3(0.01, HAND + 0.11, 0.035), 0.004, black))
	Props.no_shadow(Props.sphere(hand, 0.005, Vector3(-0.012, HAND + 0.04, 0.049), Props.glow(Color(1.0, 0.1, 0.05), 3.0)))
	return p


## Tobias Mogg: huge and silent, an olive puffer jacket, dark jeans, heavy boots, a
## shaved head, an earpiece. He stands like a wall, his hands folded in front of him.
static func mogg(parent: Node3D, pos: Vector3) -> Dictionary:
	var puffer := Props.mat(Color(0.2, 0.24, 0.17), 0.8)
	var p := Characters._human(parent, pos, {"skin": Characters.SKIN[2], "shirt": puffer,
		"trousers": Props.mat(Color(0.1, 0.12, 0.18), 0.9), "shoes": Props.mat(Color(0.2, 0.12, 0.06), 0.8),
		"hair": Color(0.05, 0.04, 0.04), "brows": -10.0, "detailed": true, "eyes": Color(0.12, 0.08, 0.05),
		"girth": 1.35, "thick": 1.3, "hips": 0.13})
	var g: Node3D = p["node"]
	g.scale = Vector3.ONE * 1.1
	var upper: Node3D = p["upper"]
	var head: Node3D = p["head"]
	# The puffer's quilted rings, its high collar
	for y in [0.15, 0.27, 0.39, 0.5]:
		var r: float = 0.231 + (y - 0.05) * 0.076  # (the body's radius at that height)
		var ring := Props.torus(upper, r - 0.015, r + 0.022, Vector3(0, y, 0), puffer)
		ring.scale.z = 0.64
	Props.cylinder(upper, 0.075, 0.085, 0.08, Vector3(0, 0.59, 0), puffer, Vector3.ZERO, 12)
	Characters._hair(head, Color(0.05, 0.04, 0.04), "bald")
	Props.no_shadow(Props.sphere(head, 0.012, Vector3(-0.106, 0.0, 0.01), Props.mat(Color(0.1, 0.1, 0.1), 0.4)))
	for side in [-1, 1]:
		var arm: Node3D = p["arm_r"] if side < 0 else p["arm_l"]
		var elbow: Node3D = p["elbow_r"] if side < 0 else p["elbow_l"]
		Characters._reach(arm, elbow, Vector3(side * 0.05, 0.03, 0.29), Vector3(side, 0, -0.6))
	return p


# --- The Christmas Note --------------------------------------------------------------

## The Christmas Note, closed: a small green cloth notebook, its title in gold, tied up with
## a red ribbon like a present. Lying on its back cover, its top toward -Z.
static func christmas_note(parent: Node3D, pos: Vector3, rot := Vector3.ZERO) -> Node3D:
	var g := Props.group(parent, pos)
	g.rotation_degrees = rot
	var cover := Props.mat(NOTE_COVER, 0.85)
	var red := Props.mat(Color(0.65, 0.04, 0.06), 0.5)
	for y in [0.0015, 0.0225]:  # the two boards
		Props.box(g, Vector3(0.15, 0.003, 0.21), Vector3(0, y, 0), cover)
	Props.box(g, Vector3(0.004, 0.024, 0.21), Vector3(-0.073, 0.012, 0), cover)  # the spine
	Props.box(g, Vector3(0.144, 0.018, 0.202), Vector3(0.002, 0.012, 0), Props.mat(NOTE_PAGE, 0.9))
	# The ribbon around it, and its bow
	Props.no_shadow(Props.box(g, Vector3(0.156, 0.026, 0.012), Vector3(0, 0.012, 0.05), red))
	Props.no_shadow(Props.box(g, Vector3(0.012, 0.026, 0.216), Vector3(0.045, 0.012, 0), red))
	for side in [-1, 1]:
		Props.no_shadow(Props.sphere(g, 0.014, Vector3(0.045 + side * 0.016, 0.027, 0.05), red, Vector3(1.4, 0.45, 0.9)))
	Props.no_shadow(Props.sphere(g, 0.007, Vector3(0.045, 0.028, 0.05), red))
	# The title in gold; a sprig of holly
	Props.text(g, "CHRISTMAS\nNOTE", 32, Color(0.95, 0.75, 0.3), Vector3(-0.012, 0.0245, -0.045), 0.0006, true,
		Vector3(-90, 0, 0))
	var leaf := Props.mat(Color(0.12, 0.45, 0.2), 0.5)
	for side in [-1, 1]:
		var l := Props.sphere(g, 0.01, Vector3(-0.045 + side * 0.009, 0.0245, 0.075), leaf, Vector3(1.6, 0.2, 0.7))
		l.rotation_degrees.y = side * 30.0
	Props.no_shadow(Props.sphere(g, 0.004, Vector3(-0.045, 0.026, 0.07), red))
	return g


## The Christmas Note, open: its rules on the left page, the names on the right one (the
## last one in red, in another hand). Lying flat, read from +Z.
static func christmas_note_open(parent: Node3D, pos: Vector3, rot := Vector3.ZERO) -> Node3D:
	var g := Props.group(parent, pos)
	g.rotation_degrees = rot
	Props.box(g, Vector3(0.31, 0.004, 0.215), Vector3(0, 0.002, 0), Props.mat(NOTE_COVER, 0.85))
	var paper := Props.mat(NOTE_PAGE, 0.9)
	var pages: Array[Node3D] = []
	for side in [-1, 1]:
		pages.append(Props.box(g, Vector3(0.148, 0.012, 0.205), Vector3(side * 0.076, 0.01, 0), paper, Vector3(0, 0, side * 4)))
	Props.no_shadow(Props.box(g, Vector3(0.006, 0.004, 0.24), Vector3(0, 0.016, 0.02), Props.mat(Color(0.65, 0.04, 0.06), 0.5)))
	var flat := Vector3(-90, 0, 0)  # (lying on the page, read from the front)
	var ink := NOTE_INK
	Props.text(pages[0], "CHRISTMAS NOTE", 22, NOTE_COVER, Vector3(0, 0.0065, -0.085), 0.00035, true, flat)
	Props.text(pages[0], "HOW TO USE IT", 14, Color(0.55, 0.04, 0.06), Vector3(0, 0.0065, -0.072), 0.00035, true, flat)
	var rules := Props.text(pages[0], note_rules_text(), 10, ink, Vector3(0, 0.0065, 0.005), 0.00035, true, flat)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.width = 370.0
	rules.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for i in NOTE_NAMES.size():
		Props.text(pages[1], NOTE_NAMES[i], 16, ink, Vector3(0, 0.0065, -0.085 + i * 0.019), 0.00035, true, flat)
	Props.text(pages[1], NOTE_LAST_NAME, 18, Color(0.6, 0.02, 0.03), Vector3(0, 0.0065, 0.07), 0.00035, true, flat)
	# An ink blot where his pen stopped
	Props.no_shadow(Props.sphere(pages[1], 0.006, Vector3(0.03, 0.006, -0.085 + 6 * 0.019), Props.mat(ink, 0.2),
		Vector3(1.0, 0.1, 1.0)))
	return g


## For the model room: the note open on a small round table, by a lit candle and a pot of
## green ink (rule II).
static func note_table(parent: Node3D, pos: Vector3) -> Node3D:
	var g := Props.group(parent, pos)
	var wood := Props.mat(Props.WOOD_DARK, 0.7)
	Props.cylinder(g, 0.3, 0.3, 0.04, Vector3(0, 0.78, 0), wood, Vector3.ZERO, 24)
	Props.cylinder(g, 0.035, 0.05, 0.76, Vector3(0, 0.38, 0), wood, Vector3.ZERO, 10)
	Props.cylinder(g, 0.2, 0.22, 0.03, Vector3(0, 0.015, 0), wood, Vector3.ZERO, 20)
	christmas_note_open(g, Vector3(0, 0.8, 0.05), Vector3(0, 0, 0))
	# The pot of green ink, a pen in it
	Props.cylinder(g, 0.028, 0.032, 0.05, Vector3(0.2, 0.825, -0.12), Props.glass(), Vector3.ZERO, 12)
	Props.cylinder(g, 0.026, 0.03, 0.035, Vector3(0.2, 0.818, -0.12), Props.mat(NOTE_INK, 0.2), Vector3.ZERO, 12)
	Props.no_shadow(Props.limb(g, Vector3(0.2, 0.81, -0.12), Vector3(0.23, 0.95, -0.14), 0.005, Props.mat(Color(0.02, 0.02, 0.02), 0.2)))
	# The candle and its flame (a small warm light)
	Props.cylinder(g, 0.022, 0.022, 0.14, Vector3(-0.2, 0.87, -0.1), Props.mat(Color(0.93, 0.9, 0.8), 0.6), Vector3.ZERO, 10)
	Props.no_shadow(Props.sphere(g, 0.012, Vector3(-0.2, 0.955, -0.1), Props.glow(Color(1.0, 0.7, 0.3), 5.0), Vector3(0.8, 1.6, 0.8)))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.7, 0.4)
	light.light_energy = 0.6
	light.omni_range = 1.6
	light.position = Vector3(-0.2, 1.0, -0.1)
	g.add_child(light)
	return g
