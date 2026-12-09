class_name Elf
extends AnimatableBody3D
## One elf of the crew (elf_crew.gd gives it its jobs and its paths). It walks along
## the aisles, hammers at a workbench, stands by a bunk bed, warms its hands at the
## fire, carries presents to the racks... and when the player comes close, it stops
## whatever it is doing and stares. The later the night, the longer it stares.
##
## Its whole mind: three states.
##   WALK:  follows its path, waiting a moment if another elf is in the way
##   DO:    does the job of its place until its timer runs out, then asks for another
##   STARE: stands still and looks at the player, then goes back to what it was doing

enum State { WALK, DO, STARE }

const SPEED := 1.25     ## m/s
const TURN := 5.0       ## rad/s
const RADIUS := 0.25
const ACT_TIME := 1.4   ## the time it takes to pick up (or put away) a present
const HEAD_Y := 1.08    ## the height of its eyes (for a size of 1)

var crew: ElfCrew
var tunic := Color(0.12, 0.32, 0.16)
var hat := Color(0.1, 0.42, 0.18)
var height_scale := 1.0
var seed_value := 0
var spot := -1          ## the place it is at (or walking to)
var carrying := false   ## a present in its hands

var _parts: Dictionary
var _state := State.DO
var _before := State.DO       ## what it was doing before it started staring
var _path: Array[Vector3] = []
var _face := Vector3.ZERO     ## the point it faces at its place
var _timer := 0.0             ## how long it keeps doing its job
var _stare := 0.0             ## how long it keeps staring
var _cooldown := 0.0          ## no staring again before this
var _wait := 0.0              ## stuck behind another elf for that long
var _phase := 0.0             ## the walking cycle
var _work := 0.0              ## the hammer cycle (0 -> 1)
var _moving := 0.0            ## 0 -> 1: blends the walk in and out
var _time := 0.0
var _rng := RandomNumberGenerator.new()
var _steps: AudioStreamPlayer3D
var _tap: AudioStreamPlayer3D
var _voice: AudioStreamPlayer3D
var _eyes: StandardMaterial3D


func _ready() -> void:
	_rng.seed = seed_value
	# The player bumps into it; the cameras and the elves ignore it
	collision_layer = Props.LAYER_NPC
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = RADIUS
	capsule.height = 1.3 * height_scale
	shape.shape = capsule
	shape.position = Vector3(0, 0.65 * height_scale, 0)
	add_child(shape)
	var present: Color = Props.GIFT_COLORS[_rng.randi() % Props.GIFT_COLORS.size()]
	_parts = Props.elf(self, Vector3.ZERO, tunic, hat, present)
	(_parts["node"] as Node3D).scale = Vector3.ONE * height_scale
	_eyes = _parts["eyes"]
	_steps = _sound_player(0.1, -18.0)
	_tap = _sound_player(0.75, -14.0)
	_voice = _sound_player(HEAD_Y, -6.0)
	_cooldown = _rng.randf_range(0.0, 6.0)
	_phase = _rng.randf() * TAU
	_work = _rng.randf()


# --- What the crew tells it -------------------------------------------------------------

## Its first place: it is already there, busy.
func start(at: int, face: Vector3) -> void:
	spot = at
	_face = face
	rotation.y = _yaw_to(face)
	_begin_job()


## A new place to go, and the way there.
func go(at: int, path: Array[Vector3], face: Vector3) -> void:
	spot = at
	_path = path
	_face = face
	_state = State.WALK
	_wait = 0.0


## Nowhere to go for now: it keeps doing what it does a little longer.
func stay(seconds: float) -> void:
	_state = State.DO
	_timer = seconds


## Spoken to: it stops and stares at the player for a while.
func listen() -> void:
	_start_staring(3.5)
	_play(_voice, "whisper", _rng.randf_range(0.9, 1.1))


## Where its eyes are (to talk to it).
func head_point() -> Vector3:
	return global_position + Vector3(0, HEAD_Y * height_scale, 0)


# --- Its mind ----------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	_cooldown -= delta
	var dread := GameState.dread()
	var watcher := crew.watcher()
	var eye := crew.to_local(watcher.global_position) if watcher else Vector3.ZERO
	if watcher:
		_check_stare(eye, dread)
	var moved := false
	match _state:
		State.WALK:
			moved = _walk(delta)
		State.DO:
			_do(delta)
		State.STARE:
			_stare -= delta
			if watcher:
				# The head turns first; if the player is too far round, the body follows
				var target := _yaw_to(eye)
				if absf(wrapf(target - rotation.y, -PI, PI)) > 1.0:
					rotation.y = rotate_toward(rotation.y, target, TURN * 0.5 * delta)
			if _stare <= 0.0 or not watcher:
				_state = _before
				_cooldown = _rng.randf_range(6.0, 14.0) * (1.0 - dread * 0.6)
	_animate(delta, dread, eye if watcher else Vector3.INF, moved)


## Someone close: stop and stare (whatever it was doing, except handling a present).
func _check_stare(eye: Vector3, dread: float) -> void:
	if _state == State.STARE or (_state == State.DO and _handling()):
		return
	var flat := Vector3(eye.x - position.x, 0, eye.z - position.z)
	var d := flat.length()
	# Right in its way: it stops at once (and walks on once the way is clear)
	if _state == State.WALK and d < 1.1 and d > 0.01 and _heading().dot(flat / d) > 0.3:
		_start_staring(1.0)
		return
	if _cooldown <= 0.0 and d < lerpf(3.0, 9.0, dread):
		_start_staring(_rng.randf_range(2.0, 4.0) + dread * 5.0)
		if dread > 0.4 and _rng.randf() < 0.35:
			_play(_voice, "whisper", _rng.randf_range(0.8, 1.0))


func _start_staring(seconds: float) -> void:
	if _state == State.STARE:
		_stare = maxf(_stare, seconds)
		return
	_before = _state
	_state = State.STARE
	_stare = seconds


## Follows the path. Returns true if it moved.
func _walk(delta: float) -> bool:
	if _path.is_empty():
		_begin_job()
		return false
	var to := _path[0] - position
	to.y = 0.0
	var d := to.length()
	if d < 0.05:
		position = Vector3(_path[0].x, position.y, _path[0].z)
		_path.pop_front()
		return true
	var dir := to / d
	# Another elf in the way: it waits a moment... then walks on anyway
	if crew.elf_ahead(self, dir):
		_wait += delta
		if _wait < 1.5:
			return false
	else:
		_wait = 0.0
	rotation.y = rotate_toward(rotation.y, atan2(dir.x, dir.z), TURN * delta)
	position += dir * minf(SPEED * delta, d)
	return true


func _begin_job() -> void:
	_state = State.DO
	var task := crew.spot_task(spot)
	if task == ElfCrew.Task.WORK:
		_timer = _rng.randf_range(10.0, 22.0)
	elif task == ElfCrew.Task.REST:
		_timer = _rng.randf_range(8.0, 18.0)
	elif task == ElfCrew.Task.WARM:
		_timer = _rng.randf_range(8.0, 16.0)
	else:
		_timer = ACT_TIME


func _do(delta: float) -> void:
	rotation.y = rotate_toward(rotation.y, _yaw_to(_face), TURN * delta)
	_timer -= delta
	# Halfway through picking up (or putting away) a present, it changes hands
	if _timer < ACT_TIME / 2.0:
		var task := crew.spot_task(spot)
		if task == ElfCrew.Task.PICK:
			carrying = true
		elif task == ElfCrew.Task.DROP:
			carrying = false
	if _timer <= 0.0:
		crew.next_job(self)


## Busy picking up or putting away a present?
func _handling() -> bool:
	var task := crew.spot_task(spot)
	return task == ElfCrew.Task.PICK or task == ElfCrew.Task.DROP


func _heading() -> Vector3:
	return Vector3(sin(rotation.y), 0, cos(rotation.y))


func _yaw_to(point: Vector3) -> float:
	return atan2(point.x - position.x, point.z - position.z)


# --- Its body ----------------------------------------------------------------------------

## Legs, arms and head. `eye` is where the player's eyes are (Vector3.INF if it
## cannot see them).
func _animate(delta: float, dread: float, eye: Vector3, moved: bool) -> void:
	var body: Node3D = _parts["body"]
	var head: Node3D = _parts["head"]
	var arm_l: Node3D = _parts["arm_l"]
	var arm_r: Node3D = _parts["arm_r"]
	var leg_l: Node3D = _parts["leg_l"]
	var leg_r: Node3D = _parts["leg_r"]
	_moving = move_toward(_moving, 1.0 if moved else 0.0, delta * 5.0)
	if moved:
		var before := _phase
		_phase += delta * 7.5
		if floori(before / PI) != floori(_phase / PI):  # a foot touches the ground
			_steps.stream = Sound.get_stream("step_concrete_%d" % (_rng.randi() % 3 + 1))
			_steps.pitch_scale = _rng.randf_range(1.25, 1.45)
			_steps.play()
	var swing := sin(_phase) * _moving
	leg_l.rotation.x = swing * 0.55
	leg_r.rotation.x = -swing * 0.55
	body.position.y = absf(cos(_phase)) * 0.025 * _moving
	# The arms swing as it walks... unless its hands are busy
	var left := -swing * 0.45
	var right := swing * 0.45
	var hammering := false
	var head_pitch := 0.0
	var sway := 0.0
	if carrying:
		left = -1.25
		right = -1.25
	elif _state == State.DO:
		var task := crew.spot_task(spot)
		if task == ElfCrew.Task.WORK:
			# Raises the hammer slowly, strikes fast
			_work += delta / 0.8
			if _work >= 1.0:
				_work -= 1.0
				_play(_tap, "hammer", _rng.randf_range(0.9, 1.15))
			if _work < 0.7:
				right = lerpf(-1.1, -2.3, smoothstep(0.0, 0.7, _work))
			else:
				right = lerpf(-2.3, -1.1, (_work - 0.7) / 0.3)
			hammering = true
			left = -1.2
			head_pitch = 0.45
		elif task == ElfCrew.Task.REST:
			head_pitch = 0.7
			sway = sin(_time * 0.7 + seed_value) * 0.04
		elif task == ElfCrew.Task.WARM:
			left = -1.1
			right = -1.1
			head_pitch = 0.2
		else:
			left = -0.9  # reaching for the present
			right = -0.9
			head_pitch = 0.5
	var k := clampf(delta * 10.0, 0.0, 1.0)
	arm_l.rotation.x = lerpf(arm_l.rotation.x, left, k)
	arm_r.rotation.x = right if hammering else lerpf(arm_r.rotation.x, right, k)
	body.rotation.z = lerpf(body.rotation.z, sway, k)
	(_parts["present"] as Node3D).visible = carrying
	# The head: toward the player while staring (tilted, late at night)
	var yaw := 0.0
	var tilt := 0.0
	if _state == State.STARE and eye != Vector3.INF:
		var to := eye - (position + Vector3(0, HEAD_Y * height_scale, 0))
		yaw = clampf(wrapf(atan2(to.x, to.z) - rotation.y, -PI, PI), -1.2, 1.2)
		head_pitch = clampf(-atan2(to.y, Vector2(to.x, to.z).length()), -0.6, 0.6)
		tilt = 0.3 if dread > 0.4 else 0.0
	head.rotation.y = lerp_angle(head.rotation.y, yaw, k)
	head.rotation.x = lerpf(head.rotation.x, head_pitch, k)
	head.rotation.z = lerpf(head.rotation.z, tilt, k * 0.5)
	# Late at night, their eyes glow while they stare
	var glow := 2.5 if _state == State.STARE and dread > 0.7 else 0.0
	_eyes.emission_energy_multiplier = move_toward(_eyes.emission_energy_multiplier, glow, delta * 3.0)


func _sound_player(height: float, volume_db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = "SFX"
	p.volume_db = volume_db
	p.unit_size = 2.0
	p.max_distance = 18.0
	p.position = Vector3(0, height, 0)
	add_child(p)
	return p


func _play(player: AudioStreamPlayer3D, sound_name: String, pitch: float) -> void:
	player.stream = Sound.get_stream(sound_name)
	player.pitch_scale = pitch
	if player.stream:
		player.play()
