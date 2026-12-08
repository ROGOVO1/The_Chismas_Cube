class_name Player
extends CharacterBody3D
## Le lutin, en vue à la première personne : marcher, courir, sauter, regarder autour.
## Disposition QWERTY : W A S D pour marcher (ou les flèches).

const WALK_SPEED := 3.5
const SPRINT_SPEED := 6.5
const JUMP_VELOCITY := 4.2
const ACCELERATION := 10.0
const EYE_HEIGHT := 1.55

## Quand c'est faux, le joueur ne bouge plus (menu pause, résolution du cube...).
var controls_enabled := true
var head: Node3D
var camera: Camera3D

var _pitch := 0.0
var _bob := 0.0
var _step_distance := 0.0
var _was_on_floor := true
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)


func _ready() -> void:
	ensure_input_actions()
	collision_layer = 4
	collision_mask = Props.LAYER_WORLD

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
	camera.fov = 75.0
	camera.near = 0.05
	head.add_child(camera)


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		# screen_relative : la souris va à la même vitesse en fenêtre et en plein écran
		var sens := 0.0025 * Settings.mouse_sensitivity
		rotate_y(-motion.screen_relative.x * sens)
		_pitch = clampf(_pitch - motion.screen_relative.y * sens, deg_to_rad(-85), deg_to_rad(85))
		head.rotation.x = _pitch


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

	# Petit balancement de la tête quand on marche
	var ground_speed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and ground_speed > 0.3:
		_bob += delta * ground_speed * 2.4
	var amount := clampf(ground_speed / WALK_SPEED, 0.0, 1.5) if is_on_floor() else 0.0
	camera.position = Vector3(cos(_bob * 0.5) * 0.025, absf(sin(_bob)) * 0.045, 0) * amount

	# Bruits de pas : bois dans l'atelier, neige dehors
	if is_on_floor():
		_step_distance += ground_speed * delta
		var stride := 2.0 if ground_speed > WALK_SPEED + 0.5 else 1.6
		if _step_distance > stride or not _was_on_floor:
			_step_distance = 0.0
			_footstep(-14.0 if _was_on_floor else -8.0)
	_was_on_floor = is_on_floor()


func is_inside() -> bool:
	return absf(position.x) < Workshop.WIDTH / 2.0 and absf(position.z) < Workshop.DEPTH / 2.0


func _footstep(volume_db: float) -> void:
	Sound.play_random("step_wood" if is_inside() else "step_snow", 3, volume_db)


## Nom de la touche à afficher (disposition QWERTY).
static func key_label(key: Key) -> String:
	return OS.get_keycode_string(key)


## Crée les actions de déplacement si elles n'existent pas encore.
## Chaque touche marche par sa lettre (W, A, S, D) ET par sa place sur un clavier
## QWERTY : WASD fonctionne quel que soit le réglage du clavier de l'ordinateur.
static func ensure_input_actions() -> void:
	var actions := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"sprint": [KEY_SHIFT],
		"jump": [KEY_SPACE],
		"interact": [KEY_E],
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


# --- Ce que le lutin vise --------------------------------------------------------

## Le regard du lutin passe-t-il à moins de radius de ce point (à moins de max_dist) ?
## Sert à n'afficher « E : ... » que quand on regarde vraiment l'objet.
func aims_at_point(point: Vector3, radius: float, max_dist: float) -> bool:
	var eye := camera.global_position
	var forward := -camera.global_transform.basis.z
	var to_point := point - eye
	var along := to_point.dot(forward)
	if along <= 0.0 or to_point.length() > max_dist:
		return false
	return (to_point - forward * along).length() < radius


## Le regard du lutin tombe-t-il sur ce rectangle posé à plat (un tapis) ?
## center = milieu du dessus, half = demi-largeur (x) et demi-profondeur (z),
## rot_y_deg = rotation du rectangle, max_dist = distance maximale des yeux.
func aims_at_ground_rect(center: Vector3, half: Vector2, rot_y_deg: float, max_dist: float) -> bool:
	var eye := camera.global_position
	var forward := -camera.global_transform.basis.z
	if forward.y > -0.05:
		return false  # il faut regarder vers le bas
	var t := (center.y - eye.y) / forward.y
	if t <= 0.0 or t > max_dist:
		return false
	var local := (eye + forward * t - center).rotated(Vector3.UP, -deg_to_rad(rot_y_deg))
	return absf(local.x) <= half.x and absf(local.z) <= half.y
