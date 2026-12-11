class_name Benji
extends Node3D
## Benji Pell, the rookie of the last night (last_night.gd). Ambrose never finished
## writing his name in the Christmas Note ("Benji Pe..."), so he is the only one of them
## who walked out of that night. He never left the warehouse, though: he waits just inside
## its door, turning a little cube in his hands. He knows how to solve them (Wren taught
## him): at the station, B calls him on the radio, and he talks the elf through the cube
## (cube_coach.gd, the radio panel in main.gd).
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
	"Wren taught me cubes. That night, while we waited. She'd solve one, scramble it, solve it again.",
	"The moves have letters. R: turn the right side, front column up. U: the top, front row to the left. A ' means the other way.",
	"There's a green notebook over in the corner. My name's in it. Half of it, anyway. Don't read it out loud.",
	"The others are still standing there. I walked out. I keep wondering why I could.",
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
	LastNightCast.benji(_calm, Vector3.ZERO, false)
	_armed = Optimize.moving(Props.group(self, SPOT + Vector3(0, -20, 0)))
	LastNightCast.benji(_armed, Vector3.ZERO, true)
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
