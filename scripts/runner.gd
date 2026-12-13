class_name Runner
extends Node3D
## The first evening, on the way out to the reindeer's car (main.gd starts it): someone
## comes running at the elf out of the dark. Nobody is ever seen: it is only a sound.
## Hard, fast steps in the snow and a ragged breath, from behind, a little to the left,
## closer and closer, faster and faster... and when it is right there, the steps stop. A
## breath at the elf's ear. Then nothing.
##
## It runs at where the elf is now (it follows them, faster than they can run), and its
## sounds come from where it is (3D sound): turning around, the elf hears it coming.

signal finished  ## it reached the elf, and the last breath is over

const START_DISTANCE := 26.0  ## m from the elf when it starts
const SPEED_START := 6.0      ## m/s at first...
const SPEED_END := 9.5        ## ...then faster than the elf can run
const GAIN_TIME := 2.0        ## s to reach full speed
const STRIDE := 2.3           ## m between two steps
const REACH := 0.9            ## m: it is there
const HEIGHT := 1.5           ## where its breath comes from

var target: Player  ## the elf
var paused := false

var _steps: Array[AudioStreamPlayer3D] = []  ## two, in turn (a step rings a little longer than a stride)
var _next_step := 0
var _breath: AudioStreamPlayer3D
var _sounds: Array[AudioStream] = []
var _time := 0.0
var _to_step := 0.0
var _arrived := false


func _ready() -> void:
	for i in 3:
		_sounds.append(Sound.get_stream("run_snow_%d" % (i + 1)))
	for i in 2:
		_steps.append(_player(0.05, 3.0))
	_breath = _player(HEIGHT, -4.0)
	_breath.stream = Sound.get_stream("pant")
	_breath.play()


## Starts it behind the elf: heading_to is where the elf is going (the car).
func start(heading_to: Vector3) -> void:
	var feet := target.global_position
	var ahead := Vector3(heading_to.x - feet.x, 0, heading_to.z - feet.z)
	if ahead.length() < 0.1:
		ahead = -target.global_transform.basis.z
	ahead = ahead.normalized()
	var left := Vector3(ahead.z, 0, -ahead.x)
	global_position = Vector3(feet.x, 0.0, feet.z) + (-ahead * 0.75 + left * 0.66).normalized() * START_DISTANCE


## The pause menu: everything waits (its sounds too).
func set_paused(value: bool) -> void:
	paused = value
	_breath.stream_paused = value
	for p in _steps:
		p.stream_paused = value


## The elf got into the car before it arrived: it fades away.
func stop() -> void:
	_arrived = true
	var t := create_tween()
	t.tween_property(_breath, "volume_db", -60.0, 0.4)
	t.tween_callback(queue_free)


func _process(delta: float) -> void:
	if paused or _arrived or target == null:
		return
	_time += delta
	var speed := lerpf(SPEED_START, SPEED_END, smoothstep(0.0, GAIN_TIME, _time))
	var to := target.global_position - global_position
	to.y = 0.0
	var d := to.length()
	if d <= REACH:
		_arrive()
		return
	var moved := minf(speed * delta, d - REACH * 0.9)
	global_position += to / d * moved
	look_at(global_position + to, Vector3.UP)  # (its breath comes from its face)
	# The breath gets louder as it gets closer (on top of the distance)
	_breath.volume_db = lerpf(-14.0, 0.0, clampf(1.0 - d / START_DISTANCE, 0.0, 1.0))
	_to_step -= moved
	if _to_step <= 0.0:
		_to_step = STRIDE
		var p := _steps[_next_step]
		_next_step = (_next_step + 1) % _steps.size()
		p.stream = _sounds[randi() % _sounds.size()]
		p.pitch_scale = randf_range(0.9, 1.05)
		p.play()


## Right there: the steps stop, and its breath, at the elf's ear. Then silence.
func _arrive() -> void:
	_arrived = true
	_breath.stop()
	# Behind the elf's head, a little to the left
	var eyes := target.head.global_transform
	global_position = eyes.origin + eyes.basis.z * 0.35 - eyes.basis.x * 0.2 - Vector3(0, HEIGHT, 0)
	var last := _player(HEIGHT, 2.0)
	last.stream = Sound.get_stream("breath_close")
	last.unit_size = 1.0
	last.play()
	var t := create_tween()
	t.tween_interval(3.0)
	t.tween_callback(finished.emit)


func _player(height: float, volume_db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = "SFX"
	p.position = Vector3(0, height, 0)
	p.volume_db = volume_db
	p.unit_size = 4.0
	p.max_distance = 60.0
	add_child(p)
	return p
