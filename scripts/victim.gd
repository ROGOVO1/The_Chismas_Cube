class_name Victim
extends Node3D
## The second morning, an elf warms its hands at the fire in the drum, near the door. As
## the elf comes in (collapse.gd plays it), it turns around and stares... then clutches
## its chest, staggers toward the door with a hand out, and collapses on its side, its face
## toward the door. Its heart stopped. It lies there for the rest of the day, the detective
## Santa sent standing over it (detective.gd).
##
## In the warehouse's space. pose(t) puts it as it is t seconds into the cutscene (0: it
## still warms its hands); everything comes from t, so the pause and a skipped cutscene
## need nothing more. lie() puts it down at once.

const SPOT := Vector3(-4.75, 0, 7.3)  ## where it stands, by the fire
const DOOR := Vector3(-0.5, 0, 9.9)   ## it turns toward the doorway, and falls that way
const TUNIC := Color(0.45, 0.1, 0.1)
const HAT := Color(0.6, 0.1, 0.1)
const LURCH := 0.35   ## m it staggers toward the door
const ROLL := 1.45    ## rad: on its side
const RAISE := 0.16   ## m: lying, its feet are this high (its side rests on the floor)
const FALL_START := 3.2
const FALL_END := 3.75
const STILL := 4.6    ## from then on, it does not move anymore

var _root: Node3D     ## at its spot, turned toward the fire, then the door
var _model: Node3D    ## its feet: it leans, sways and falls around them
var _body: Node3D
var _head: Node3D
var _arm_a: Node3D    ## on its -X side: the hand goes to its chest
var _arm_b: Node3D    ## on its +X side: the hand reaches out
var _leg_a: Node3D
var _leg_b: Node3D
var _standing: CollisionShape3D
var _lying: CollisionShape3D
var _waiting := true  ## at the fire, before the cutscene
var _time := 0.0


func _ready() -> void:
	_root = Props.group(self, SPOT + Vector3(0, Warehouse.FLOOR, 0))
	var parts := Props.elf(_root, Vector3.ZERO, TUNIC, HAT, Props.GIFT_COLORS[0])
	_model = parts["node"]
	_body = parts["body"]
	_head = parts["head"]
	_arm_a = parts["arm_l"]
	_arm_b = parts["arm_r"]
	_leg_a = parts["leg_l"]
	_leg_b = parts["leg_r"]
	# The player bumps into it: standing, then lying (along its -X side, after the fall)
	var solid := StaticBody3D.new()
	solid.collision_layer = Props.LAYER_NPC
	solid.collision_mask = 0
	_standing = CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.25
	cylinder.height = 1.2
	_standing.shape = cylinder
	_standing.position = Vector3(0, 0.6, 0)
	solid.add_child(_standing)
	_lying = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.2, 0.34, 0.5)
	_lying.shape = box
	_lying.position = Vector3(-0.5, 0.17, 0)
	_lying.disabled = true
	solid.add_child(_lying)
	_root.add_child(solid)
	pose(0.0)


## The cutscene begins: from now on, collapse.gd poses it.
func start() -> void:
	_waiting = false


## Lying on the floor, at once (the cutscene skipped, or the day started again after it).
func lie() -> void:
	_waiting = false
	pose(STILL)


func is_lying() -> bool:
	return _lying != null and not _lying.disabled


## The middle of its head (where the camera looks).
func head_point() -> Vector3:
	return _head.to_global(Vector3(0, 0.13, 0))


## The middle of its body.
func body_point() -> Vector3:
	return _model.to_global(Vector3(0, 0.6, 0))


func _process(delta: float) -> void:
	if _waiting:
		_time += delta
		pose(0.0)  # (its hands sway a little at the fire)


## Its pose, t seconds into the cutscene.
##   0.3 - 1.1  it turns around, toward the door, and lowers its hands
##   1.1 - 1.6  it stares
##   1.6 - 2.0  a shudder: one hand to its chest, the other one reaching out
##   2.0 - 3.2  it staggers toward the door, swaying
##   3.2 - 3.75 it falls on its side (faster and faster)
##   3.95, 4.35 two twitches... then nothing
func pose(t: float) -> void:
	var yaw_door := _yaw_to(DOOR)
	_root.rotation.y = lerp_angle(_yaw_to(Warehouse.BURN_BARREL), yaw_door, smoothstep(0.3, 1.1, t))
	var lurch := LURCH * 0.5 * (smoothstep(2.1, 2.55, t) + smoothstep(2.65, 3.15, t))
	_root.position = SPOT + Vector3(0, Warehouse.FLOOR, 0) + Vector3(sin(yaw_door), 0, cos(yaw_door)) * lurch
	var warm := 1.0 - smoothstep(0.3, 1.0, t)
	var clutch := smoothstep(1.6, 1.85, t)
	var stagger := smoothstep(2.0, 2.2, t) * (1.0 - smoothstep(3.1, 3.3, t))
	var fall := clampf((t - FALL_START) / (FALL_END - FALL_START), 0.0, 1.0)
	fall *= fall
	var limp := smoothstep(FALL_START, FALL_END + 0.2, t)
	var twitch := _pulse(t, 3.95) + _pulse(t, 4.35) * 0.7
	var step := sin((t - 2.0) * 7.5)
	# The whole elf leans, sways, falls
	_model.rotation = Vector3(0.14 * clutch * (1.0 - fall), 0, 0.13 * step * stagger + ROLL * fall)
	_model.position.y = RAISE * fall
	_body.rotation.y = (smoothstep(1.55, 1.65, t) - smoothstep(1.9, 2.3, t)) * 0.04 * sin(t * 60.0)  # (the shudder)
	# The arms: at the fire, then down, then one to the chest and one out... then limp
	var sway := sin(_time * 1.3) * 0.05 * warm
	var a := Vector3(-1.0 + sway, 0, 0.25).lerp(Vector3(-0.15, 0, 0), 1.0 - warm).lerp(Vector3(-0.95, 0, 0.6), clutch)
	var b := Vector3(-1.0 - sway, 0, -0.25).lerp(Vector3(-0.15, 0, 0), 1.0 - warm).lerp(Vector3(-1.25, 0, 0.35), clutch)
	b = b.lerp(Vector3(-0.4, 0, -1.2), limp)
	_arm_a.rotation = a
	_arm_b.rotation = b + Vector3(0.35 * twitch, 0, 0)
	# The legs: steps as it staggers, then bent a little as it lies
	_leg_a.rotation = Vector3(0.35 * step * stagger - 0.5 * limp, 0, 0)
	_leg_b.rotation = Vector3(-0.35 * step * stagger - 0.25 * limp - 0.25 * twitch, 0, 0)
	# The head: a tilt as it stares, down as it clutches, then on the floor
	var stare := smoothstep(0.9, 1.3, t) * (1.0 - clutch)
	_head.rotation = Vector3(0.35 * clutch * (1.0 - limp) + 0.1 * limp, 0, 0.15 * stare + 0.5 * limp)
	var down := t >= FALL_END
	_standing.disabled = down
	_lying.disabled = not down


## The turn (around y) that faces this point, from its spot.
static func _yaw_to(point: Vector3) -> float:
	return atan2(point.x - SPOT.x, point.z - SPOT.z)


## A quick jerk around the time `at` (0 -> 1 -> 0 in about 0.2 s).
static func _pulse(t: float, at: float) -> float:
	var x := (t - at) / 0.06
	return exp(-x * x)
