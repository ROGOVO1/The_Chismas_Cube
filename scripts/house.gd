class_name House
extends Node3D
## The elf's little wooden house, where the game begins (the very first time): the elf
## wakes up in its bed to the alarm clock, gets up... and goes out with E on the door,
## to the reindeer's car (main.gd plays the waking up, then the arrival). It stands far
## away from the world, is only built that first time, and is freed once the elf leaves.

signal left  ## the elf opened the door: off to the car

const CENTER := Vector3(-1000, 0, 0)  ## far away from the world (and from the model room)
const REACH := 300.0                  ## m around CENTER: "in the house"
const HEIGHT := 2.6
const HALF := Vector2(3.0, 2.5)       ## half its inner width (x) and depth (z)
const BED := Vector3(-2.45, 0, -1.25) ## the middle of the bed (along z, its head at the back)
const DOOR := Vector3(1.5, 1.05, 2.5) ## the middle of the door (in the front wall)
const WINDOW := Vector3(0.8, 1.4, -2.5)

var _door: Node3D   ## its hinge
var _opening := false


## Is this point in the house (far away from everything else)?
static func contains(p: Vector3) -> bool:
	return Vector2(p.x - CENTER.x, p.z - CENTER.z).length() < REACH


## Where the elf stands once out of bed: beside it, facing the door.
func wake_spot() -> Transform3D:
	var at := Vector3(-1.45, 0.05, -1.2)
	var to_door := DOOR - at
	return Transform3D(Basis(Vector3.UP, atan2(-to_door.x, -to_door.z)), CENTER + at)


## The elf's eyes, lying in bed: the head on the pillow, looking at the ceiling (the top
## of the view toward the headboard).
func lying_eyes() -> Transform3D:
	return Transform3D(Basis(Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN), CENTER + BED + Vector3(0, 0.74, -0.6))


## ...then sitting on the edge of the bed, looking into the room.
func sitting_eyes() -> Transform3D:
	return Transform3D(Basis.looking_at(Vector3(1.0, -0.3, 0.25)), CENTER + Vector3(-2.05, 1.12, -1.2))


## What the elf can do here with E (see main.gd).
func interaction(player: Player) -> Dictionary:
	if _opening:
		return {}
	if player.aims_at_point(CENTER + DOOR, 0.6, 2.6):
		return {"text": "go outside", "do": _open_door}
	if player.aims_at_point(CENTER + BED + Vector3(0, 0.6, 0), 0.7, 2.6):
		return {"text": "No time to sleep. The car is waiting outside."}
	if player.aims_at_point(CENTER + WINDOW, 0.5, 3.0):
		return {"text": "Snow. It has not stopped for weeks."}
	return {}


func _open_door() -> void:
	if _opening:
		return
	_opening = true
	Sound.play("door", -2.0)
	create_tween().tween_property(_door, "rotation_degrees:y", -75.0, 0.7) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	left.emit()


func _ready() -> void:
	position = CENTER
	_build_shell()
	_build_bed()
	_build_furniture()
	_build_lights()
	Optimize.world(self)  # (only the door moves)


# --- Walls, floor, ceiling, window, door ------------------------------------------

func _build_shell() -> void:
	var wood := Props.mat(Color(0.5, 0.32, 0.18), 0.85)
	var dark := Props.mat(Color(0.26, 0.16, 0.09), 0.9)
	var w := HALF.x
	var d := HALF.y
	# Plank floor (a seam every 25 cm), ceiling and its beams
	_solid(Vector3(w * 2 + 0.4, 0.2, d * 2 + 0.4), Vector3(0, -0.1, 0), Props.mat(Color(0.42, 0.26, 0.14), 0.8))
	var x := -w + 0.25
	while x < w:
		Props.box(self, Vector3(0.012, 0.004, d * 2), Vector3(x, 0.002, 0), dark)
		x += 0.25
	_solid(Vector3(w * 2 + 0.4, 0.2, d * 2 + 0.4), Vector3(0, HEIGHT + 0.1, 0), wood)
	for z in [-1.5, 0.0, 1.5]:
		Props.box(self, Vector3(w * 2, 0.16, 0.16), Vector3(0, HEIGHT - 0.08, z), dark)
	# The walls: the sides whole, the back around the window, the front around the door
	var t := 0.2
	for side in [-1.0, 1.0]:
		_solid(Vector3(t, HEIGHT, d * 2), Vector3(side * (w + t / 2.0), HEIGHT / 2.0, 0), wood)
	var win := Rect2(WINDOW.x - 0.5, 1.0, 1.0, 0.8)  # x range, y range
	var door := Rect2(DOOR.x - 0.4, 0.0, 0.8, 2.1)
	for wall: Array in [[-1.0, win], [1.0, door]]:
		var z: float = wall[0] * (d + t / 2.0)
		var hole: Rect2 = wall[1]
		var left_w := hole.position.x + w + t
		var right_w := w + t - hole.end.x
		_solid(Vector3(left_w, HEIGHT, t), Vector3(-w - t + left_w / 2.0, HEIGHT / 2.0, z), wood)
		_solid(Vector3(right_w, HEIGHT, t), Vector3(hole.end.x + right_w / 2.0, HEIGHT / 2.0, z), wood)
		if hole.position.y > 0.0:
			_solid(Vector3(hole.size.x, hole.position.y, t), Vector3(hole.get_center().x, hole.position.y / 2.0, z), wood)
		var top := HEIGHT - hole.end.y
		_solid(Vector3(hole.size.x, top, t), Vector3(hole.get_center().x, hole.end.y + top / 2.0, z), wood)
	# Logs: a groove every 32 cm along the walls (not across the window or the door)
	var y := 0.32
	while y < HEIGHT - 0.1:
		for side in [-1.0, 1.0]:
			Props.box(self, Vector3(0.02, 0.025, d * 2), Vector3(side * (w - 0.005), y, 0), dark)
		for wall: Array in [[-1.0, win], [1.0, door]]:
			var hole: Rect2 = wall[1]
			var spans := [[-w, w]]
			if y > hole.position.y - 0.03 and y < hole.end.y + 0.03:
				spans = [[-w, hole.position.x - 0.05], [hole.end.x + 0.05, w]]
			for span: Array in spans:
				var a: float = span[0]
				var b: float = span[1]
				Props.box(self, Vector3(b - a, 0.025, 0.02), Vector3((a + b) / 2.0, y, wall[0] * (d - 0.005)), dark)
		y += 0.32
	# The window: a pale winter light, a frame, a cross, a sill
	var wz := -d - t / 2.0
	Props.box(self, Vector3(win.size.x, win.size.y, 0.02), Vector3(win.get_center().x, win.get_center().y, wz),
		Props.glow(Color(0.72, 0.82, 0.95), 0.9))
	Props.box(self, Vector3(0.05, win.size.y, 0.06), Vector3(win.get_center().x, win.get_center().y, wz + 0.04), dark)
	Props.box(self, Vector3(win.size.x, 0.05, 0.06), Vector3(win.get_center().x, win.get_center().y, wz + 0.04), dark)
	Props.box(self, Vector3(win.size.x + 0.2, 0.05, 0.18), Vector3(win.get_center().x, win.position.y - 0.025, -d + 0.05), dark)
	# The door, on its hinge (it opens outward), a wreath on its inner side
	_door = Optimize.moving(Props.group(self, Vector3(door.position.x, 0, d + t / 2.0)))
	Props.box(_door, Vector3(0.8, 2.08, 0.06), Vector3(0.4, 1.04, 0), Props.mat(Color(0.36, 0.2, 0.1), 0.8))
	for py in [0.4, 1.04, 1.68]:
		Props.box(_door, Vector3(0.76, 0.08, 0.02), Vector3(0.4, py, -0.04), dark)
	Props.sphere(_door, 0.035, Vector3(0.7, 1.0, -0.06), Props.mat(Props.GOLD, 0.3, 0.8))
	Props.wreath(_door, Vector3(0.4, 1.5, -0.03), Vector3.FORWARD, 0.45)
	# (the door and the window can't be walked through: nothing is out there)
	Props.solid_box(self, Vector3(door.size.x, door.size.y, t), Vector3(door.get_center().x, door.get_center().y, d + t / 2.0))
	Props.solid_box(self, Vector3(win.size.x, win.size.y, t), Vector3(win.get_center().x, win.get_center().y, wz))
	# Snow all around outside (seen when the door opens)
	Props.box(self, Vector3(60, 0.1, 60), Vector3(0, -0.25, 0), Props.mat(Props.SNOW, 1.0))


## A solid piece of the house: seen, walked against, and hiding what is behind it.
func _solid(size: Vector3, pos: Vector3, material: Material) -> void:
	Props.box(self, size, pos, material)
	Props.solid_box(self, size, pos)
	Props.occluder(self, size - Vector3.ONE * 0.04, pos)


# --- The bed ------------------------------------------------------------------------

func _build_bed() -> void:
	var g := Props.group(self, BED)
	var frame := Props.mat(Color(0.3, 0.18, 0.1), 0.8)
	for x in [-0.45, 0.45]:
		for z in [-0.95, 0.95]:
			Props.cylinder(g, 0.04, 0.04, 0.3, Vector3(x, 0.15, z), frame, Vector3.ZERO, 8)
	Props.box(g, Vector3(1.0, 0.12, 2.0), Vector3(0, 0.33, 0), frame)
	Props.box(g, Vector3(0.92, 0.18, 1.9), Vector3(0, 0.48, 0), Props.mat(Color(0.86, 0.84, 0.78), 0.95))
	Props.box(g, Vector3(1.04, 0.95, 0.07), Vector3(0, 0.6, -1.02), frame)    # headboard
	Props.box(g, Vector3(1.04, 0.6, 0.07), Vector3(0, 0.42, 1.02), frame)     # footboard
	Props.sphere(g, 0.2, Vector3(0, 0.62, -0.72), Props.mat(Color(0.93, 0.92, 0.88), 1.0), Vector3(1.8, 0.45, 0.9))
	# The blanket, thrown back (the elf just got up)
	var plaid := Props.mat(Color(0.58, 0.1, 0.1), 0.95)
	Props.box(g, Vector3(0.98, 0.05, 1.05), Vector3(0, 0.595, 0.4), plaid)
	Props.box(g, Vector3(0.98, 0.1, 0.3), Vector3(0, 0.62, -0.2), plaid, Vector3(8, 0, 0))
	for z in [0.15, 0.55]:  # its green stripes
		Props.box(g, Vector3(1.0, 0.052, 0.06), Vector3(0, 0.597, z), Props.mat(Color(0.1, 0.35, 0.16), 0.95))
	# The elf's hat, hanging on the bedpost
	Props.cylinder(g, 0.0, 0.1, 0.3, Vector3(0.48, 0.84, 1.02), Props.mat(Color(0.1, 0.42, 0.18), 0.9), Vector3(0, 0, -20))
	Props.torus(g, 0.08, 0.12, Vector3(0.45, 0.72, 1.02), Props.mat(Color(0.9, 0.9, 0.86), 1.0), Vector3(0, 0, -20))
	Props.solid_box(g, Vector3(1.0, 0.6, 2.0), Vector3(0, 0.3, 0))


# --- Furniture ----------------------------------------------------------------------

func _build_furniture() -> void:
	var wood := Props.mat(Color(0.4, 0.24, 0.12), 0.8)
	var dark := Props.mat(Color(0.2, 0.12, 0.07), 0.85)
	# The nightstand: the alarm clock (it says 5:59) and a little lamp
	var ns := Vector3(-1.65, 0, -2.2)
	Props.box(self, Vector3(0.45, 0.5, 0.4), ns + Vector3(0, 0.25, 0), wood)
	Props.solid_box(self, Vector3(0.45, 0.5, 0.4), ns + Vector3(0, 0.25, 0))
	Props.box(self, Vector3(0.14, 0.09, 0.06), ns + Vector3(-0.08, 0.545, 0.05), Props.mat(Props.RED, 0.5))
	Props.text(self, "5:59", 24, Color(1.0, 0.2, 0.15), ns + Vector3(-0.08, 0.545, 0.081), 0.002)
	Props.cylinder(self, 0.06, 0.07, 0.04, ns + Vector3(0.1, 0.52, -0.05), dark)
	Props.cylinder(self, 0.012, 0.012, 0.22, ns + Vector3(0.1, 0.65, -0.05), dark)
	Props.cylinder(self, 0.07, 0.12, 0.13, ns + Vector3(0.1, 0.8, -0.05), Props.two_sided(Color(0.9, 0.8, 0.6), 0.9, 0.0))
	Props.sphere(self, 0.03, ns + Vector3(0.1, 0.77, -0.05), Props.glow(Color(1.0, 0.8, 0.5), 3.0))
	# The table under the window, with a mug, a letter... and a cube
	var tb := Vector3(WINDOW.x, 0, -1.95)
	Props.box(self, Vector3(1.0, 0.05, 0.6), tb + Vector3(0, 0.72, 0), wood)
	for x in [-0.44, 0.44]:
		for z in [-0.24, 0.24]:
			Props.box(self, Vector3(0.05, 0.7, 0.05), tb + Vector3(x, 0.35, z), wood)
	Props.solid_box(self, Vector3(1.0, 0.75, 0.6), tb + Vector3(0, 0.375, 0))
	Props.cylinder(self, 0.04, 0.035, 0.1, tb + Vector3(-0.3, 0.795, 0.05), Props.mat(Color(0.85, 0.85, 0.82), 0.4))
	Props.box(self, Vector3(0.21, 0.003, 0.28), tb + Vector3(0.05, 0.746, 0.08), Props.mat(Color(0.93, 0.88, 0.75), 0.9), Vector3(0, 12, 0))
	Props.text(self, "Report to the warehouse.\nDon't be late.\n- S.", 20, Color(0.35, 0.05, 0.05),
		tb + Vector3(0.05, 0.749, 0.08), 0.002, true, Vector3(-90, 12, 0))
	var cube := tb + Vector3(0.32, 0.78, -0.05)
	Props.box(self, Vector3(0.06, 0.06, 0.06), cube, Props.mat(Color(0.05, 0.05, 0.05), 0.5))
	Props.box(self, Vector3(0.05, 0.002, 0.05), cube + Vector3(0, 0.031, 0), Props.mat(Color(0.95, 0.95, 0.95), 0.4))
	Props.box(self, Vector3(0.05, 0.05, 0.002), cube + Vector3(0, 0, 0.031), Props.mat(Color(0.1, 0.65, 0.2), 0.4))
	Props.box(self, Vector3(0.002, 0.05, 0.05), cube + Vector3(0.031, 0, 0), Props.mat(Color(0.85, 0.1, 0.1), 0.4))
	# A chair
	var ch := tb + Vector3(0, 0, 0.65)
	Props.box(self, Vector3(0.42, 0.05, 0.42), ch + Vector3(0, 0.45, 0), wood)
	for x in [-0.18, 0.18]:
		for z in [-0.18, 0.18]:
			Props.box(self, Vector3(0.04, 0.45, 0.04), ch + Vector3(x, 0.225, z), wood)
	Props.box(self, Vector3(0.42, 0.45, 0.04), ch + Vector3(0, 0.7, 0.19), wood)
	Props.solid_box(self, Vector3(0.42, 0.9, 0.42), ch + Vector3(0, 0.45, 0))
	# The wardrobe
	var wd := Vector3(HALF.x - 0.28, 0, -1.6)
	Props.box(self, Vector3(0.55, 1.9, 1.0), wd + Vector3(0, 0.95, 0), dark)
	Props.box(self, Vector3(0.01, 1.8, 0.01), wd + Vector3(-0.28, 0.95, 0), Props.mat(Color(0.1, 0.06, 0.03), 0.9))
	for z in [-0.06, 0.06]:
		Props.sphere(self, 0.025, wd + Vector3(-0.29, 1.0, z), Props.mat(Props.GOLD, 0.3, 0.8))
	Props.solid_box(self, Vector3(0.55, 1.9, 1.0), wd + Vector3(0, 0.95, 0))
	# The iron stove, its fire glowing through its little window, and its pipe
	var st := Vector3(HALF.x - 0.3, 0, 0.4)
	var iron := Props.mat(Color(0.08, 0.08, 0.09), 0.6, 0.4)
	Props.box(self, Vector3(0.5, 0.6, 0.5), st + Vector3(0, 0.45, 0), iron)
	for x in [-0.2, 0.2]:
		for z in [-0.2, 0.2]:
			Props.box(self, Vector3(0.05, 0.15, 0.05), st + Vector3(x, 0.075, z), iron)
	Props.box(self, Vector3(0.02, 0.2, 0.3), st + Vector3(-0.255, 0.45, 0), Props.glow(Color(1.0, 0.45, 0.1), 3.0))
	Props.cylinder(self, 0.07, 0.07, HEIGHT - 0.75, st + Vector3(0, 0.75 + (HEIGHT - 0.75) / 2.0, 0), iron)
	Props.solid_box(self, Vector3(0.5, 0.75, 0.5), st + Vector3(0, 0.375, 0))
	# A round rug, and a calendar by the door (the 24th circled in red)
	var rug := Props.cylinder(self, 1.0, 1.0, 0.01, Vector3(-0.2, 0.005, 0.4), Props.mat(Color(0.45, 0.08, 0.08), 1.0), Vector3.ZERO, 32)
	rug.scale = Vector3(1.3, 1.0, 1.0)
	var cal := Vector3(-0.6, 1.5, HALF.y - 0.01)
	Props.box(self, Vector3(0.4, 0.5, 0.01), cal, Props.mat(Color(0.93, 0.9, 0.82), 0.9))
	var back := Vector3(0, 180, 0)  # (the texts face the room: toward -z)
	Props.text(self, "DECEMBER", 28, Color(0.2, 0.2, 0.2), cal + Vector3(0, 0.17, -0.007), 0.003, true, back)
	Props.text(self, "24", 120, Color(0.75, 0.05, 0.05), cal + Vector3(0, -0.04, -0.007), 0.003, true, back)


# --- Lights -------------------------------------------------------------------------

## The bedside lamp (warm, with shadows), the stove's fire, the pale light of the window.
func _build_lights() -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.78, 0.5)
	lamp.light_energy = 1.1
	lamp.omni_range = 6.0
	lamp.shadow_enabled = true
	lamp.position = Vector3(-1.55, 0.95, -2.25)
	add_child(lamp)
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.5, 0.2)
	fire.light_energy = 0.7
	fire.omni_range = 4.0
	fire.position = Vector3(HALF.x - 0.75, 0.5, 0.4)
	add_child(fire)
	var day := SpotLight3D.new()
	day.light_color = Color(0.75, 0.85, 1.0)
	day.light_energy = 0.8
	day.spot_range = 6.0
	day.spot_angle = 40.0
	var from := WINDOW + Vector3(0, 0.1, 0.2)
	day.transform = Transform3D(Basis.looking_at(Vector3(0.0, -0.5, 1.0)), from)
	add_child(day)
