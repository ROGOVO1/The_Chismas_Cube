class_name Elf
extends AnimatableBody3D
## One elf of the crew (elf_crew.gd gives it its jobs and its paths, and moves it on every
## frame). It walks along the aisles, hammers at a workbench, stands by a bunk bed, warms
## its hands at the fire, carries presents to the racks... and when the player comes
## close, it stops whatever it is doing and stares. The later the night, the longer it
## stares.
##
## Its whole mind: three states.
##   WALK:  follows its path, waiting a moment if another elf is in the way
##   DO:    does the job of its place until its timer runs out, then asks for another
##   STARE: stands still and looks at the player, then goes back to what it was doing
##
## It walks where it looks: its eyes go first (into the next aisle before a corner), its
## body follows, and it only gets going once it faces the way.
##
## To stay cheap: it only looks around (for the player, for the other elves) a few times
## a second, and its body is only animated while it is on screen (every other frame
## when it is far away). Its footsteps and its hammer go on out of sight: they can be heard.

enum State { WALK, DO, STARE }

const SPEED := 1.9      ## m/s, its pace along a straight aisle
const ACCEL := 5.0      ## m/s², how fast it gets going
const TURN := 8.0       ## rad/s
const RADIUS := 0.25
const STEP := 0.42      ## m: one step (the legs follow the distance walked)
const HIPS := 0.5       ## the hips' height in its model (Props.elf()), before its scale
const ACT_TIME := 1.0   ## the time it takes to pick up (or put away) a present
const HEAD_Y := 1.08    ## the height of its eyes (for a size of 1)
const THINK := 0.12     ## s between two looks around
const FAR := 14.0       ## m: beyond this, its body is animated every other frame

var crew: ElfCrew
var tunic := Color(0.12, 0.32, 0.16)
var hat := Color(0.1, 0.42, 0.18)
var height_scale := 1.0
var seed_value := 0
var spot := -1          ## the place it is at (or walking to)
var carrying := false:  ## a present in its hands
	set(value):
		if value != carrying:
			carrying = value
			if _present:
				_present.visible = value

var _task := ElfCrew.Task.WORK  ## the job of its place
var _state := State.DO
var _before := State.DO       ## what it was doing before it started staring
var _path: Array[Vector3] = []
var _face := Vector3.ZERO     ## the point it faces at its place
var _dir := Vector3.BACK      ## the way it walks
var _look_yaw := 0.0          ## where its eyes go when it is not staring
var _speed := 0.0
var _blocked := false         ## another elf just ahead
var _timer := 0.0             ## how long it keeps doing its job
var _stare := 0.0             ## how long it keeps staring
var _cooldown := 0.0          ## no staring again before this
var _wait := 0.0              ## stuck behind another elf for that long
var _think := 0.0             ## time left before it looks around again
var _phase := 0.0             ## the walking cycle
var _work := 0.0              ## the hammer cycle (0 -> 1)
var _moving := 0.0            ## 0 -> 1: blends the walk in and out
var _sway := 0.0              ## the slow sway while resting
var _time := 0.0
var _pose_dt := 0.0           ## the time since its body was last moved
var _rng := RandomNumberGenerator.new()
# Its body (from Props.elf)
var _body: Node3D
var _head: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _present: Node3D
var _eyes: StandardMaterial3D
var _on_screen: VisibleOnScreenNotifier3D
var _steps: AudioStreamPlayer3D
var _tap: AudioStreamPlayer3D
var _voice: AudioStreamPlayer3D
var _step_sounds: Array[AudioStream] = []


func _ready() -> void:
	_rng.seed = seed_value
	# The player bumps into it; the cameras and the elves ignore it. The crew moves it
	# by hand, so the physics just takes its place as it is.
	sync_to_physics = false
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
	var parts := Props.elf(self, Vector3.ZERO, tunic, hat, present)
	(parts["node"] as Node3D).scale = Vector3.ONE * height_scale
	_body = parts["body"]
	_head = parts["head"]
	_arm_l = parts["arm_l"]
	_arm_r = parts["arm_r"]
	_leg_l = parts["leg_l"]
	_leg_r = parts["leg_r"]
	_present = parts["present"]
	_eyes = parts["eyes"]
	# Tells whether it is on screen (its raised arms and the present included)
	_on_screen = VisibleOnScreenNotifier3D.new()
	_on_screen.aabb = AABB(Vector3(-0.5, 0.0, -0.5), Vector3(1.0, 1.8, 1.0))
	add_child(_on_screen)
	_steps = _sound_player(0.1, -18.0)
	_tap = _sound_player(0.75, -14.0)
	_voice = _sound_player(HEAD_Y, -6.0)
	for i in 3:
		_step_sounds.append(Sound.get_stream("step_concrete_%d" % (i + 1)))
	_cooldown = _rng.randf_range(0.0, 6.0)
	_think = _rng.randf() * THINK  # so that they don't all look around on the same frame
	_phase = _rng.randf() * TAU
	_work = _rng.randf()


# --- What the crew tells it -------------------------------------------------------------

## Its first place: it is already there, busy.
func start(at: int, face: Vector3) -> void:
	spot = at
	_task = crew.spot_task(at)
	_face = face
	rotation.y = _yaw_to(face)
	_look_yaw = rotation.y
	_begin_job()


## A new place to go, and the way there.
func go(at: int, path: Array[Vector3], face: Vector3) -> void:
	spot = at
	_task = crew.spot_task(at)
	_path = path
	_face = face
	_state = State.WALK
	_wait = 0.0
	_blocked = false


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


## Called by the crew on every frame. `eye`: where the player's eyes are (in the crew's
## space), if `seen` (the player is inside the warehouse).
func tick(delta: float, dread: float, seen: bool, eye: Vector3, frame: int) -> void:
	_time += delta
	_cooldown -= delta
	_think -= delta
	if _think <= 0.0:
		_think += THINK
		_look_around(seen, eye, dread)
	var yaw_before := rotation.y
	var walked := 0.0
	if _state == State.WALK:
		walked = _walk(delta)
	elif _state == State.DO:
		_do(delta)
	else:
		_stare_at(delta, seen, eye, dread)
	_keep_time(delta, walked, absf(wrapf(rotation.y - yaw_before, -PI, PI)))
	# Its body is only moved when it can be seen, and half as often far away
	_pose_dt += delta
	if _on_screen.is_on_screen():
		var far := not seen or Vector2(eye.x - position.x, eye.z - position.z).length_squared() > FAR * FAR
		if not far or (frame + seed_value) % 2 == 0:
			_pose(_pose_dt, dread, seen, eye)
			_pose_dt = 0.0


# --- Its mind ----------------------------------------------------------------------------

## A few times a second: another elf in the way? The player close?
func _look_around(seen: bool, eye: Vector3, dread: float) -> void:
	if _state == State.WALK:
		_blocked = crew.elf_ahead(self, _dir)
	# Someone close: stop and stare (whatever it was doing, except handling a present)
	if not seen or _state == State.STARE or (_state == State.DO and _handling()):
		return
	var flat := Vector3(eye.x - position.x, 0.0, eye.z - position.z)
	var d2 := flat.length_squared()
	# Right in its way: it stops at once (and walks on once the way is clear)
	if _state == State.WALK and d2 < 1.21 and d2 > 0.0001 and _heading().dot(flat) > 0.3 * sqrt(d2):
		_start_staring(1.0)
		return
	var reach := lerpf(3.0, 9.0, dread)
	if _cooldown <= 0.0 and d2 < reach * reach:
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


func _stare_at(delta: float, seen: bool, eye: Vector3, dread: float) -> void:
	_stare -= delta
	_speed = 0.0
	if seen:
		# The head turns first; if the player is too far round, the body follows
		var target := _yaw_to(eye)
		if absf(wrapf(target - rotation.y, -PI, PI)) > 1.0:
			rotation.y = rotate_toward(rotation.y, target, TURN * 0.4 * delta)
	if _stare <= 0.0 or not seen:
		_state = _before
		_cooldown = _rng.randf_range(6.0, 14.0) * (1.0 - dread * 0.6)


## Follows its path, facing the way it goes. Returns the distance walked.
func _walk(delta: float) -> float:
	if _path.is_empty():
		_begin_job()
		return 0.0
	var to := _path[0] - position
	to.y = 0.0
	var d := to.length()
	if d < 0.02:
		position = Vector3(_path[0].x, position.y, _path[0].z)
		_path.pop_front()
		if _path.is_empty():
			_begin_job()
		return 0.0
	_dir = to / d
	# The next leg of the way, if any, and how sharp the turn into it is (1: a right
	# angle or more). Its eyes go round any turn but a U-turn; its body leans into
	# right angles or gentler turns, and turns on the spot for anything sharper.
	var next := Vector3.ZERO
	var bend := 1.0
	if _path.size() > 1:
		next = _path[1] - _path[0]
		next.y = 0.0
		if next.length_squared() > 0.0001:
			next = next.normalized()
			bend = _dir.dot(next)
		else:
			next = Vector3.ZERO
	var sharp := clampf(1.0 - bend, 0.0, 1.0)
	var glance := next != Vector3.ZERO and bend > -0.5
	var lean := next != Vector3.ZERO and bend > -0.1
	# Its eyes go first: into the next aisle as it comes to a corner...
	var look := _dir
	if glance and d < 1.5:
		look = _dir.lerp(next, 1.0 - d / 1.5)
	_look_yaw = atan2(look.x, look.z)
	# ...then its body, which leans into the turn just before it
	var steer := _dir
	if lean and d < 0.35:
		steer = _dir.lerp(next, (1.0 - d / 0.35) * 0.5)
	rotation.y = rotate_toward(rotation.y, atan2(steer.x, steer.z), TURN * delta)
	# It walks where it looks: it turns on the spot first, and gets going as it faces the way
	var off := absf(wrapf(atan2(_dir.x, _dir.z) - rotation.y, -PI, PI))
	var want := SPEED * clampf((1.5 - off) / 1.1, 0.0, 1.0)
	if next == Vector3.ZERO:
		want = minf(want, maxf(d * 2.2, 0.35))  # it slows down as it comes to its place...
	elif d < 0.8:
		want = minf(want, lerpf(lerpf(SPEED, 0.6, sharp), SPEED, d / 0.8))  # ...and before a turn
	# Another elf in the way: it waits a moment... then walks on anyway
	if _blocked:
		_wait += delta
		if _wait < 1.5:
			want = 0.0
	else:
		_wait = 0.0
	# It slows down at once, but gets going little by little
	_speed = want if want < _speed else move_toward(_speed, want, ACCEL * delta)
	var step := minf(_speed * delta, d)
	position += _dir * step
	return step


func _begin_job() -> void:
	_state = State.DO
	_speed = 0.0
	if _task == ElfCrew.Task.WORK:
		_timer = _rng.randf_range(8.0, 16.0)
	elif _task == ElfCrew.Task.REST:
		_timer = _rng.randf_range(6.0, 12.0)
	elif _task == ElfCrew.Task.WARM:
		_timer = _rng.randf_range(6.0, 12.0)
	else:
		_timer = ACT_TIME


func _do(delta: float) -> void:
	_look_yaw = _yaw_to(_face)  # its eyes go first, its body follows
	rotation.y = rotate_toward(rotation.y, _look_yaw, TURN * delta)
	_timer -= delta
	# Halfway through picking up (or putting away) a present, it changes hands
	if _timer < ACT_TIME / 2.0:
		if _task == ElfCrew.Task.PICK:
			carrying = true
		elif _task == ElfCrew.Task.DROP:
			carrying = false
	if _timer <= 0.0:
		crew.next_job(self)


## Busy picking up or putting away a present?
func _handling() -> bool:
	return _task == ElfCrew.Task.PICK or _task == ElfCrew.Task.DROP


func _heading() -> Vector3:
	return Vector3(sin(rotation.y), 0, cos(rotation.y))


func _yaw_to(point: Vector3) -> float:
	return atan2(point.x - position.x, point.z - position.z)


# --- Its body ----------------------------------------------------------------------------

## The walk cycle, the footsteps and the hammer: they go on even out of sight (they can
## be heard). `turned`: how far it turned this frame (on the spot, it shuffles its feet).
func _keep_time(delta: float, walked: float, turned: float) -> void:
	var stepping := walked + turned * 0.15
	_moving = move_toward(_moving, 1.0 if stepping > 0.0 else 0.0, delta * 6.0)
	if stepping > 0.0:
		var before := _phase
		_phase += stepping / STEP * PI
		if floori(before / PI) != floori(_phase / PI):  # a foot touches the ground
			_steps.stream = _step_sounds[_rng.randi() % _step_sounds.size()]
			_steps.pitch_scale = _rng.randf_range(1.25, 1.45)
			if _steps.stream:
				_steps.play()
	if _state == State.DO and _task == ElfCrew.Task.WORK and not carrying:
		# Raises the hammer slowly, strikes fast
		_work += delta / 0.65
		if _work >= 1.0:
			_work -= 1.0
			_play(_tap, "hammer", _rng.randf_range(0.9, 1.15))


## Legs, arms and head. `dt`: the time since they were last moved. `eye`: where the
## player's eyes are, if `seen`.
func _pose(dt: float, dread: float, seen: bool, eye: Vector3) -> void:
	# A cartoon walk: big strides, a bouncy hop at each step (squashed as a foot lands,
	# stretched at the top), a waddle from one foot to the other, leaning into the walk
	var swing := sin(_phase) * _moving
	var up := absf(cos(_phase))  # 1: between two steps (at the top), 0: a foot lands
	_leg_l.rotation.x = swing * 0.85
	_leg_r.rotation.x = -swing * 0.85
	var hop := up * up * 0.07 * _moving
	var stretch := 1.0 + (up - 0.6) * 0.14 * _moving
	var lean := 0.08 * _moving
	_body.scale = Vector3(1.0 / sqrt(stretch), stretch, 1.0 / sqrt(stretch))
	_body.rotation.x = lean
	# (squashed, stretched and leaning around its hips, so that it stays on its legs)
	_body.position = Vector3(0, HIPS - HIPS * stretch * cos(lean) + hop, -HIPS * stretch * sin(lean))
	_leg_l.position.y = HIPS + hop  # the whole elf hops off the ground
	_leg_r.position.y = HIPS + hop
	# The arms swing wide as it walks... unless its hands are busy
	var left := -swing * 0.8
	var right := swing * 0.8
	var hammering := false
	var head_pitch := 0.0
	var sway := 0.0
	if carrying:
		left = -1.25
		right = -1.25
	elif _state == State.DO:
		if _task == ElfCrew.Task.WORK:
			if _work < 0.7:
				right = lerpf(-1.1, -2.3, smoothstep(0.0, 0.7, _work))
			else:
				right = lerpf(-2.3, -1.1, (_work - 0.7) / 0.3)
			hammering = true
			left = -1.2
			head_pitch = 0.45
		elif _task == ElfCrew.Task.REST:
			head_pitch = 0.7
			sway = sin(_time * 0.7 + seed_value) * 0.04
		elif _task == ElfCrew.Task.WARM:
			left = -1.1
			right = -1.1
			head_pitch = 0.2
		else:
			left = -0.9  # reaching for the present
			right = -0.9
			head_pitch = 0.5
	var k := clampf(dt * 10.0, 0.0, 1.0)
	_arm_l.rotation.x = lerpf(_arm_l.rotation.x, left, k)
	_arm_r.rotation.x = right if hammering else lerpf(_arm_r.rotation.x, right, k)
	_sway = lerpf(_sway, sway, k)
	_body.rotation.z = _sway + sin(_phase) * 0.13 * _moving  # (the waddle)
	# The head: the way ahead... or the player, while staring (tilted, late at night)
	var yaw := clampf(wrapf(_look_yaw - rotation.y, -PI, PI), -0.9, 0.9)
	var tilt := 0.0
	if _state == State.STARE and seen:
		var to := eye - (position + Vector3(0, HEAD_Y * height_scale, 0))
		yaw = clampf(wrapf(atan2(to.x, to.z) - rotation.y, -PI, PI), -1.2, 1.2)
		head_pitch = clampf(-atan2(to.y, Vector2(to.x, to.z).length()), -0.6, 0.6)
		tilt = 0.3 if dread > 0.4 else 0.0
	_head.rotation.y = lerp_angle(_head.rotation.y, yaw, k)
	_head.rotation.x = lerpf(_head.rotation.x, head_pitch, k)
	_head.rotation.z = lerpf(_head.rotation.z, tilt, k * 0.5)
	# Late at night, their eyes glow while they stare
	var glow := 2.5 if _state == State.STARE and dread > 0.7 else 0.0
	if _eyes.emission_energy_multiplier != glow:
		_eyes.emission_energy_multiplier = move_toward(_eyes.emission_energy_multiplier, glow, dt * 3.0)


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
