class_name Benji
extends Node3D
## Benji Pell, a rookie investigator. He came to look into the warehouse one winter night
## and never left: he waits just inside its door, turning a little cube in his hands. He
## knows how to solve them: at the station, B calls him on the radio, and he talks the elf
## through the cube (cube_coach.gd, the radio panel in main.gd).
##
## The first day, nobody has come in for a long time: when the elf steps through the door,
## he jumps out, his revolver an inch from the elf's face... then apologizes. main.gd
## plays it (scare(), then settle()) and remembers it (GameState.met_benji). Until then,
## he is hidden.
##
## Built by warehouse.gd, in its space. Two models: calm (at his spot, he turns toward the
## elf) and armed (only for the scare).

const SPOT := Vector3(2.7, 0, 9.0)     ## where he waits: inside, right of the door
const FACING := Vector3(0.3, 0, 10.6)  ## he watches the doorway
## The doorway: the first day, the scare starts when the elf's feet are in here.
const DOOR_MIN := Vector2(-2.0, 8.6)
const DOOR_MAX := Vector2(2.0, 10.95)
const SCARE_DISTANCE := 0.8   ## m: how close he jumps out, in front of the elf's eyes
const TURN_SPEED := 2.5       ## rad/s: he turns toward the elf
const TALK_RANGE := 3.0

const LINES := [
	"Stuck on a cube? At the station, press B. I'll talk you through it on the radio, step by step.",
	"Sorry about the door. Nobody's come in for... I don't know how long. The clock over there says 11:59.",
	"Don't try to solve the whole thing at once. The bottom first, then the middle layer, then the top. Every time.",
	"I taught myself cubes, waiting here. Solve one, scramble it, solve it again. Nights are long.",
	"The moves have letters. R: turn the right side, front column up. U: the top, front row to the left. A ' means the other way.",
	"I came here to ask a few questions. That was a long time ago. The door's open, but I never leave.",
	"The big cubes are just 3x3s in disguise. Centers first, then pair the edges, then it's a 3x3. I'll tell you when.",
	"If one of Santa's letters ever mentions me... tell me. Please.",
]

var watch_target: Node3D  ## the elf's eyes (main.gd sets it)
## The first day, until the scare: hidden, watching the door (main.gd sets it).
var waiting := false

var _calm: Node3D
var _armed: Node3D
var _face_light: OmniLight3D
var _body: StaticBody3D
var _line := 0


func _ready() -> void:
	_calm = Optimize.moving(Props.group(self, SPOT + Vector3(0, Warehouse.FLOOR, 0)))
	_calm.rotation.y = _yaw_toward(FACING)
	build(_calm, Vector3.ZERO, false)
	_armed = Optimize.moving(Props.group(self, SPOT + Vector3(0, -20, 0)))
	build(_armed, Vector3.ZERO, true)
	Optimize.world(self)
	_armed.visible = false
	# A light under his face, for the scare
	_face_light = OmniLight3D.new()
	_face_light.light_color = Color(1.0, 0.55, 0.35)
	_face_light.light_energy = 3.0
	_face_light.omni_range = 1.6
	_face_light.position = Vector3(0, 1.2, 0.35)
	_armed.add_child(_face_light)
	_body = StaticBody3D.new()
	_body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.3
	cylinder.height = 1.8
	shape.shape = cylinder
	_body.add_child(shape)
	_body.position = SPOT + Vector3(0, 0.9, 0)
	add_child(_body)
	set_waiting(false)


## The first day: hidden until the elf comes through the door.
func set_waiting(value: bool) -> void:
	waiting = value
	_calm.visible = not value
	_body.collision_layer = 0 if value else Props.LAYER_NPC


## Is it time for the scare (the elf's feet in the doorway)?
func should_scare(feet: Vector3) -> bool:
	var at := to_local(feet)
	return waiting and at.x > DOOR_MIN.x and at.x < DOOR_MAX.x and at.z > DOOR_MIN.y and at.z < DOOR_MAX.y


## He jumps out right in front of the elf's eyes, aiming at them, lit from below.
func scare(eye: Camera3D) -> void:
	waiting = false
	var forward := -eye.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized() if forward.length() > 0.01 else Vector3.FORWARD
	var at := eye.global_position + forward * SCARE_DISTANCE
	_armed.global_position = Vector3(at.x, global_position.y + Warehouse.FLOOR, at.z)
	var to_eye := eye.global_position - _armed.global_position
	_armed.global_rotation = Vector3(0, atan2(to_eye.x, to_eye.z), 0)
	_armed.visible = true
	_calm.visible = false


## After the scare: he lowers the gun and goes back to his spot (while the screen is black).
func settle() -> void:
	_armed.visible = false
	set_waiting(false)
	if watch_target:
		_calm.rotation.y = _yaw_toward(to_local(watch_target.global_position))


## Looking at him: "talk to Benji" (see main.gd's _find_interaction()).
func is_aimed_at(player: Player) -> bool:
	if not _calm.visible:
		return false
	var head := _calm.global_position + Vector3(0, Characters.HEAD, 0)
	if player.camera.global_position.distance_to(head) > TALK_RANGE:
		return false
	return player.aims_at_point(head, 0.35, TALK_RANGE + 0.5)


## What he says (one line after the other).
func talk() -> String:
	var line: String = LINES[_line % LINES.size()]
	_line += 1
	return line


func _process(delta: float) -> void:
	if not _calm.visible or watch_target == null:
		return
	# He turns toward the elf when they are near (in the warehouse), else back to the door.
	var eye := to_local(watch_target.global_position)
	var target := _yaw_toward(FACING)
	if Vector2(eye.x - SPOT.x, eye.z - SPOT.z).length() < 7.0 and Warehouse.contains(watch_target.global_position):
		target = _yaw_toward(eye)
	var now := _calm.rotation.y
	var diff := wrapf(target - now, -PI, PI)
	if absf(diff) > 0.01:
		_calm.rotation.y = now + clampf(diff, -TURN_SPEED * delta, TURN_SPEED * delta)


## The turn (around y) that makes him face this point (in the warehouse's space).
static func _yaw_toward(point: Vector3) -> float:
	return atan2(point.x - SPOT.x, point.z - SPOT.z)


# --- His model ------------------------------------------------------------------------

## His model: an open brown jacket over a white shirt, his tie loosened and askew, messy
## brown hair, his eyebrows up. armed (the scare): sweat on his forehead, both arms out, he
## aims a revolver. Calm (at his spot): the revolver in a holster on his hip, a cube in
## both hands. Feet at the origin, facing +Z.
static func build(parent: Node3D, pos: Vector3, armed := true) -> Dictionary:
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
	var gun := Props.group(p["elbow_r"], Vector3(0, Characters.HAND, 0))
	Props.box(gun, Vector3(0.022, 0.06, 0.03), Vector3.ZERO, wood)  # the grip
	Props.cylinder(gun, 0.018, 0.018, 0.035, Vector3(0, -0.05, 0.03), metal, Vector3.ZERO, 10)  # the cylinder
	Props.cylinder(gun, 0.007, 0.007, 0.12, Vector3(0, -0.11, 0.04), metal, Vector3.ZERO, 8)  # the barrel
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
