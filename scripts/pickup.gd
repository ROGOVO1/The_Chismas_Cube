class_name Pickup
extends Node3D
## The end of the day: the elf called the reindeer from the terminal. Its car comes
## down the forest road and parks in front of the gate, engine running, the reindeer
## staring at the elf. E on the car: the elf gets in and goes home (main.gd does that).

signal parked  ## the car waits in front of the gate

const START_Z := Arrival.START_Z
const STOP_Z := Arrival.STOP_Z
const WHEEL_RADIUS := Arrival.WHEEL_RADIUS

## What the reindeer stares at once it is parked (the elf's camera)
var watch_target: Node3D
var car: Node3D
var is_parked := false

var _head: Node3D
var _body: StaticBody3D   ## the car's collision: only once it is parked
var _wheels: Array = []
var _engine: AudioStreamPlayer3D
var _drive: Tween
var _last_z := START_Z
var _speed := 0.0
var _time := 0.0
var _paused := false


func _ready() -> void:
	var parts := Props.car(self, Vector3(0, 0, START_Z))
	car = parts["node"]
	_wheels = parts["wheels"]
	_head = parts["head"]
	_body = parts["body"]
	# While it drives, the car has no collision (it would get stuck on an elf standing
	# on the road). It gets it back once it is parked.
	car.remove_child(_body)
	_engine = Sound.make_3d("engine", car, Vector3(0, 0.6, -1.6), -4.0, 4.0, 60.0)
	_drive = create_tween()
	_drive.tween_property(car, "position:z", Arrival.CRUISE_END_Z, 9.0)
	_drive.tween_property(car, "position:z", STOP_Z, 4.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_drive.tween_callback(_park)


func _park() -> void:
	is_parked = true
	car.position.z = STOP_Z
	_last_z = STOP_Z
	# Its collision comes back... unless the elf stands right where the car is.
	var elf_close := watch_target != null and is_instance_valid(watch_target) \
		and absf(watch_target.global_position.x - car.global_position.x) < 1.4 \
		and absf(watch_target.global_position.z - car.global_position.z) < 2.6
	if not elf_close:
		car.add_child(_body)
	# Beep beep! (heard even from inside the warehouse)
	var t := create_tween()
	t.tween_callback(Sound.play.bind("honk", -6.0, 1.0))
	t.tween_interval(0.28)
	t.tween_callback(Sound.play.bind("honk", -6.0, 1.12))
	parked.emit()


func _exit_tree() -> void:
	if _body and not _body.is_inside_tree():
		_body.free()  # (it was never given back to the car)


## Is the elf close to the car and looking at it?
func is_aimed_at(player: Player) -> bool:
	if not is_parked:
		return false
	var center := car.global_position + Vector3(0, 0.9, 0)
	var to_car := center - player.camera.global_position
	if Vector2(to_car.x, to_car.z).length() > 4.0:
		return false
	return player.aims_at_point(center, 1.6, 5.0)


## The pause menu stops the ride.
func set_paused(value: bool) -> void:
	_paused = value
	if _drive and _drive.is_valid():
		if value:
			_drive.pause()
		else:
			_drive.play()


func _process(delta: float) -> void:
	if _paused:
		return
	_time += delta
	var z := car.position.z
	if delta > 0.0:
		_speed = lerpf(_speed, (_last_z - z) / delta, clampf(delta * 8.0, 0.0, 1.0))
	_last_z = z
	for w: Node3D in _wheels:
		w.rotation.x -= _speed * delta / WHEEL_RADIUS
	# The car shakes a little on the snow (the engine idles once it is parked)
	var shake := clampf(_speed / 5.0, 0.15, 1.0)
	car.position.y = (sin(_time * 17.0) * 0.006 + sin(_time * 5.3) * 0.01) * shake
	car.rotation.z = sin(_time * 3.1) * 0.006 * shake
	_engine.pitch_scale = 0.75 + clampf(_speed, 0.0, 8.0) * 0.06
	_update_head(delta)


## On the road, the reindeer watches the road. Parked, it turns its head toward the elf
## and follows them with its eyes.
func _update_head(delta: float) -> void:
	var target := Basis(Vector3.UP, sin(_time * 0.7) * 0.12)
	if is_parked and watch_target and is_instance_valid(watch_target):
		var parent := _head.get_parent() as Node3D
		var parent_basis := parent.global_transform.basis.orthonormalized()
		var dir := parent_basis.inverse() * (watch_target.global_position - _head.global_position)
		if dir.length() > 0.01:
			target = Basis.looking_at(dir.normalized(), Vector3.UP)
	_head.basis = _head.basis.slerp(target, clampf(delta * 2.5, 0.0, 1.0))
