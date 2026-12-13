class_name Detective
extends Node3D
## Detective Hollis (Characters.detective()), sent by Santa the morning an elf collapsed by
## the fire (collapse.gd). They stand over the body all day, the flashlight on it, the
## notebook in the other hand, and look up at the elf when they come near. E: talk (one
## line after the other, main.gd).
##
## In the warehouse's space: behind the body (seen from the door), facing it.

const SPOT := Vector3(-5.5, 0, 7.5)
const BODY := Vector3(-4.7, 0.2, 7.9)  ## where they look and shine the light, when nobody is near
const LOOK_RANGE := 6.0   ## m: closer than this (in the warehouse), they look at the elf
const TALK_RANGE := 2.8
const HEAD_TURN := 0.6    ## rad: as far as the head turns, either way
const EYES := 1.62        ## the eyes' height

const LINES := [
	"I'm Hollis. Santa sent me. Don't touch anything near the body.",
	"No wound. No blood. No struggle. His heart just... stopped. Elves don't have heart attacks. Do they?",
	"The others never looked up. One of them falls dead by the fire, and they keep hammering. Doesn't that bother you?",
	"You were the first one through that door this morning. I'll want to hear about it. Everything.",
	"Santa sounded scared on the phone. In my line of work, that's never good news.",
	"Go back to your cubes. Keep your eyes open. I'll find you when I need you.",
]

var watch_target: Node3D  ## the elf's eyes (main.gd sets it)

var _g: Node3D
var _head: Node3D
var _line := 0


func _ready() -> void:
	_g = Props.group(self, SPOT + Vector3(0, Warehouse.FLOOR, 0))
	_g.rotation.y = atan2(BODY.x - SPOT.x, BODY.z - SPOT.z)
	var parts := Characters.detective(_g, Vector3.ZERO)
	_head = Optimize.moving(parts["head"])
	# The flashlight down at the body (the model room shows it held higher)
	(parts["arm_r"] as Node3D).rotation_degrees.x = -28.0
	var beam := SpotLight3D.new()
	beam.light_color = Color(1.0, 0.95, 0.82)
	beam.light_energy = 2.5
	beam.spot_range = 5.0
	beam.spot_angle = 22.0
	beam.shadow_enabled = false
	(parts["lamp"] as Node3D).add_child(beam)
	Optimize.world(self)
	_head.rotation.x = 0.45  # (looking down at the body)
	# The player bumps into them
	var solid := StaticBody3D.new()
	solid.collision_layer = Props.LAYER_NPC
	solid.collision_mask = 0
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.3
	cylinder.height = 1.8
	shape.shape = cylinder
	solid.add_child(shape)
	solid.position = SPOT + Vector3(0, 0.9, 0)
	add_child(solid)


## Looking at them, close enough: "talk to the detective" (main.gd).
func is_aimed_at(player: Player) -> bool:
	var head := head_point()
	if player.camera.global_position.distance_to(head) > TALK_RANGE:
		return false
	return player.aims_at_point(head, 0.35, TALK_RANGE + 0.5)


func head_point() -> Vector3:
	return _g.to_global(Vector3(0, EYES, 0))


## What they say (one line after the other).
func talk() -> String:
	var line: String = LINES[_line % LINES.size()]
	_line += 1
	return line


## Their head turns toward the elf when they come near (in the warehouse), else back down
## to the body.
func _process(delta: float) -> void:
	var target := BODY
	if watch_target and watch_target.is_inside_tree():
		var eye := watch_target.global_position
		if eye.distance_to(head_point()) < LOOK_RANGE and Warehouse.contains(eye):
			target = eye
	var dir := _g.to_local(target) - Vector3(0, EYES, 0)
	var yaw := clampf(atan2(dir.x, dir.z), -HEAD_TURN, HEAD_TURN)
	var pitch := clampf(atan2(-dir.y, Vector2(dir.x, dir.z).length()), -0.3, 0.6)
	var want := Basis.from_euler(Vector3(pitch, yaw, 0))
	_head.basis = _head.basis.slerp(want, clampf(delta * 3.0, 0.0, 1.0))
