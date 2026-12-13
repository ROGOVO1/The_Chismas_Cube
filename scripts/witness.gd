class_name Witness
extends AnimatableBody3D
## The second day, after the collapse (collapse.gd): while the elf solves a cube, one of
## the others leaves the elves' side and comes, slowly, hands wringing, looking down. It
## stops beside the elf and looks up: "I saw what happened... Please, tell me I'm going to
## be all right." (main.gd asks the question, and passes the answer on.)
##   - "What are you talking about, twin?": its face falls, it hides it in its hands, and
##     it walks back the way it came, sobbing.
##   - "Yes. You'll be all right.": it nods... "Thank you." and it goes back to work.
## It goes back to the elves' side, and is gone once out of sight.
##
## It comes along the elves' aisles to a point in front of the station (APPROACH), and from
## there to the elf only while they solve (main.gd sets come_close): the station's front is
## clear, so the straight line is too. Otherwise it waits there, staring. A walking elf who
## comes close enough is talked to anyway. In the warehouse's space (the elves' crossings).

enum State { IN, WAIT, COME, READY, TALK, HURT, THANK, LEAVE, GONE }

const APPROACH := Vector3(0.9, 0, 3.6)  ## in front of the station, on the door's side
## The way it comes: from the elves' middle aisle, along the front aisle, behind the
## terminal, then to the front of the station (ElfCrew.NODES 6, 3, 2, 1)
const PATH_IN := [Vector3(10.8, 0, -0.6), Vector3(10.8, 0, 6.0), Vector3(8.2, 0, 5.0),
	Vector3(2.5, 0, 5.0), APPROACH]
const SPEED := 0.85      ## m/s: slowly
const TURN := 4.0        ## rad/s
const STEP := 0.3        ## m: small, shy steps
const HIPS := 0.5
const SIZE := 0.94       ## a small elf
const HEAD_Y := 1.08     ## the height of its eyes (for a size of 1)
const STAND := 1.0       ## m from the elf, when it talks to them
const NOTICE := 1.8      ## m: a walking elf this close is talked to
const HURT_TIME := 2.2   ## s crying on the spot, before it walks away
const THANK_TIME := 2.6  ## s nodding, before it walks away
const TUNIC := Color(0.3, 0.28, 0.12)
const HAT := Color(0.1, 0.42, 0.18)

var player: Player
var come_close := false  ## the elf is solving a cube: it may come right up to them
var paused := false

var _state := State.IN
var _path: Array[Vector3] = []
var _reached := 0         ## the last point of PATH_IN it got to (its way back starts there)
var _crying := false
var _timer := 0.0
var _time := 0.0
var _phase := 0.0
var _moving := 0.0
var _rng := RandomNumberGenerator.new()
var _model: Node3D
var _body: Node3D
var _head: Node3D
var _arm_l: Node3D        ## on its -X side
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _on_screen: VisibleOnScreenNotifier3D
var _steps: AudioStreamPlayer3D
var _voice: AudioStreamPlayer3D
var _step_sounds: Array[AudioStream] = []


func _ready() -> void:
	_rng.randomize()
	sync_to_physics = false
	collision_layer = Props.LAYER_NPC
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.25
	capsule.height = 1.3 * SIZE
	shape.shape = capsule
	shape.position = Vector3(0, 0.65 * SIZE, 0)
	add_child(shape)
	var parts := Props.elf(self, Vector3.ZERO, TUNIC, HAT, Props.GIFT_COLORS[0])
	_model = parts["node"]
	_model.scale = Vector3.ONE * SIZE
	_body = parts["body"]
	_head = parts["head"]
	_arm_l = parts["arm_l"]
	_arm_r = parts["arm_r"]
	_leg_l = parts["leg_l"]
	_leg_r = parts["leg_r"]
	_on_screen = VisibleOnScreenNotifier3D.new()
	_on_screen.aabb = AABB(Vector3(-0.5, 0.0, -0.5), Vector3(1.0, 1.6, 1.0))
	add_child(_on_screen)
	_steps = _sound_player(0.1, -21.0)
	_voice = _sound_player(HEAD_Y * SIZE, -4.0)
	for i in 3:
		_step_sounds.append(Sound.get_stream("step_concrete_%d" % (i + 1)))
	var start: Vector3 = PATH_IN[0]
	position = Vector3(start.x, Warehouse.FLOOR, start.z)
	for i in range(1, PATH_IN.size()):
		_path.append(PATH_IN[i])
	rotation.y = _yaw_to(_path[0])


# --- What main.gd asks ------------------------------------------------------------------

## Is it there, beside the elf, about to speak? (Or did the elf walk right up to it?)
func wants_to_talk() -> bool:
	if _state == State.READY:
		return true
	if _state == State.IN or _state == State.WAIT or _state == State.COME:
		return _flat(player.global_position - global_position).length() < NOTICE
	return false


## It looks up at the elf, and speaks (main.gd shows the words).
func talk() -> void:
	_state = State.TALK
	_play_voice("sniffle", 1.0)


## The elf's answer: kind (it thanks them) or not (it cries).
func answer(kind: bool) -> void:
	if kind:
		_state = State.THANK
		_timer = THANK_TIME
	else:
		_state = State.HURT
		_timer = HURT_TIME
		_crying = true
		_voice.stream = Sound.get_stream("sob")
		_voice.volume_db = -5.0
		_voice.unit_size = 3.0
		_voice.play()


## Where the elf's eyes look, to talk to it: its own eyes.
func face_point() -> Vector3:
	return global_position + Vector3(0, HEAD_Y * SIZE, 0)


func set_paused(value: bool) -> void:
	paused = value
	_steps.stream_paused = value
	_voice.stream_paused = value


# --- Every frame --------------------------------------------------------------------------

func _process(delta: float) -> void:
	if paused:
		return
	_time += delta
	var walked := 0.0
	match _state:
		State.IN:
			walked = _follow(delta)
			if _path.is_empty():
				_state = State.WAIT
		State.WAIT:
			_turn_to(player.global_position, delta)
			if come_close:
				_state = State.COME
		State.COME:
			if not come_close:
				_state = State.WAIT  # (the elf left the station: it stays there, staring)
			else:
				var stand := _stand_point()
				walked = _walk_to(stand, delta)
				if _flat(stand - global_position).length() < 0.03:
					_state = State.READY
		State.READY, State.TALK:
			_turn_to(player.global_position, delta)
		State.HURT, State.THANK:
			_timer -= delta
			if _timer <= 0.0:
				_leave()
		State.LEAVE:
			walked = _follow(delta)
			if _path.is_empty():
				_state = State.GONE
		State.GONE:
			if not _on_screen.is_on_screen():
				queue_free()  # (out of sight: back among the others)
	_keep_time(delta, walked)
	_pose(delta)


## Where it stops to talk: STAND m from the elf, on the side it comes from.
func _stand_point() -> Vector3:
	var feet := player.global_position
	var from := _flat(APPROACH - feet)
	if from.length() < 0.1:
		from = Vector3.BACK
	var p := feet + from.normalized() * STAND
	return Vector3(p.x, Warehouse.FLOOR, p.z)


## Back the way it came, from the last point it got to.
func _leave() -> void:
	_state = State.LEAVE
	_path.clear()
	for i in range(_reached, -1, -1):
		_path.append(PATH_IN[i])


## Along its path. Returns the distance walked.
func _follow(delta: float) -> float:
	if _path.is_empty():
		return 0.0
	var walked := _walk_to(_path[0], delta)
	if _flat(_path[0] - global_position).length() < 0.03:
		if _state == State.IN:
			_reached = PATH_IN.find(_path[0])
		_path.pop_front()
	return walked


## A few slow steps toward a point (it turns first). Returns the distance walked.
func _walk_to(point: Vector3, delta: float) -> float:
	var to := _flat(point - global_position)
	var d := to.length()
	if d < 0.03:
		return 0.0
	var yaw := atan2(to.x, to.z)
	rotation.y = rotate_toward(rotation.y, yaw, TURN * delta)
	var off := absf(wrapf(yaw - rotation.y, -PI, PI))
	var speed := SPEED * clampf((1.2 - off) / 0.9, 0.0, 1.0)
	speed = minf(speed, maxf(d * 1.5, 0.25))  # (it slows down as it gets there)
	var step := minf(speed * delta, d)
	global_position += to / d * step
	return step


func _turn_to(point: Vector3, delta: float) -> void:
	var to := _flat(point - global_position)
	if to.length() > 0.01:
		rotation.y = rotate_toward(rotation.y, atan2(to.x, to.z), TURN * delta)


## The walk cycle and its footsteps.
func _keep_time(delta: float, walked: float) -> void:
	_moving = move_toward(_moving, 1.0 if walked > 0.0 else 0.0, delta * 5.0)
	if walked > 0.0:
		var before := _phase
		_phase += walked / STEP * PI
		if floori(before / PI) != floori(_phase / PI):
			_steps.stream = _step_sounds[_rng.randi() % _step_sounds.size()]
			_steps.pitch_scale = _rng.randf_range(1.3, 1.45)
			if _steps.stream:
				_steps.play()


## Hunched, small steps, hands wringing in front of it; its head looks up at the elf as
## it talks, nods to thank them, or drops into its hands as it cries.
func _pose(delta: float) -> void:
	var swing := sin(_phase) * _moving
	var up := absf(cos(_phase))
	var hop := up * up * 0.025 * _moving
	var lean := 0.12 + 0.04 * _moving
	var sob := 0.0  # 0 -> 1: a sob shakes it (twice in the sound's loop, every 1.6 s)
	if _crying:
		lean = 0.24
		sob = pow(maxf(sin(_time * TAU / 1.6), 0.0), 3.0)
	var nod := 0.0
	if _state == State.THANK:
		var n := THANK_TIME - _timer  # two small nods, then a little bow
		nod = 0.3 * sin(clampf(n / 0.5, 0.0, 1.0) * PI) + 0.3 * sin(clampf((n - 0.6) / 0.5, 0.0, 1.0) * PI)
		lean += 0.2 * sin(clampf((n - 1.3) / 1.0, 0.0, 1.0) * PI)
	lean += 0.05 * sob * sin(_time * 30.0)
	_body.rotation.x = lean
	_body.position = Vector3(0, HIPS - HIPS * cos(lean) + hop + 0.01 * sob * sin(_time * 25.0), -HIPS * sin(lean))
	_body.rotation.z = sin(_phase) * 0.06 * _moving
	_leg_l.rotation.x = swing * 0.5
	_leg_r.rotation.x = -swing * 0.5
	_leg_l.position.y = HIPS + hop
	_leg_r.position.y = HIPS + hop
	# The arms: hands wringing in front of it... or hiding its face
	var arm_l := Vector3(-0.8, 0, 0.42 + 0.05 * sin(_time * 5.0))
	var arm_r := Vector3(-0.8, 0, -0.42 + 0.05 * sin(_time * 5.0 + 1.3))
	if _crying and (_state != State.HURT or _timer < HURT_TIME - 0.5):
		var shake := 0.05 * sob * sin(_time * 14.0)
		arm_l = Vector3(-2.1 + shake, 0, 0.46)
		arm_r = Vector3(-2.1 - shake, 0, -0.46)
	elif _state == State.LEAVE or _state == State.GONE:
		arm_l = Vector3(-swing * 0.4, 0, 0.05)  # (relieved: its arms hang again)
		arm_r = Vector3(swing * 0.4, 0, -0.05)
	var k := clampf(delta * 7.0, 0.0, 1.0)
	_arm_l.rotation = _arm_l.rotation.lerp(arm_l, k)
	_arm_r.rotation = _arm_r.rotation.lerp(arm_r, k)
	# The head: down at the floor as it walks; up at the elf, trembling, as it talks
	var head := Vector3(0.3, 0, 0)
	var watching := _state == State.WAIT or _state == State.READY or _state == State.TALK \
		or _state == State.THANK or (_state == State.IN and _near(5.0)) or (_state == State.COME and _near(2.5))
	if _crying:
		head = Vector3(0.6, 0, 0)
	elif watching:
		var to := player.camera.global_position - face_point()
		var yaw := clampf(wrapf(atan2(to.x, to.z) - rotation.y, -PI, PI), -1.0, 1.0)
		var pitch := clampf(-atan2(to.y, _flat(to).length()), -0.65, 0.5)
		head = Vector3(pitch - lean, yaw, 0)
		if _state == State.TALK:
			head += Vector3(0.012 * sin(_time * 23.0), 0, 0.15)  # (trembling, its head tilted)
	head.x += nod
	_head.rotation = _head.rotation.lerp(head, clampf(delta * 5.0, 0.0, 1.0))


func _near(distance: float) -> bool:
	return _flat(player.global_position - global_position).length() < distance


func _play_voice(sound_name: String, pitch: float) -> void:
	_voice.stream = Sound.get_stream(sound_name)
	_voice.pitch_scale = pitch
	_voice.play()


func _sound_player(height: float, volume_db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = "SFX"
	p.position = Vector3(0, height, 0)
	p.volume_db = volume_db
	p.unit_size = 2.5
	p.max_distance = 25.0
	add_child(p)
	return p


func _yaw_to(point: Vector3) -> float:
	return atan2(point.x - position.x, point.z - position.z)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)
