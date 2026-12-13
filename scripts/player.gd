class_name Player
extends CharacterBody3D
## The elf, in first person: walk, run, jump, look around, zoom (hold C).
## QWERTY layout: W A S D to walk (or the arrow keys).

const WALK_SPEED := 3.5
const SPRINT_SPEED := 6.5
const JUMP_VELOCITY := 4.2
const ACCELERATION := 10.0
const EYE_HEIGHT := 1.55
const ZOOM := 0.6        ## Holding C narrows the field of view to this part of it
const ZOOM_TIME := 0.15  ## s to zoom in (or back out)

## When false, the player cannot move (pause menu, solving the cube...).
var controls_enabled := true
## The field of view is multiplied by this (a cutscene narrows it: collapse.gd).
var fov_scale := 1.0
var head: Node3D
var camera: Camera3D

var _pitch := 0.0
var _zoom := 0.0  ## 0 -> 1 while C is held
var _bob := 0.0
var _step_distance := 0.0
var _was_on_floor := true
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)


func _ready() -> void:
	ensure_input_actions()
	collision_layer = 4
	collision_mask = Props.LAYER_WORLD | Props.LAYER_NPC  # walls... and the elves

	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.75
	shape.shape = capsule
	shape.position.y = 0.875
	add_child(shape)

	head = Node3D.new()
	head.position.y = EYE_HEIGHT
	add_child(head)
	camera = Camera3D.new()
	camera.fov = Settings.fov
	camera.near = 0.05
	head.add_child(camera)


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		# screen_relative: the mouse moves at the same speed windowed and fullscreen
		# (slower while zoomed in, so that the aim stays steady)
		var sens := 0.0025 * Settings.mouse_sensitivity * camera.fov / Settings.fov
		rotate_y(-motion.screen_relative.x * sens)
		_pitch = clampf(_pitch - motion.screen_relative.y * sens, deg_to_rad(-85), deg_to_rad(85))
		head.rotation.x = _pitch


## C held: the view zooms in a little (smoothly), and back out when C is released. The
## field of view follows the settings (the pause menu can change it).
func _process(delta: float) -> void:
	var zooming := controls_enabled and Input.is_action_pressed("zoom")
	_zoom = move_toward(_zoom, 1.0 if zooming else 0.0, delta / ZOOM_TIME)
	camera.fov = Settings.fov * lerpf(1.0, ZOOM, smoothstep(0.0, 1.0, _zoom)) * fov_scale


## Turns the elf's body (yaw) and head (pitch), in radians: a cutscene looks around with
## it, and the mouse goes on from there afterwards.
func set_view(yaw: float, pitch: float) -> void:
	rotation.y = yaw
	_pitch = clampf(pitch, deg_to_rad(-85), deg_to_rad(85))
	head.rotation.x = _pitch


## The yaw and the pitch that look from the elf's eyes at a point.
func view_toward(point: Vector3) -> Vector2:
	var d := point - head.global_position
	return Vector2(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))


func get_pitch() -> float:
	return _pitch


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta

	var input := Vector2.ZERO
	var speed := WALK_SPEED
	if controls_enabled:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if Input.is_action_pressed("sprint"):
			speed = SPRINT_SPEED
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = JUMP_VELOCITY

	var direction := (transform.basis * Vector3(input.x, 0, input.y)).normalized()
	var weight := clampf(ACCELERATION * delta, 0.0, 1.0)
	velocity.x = lerpf(velocity.x, direction.x * speed, weight)
	velocity.z = lerpf(velocity.z, direction.z * speed, weight)
	move_and_slide()

	# The head bobs a little while walking
	var ground_speed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and ground_speed > 0.3:
		_bob += delta * ground_speed * 2.4
	var amount := clampf(ground_speed / WALK_SPEED, 0.0, 1.5) if is_on_floor() else 0.0
	camera.position = Vector3(cos(_bob * 0.5) * 0.025, absf(sin(_bob)) * 0.045, 0) * amount

	# Footsteps: concrete in the warehouse, snow outside
	if is_on_floor():
		_step_distance += ground_speed * delta
		var stride := 2.0 if ground_speed > WALK_SPEED + 0.5 else 1.6
		if _step_distance > stride or not _was_on_floor:
			_step_distance = 0.0
			_footstep(-14.0 if _was_on_floor else -8.0)
	_was_on_floor = is_on_floor()


func is_inside() -> bool:
	return Warehouse.contains(position)


func _footstep(volume_db: float) -> void:
	var hard := is_inside() or ModelRoom.contains(position) or House.contains(position)
	Sound.play_random("step_concrete" if hard else "step_snow", 3, volume_db)


## The name of a key, to show it (QWERTY layout).
static func key_label(key: Key) -> String:
	return OS.get_keycode_string(key)


## Creates the movement actions if they do not exist yet.
## Each key works by its letter (W, A, S, D) AND by its place on a QWERTY keyboard:
## WASD works whatever the computer's keyboard layout is.
static func ensure_input_actions() -> void:
	var actions := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"sprint": [KEY_SHIFT],
		"jump": [KEY_SPACE],
		"interact": [KEY_E],
		"zoom": [KEY_C],
	}
	for action in actions:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key in actions[action]:
			var by_place := InputEventKey.new()
			by_place.physical_keycode = key
			InputMap.action_add_event(action, by_place)
			var by_letter := InputEventKey.new()
			by_letter.keycode = key
			InputMap.action_add_event(action, by_letter)


# --- What the elf is looking at -------------------------------------------------

## Does the elf's gaze pass within `radius` of this point (no further than max_dist)?
## Used to show "E: ..." only when the player really looks at the object.
func aims_at_point(point: Vector3, radius: float, max_dist: float) -> bool:
	var eye := camera.global_position
	var forward := -camera.global_transform.basis.z
	var to_point := point - eye
	var along := to_point.dot(forward)
	if along <= 0.0 or to_point.length() > max_dist:
		return false
	return (to_point - forward * along).length() < radius


## Does the elf's gaze land on this flat rectangle (a mat)?
## center = middle of its top, half = half width (x) and half depth (z),
## rot_y_deg = rotation of the rectangle, max_dist = maximum distance from the eyes.
func aims_at_ground_rect(center: Vector3, half: Vector2, rot_y_deg: float, max_dist: float) -> bool:
	var eye := camera.global_position
	var forward := -camera.global_transform.basis.z
	if forward.y > -0.05:
		return false  # the elf must look down
	var t := (center.y - eye.y) / forward.y
	if t <= 0.0 or t > max_dist:
		return false
	var local := (eye + forward * t - center).rotated(Vector3.UP, -deg_to_rad(rot_y_deg))
	return absf(local.x) <= half.x and absf(local.z) <= half.y
