class_name Detective
extends Node3D
## Detective Hollis (Characters.detective()), sent by Santa the morning an elf collapsed by
## the fire (collapse.gd). They stand over the body all day, the flashlight on it, the
## notebook in the other hand, and look up at the elf when they come near. E: talk (one
## line after the other, main.gd).
##
## At the end of that day, they walk over to the elf (walk(), main.gd's summons): "I need
## you tonight." Then back to the body (go_home()).
##
## The night before day 3 (night = true), they wait behind the warehouse instead, in the
## dark, their flashlight on the snow (main.gd: the night's conversation).
##
## In the warehouse's space. The model is merged into a few meshes, but its legs, arms
## and head on their own (Optimize.moving()), so that it can walk.

signal arrived  ## at the end of a walk()

const SPOT := Vector3(-5.5, 0, 7.5)
const BODY := Vector3(-4.7, 0.2, 7.9)  ## where they look and shine the light, when nobody is near
## The night: behind the warehouse, near its back right corner, facing the way the elf
## will come round it (along the right wall, x 26 to 29)
const NIGHT_SPOT := Vector3(21.0, 0, -13.2)
const NIGHT_FACE := Vector3(27.5, 1.5, -12.8)
## The way from the body to the open floor in front of the station: round the dead elf's
## feet, then the elves' crossing by the fire (ElfCrew.NODES[0])
const OUT_PATH := [Vector3(-4.3, 0, 6.2), Vector3(-3.6, 0, 5.0)]
const LOOK_RANGE := 6.0   ## m: closer than this (in the warehouse, or at night), they look at the elf
const NIGHT_LOOK := 12.0  ## (at night, from further: they are waiting for them)
const TALK_RANGE := 2.8
const HEAD_TURN := 0.6    ## rad: as far as the head turns, either way
const EYES := 1.62        ## the eyes' height
const SPEED := 1.25       ## m/s, walking
const STRIDE := 0.7       ## m: one step

const LINES := [
	"I'm Hollis. Santa sent me. Don't touch anything near the body.",
	"No wound. No blood. No struggle. His heart just... stopped. Elves don't have heart attacks. Do they?",
	"The others never looked up. One of them falls dead by the fire, and they keep hammering. Doesn't that bother you?",
	"You were the first one through that door this morning. I'll want to hear about it. Everything.",
	"Santa sounded scared on the phone. In my line of work, that's never good news.",
	"Go back to your cubes. Keep your eyes open. I'll find you when I need you.",
]

var night := false        ## set before it is added: behind the warehouse, at night
var watch_target: Node3D  ## the elf's eyes (main.gd sets it)

var _g: Node3D            ## the whole detective: it walks and turns
var _body: Node3D         ## (bobs as they walk)
var _head: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_l_rest := 0.0
var _home := SPOT
var _home_face := BODY
var _face := BODY         ## what they turn to when they stand
var _path: Array[Vector3] = []
var _phase := 0.0
var _moving := 0.0
var _line := 0
var _steps: AudioStreamPlayer3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	if night:
		_home = NIGHT_SPOT
		_home_face = NIGHT_FACE
	_face = _home_face
	_g = Optimize.moving(Props.group(self, _home + Vector3(0, Warehouse.FLOOR, 0)))
	_g.rotation.y = _yaw_to(_face)
	var parts := Characters.detective(_g, Vector3.ZERO)
	_body = Optimize.moving(parts["node"])  # (the torso bobs with the head and arms)
	_head = Optimize.moving(parts["head"])
	_leg_l = Optimize.moving(parts["leg_l"])
	_leg_r = Optimize.moving(parts["leg_r"])
	_arm_l = Optimize.moving(parts["arm_l"])
	_arm_l_rest = _arm_l.rotation.x
	# The flashlight down at the body (the model room shows it held higher); at night,
	# further ahead, on the snow
	var arm_r: Node3D = Optimize.moving(parts["arm_r"])
	arm_r.rotation_degrees.x = -55.0 if night else -28.0
	var beam := SpotLight3D.new()
	beam.light_color = Color(1.0, 0.95, 0.82)
	beam.light_energy = 3.5 if night else 2.5
	beam.spot_range = 8.0 if night else 5.0
	beam.spot_angle = 22.0
	beam.shadow_enabled = false
	(parts["lamp"] as Node3D).add_child(beam)
	if night:
		# The light the snow sends back up, from the flashlight's pool in front of them: their
		# face, in the dark, lit from below
		var bounce := OmniLight3D.new()
		bounce.light_color = Color(1.0, 0.93, 0.8)
		bounce.light_energy = 0.7
		bounce.omni_range = 3.2
		bounce.shadow_enabled = false
		bounce.position = Vector3(0, 0.25, 1.4)
		_g.add_child(bounce)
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
	solid.position = Vector3(0, 0.9, 0)
	_g.add_child(solid)
	_steps = AudioStreamPlayer3D.new()
	_steps.bus = "SFX"
	_steps.volume_db = -12.0
	_steps.unit_size = 3.0
	_steps.max_distance = 25.0
	_steps.position = Vector3(0, 0.1, 0)
	_g.add_child(_steps)


## Looking at them, close enough: "talk to the detective" (main.gd).
func is_aimed_at(player: Player) -> bool:
	var head := head_point()
	if player.camera.global_position.distance_to(head) > TALK_RANGE:
		return false
	return player.aims_at_point(head, 0.35, TALK_RANGE + 0.5)


func head_point() -> Vector3:
	return _g.to_global(Vector3(0, EYES, 0))


## Where they stand (their feet).
func feet() -> Vector3:
	return _g.global_position


## What they say (one line after the other).
func talk() -> String:
	var line: String = LINES[_line % LINES.size()]
	_line += 1
	return line


## They turn to this point (the elf, as they talk to them).
func face(point: Vector3) -> void:
	_face = point


## Walks along these points (on the floor), then turns to `then_face`: arrived.
func walk(points: Array[Vector3], then_face: Vector3) -> void:
	_path = points.duplicate()
	_face = then_face


func is_walking() -> bool:
	return not _path.is_empty()


## Back to the body, the way they came (from the open floor: OUT_PATH backwards).
func go_home() -> void:
	var back: Array[Vector3] = []
	for i in range(OUT_PATH.size() - 1, -1, -1):
		back.append(OUT_PATH[i])
	back.append(_home)
	walk(back, _home_face)


## Back at the body at once (a skipped summons).
func put_home() -> void:
	_path.clear()
	_moving = 0.0
	_face = _home_face
	_g.position = _home + Vector3(0, Warehouse.FLOOR, 0)
	_g.rotation.y = _yaw_to(_face)


## Their head turns toward the elf when they come near, else back to what they face; they
## walk where they are told.
func _process(delta: float) -> void:
	var walked := _walk(delta)
	_moving = move_toward(_moving, 1.0 if walked > 0.0 else 0.0, delta * 5.0)
	if walked > 0.0:
		var before := _phase
		_phase += walked / STRIDE * PI
		if floori(before / PI) != floori(_phase / PI):
			var ground := "step_concrete" if Warehouse.contains(_g.global_position) else "step_snow"
			_steps.stream = Sound.get_stream("%s_%d" % [ground, _rng.randi() % 3 + 1])
			_steps.pitch_scale = _rng.randf_range(0.85, 0.95)
			if _steps.stream:
				_steps.play()
	elif _path.is_empty():
		_g.rotation.y = rotate_toward(_g.rotation.y, _yaw_to(_face), 3.0 * delta)
	# Legs, the free arm, a little bob
	var swing := sin(_phase) * _moving
	_leg_l.rotation.x = swing * 0.42
	_leg_r.rotation.x = -swing * 0.42
	_arm_l.rotation.x = _arm_l_rest + swing * 0.2
	_body.position.y = absf(cos(_phase)) * 0.025 * _moving
	# The head
	var target := _face
	if not _path.is_empty():
		target = _g.to_global(Vector3(0, EYES - 0.3, 3.0))  # (the way ahead)
	if watch_target and watch_target.is_inside_tree():
		var eye := watch_target.global_position
		if eye.distance_to(head_point()) < (NIGHT_LOOK if night else LOOK_RANGE) \
				and (night or Warehouse.contains(eye)):
			target = eye
	var dir := _g.to_local(target) - Vector3(0, EYES, 0)
	var yaw := clampf(atan2(dir.x, dir.z), -HEAD_TURN, HEAD_TURN)
	var pitch := clampf(atan2(-dir.y, Vector2(dir.x, dir.z).length()), -0.3, 0.6)
	var want := Basis.from_euler(Vector3(pitch, yaw, 0))
	_head.basis = _head.basis.slerp(want, clampf(delta * 3.0, 0.0, 1.0))


## A step along the path. Returns the distance walked.
func _walk(delta: float) -> float:
	if _path.is_empty():
		return 0.0
	var to := _path[0] - _g.position
	to.y = 0.0
	var d := to.length()
	if d < 0.03:
		_path.pop_front()
		if _path.is_empty():
			arrived.emit()
		return 0.0
	var yaw := atan2(to.x, to.z)
	_g.rotation.y = rotate_toward(_g.rotation.y, yaw, 4.0 * delta)
	var off := absf(wrapf(yaw - _g.rotation.y, -PI, PI))
	var speed := SPEED * clampf((1.3 - off) / 0.9, 0.0, 1.0)
	if _path.size() == 1:
		speed = minf(speed, maxf(d * 1.6, 0.3))  # (it slows down as it gets there)
	var step := minf(speed * delta, d)
	_g.position += to / d * step
	return step


func _yaw_to(point: Vector3) -> float:
	return atan2(point.x - _g.position.x, point.z - _g.position.z)
