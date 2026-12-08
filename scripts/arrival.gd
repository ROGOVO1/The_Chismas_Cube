class_name Arrival
extends Node3D
## La toute première arrivée à l'usine : le lutin est assis à la place du passager,
## un renne conduit. La voiture traverse la forêt et s'arrête devant le portail.
##
## On peut regarder autour de soi avec la souris. Entrée pour passer.

signal finished

const START_Z := 95.0
const CRUISE_END_Z := 45.0
const STOP_Z := 31.5
const WHEEL_RADIUS := 0.34

## Ce que le renne fixe du regard une fois la voiture garée (la caméra du lutin)
var watch_target: Node3D
var car: Node3D
var camera: Camera3D

var _look: Node3D
var _head: Node3D
var _wheels: Array = []
var _engine: AudioStreamPlayer3D
var _drive: Tween
var _talk: Tween
var _ui: CanvasLayer
var _bars: Array[Control] = []  ## bandes noires + aide, cachées à la fin
var _subtitle: Label
var _fade: ColorRect
var _yaw := 0.0
var _pitch := 0.0
var _last_z := START_Z
var _speed := 0.0
var _time := 0.0
var _staring := false
var _done := false
var _paused := false


func _ready() -> void:
	var parts := Props.car(self, Vector3(0, 0, START_Z))
	car = parts["node"]
	_wheels = parts["wheels"]
	_head = parts["head"]
	_look = Node3D.new()
	(parts["eye"] as Node3D).add_child(_look)
	camera = Camera3D.new()
	camera.fov = 70.0
	camera.near = 0.03
	_look.add_child(camera)
	_engine = Sound.make_3d("engine", car, Vector3(0, 0.6, -1.6), -6.0, 3.0, 40.0)
	_build_ui()


## Lance le trajet. Le renne parle pendant que la voiture roule.
func start() -> void:
	camera.current = true
	_fade.color.a = 1.0
	var fade_in := create_tween()
	fade_in.tween_property(_fade, "color:a", 0.0, 1.5)

	_drive = create_tween()
	_drive.tween_property(car, "position:z", CRUISE_END_Z, 9.0)
	_drive.tween_property(car, "position:z", STOP_Z, 4.8) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_drive.tween_callback(func(): _staring = true)  # garé : le renne se tourne vers toi

	_talk = create_tween()
	_talk.tween_interval(1.0)
	_line("Le renne conduit sans un mot. À la radio, un vieil air de Noël.", 4.0, true)
	_line("Renne : Alors c'est toi, le nouveau lutin des cubes ?", 3.5)
	_line("Renne : Le dernier... on ne l'a jamais revu.", 3.5)
	_talk.tween_interval(0.8)
	_line("Renne : Terminus. L'usine est derrière ce portail.", 3.0)
	_line("Renne : Le code ? Le Père Noël le cache toujours sous quelque chose...", 4.0)
	_line("Renne : Allez, descends. Il n'aime pas attendre.", 2.6)
	_talk.tween_property(_fade, "color:a", 1.0, 0.8)
	_talk.tween_callback(_finish)


## Ajoute une réplique à la timeline : affichée pendant hold secondes.
func _line(text: String, hold: float, narration := false) -> void:
	_talk.tween_callback(_say.bind(text, narration))
	_talk.tween_interval(hold)
	_talk.tween_callback(_say.bind("", false))
	_talk.tween_interval(0.4)


func _say(text: String, narration: bool) -> void:
	_subtitle.text = text
	_subtitle.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8) if narration else Color.WHITE)


## Entrée : on passe directement à l'arrivée.
func skip() -> void:
	_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	for tween: Tween in [_drive, _talk]:
		if tween:
			tween.kill()
	car.position.z = STOP_Z
	_last_z = STOP_Z
	_staring = true
	_subtitle.text = ""
	for bar in _bars:
		bar.visible = false
	_fade.color.a = 1.0
	Sound.play("door", -2.0)
	finished.emit()
	var t := create_tween()
	t.tween_interval(0.3)
	t.tween_property(_fade, "color:a", 0.0, 0.9)
	t.tween_callback(_ui.queue_free)
	# Le moteur s'arrête peu après. Le renne, lui, reste là... et te regarde.
	var e := create_tween()
	e.tween_interval(3.0)
	e.tween_property(_engine, "volume_db", -60.0, 2.0)
	e.tween_callback(_engine.stop)


## Le menu pause met le trajet en pause.
func set_paused(value: bool) -> void:
	_paused = value
	for tween: Tween in [_drive, _talk]:
		if tween == null or not tween.is_valid():
			continue
		if value:
			tween.pause()
		else:
			tween.play()


func _unhandled_input(event: InputEvent) -> void:
	if _done or _paused:
		return
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var key := (event as InputEventKey).keycode
		if key == KEY_ENTER or key == KEY_KP_ENTER:
			get_viewport().set_input_as_handled()
			skip()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# Regarder autour de soi, assis dans la voiture
		var motion := event as InputEventMouseMotion
		var sens := 0.0025 * Settings.mouse_sensitivity
		_yaw = clampf(_yaw - motion.screen_relative.x * sens, deg_to_rad(-120), deg_to_rad(120))
		_pitch = clampf(_pitch - motion.screen_relative.y * sens, deg_to_rad(-50), deg_to_rad(40))
		_look.rotation = Vector3(_pitch, _yaw, 0)


func _process(delta: float) -> void:
	_time += delta
	var z := car.position.z
	if delta > 0.0:
		_speed = lerpf(_speed, (_last_z - z) / delta, clampf(delta * 8.0, 0.0, 1.0))
	_last_z = z
	for w: Node3D in _wheels:
		w.rotation.x -= _speed * delta / WHEEL_RADIUS
	# La voiture vibre un peu sur la neige
	var shake := clampf(_speed / 5.0, 0.0, 1.0)
	car.position.y = (sin(_time * 17.0) * 0.006 + sin(_time * 5.3) * 0.01) * shake
	car.rotation.z = sin(_time * 3.1) * 0.006 * shake
	_engine.pitch_scale = 0.75 + clampf(_speed, 0.0, 8.0) * 0.06
	_update_head(delta)


## En roulant, le renne regarde la route. Garé, il tourne la tête vers le lutin...
## et continue de le suivre des yeux, même quand il est descendu de la voiture.
func _update_head(delta: float) -> void:
	var target := Basis(Vector3.UP, sin(_time * 0.7) * 0.12)
	if _staring:
		var who: Node3D = watch_target if _done else camera
		if who and is_instance_valid(who):
			var parent := _head.get_parent() as Node3D
			var parent_basis := parent.global_transform.basis.orthonormalized()
			var dir := parent_basis.inverse() * (who.global_position - _head.global_position)
			if dir.length() > 0.01:
				target = Basis.looking_at(dir.normalized(), Vector3.UP)
	_head.basis = _head.basis.slerp(target, clampf(delta * 2.5, 0.0, 1.0))


# --- Bandes noires, sous-titres, fondu ---------------------------------------------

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

	var hint := UIStyle.label("Souris : regarder   |   Entrée : passer", 16, Color(1, 1, 1, 0.6), 4)
	hint.set_anchors_preset(Control.PRESET_FULL_RECT)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	hint.offset_right = -24
	hint.offset_bottom = -28
	_ui.add_child(hint)
	_bars.append(hint)  # caché en même temps que les bandes

	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_fade)
