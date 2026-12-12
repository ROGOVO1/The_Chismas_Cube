class_name Arrival
extends Node3D
## The ride to the warehouse, every morning: the elf sits in the passenger seat,
## a reindeer drives (and tells them today's quota). The car crosses the forest and stops in front of the gate.
## The elf gets out with E... and the reindeer drives off like in a cartoon:
## a honk, spinning wheels, boing! a U-turn in mid-air, and a zoom into the sky.
##
## The mouse looks around. Enter skips the ride.

signal finished  ## The elf got out of the car (the game takes over)
signal gone      ## The car vanished into the sky

enum Stage { DRIVING, PARKED, LEAVING, GONE }

const START_Z := 95.0
const CRUISE_END_Z := 45.0
const STOP_Z := 31.5
const WHEEL_RADIUS := 0.34
const JUMP_HEIGHT := 2.6

## What the reindeer stares at once the car is parked (the elf's camera)
var watch_target: Node3D
var car: Node3D
var camera: Camera3D

var _stage := Stage.DRIVING
var _look: Node3D
var _head: Node3D
var _body: Node            ## the car's collision
var _wheels: Array = []
var _engine: AudioStreamPlayer3D
var _drive: Tween
var _talk: Tween
var _pulse: Tween
var _tweens: Array[Tween] = []  ## everything the pause menu pauses
var _spray: CPUParticles3D
var _trail: CPUParticles3D
var _ui: CanvasLayer
var _bars: Array[Control] = []  ## black bars + help, hidden when the elf gets out
var _hint: Label
var _subtitle: Label
var _exit_hint: Label
var _fade: ColorRect
var _yaw := 0.0
var _pitch := 0.0
var _last_z := START_Z
var _speed := 0.0
var _spin := 0.0  ## the spinning wheels (on top of the speed)
var _rev := 0.0   ## the roaring engine
var _time := 0.0
var _staring := false
var _paused := false


func _ready() -> void:
	var parts := Props.car(self, Vector3(0, 0, START_Z))
	car = parts["node"]
	_wheels = parts["wheels"]
	_head = parts["head"]
	_body = parts["body"]
	_look = Node3D.new()
	(parts["eye"] as Node3D).add_child(_look)
	camera = Camera3D.new()
	camera.fov = Settings.fov
	camera.near = 0.03
	_look.add_child(camera)
	Settings.changed.connect(func(): camera.fov = Settings.fov)  # (the pause menu's settings)
	_engine = Sound.make_3d("engine", car, Vector3(0, 0.6, -1.6), -6.0, 3.0, 40.0)
	_build_particles()
	_build_ui()


## Starts the ride. The reindeer talks while the car drives.
func start() -> void:
	camera.current = true
	_fade.color.a = 1.0
	_track(create_tween()).tween_property(_fade, "color:a", 0.0, 1.5)

	_drive = _track(create_tween())
	_drive.tween_property(car, "position:z", CRUISE_END_Z, 9.0)
	_drive.tween_property(car, "position:z", STOP_Z, 4.8) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_drive.tween_callback(func(): _staring = true)  # parked: the reindeer turns toward you

	_talk = _track(create_tween())
	_talk.tween_interval(1.0)
	var quota_line := "Reindeer: Santa wants %d gold of solved cubes today. Call me from the terminal when it's done." \
		% GameState.quota()
	if not GameState.gate_open:
		# The first day: the elf has never been here
		_line("The reindeer drives without a word. An old Christmas tune plays on the radio.", 4.0, true)
		_line("Reindeer: So you're the new cube elf?", 3.5)
		_line("Reindeer: The last one... we never saw them again.", 3.5)
		_line(quota_line, 4.5)
		_talk.tween_interval(0.5)
		_line("Reindeer: Last stop. The warehouse is behind that gate.", 3.0)
		_line("Reindeer: The code? Santa always hides it under something...", 4.0)
	else:
		_line("Day %d. The same road, the same tune on the radio." % GameState.day, 3.5, true)
		_line("Reindeer: Still here, cube elf? Good.", 3.0)
		_line(quota_line, 4.5)
		if GameState.day == 2:
			_line("Reindeer: More than yesterday. He is never satisfied.", 3.5)
		elif GameState.day == 3:
			_line("Reindeer: More again. Then it stops going up. Then it never stops.", 3.5)
		_talk.tween_interval(0.5)
		_line("Reindeer: Last stop.", 2.5)
	_talk.tween_callback(_park)


## Adds a line to the timeline: shown for `hold` seconds.
func _line(text: String, hold: float, narration := false) -> void:
	_talk.tween_callback(_say.bind(text, narration))
	_talk.tween_interval(hold)
	_talk.tween_callback(_say.bind("", false))
	_talk.tween_interval(0.4)


func _say(text: String, narration: bool) -> void:
	_subtitle.text = text
	_subtitle.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8) if narration else Color.WHITE)


## Enter: skip straight to the arrival (the car is parked, the elf can get out).
func skip() -> void:
	_park()


## The car is parked in front of the gate: "E: get out of the car".
func _park() -> void:
	if _stage != Stage.DRIVING:
		return
	_stage = Stage.PARKED
	for tween: Tween in [_drive, _talk]:
		if tween:
			tween.kill()
	car.position.z = STOP_Z
	_last_z = STOP_Z
	_staring = true
	_say("Reindeer: Go on, get out. He doesn't like waiting.", false)
	_hint.text = "Mouse: look"
	_exit_hint.text = "%s: get out of the car" % Player.key_label(KEY_E)
	_exit_hint.visible = true
	_pulse = _track(create_tween().set_loops())
	_pulse.tween_property(_exit_hint, "modulate:a", 0.45, 0.6).set_trans(Tween.TRANS_SINE)
	_pulse.tween_property(_exit_hint, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)


## E: the door opens and the elf gets out. The game takes over, and the car leaves.
func _exit_car() -> void:
	if _stage != Stage.PARKED:
		return
	_stage = Stage.LEAVING
	if _pulse:
		_pulse.kill()
	_exit_hint.visible = false
	_subtitle.text = ""
	Sound.play("door", -2.0)
	var t := _track(create_tween())
	t.tween_property(_fade, "color:a", 1.0, 0.35)
	t.tween_callback(_step_out)
	t.tween_property(_fade, "color:a", 0.0, 0.6)
	t.tween_callback(_ui.queue_free)


func _step_out() -> void:
	for bar in _bars:
		bar.visible = false
	finished.emit()  # the elf now stands next to the car
	_leave()


# --- The departure, cartoon style -------------------------------------------------

func _leave() -> void:
	if _body and is_instance_valid(_body):
		_body.queue_free()  # so the elf never bumps into it while it leaves
	var t := _track(create_tween())
	# Beep beep! (the reindeer looks at you for one more second...)
	t.tween_interval(1.0)
	t.tween_callback(Sound.play.bind("honk", -3.0, 1.0))
	t.tween_interval(0.28)
	t.tween_callback(Sound.play.bind("honk", -3.0, 1.12))
	t.tween_interval(0.6)
	# The wheels spin, the snow sprays, the car squashes like a spring
	t.tween_callback(_burnout)
	t.tween_property(car, "scale", Vector3(1.12, 0.78, 1.1), 0.5) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.45)
	# Boing! It jumps and makes a U-turn in mid-air
	t.tween_callback(_jump)
	t.tween_property(car, "position:y", JUMP_HEIGHT, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(car, "scale", Vector3(0.88, 1.25, 0.9), 0.2)
	t.parallel().tween_property(car, "rotation:y", 3.0 * PI, 0.7) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(car, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.15)
	# Zoom! It flies off into the sky, above the forest, leaving sparks behind
	t.tween_callback(_zoom)
	t.tween_method(_fly, 0.0, 1.0, 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(car, "rotation:x", 0.35, 0.5)
	t.parallel().tween_property(car, "scale", Vector3(0.85, 0.85, 1.45), 0.5)
	# A little twinkling star... and then nothing.
	t.tween_callback(_twinkle)
	t.tween_callback(_vanish)


func _burnout() -> void:
	_spray.emitting = true
	var t := _track(create_tween().set_parallel())
	t.tween_property(self, "_spin", 30.0, 0.6)
	t.tween_property(self, "_rev", 1.0, 0.4)
	t.tween_property(_engine, "volume_db", 2.0, 0.4)


func _jump() -> void:
	_staring = false  # the reindeer finally looks at the road
	_spray.emitting = false
	Sound.play("boing", -2.0)
	_puff(Vector3(car.global_position.x, 0.2, car.global_position.z))


func _zoom() -> void:
	Sound.play("zoom", -2.0)
	_trail.emitting = true


## u goes from 0 to 1: a curve that rises more and more steeply into the sky.
func _fly(u: float) -> void:
	var a := Vector3(0, JUMP_HEIGHT, STOP_Z)
	var b := Vector3(0, 8.0, STOP_Z + 15.0)
	var c := Vector3(0, 40.0, STOP_Z + 90.0)
	car.position = a.lerp(b, u).lerp(b.lerp(c, u), u)


## A golden star that twinkles where the car vanished.
func _twinkle() -> void:
	Sound.play("twinkle", -4.0)
	var star := Node3D.new()
	add_child(star)
	star.global_position = car.global_position
	var gold := Props.glow(Props.GOLD, 6.0)
	Props.box(star, Vector3(5.0, 0.5, 0.5), Vector3.ZERO, gold)
	Props.box(star, Vector3(0.5, 5.0, 0.5), Vector3.ZERO, gold)
	star.scale = Vector3.ONE * 0.01
	var t := _track(create_tween())
	t.tween_property(star, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(star, "rotation:z", PI / 2.0, 0.6)
	t.tween_property(star, "scale", Vector3.ONE * 0.01, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(star.queue_free)


func _vanish() -> void:
	_stage = Stage.GONE
	car.queue_free()
	car = null
	gone.emit()
	# Give the star time to finish twinkling, then go away.
	var t := _track(create_tween())
	t.tween_interval(1.5)
	t.tween_callback(queue_free)


## A puff of snow that bursts (when the car jumps).
func _puff(at: Vector3) -> void:
	var p := _snow_particles(40, 1.0)
	p.one_shot = true
	p.explosiveness = 0.9
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 4.5
	p.gravity = Vector3(0, -4.0, 0)
	add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)


func _snow_particles(amount: int, lifetime: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.local_coords = false
	p.emitting = false
	var flake := SphereMesh.new()
	flake.radius = 0.06
	flake.height = 0.12
	flake.radial_segments = 6
	flake.rings = 3
	flake.material = Props.mat(Props.SNOW, 1.0)
	p.mesh = flake
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	return p


func _build_particles() -> void:
	# The snow spraying behind the rear wheels
	_spray = _snow_particles(70, 0.8)
	_spray.position = Vector3(0, 0.15, 1.75)
	_spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_spray.emission_box_extents = Vector3(0.8, 0.05, 0.1)
	_spray.direction = Vector3(0, 0.7, 1.0)
	_spray.spread = 25.0
	_spray.initial_velocity_min = 4.0
	_spray.initial_velocity_max = 7.0
	_spray.gravity = Vector3(0, -9.8, 0)
	car.add_child(_spray)
	# The trail of golden sparks when it flies away
	_trail = CPUParticles3D.new()
	_trail.amount = 90
	_trail.lifetime = 1.0
	_trail.local_coords = false
	_trail.emitting = false
	_trail.position = Vector3(0, 0.6, 2.1)
	_trail.direction = Vector3(0, 0, 1)
	_trail.spread = 35.0
	_trail.initial_velocity_min = 0.5
	_trail.initial_velocity_max = 1.5
	_trail.gravity = Vector3(0, -0.5, 0)
	var spark := SphereMesh.new()
	spark.radius = 0.07
	spark.height = 0.14
	spark.radial_segments = 4
	spark.rings = 2
	spark.material = Props.glow(Props.GOLD, 5.0)
	_trail.mesh = spark
	_trail.scale_amount_min = 0.5
	_trail.scale_amount_max = 1.5
	car.add_child(_trail)


# --- Pause, input, animation ------------------------------------------------------

## The pause menu pauses everything (the ride, the lines, the departure).
func set_paused(value: bool) -> void:
	_paused = value
	for tween in _tweens:
		if tween == null or not tween.is_valid():
			continue
		if value:
			tween.pause()
		else:
			tween.play()


func _track(tween: Tween) -> Tween:
	var alive: Array[Tween] = []
	for t in _tweens:
		if t.is_valid():
			alive.append(t)
	alive.append(tween)
	_tweens = alive
	if _paused:
		tween.pause()
	return tween


func _unhandled_input(event: InputEvent) -> void:
	if _paused or _stage == Stage.LEAVING or _stage == Stage.GONE:
		return
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var key := (event as InputEventKey).keycode
		if _stage == Stage.DRIVING and (key == KEY_ENTER or key == KEY_KP_ENTER):
			get_viewport().set_input_as_handled()
			skip()
		elif _stage == Stage.PARKED and event.is_action_pressed("interact"):
			get_viewport().set_input_as_handled()
			_exit_car()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# Looking around, sitting in the car
		var motion := event as InputEventMouseMotion
		var sens := 0.0025 * Settings.mouse_sensitivity
		_yaw = clampf(_yaw - motion.screen_relative.x * sens, deg_to_rad(-120), deg_to_rad(120))
		_pitch = clampf(_pitch - motion.screen_relative.y * sens, deg_to_rad(-50), deg_to_rad(40))
		_look.rotation = Vector3(_pitch, _yaw, 0)


func _process(delta: float) -> void:
	if car == null or _paused:
		return
	_time += delta
	var z := car.position.z
	if _stage == Stage.LEAVING:
		_speed = 0.0  # in the air, only the spinning wheels count
	elif delta > 0.0:
		_speed = lerpf(_speed, (_last_z - z) / delta, clampf(delta * 8.0, 0.0, 1.0))
	_last_z = z
	for w: Node3D in _wheels:
		w.rotation.x -= (_speed + _spin) * delta / WHEEL_RADIUS
	if _stage == Stage.DRIVING or _stage == Stage.PARKED:
		# The car shakes a little on the snow (the engine idles once it is parked)
		var shake := clampf(_speed / 5.0, 0.15, 1.0)
		car.position.y = (sin(_time * 17.0) * 0.006 + sin(_time * 5.3) * 0.01) * shake
		car.rotation.z = sin(_time * 3.1) * 0.006 * shake
	_engine.pitch_scale = 0.75 + clampf(_speed, 0.0, 8.0) * 0.06 + _rev * 1.1
	_update_head(delta)


## While driving, the reindeer watches the road. Parked, it turns its head toward the elf...
## and keeps following them with its eyes once they got out, until it leaves.
func _update_head(delta: float) -> void:
	var target := Basis(Vector3.UP, sin(_time * 0.7) * 0.12)
	if _staring:
		var who: Node3D = camera if _stage == Stage.PARKED or _stage == Stage.DRIVING else watch_target
		if who and is_instance_valid(who):
			var parent := _head.get_parent() as Node3D
			var parent_basis := parent.global_transform.basis.orthonormalized()
			var dir := parent_basis.inverse() * (who.global_position - _head.global_position)
			if dir.length() > 0.01:
				target = Basis.looking_at(dir.normalized(), Vector3.UP)
	_head.basis = _head.basis.slerp(target, clampf(delta * 2.5, 0.0, 1.0))


# --- Black bars, subtitles, fade --------------------------------------------------

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 5
	add_child(_ui)
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1.0
		if top:
			bar.offset_bottom = 80
		else:
			bar.anchor_top = 1.0
			bar.anchor_bottom = 1.0
			bar.offset_top = -80
		_ui.add_child(bar)
		_bars.append(bar)

	_subtitle = UIStyle.label("", 26, Color.WHITE, 8)
	_subtitle.set_anchors_preset(Control.PRESET_FULL_RECT)
	_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.offset_left = 120
	_subtitle.offset_right = -120
	_subtitle.offset_bottom = -96
	_ui.add_child(_subtitle)

	# "E: get out of the car", in the middle of the screen, when the car is parked
	_exit_hint = UIStyle.label("", 30, UIStyle.GOLD, 8)
	_exit_hint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_exit_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_exit_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_exit_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_exit_hint.offset_top = 160
	_exit_hint.visible = false
	_ui.add_child(_exit_hint)

	_hint = UIStyle.label("Mouse: look   |   Enter: skip", 16, Color(1, 1, 1, 0.6), 4)
	_hint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_hint.offset_right = -24
	_hint.offset_bottom = -28
	_ui.add_child(_hint)
	_bars.append(_hint)  # hidden together with the bars

	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_fade)
