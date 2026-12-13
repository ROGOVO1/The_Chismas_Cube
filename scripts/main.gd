extends Node3D
## The game: walk around the warehouse and outside, order cubes at the terminal,
## solve them at the station and send them to Santa.
##
## Modes:
##   WALK     : the elf walks (WASD + mouse). E uses what they are looking at.
##   SOLVE    : the camera circles the cube, which is turned with the mouse. E to leave.
##   CUTSCENE : waking up, the ride by car (see arrival.gd), going home.
##   KEYPAD   : the gate's code keypad is open.
##   TERMINAL : the order terminal's screen is open.
##   ARCADE   : the break corner's arcade game is open (arcade_ui.gd). Esc leaves.
##
## A cube's journey: ordered at the terminal -> rides the incoming belt through the
## back hatch -> lifted onto the station -> solved -> lowered onto the outgoing belt ->
## through the "TO SANTA" hatch -> a letter from Santa. Ordering a new cube while one
## waits on the station throws that one into the scrap bin.
##
## A day: the elf wakes up at home -> the car to the warehouse -> cubes until the day's
## quota of gold is earned -> the reindeer is called at the terminal -> its car waits in
## front of the gate -> E on it: home, and the next day begins (the scene starts again).

enum Mode { WALK, SOLVE, CUTSCENE, KEYPAD, TERMINAL, ARCADE, TALK }
## Where the cube is
enum Station { EMPTY, INCOMING, READY, OUTGOING, SCRAPPING }

const SCRAMBLE_MOVES := {2: 10, 3: 20, 4: 35, 5: 50}
const EASY_SCRAMBLE_MOVES := {2: 3, 3: 4, 4: 5, 5: 6}  ## Easy mode: only a few turns
const DRAG_THRESHOLD := 12.0
const CUBIE_SIZE := 0.25          ## Size of a cubie, in metres
const CUBE_LAYER := 2             ## Collision layer of the cube (see rubik_cube.gd)
const PLAYER_START := Vector3(0, 0.1, 7.0)
const USE_DISTANCE := 2.8
## The second day: s of solving (after the collapse) before the frightened elf comes
const WITNESS_DELAY := 12.0
const WITNESS_LINE := "I saw what happened... Please, tell me I'm going to be all right."
const WITNESS_ANSWERS := ["What are you talking about, twin?", "Yes. You'll be all right."]
## The end of the second day: Hollis comes to the elf
const SUMMONS_LINES := ["Hey. I need you tonight.", "Come behind the warehouse. I need to talk to you."]
## The night before day 3, behind the warehouse (the runner's line only if it was heard)
const NIGHT_LINES := [
	"You came. Good. Keep your voice down: sound carries out here.",
	"That elf didn't die of a heart attack. No elf ever has. I checked.",
	"And the others never stopped working. Not one of them looked up. As if they'd seen it before.",
	"I'm staying out here tonight. I want to see who comes out after dark.",
	"Go home. Come to work tomorrow like nothing happened. And don't tell Santa we talked.",
]
const NIGHT_RUNNER_LINE := "Your first night here, someone ran at you in the snow, didn't they? I found the tracks. They start in the middle of nowhere... and stop right where you stood."
const MEET_DISTANCE := 3.2  ## m: this close to Hollis, at night, they talk
const HOVER := 0.5                ## The cube floats this high above the station...
const HELD_LIFT := 0.5            ## ...and rises this much higher while the elf solves it
const CUBE_LIGHT := 1.3           ## The lamp that lights the cube while it is solved
const OUTSIDE_FOG := Color(0.85, 0.88, 0.93)
const INSIDE_FOG := Color(0.02, 0.02, 0.03)

var mode := Mode.WALK
var station := Station.EMPTY
var paused := false

var player: Player
var warehouse: Warehouse
var outside: Outside
var gate: Gate
var arrival: Arrival
var pickup: Pickup  ## the reindeer's car, called at the end of the day
var runner: Runner  ## the first evening, someone runs at the elf on the way to the car
var victim: Victim  ## the second day: the elf by the fire (it collapses as the elf comes in)
var detective: Detective  ## the second day, once Santa has sent them: by the body
var collapse: Collapse  ## the second morning's cutscene, while it plays
var witness: Witness  ## the second day, the frightened elf who comes to the station
var dialogue: DialogueUI  ## a conversation, with answers to choose (Mode.TALK)
var _solve_time := 0.0  ## s spent solving on the second day, after the collapse
var _talk_return := Mode.WALK  ## the mode to go back to after a conversation
var _talk_view := Vector2.ZERO  ## the elf's yaw and pitch, turning to whoever talks
var _talk_from := Transform3D()  ## the solve camera, as the conversation started
var _talk_fov := 50.0
var _talk_blend := 1.0  ## 0 -> 1: the solve camera glides to the elf's eyes
var _talk_tween: Tween
var _talk_point := Callable()  ## who the elf talks to: the point their eyes turn to
var _summons := false  ## Hollis is coming to the elf (the end of the second day)
var _summons_tween: Tween
var _night_talk := false  ## the night's conversation has started
# Outside: the winter day's light and haze... or the night's (_make_night())
var _outside_ambient := 0.75
var _outside_fog := OUTSIDE_FOG
var _outside_density := 0.012
var env: Environment
var sun: DirectionalLight3D
var solve_camera: Camera3D

var cube: RubikCube
var current_size := 2
var cube_home := Vector3.ZERO

# Solve camera (it circles the cube)
var yaw := 0.0
var pitch := -0.35
var distance := 2.0
var _cam_distance := 2.0
var _blend := 1.0
var _blend_from := Transform3D()
var _time := 0.0
var _hover := 0.0   ## 0 -> 1: the cube starts floating up and down slowly
var _held := 0.0    ## 0 -> 1: the cube rises (and a lamp lights it) while it is solved
var _cube_light: SpotLight3D
var _inside := 0.0  ## 0 outside -> 1 in the warehouse (fades the fog and the light)
var _told_to_order := false
var model_room: ModelRoom          ## built the first time the elf goes there (Shift + `)
var house: House                   ## where the elf wakes up, every day
var _fade: ColorRect               ## black, over the game (waking up, leaving the house)
var _day_title: Label              ## "DAY 2", over the black (waking up, going home)
var _wake_tween: Tween
var _home_tween: Tween
var _back_from_room := Transform3D()  ## where the elf was before going to the model room

# The mouse in solve mode
var _drag_start := Vector2.ZERO
var _drag_body: Node = null
var _drag_normal := Vector3.ZERO
var _drag_point := Vector3.ZERO
var _drag_used := false
var _orbiting := false

# Interface
var money_label: Label
var quota_label: Label
var top_hud: Control  ## the gold and the day's quota
var walk_hud: Control
var prompt_label: Label
var hint_label: Label
var solve_ui: Control
var status_label: Label
var send_button: Button
var hint_button: Button  ## (easy mode only)
var letter_panel: PanelContainer
var letter_label: Label
## Benji on the radio, at the station (B): which step of the cube to do, and how
## (cube_coach.gd). Shown in solve mode, top right, while _radio_open.
var radio_panel: PanelContainer
var _radio_open := false
var _radio_step := -1          ## the step read (-1: the one the cube is at, followed live)
var _radio_notation := false   ## the notation guide is shown instead of the step
var _radio_front := Vector3i.ZERO  ## the face in front of the camera, last time it was told
var _radio_title: Label
var _radio_view: Label
var _radio_text: RichTextLabel
var _radio_notation_button: Button
var _flash: ColorRect          ## white, for a moment (Benji's scare)
var _freeze_label: Label       ## "FREEZE!"
var _scare_tween: Tween
## cube.history's size when the cube reached the last step (the twist), or -1: see
## _coach_advice().
var _twist_start := -1
var pause_root: Control
var pause_box: VBoxContainer
var keypad: KeypadUI
var terminal: TerminalUI
var arcade: ArcadeUI  ## ELF EXPRESS '96, in the break corner (Mode.ARCADE)
var message_label: Label
var _message_tween: Tween
var _hint_time := 14.0
var _letter_tween: Tween
var wind: AudioStreamPlayer
var hum: AudioStreamPlayer


func _ready() -> void:
	randomize()
	Player.ensure_input_actions()
	_build_environment()
	if GameState.night:
		_make_night()

	warehouse = Warehouse.new()
	add_child(warehouse)
	outside = Outside.new()
	add_child(outside)
	gate = Gate.new()
	add_child(gate)
	gate.keypad_requested.connect(_open_keypad)
	gate.mat_moved.connect(func(): _show_message("There was a piece of paper under the mat..."))
	if GameState.gate_open:
		gate.open(true)

	player = Player.new()
	# While the gate is locked, the game starts outside, in front of the gate.
	player.position = PLAYER_START if GameState.gate_open else Gate.ARRIVAL_SPOT
	add_child(player)
	outside.follow_target = player
	warehouse.crew.watch_target = player.camera  # the elves stare at the player's eyes
	warehouse.benji.watch_target = player.camera
	# The first day, Benji is hiding by the door, waiting for the elf to come in (unless
	# the day starts in the warehouse: the game was left after the gate was opened).
	warehouse.benji.set_waiting(GameState.day == 1 and not GameState.met_benji
		and not (GameState.arrived and GameState.gate_open))
	gate.watch_target = player.camera  # the security camera follows the elf
	if GameState.day == 2:
		_build_day_two()
	if GameState.night:
		_add_night_detective()

	solve_camera = Camera3D.new()
	solve_camera.fov = 50.0
	solve_camera.near = 0.02
	add_child(solve_camera)
	# A soft lamp just above the solve camera: it lights the cube, and only the cube
	_cube_light = SpotLight3D.new()
	_cube_light.light_color = Color(1.0, 0.96, 0.9)
	_cube_light.light_energy = 0.0
	_cube_light.light_specular = 0.3
	_cube_light.spot_attenuation = 0.0  # as bright at any distance (it fades at the end of its range)
	_cube_light.position = Vector3(0, 0.25, 0)
	_cube_light.visible = false
	solve_camera.add_child(_cube_light)

	# The cube only shows up once it has been ordered
	cube = RubikCube.new()
	cube.visible = false
	add_child(cube)
	cube.solved.connect(_on_cube_solved)
	cube.move_finished.connect(_on_move_finished)

	_build_ui()
	GameState.money_changed.connect(func(_m): _refresh_ui())
	GameState.sizes_changed.connect(_on_sizes_changed)
	GameState.day_changed.connect(_refresh_ui)
	Settings.changed.connect(_apply_settings)
	_apply_settings()
	_refresh_ui()

	# Ambient sounds: soft music (not at night), the wind outside, the hum of the warehouse inside
	if GameState.night:
		Sound.stop_music(1.0)
	else:
		Sound.play_music("music_box", -16.0, 3.0)
	wind = Sound.make_loop_player("wind", self, -30.0)
	hum = Sound.make_loop_player("hum", self, -40.0)

	if GameState.night:
		_start_night()  # the night before day 3: back to the warehouse, to meet Hollis
	elif not GameState.arrived:
		_wake_up()  # a new day: waking up at home, then the car
	else:
		_set_mode(Mode.WALK, false)
		if not GameState.gate_open:
			_show_message("The warehouse gate is locked. You need the code...")


# --- Waking up at home -------------------------------------------------------------

## Every day begins in bed: "DAY 2" on the black screen, the alarm clock rings, the eyes
## open (and blink), the elf sits up on the edge of the bed, then stands. Enter skips it.
func _wake_up() -> void:
	house = House.new()
	add_child(house)
	house.left.connect(_on_left_house)
	player.global_transform = house.wake_spot()
	player.camera.current = true
	_set_mode(Mode.CUTSCENE, false)
	# The head's places, seen from the elf's body (standing beside the bed)
	var body := player.global_transform.affine_inverse()
	var lying := body * house.lying_eyes()
	var sitting := body * house.sitting_eyes()
	var standing := Transform3D(Basis(), Vector3(0, Player.EYE_HEIGHT, 0))
	player.head.transform = lying
	_fade.color.a = 1.0
	_day_title.text = "DAY %d\n\nQuota: %d gold" % [GameState.day, GameState.quota()]
	_day_title.modulate.a = 0.0
	var move := func(k: float, from: Transform3D, to: Transform3D) -> void:
		player.head.transform = from.interpolate_with(to, k)
	var t := create_tween()
	_wake_tween = t
	t.tween_property(_day_title, "modulate:a", 1.0, 0.8)
	t.tween_interval(0.6)
	for i in 3:  # the alarm clock
		t.tween_callback(Sound.play.bind("beep", -10.0))
		t.tween_interval(0.45)
	t.tween_interval(0.4)
	t.tween_property(_day_title, "modulate:a", 0.0, 0.6)
	t.tween_property(_fade, "color:a", 0.4, 1.4)  # the eyes open...
	t.tween_property(_fade, "color:a", 1.0, 0.15)  # ...blink...
	t.tween_property(_fade, "color:a", 0.0, 0.6)
	t.tween_interval(0.8)
	t.tween_method(move.bind(lying, sitting), 0.0, 1.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_interval(0.5)
	t.tween_method(move.bind(sitting, standing), 0.0, 1.0, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(_on_woke_up)


func _on_woke_up() -> void:
	_wake_tween = null
	_fade.color.a = 0.0
	_day_title.modulate.a = 0.0
	player.head.transform = Transform3D(Basis(), Vector3(0, Player.EYE_HEIGHT, 0))
	_hint_time = 14.0
	_set_mode(Mode.WALK, false)
	_show_message("Day %d. Santa's quota: %d gold. The car is waiting outside." % [GameState.day, GameState.quota()])


## E on the door: the screen goes black, and the elf is in the reindeer's car.
func _on_left_house() -> void:
	_set_mode(Mode.CUTSCENE, false)
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.6)
	t.tween_callback(_go_to_car)


func _go_to_car() -> void:
	house.queue_free()
	house = null
	player.position = Gate.ARRIVAL_SPOT
	_inside = 0.0
	_fade.color.a = 0.0  # (the ride fades in from black by itself)
	_start_arrival()


# --- Arrival and gate -------------------------------------------------------------

func _start_arrival() -> void:
	arrival = Arrival.new()
	add_child(arrival)
	arrival.watch_target = player.camera
	arrival.finished.connect(_on_arrival_finished)
	arrival.gone.connect(_on_arrival_gone)
	outside.follow_target = arrival.car  # the snow falls around the car
	gate.watch_target = arrival.camera   # the security camera follows the car
	_set_mode(Mode.CUTSCENE, false)
	arrival.start()


## The elf got out: they stand next to the car, facing it (to watch the reindeer leave).
func _on_arrival_finished() -> void:
	GameState.mark_arrived()
	outside.follow_target = player
	gate.watch_target = player.camera
	player.position = Gate.ARRIVAL_SPOT
	player.rotation.y = deg_to_rad(95.0)
	_hint_time = 14.0
	_set_mode(Mode.WALK, false)


## The car vanished into the sky: the elf is alone in front of the gate.
func _on_arrival_gone() -> void:
	arrival = null
	if gate.is_open:
		_show_message("Earn %d gold for Santa, then call the reindeer at the terminal." % GameState.quota())
	else:
		_show_message("The gate is locked. You need the code...")


# --- Benji, at the door -------------------------------------------------------------

## The first day, as the elf steps through the door: Benji jumps out of the dark, his
## revolver an inch from the elf's face. A flash, a shout, the camera shakes... then black,
## and he is back at his spot, embarrassed (benji.gd). Only once (GameState.met_benji).
func _benji_scare() -> void:
	_set_mode(Mode.CUTSCENE, false)
	player.velocity = Vector3.ZERO
	warehouse.benji.scare(player.camera)
	GameState.mark_met_benji()
	Sound.play("scare", -1.0)
	Sound.play("boom", -9.0)
	_flash.color.a = 0.85
	_freeze_label.modulate.a = 1.0
	var t := create_tween()
	_scare_tween = t
	t.tween_property(_flash, "color:a", 0.0, 0.35)
	t.parallel().tween_method(_shake_camera, 1.0, 0.0, 1.4)
	t.tween_property(_fade, "color:a", 1.0, 0.2)
	t.parallel().tween_property(_freeze_label, "modulate:a", 0.0, 0.2)
	t.tween_callback(warehouse.benji.settle)
	t.tween_interval(0.5)
	t.tween_property(_fade, "color:a", 0.0, 0.6)
	t.tween_callback(_after_scare)


## The camera trembles, less and less (k: 1 -> 0).
func _shake_camera(k: float) -> void:
	var amount := 0.035 * k * k
	player.camera.h_offset = randf_range(-amount, amount)
	player.camera.v_offset = randf_range(-amount, amount)


func _after_scare() -> void:
	_scare_tween = null
	player.camera.h_offset = 0.0
	player.camera.v_offset = 0.0
	_set_mode(Mode.WALK, false)
	_show_message("Benji: \"Sorry! Sorry! I thought you were... never mind. I'm Benji. Benji Pell. "
		+ "Cubes giving you trouble? Press %s at the station: I'll talk you through it on the radio.\""
		% Player.key_label(KEY_B), 9.0)


# --- The end of the day: the reindeer comes back ---------------------------------------

## The quota is met: the "call the reindeer" button of the terminal.
func _on_call_reindeer() -> void:
	if mode != Mode.TERMINAL or pickup or not GameState.quota_met():
		return
	terminal.show_called()
	pickup = Pickup.new()
	add_child(pickup)
	pickup.watch_target = player.camera
	pickup.parked.connect(_on_pickup_parked)
	_refresh_ui()
	await get_tree().create_timer(1.2).timeout
	if mode == Mode.TERMINAL:
		_set_mode(Mode.WALK, false)
	_show_message("The reindeer is on its way. Its car will wait in front of the gate.")


func _on_pickup_parked() -> void:
	_refresh_ui()
	_show_message("A honk outside: the reindeer is waiting in front of the gate.")


## The first evening, once the reindeer is called: as the elf steps out of the warehouse,
## someone comes running at them from the dark (runner.gd). Only once.
func _should_hear_runner() -> bool:
	return GameState.day == 1 and not GameState.heard_runner and runner == null and pickup != null \
		and not player.is_inside() and not ModelRoom.contains(player.global_position)


func _start_runner() -> void:
	GameState.mark_heard_runner()
	var r := Runner.new()
	r.target = player
	add_child(r)
	r.finished.connect(_on_runner_finished.bind(r))
	r.start(pickup.car.global_position)
	runner = r


## It reached the elf, breathed... and there was nobody.
func _on_runner_finished(r: Runner) -> void:
	r.queue_free()
	if runner == r:
		runner = null


# --- The second morning: an elf collapses by the fire ------------------------------------

## The second day, an elf warms its hands at the fire near the door. If the elf has already
## seen it die (the day started again after the cutscene), it lies there, and the detective
## Santa sent stands over it.
func _build_day_two() -> void:
	victim = Victim.new()
	add_child(victim)
	if GameState.saw_collapse:
		victim.lie()
		_add_detective()


func _add_detective() -> void:
	if detective:
		return
	detective = Detective.new()
	detective.watch_target = player.camera
	add_child(detective)


## As the elf comes into the warehouse, the second morning (only once).
func _should_collapse() -> bool:
	return victim != null and collapse == null and not GameState.saw_collapse \
		and player.is_inside() and player.global_position.distance_to(Victim.SPOT) < 8.0


## The elf by the fire collapses; the elf calls Santa; one hour later, the detective is
## there (collapse.gd). Saved at once: if the game is left now, the body is there next time.
func _start_collapse() -> void:
	GameState.mark_saw_collapse()
	_set_mode(Mode.CUTSCENE, false)
	player.velocity = Vector3.ZERO
	if _message_tween:
		_message_tween.kill()
	message_label.modulate.a = 0.0
	collapse = Collapse.new()
	collapse.player = player
	collapse.victim = victim
	collapse.detective_arrives.connect(_add_detective)
	collapse.finished.connect(_on_collapse_finished)
	add_child(collapse)
	collapse.start()


func _on_collapse_finished() -> void:
	collapse.queue_free()
	collapse = null
	_hint_time = 0.0
	_set_mode(Mode.WALK, false)
	Sound.play_music("music_box", -18.0, 4.0)
	if detective:
		_talk_to_detective()  # (their first words: who they are)


func _talk_to_detective() -> void:
	_show_message("The detective: \"%s\"" % detective.talk(), 8.0)


# --- The second day: a frightened elf comes to the station --------------------------------

## The second day, after the collapse: once the elf has been solving for a while, one of
## the others comes to them, slowly (witness.gd). Once (GameState.witness_answer).
func _update_witness(delta: float) -> void:
	if GameState.day != 2 or not GameState.saw_collapse or GameState.witness_answer != 0 or collapse:
		return
	if not is_instance_valid(witness):
		if mode == Mode.SOLVE:
			_solve_time += delta
			if _solve_time > WITNESS_DELAY:
				witness = Witness.new()
				witness.player = player
				add_child(witness)
		return
	witness.come_close = mode == Mode.SOLVE
	if witness.wants_to_talk():
		_start_witness_talk()


## It is there, beside the elf: the camera turns to it (gliding from the cube, if the elf
## was solving), and it speaks.
func _start_witness_talk() -> void:
	_talk_return = mode
	_set_mode(Mode.TALK, false)
	player.velocity = Vector3.ZERO
	witness.come_close = false
	witness.talk()
	_talk_point = witness.face_point
	_talk_view = Vector2(player.rotation.y, player.get_pitch())
	if solve_camera.current:
		_talk_from = solve_camera.global_transform
		_talk_fov = solve_camera.fov
		_talk_blend = 0.0
	else:
		_talk_blend = 1.0
	if _message_tween:
		_message_tween.kill()
	message_label.modulate.a = 0.0
	dialogue.close()
	_talk_tween = create_tween()
	_talk_tween.tween_interval(1.0)
	_talk_tween.tween_callback(dialogue.ask.bind("The elf", WITNESS_LINE, WITNESS_ANSWERS))


## The elf's eyes turn to whoever talks to them (_talk_point: the frightened elf, Hollis);
## from the cube, the solve camera glides there first.
func _update_talk_camera(delta: float) -> void:
	if _talk_point.is_valid():
		var want: Vector2 = player.view_toward(_talk_point.call())
		var k := 1.0 - exp(-5.0 * delta)
		_talk_view = Vector2(lerp_angle(_talk_view.x, want.x, k), lerpf(_talk_view.y, want.y, k))
		player.set_view(_talk_view.x, _talk_view.y)
	if _talk_blend < 1.0:
		_talk_blend = minf(_talk_blend + delta / 0.9, 1.0)
		var s := smoothstep(0.0, 1.0, _talk_blend)
		solve_camera.global_transform = _talk_from.interpolate_with(player.camera.global_transform, s)
		solve_camera.fov = lerpf(_talk_fov, player.camera.fov, s)
		if _talk_blend >= 1.0:
			player.camera.current = true
			solve_camera.fov = _talk_fov


## 0: "What are you talking about, twin?" (it walks away crying); 1: "Yes. You'll be all
## right." ("Thank you."). Saved: it does not come again.
func _on_witness_answer(index: int) -> void:
	if mode != Mode.TALK or not is_instance_valid(witness):
		return
	var kind := index == 1
	GameState.mark_witness(2 if kind else 1)
	witness.answer(kind)
	dialogue.say("You", WITNESS_ANSWERS[index])
	_talk_tween = create_tween()
	_talk_tween.tween_interval(2.0)
	if kind:
		_talk_tween.tween_callback(dialogue.say.bind("The elf", "...Thank you."))
	else:
		_talk_tween.tween_callback(dialogue.say.bind("", "(Its face crumples. It hides it in its hands, turns away, and walks off, sobbing.)"))
	_talk_tween.tween_interval(3.2)
	_talk_tween.tween_callback(_end_witness_talk)


## Back to the cube (if it is still on the station), or to walking.
func _end_witness_talk() -> void:
	_talk_tween = null
	dialogue.close()
	if _talk_blend < 1.0:  # (cannot happen: the camera got there long ago)
		_talk_blend = 1.0
		player.camera.current = true
		solve_camera.fov = _talk_fov
	if _talk_return == Mode.SOLVE and station == Station.READY:
		_set_mode(Mode.SOLVE, false)
	else:
		_set_mode(Mode.WALK, false)


# --- The end of the second day: Hollis needs the elf tonight -----------------------------

## Once the reindeer is called, the second day, Hollis leaves the body and walks over to
## the elf (only once: GameState.hollis_asked).
func _should_summon() -> bool:
	return mode == Mode.WALK and GameState.day == 2 and not GameState.hollis_asked and pickup != null \
		and detective != null and player.is_inside() and not detective.is_walking()


func _start_summons() -> void:
	GameState.mark_hollis_asked()
	_summons = true
	_set_mode(Mode.CUTSCENE, false)
	player.velocity = Vector3.ZERO
	if _message_tween:
		_message_tween.kill()
	message_label.modulate.a = 0.0
	_talk_view = Vector2(player.rotation.y, player.get_pitch())
	_talk_point = detective.head_point
	_talk_blend = 1.0
	# Round the body, to the open floor, then straight to the elf (they stop 1.3 m away)
	var feet := player.global_position
	var last: Vector3 = Detective.OUT_PATH[Detective.OUT_PATH.size() - 1]
	var away := Vector3(last.x - feet.x, 0, last.z - feet.z)
	if away.length() < 0.1:
		away = Vector3.BACK
	var stop := feet + away.normalized() * 1.3
	var path: Array[Vector3] = []
	for p: Vector3 in Detective.OUT_PATH:
		path.append(p)
	path.append(Vector3(stop.x, 0, stop.z))
	detective.walk(path, feet)
	detective.arrived.connect(_on_summons_arrived, CONNECT_ONE_SHOT)


func _on_summons_arrived() -> void:
	if not _summons:
		return
	var t := create_tween()
	_summons_tween = t
	t.tween_callback(dialogue.say.bind("Detective Hollis", SUMMONS_LINES[0]))
	t.tween_interval(3.0)
	t.tween_callback(dialogue.say.bind("Detective Hollis", SUMMONS_LINES[1]))
	t.tween_interval(4.4)
	t.tween_callback(_end_summons)


## They walk back to the body; the elf can go home.
func _end_summons() -> void:
	_summons_tween = null
	_summons = false
	dialogue.close()
	detective.go_home()
	_set_mode(Mode.WALK, false)
	_show_message("Tonight. Behind the warehouse...", 5.0)


## Enter: what they said, written; they are back at the body (or walking back to it).
func _skip_summons() -> void:
	var came := _summons_tween != null
	if _summons_tween:
		_summons_tween.kill()
		_summons_tween = null
	if detective.arrived.is_connected(_on_summons_arrived):
		detective.arrived.disconnect(_on_summons_arrived)
	_summons = false
	dialogue.close()
	if came:
		detective.go_home()
	else:
		detective.put_home()
	_set_mode(Mode.WALK, false)
	_show_message("Hollis: \"%s %s\"" % [SUMMONS_LINES[0], SUMMONS_LINES[1]], 8.0)


# --- The night before day 3 -------------------------------------------------------------

## The night: a dark sky, a cold moon, dark blue haze outside.
func _make_night() -> void:
	var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
	sky_mat.sky_top_color = Color(0.01, 0.012, 0.03)
	sky_mat.sky_horizon_color = Color(0.05, 0.06, 0.1)
	sky_mat.ground_horizon_color = Color(0.05, 0.06, 0.09)
	sky_mat.ground_bottom_color = Color(0.02, 0.02, 0.03)
	sky_mat.sun_angle_max = 4.0  # (the moon: a small disk, no wide glow)
	sun.light_color = Color(0.6, 0.7, 1.0)
	sun.light_energy = 0.25
	sun.rotation_degrees = Vector3(-38, 150, 0)
	_outside_ambient = 0.3
	_outside_fog = Color(0.03, 0.04, 0.07)
	_outside_density = 0.025
	env.ambient_light_energy = _outside_ambient
	env.fog_light_color = _outside_fog
	env.fog_density = _outside_density


## Hollis, behind the warehouse, in the dark.
func _add_night_detective() -> void:
	detective = Detective.new()
	detective.night = true
	detective.watch_target = player.camera
	add_child(detective)


## "THE NIGHT BEFORE DAY 3" on the black, then the elf is in front of the gate, in the
## dark. Enter skips the title.
func _start_night() -> void:
	player.position = Gate.ARRIVAL_SPOT
	player.rotation.y = 0.0  # (facing the gate)
	if not gate.is_open:
		gate.open(true)  # (it was opened on the first day: the way in, behind it)
	player.camera.current = true
	_inside = 0.0
	_set_mode(Mode.CUTSCENE, false)
	_fade.color.a = 1.0
	_day_title.text = "THE NIGHT BEFORE DAY 3\n\nYou couldn't sleep.\nYou walked back through the forest, to the warehouse..."
	_day_title.modulate.a = 0.0
	var t := create_tween()
	_wake_tween = t
	t.tween_property(_day_title, "modulate:a", 1.0, 0.8)
	t.tween_interval(3.4)
	t.tween_property(_day_title, "modulate:a", 0.0, 0.6)
	t.tween_property(_fade, "color:a", 0.0, 1.6)
	t.tween_callback(_on_night_started)


func _on_night_started() -> void:
	_wake_tween = null
	_fade.color.a = 0.0
	_day_title.modulate.a = 0.0
	_hint_time = 14.0
	_set_mode(Mode.WALK, false)
	_show_message("Hollis is waiting behind the warehouse.", 6.0)


## Close enough to Hollis, at night: they talk.
func _should_meet_hollis() -> bool:
	if mode != Mode.WALK or not GameState.night or detective == null or _night_talk:
		return false
	var to := detective.feet() - player.global_position
	return Vector2(to.x, to.z).length() < MEET_DISTANCE


## Hollis tells the elf what they found (one line after the other), then the elf goes home.
func _start_night_talk() -> void:
	if _night_talk:
		return
	_night_talk = true
	_talk_return = Mode.WALK
	_set_mode(Mode.TALK, false)
	player.velocity = Vector3.ZERO
	_talk_view = Vector2(player.rotation.y, player.get_pitch())
	_talk_point = detective.head_point
	_talk_blend = 1.0
	detective.face(player.global_position)
	if _message_tween:
		_message_tween.kill()
	message_label.modulate.a = 0.0
	var lines: Array = NIGHT_LINES.duplicate()
	if GameState.heard_runner:
		lines.insert(3, NIGHT_RUNNER_LINE)
	var t := create_tween()
	_talk_tween = t
	t.tween_interval(0.8)
	for line: String in lines:
		t.tween_callback(dialogue.say.bind("Detective Hollis", line))
		t.tween_interval(2.2 + line.length() / 15.0)  # (the time to read it)
	t.tween_callback(_end_night)


## Black: the elf walks home... and the next time, it is day 3's morning.
func _end_night() -> void:
	_talk_tween = null
	dialogue.close()
	_set_mode(Mode.CUTSCENE, false)
	var t := create_tween()
	_home_tween = t
	t.tween_property(_fade, "color:a", 1.0, 1.2)
	t.tween_callback(_night_over)
	t.tween_property(_day_title, "modulate:a", 1.0, 0.6)
	t.tween_interval(3.5)
	t.tween_property(_day_title, "modulate:a", 0.0, 0.6)
	t.tween_interval(0.4)
	t.tween_callback(get_tree().reload_current_scene)


func _night_over() -> void:
	_day_title.text = "You walk home through the dark forest.\n\nYou don't sleep much."
	GameState.end_night()  # (saved: tomorrow morning, day 3)


## E on the parked car: the elf gets in, the screen goes black... and the next day begins.
func _go_home() -> void:
	if pickup == null or not pickup.is_parked or mode != Mode.WALK:
		return
	if runner:
		runner.stop()  # (it had not reached the elf yet)
		runner = null
	_set_mode(Mode.CUTSCENE, false)
	Sound.play("door", -2.0)
	var t := create_tween()
	_home_tween = t
	t.tween_property(_fade, "color:a", 1.0, 0.8)
	t.tween_callback(_end_of_day)
	t.tween_property(_day_title, "modulate:a", 1.0, 0.6)
	t.tween_interval(4.0)
	t.tween_property(_day_title, "modulate:a", 0.0, 0.6)
	t.tween_interval(0.4)
	t.tween_callback(get_tree().reload_current_scene)  # tomorrow: in bed again


func _end_of_day() -> void:
	_day_title.text = "DAY %d COMPLETE\n\nGold earned: %d   (quota: %d)\n\nThe reindeer drives you home through the dark forest..." \
		% [GameState.day, GameState.day_earned, GameState.quota()]
	GameState.next_day()  # (saved at once)


func _open_keypad() -> void:
	if gate.is_open:
		return
	keypad.open()
	_set_mode(Mode.KEYPAD)


func _on_code_submitted(entry: String) -> void:
	if not gate.check(entry):
		keypad.show_error()
		return
	keypad.show_success()
	GameState.mark_gate_open()
	await get_tree().create_timer(0.8).timeout
	if mode == Mode.KEYPAD:
		_set_mode(Mode.WALK, false)
	gate.open()
	_show_message("The gate opens... Welcome to Santa's warehouse.")


func _apply_settings() -> void:
	env.adjustment_enabled = true
	env.adjustment_brightness = Settings.brightness
	# Graphics quality (the rest, shared with the menu, is in settings.gd)
	env.ssao_enabled = Settings.quality == Settings.Quality.HIGH
	env.glow_enabled = Settings.quality != Settings.Quality.LOW
	_update_sun_shadows()


## The sun's shadows: 4 cascades outside, only 2 inside the warehouse (there, they just
## stop the sun from shining through the roof) or at lower quality.
func _update_sun_shadows() -> void:
	var fine := Settings.quality == Settings.Quality.HIGH and _inside < 0.5
	var cascades := DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if fine \
		else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	if sun.directional_shadow_mode != cascades:
		sun.directional_shadow_mode = cascades


# --- Sky, light -------------------------------------------------------------------

func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.4, 0.56, 0.78)
	sky_mat.sky_horizon_color = Color(0.82, 0.86, 0.92)
	sky_mat.ground_horizon_color = Color(0.85, 0.88, 0.92)
	sky_mat.ground_bottom_color = Color(0.78, 0.8, 0.84)
	var sky := Sky.new()
	sky.sky_material = sky_mat

	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.ssao_enabled = true
	env.fog_enabled = true
	env.fog_light_color = OUTSIDE_FOG
	env.fog_density = 0.012
	env.fog_sky_affect = 0.3
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.95, 0.88)
	sun.light_energy = 1.1
	sun.rotation_degrees = Vector3(-35, -40, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)


## Inside the warehouse it is dark: thick black fog, almost no ambient light. Outside,
## the pale winter haze. The two fade into each other at the door.
func _update_atmosphere(delta: float) -> void:
	# The model room: bright and clear. The house: dim and warm, the wind muffled outside.
	# Neither has the sun (they have their own lights) nor fog.
	var in_room := ModelRoom.contains(player.position)
	var at_home := House.contains(player.position)
	if sun.visible == (in_room or at_home):
		sun.visible = not (in_room or at_home)
	if in_room or at_home:
		env.fog_density = 0.0
		env.ambient_light_energy = 0.6 if in_room else 0.15
		var fade := clampf(delta * 2.0, 0.0, 1.0)
		wind.volume_db = lerpf(wind.volume_db, -60.0 if in_room else -30.0, fade)
		hum.volume_db = lerpf(hum.volume_db, -60.0, fade)
		return
	# (in the car, the light and the fog are the outside's; the cutscene in the warehouse keeps its own)
	var inside_now := player.is_inside() and (mode != Mode.CUTSCENE or collapse != null)
	_inside = move_toward(_inside, 1.0 if inside_now else 0.0, delta * 1.2)
	_update_sun_shadows()
	var t := smoothstep(0.0, 1.0, _inside)
	env.fog_light_color = _outside_fog.lerp(INSIDE_FOG, t)
	env.fog_density = lerpf(_outside_density, 0.03, t)
	env.ambient_light_energy = lerpf(_outside_ambient, 0.2, t)
	# The wind is loud outside, muffled in the warehouse and in the car. Inside, the
	# warehouse hums (louder and louder as the nights go by).
	var wind_target := -26.0 if mode == Mode.CUTSCENE else lerpf(-9.0, -26.0, t)
	var k := clampf(delta * 2.0, 0.0, 1.0)
	wind.volume_db = lerpf(wind.volume_db, wind_target, k)
	hum.volume_db = lerpf(hum.volume_db, lerpf(-40.0, -18.0 + GameState.dread() * 3.0, t), k)
	if inside_now and mode == Mode.WALK and station == Station.EMPTY and not _told_to_order and not GameState.night:
		_told_to_order = true
		_show_message("Order a cube at the terminal.")


# --- Cube ---------------------------------------------------------------------------

func _cube_width() -> float:
	return current_size * CUBIE_SIZE


func _default_distance() -> float:
	return _cube_width() * 2.6 + 0.5


func _min_distance() -> float:
	return _cube_width() * 1.4 + 0.3


func _max_distance() -> float:
	return _cube_width() * 3.5 + 1.2


## Where the cube floats: higher while the elf is solving it.
func _cube_center() -> Vector3:
	return cube_home + Vector3(0, HELD_LIFT * smoothstep(0.0, 1.0, _held), 0)


## Builds a new scrambled cube of this size (it is not shown yet).
func _build_cube(size: int) -> void:
	current_size = size
	cube.rotation = Vector3.ZERO
	cube.scale = Vector3.ONE * CUBIE_SIZE
	cube.build(size)
	_twist_start = -1
	cube.scramble((EASY_SCRAMBLE_MOVES if GameState.easy else SCRAMBLE_MOVES)[size])
	cube.set_corruption(GameState.dread())
	cube_home = Warehouse.STATION_TOP + Vector3(0, HOVER + _cube_width() / 2.0, 0)
	distance = _default_distance()
	send_button.disabled = true
	var text := "Solve the %dx%d cube (reward: %d gold)" % [size, size, GameState.reward_for(size)]
	if GameState.easy:
		text += "\nIt was only turned %d times. Stuck? Hint (H): it turns one move back." \
			% EASY_SCRAMBLE_MOVES[size]
	_set_status(text)


func _on_cube_solved() -> void:
	if station != Station.READY:
		return
	Sound.play("solved", -2.0)
	send_button.disabled = false
	_set_status("Cube solved! Send it to Santa.")


func _on_move_finished() -> void:
	if cube.is_scrambled:
		Sound.play("twist", -6.0, randf_range(0.9, 1.15))
	if station == Station.READY:
		send_button.disabled = not cube.is_solved()
		if radio_panel.visible:
			_refresh_radio()
		elif not cube.busy:
			_coach_advice()  # (follows the last step even with the radio off)


# --- The order terminal and the conveyor belts ------------------------------------------

func _open_terminal() -> void:
	terminal.open({
		"busy": station != Station.EMPTY and station != Station.READY,
		"has_cube": station == Station.READY,
		"cube_size": current_size,
		"cube_solved": station == Station.READY and cube.is_solved(),
		"reindeer_called": pickup != null,
	})
	_set_mode(Mode.TERMINAL)


func _on_order(size: int) -> void:
	if mode != Mode.TERMINAL:
		return
	if station != Station.EMPTY and station != Station.READY:
		terminal.show_error("STATION BUSY.")
		return
	if not GameState.is_unlocked(size):
		if not GameState.try_unlock(size):
			terminal.show_error("NOT ENOUGH GOLD (%d G NEEDED)." % GameState.price_for(size))
			return
		Sound.play("unlock", -8.0)
	var scrapping := station == Station.READY
	station = Station.SCRAPPING if scrapping else Station.INCOMING
	warehouse.set_station_state(Warehouse.StationState.BUSY)
	Sound.play("order", -2.0)
	terminal.show_accepted(size, scrapping)
	await get_tree().create_timer(0.9).timeout
	if mode == Mode.TERMINAL:
		_set_mode(Mode.WALK, false)
	if scrapping:
		await _scrap_cube()
	_send_in(size)


## The cube waiting on the station is thrown into the scrap bin.
func _scrap_cube() -> void:
	var start := cube.position
	var small := _cube_width() * 0.45
	var end := Warehouse.SCRAP_BIN + Vector3(0, 0.62 + small / 2.0, 0)
	var peak := (start + end) / 2.0 + Vector3(0, 1.0, 0)
	var t := create_tween().set_parallel()
	# A curve through `peak` (a quadratic Bezier curve)
	t.tween_method(func(k: float): cube.position = start.lerp(peak, k).lerp(peak.lerp(end, k), k), 0.0, 1.0, 0.9) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_property(cube, "rotation", Vector3(PI, TAU, PI / 2.0), 0.9)
	t.tween_property(cube, "scale", Vector3.ONE * CUBIE_SIZE * 0.45, 0.9)
	t.chain().tween_callback(func(): Sound.play("scrap", -2.0))
	t.tween_property(cube, "position:y", end.y - 0.2, 0.25)
	t.chain().tween_callback(func(): cube.visible = false)
	await t.finished


## A new cube comes in on the incoming belt, then the station lifts it up.
func _send_in(size: int) -> void:
	station = Station.INCOMING
	warehouse.set_station_state(Warehouse.StationState.BUSY)
	_build_cube(size)
	var w := _cube_width()
	var start := Vector3(Warehouse.IN_START.x, Warehouse.BELT_TOP + 0.02 + w / 2.0, Warehouse.IN_START.z)
	var stop_z := Warehouse.STATION_TOP.z - 0.9 - w / 2.0  # its front edge at the end of the belt
	cube.position = start
	cube.visible = true
	warehouse.set_belt(Warehouse.IN_BELT, true)
	var speed := Warehouse.BELT_SPEED
	# The rubber strips of the hatch swing out of the way just before the cube reaches them
	var reach := maxf(0.0, (Warehouse.IN_HATCH_Z - 0.25 - (start.z + w / 2.0)) / speed)
	var ride := create_tween()
	ride.tween_property(cube, "position:z", stop_z, (stop_z - start.z) / speed)
	ride.parallel().tween_callback(warehouse.swing_strips.bind(Warehouse.IN_BELT, (w + 0.5) / speed)).set_delay(reach)
	await ride.finished
	warehouse.set_belt(Warehouse.IN_BELT, false)
	var lift := create_tween()
	lift.tween_property(cube, "position", cube_home, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await lift.finished
	station = Station.READY
	_hover = 0.0
	warehouse.set_station_state(Warehouse.StationState.READY)
	Sound.play("unlock", -6.0)
	_show_message("A %dx%d cube has arrived. Solve it at the station." % [size, size])


## The solved cube goes down onto the outgoing belt and leaves through the "TO SANTA" hatch.
func _on_send_pressed() -> void:
	# Not while a move is still turning: the cube could arrive scrambled.
	if station != Station.READY or cube.has_pending_moves() or not cube.is_solved():
		return
	station = Station.OUTGOING
	warehouse.set_station_state(Warehouse.StationState.BUSY)
	send_button.disabled = true
	Sound.play("send")
	_set_mode(Mode.WALK, false)  # the elf watches it leave
	var w := _cube_width()
	var start := Vector3(Warehouse.STATION_TOP.x - 0.8 - w / 2.0, Warehouse.BELT_TOP + 0.02 + w / 2.0,
		Warehouse.STATION_TOP.z)
	var end_x := Warehouse.OUT_HATCH_X - 0.5 - w / 2.0  # just behind the wall, in the dark shed
	var down := create_tween()
	down.tween_property(cube, "position", start, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await down.finished
	warehouse.set_belt(Warehouse.OUT_BELT, true)
	var speed := Warehouse.BELT_SPEED
	var reach := maxf(0.0, ((start.x - w / 2.0) - (Warehouse.OUT_HATCH_X + 0.25)) / speed)
	var ride := create_tween()
	ride.tween_property(cube, "position:x", end_x, (start.x - end_x) / speed)
	ride.parallel().tween_callback(warehouse.swing_strips.bind(Warehouse.OUT_BELT, (w + 0.5) / speed)).set_delay(reach)
	await ride.finished
	warehouse.set_belt(Warehouse.OUT_BELT, false)
	cube.visible = false
	warehouse.flash_delivery()
	station = Station.EMPTY
	warehouse.set_station_state(Warehouse.StationState.EMPTY)
	var was_met := GameState.quota_met()
	_show_letter(GameState.deliver(current_size))
	if not was_met and GameState.quota_met():
		Sound.play("twinkle", -6.0)
		_show_message("Quota met! Call the reindeer at the terminal to go home.")


## Called when a size is unlocked... or when the save is erased from the pause menu:
## then the cube on the station disappears if its size is locked again.
func _on_sizes_changed() -> void:
	_refresh_ui()
	if station == Station.READY and not GameState.is_unlocked(current_size):
		cube.visible = false
		station = Station.EMPTY
		warehouse.set_station_state(Warehouse.StationState.EMPTY)
		if mode == Mode.SOLVE:
			_set_mode(Mode.WALK, false)


# --- Modes ----------------------------------------------------------------------------

func _set_mode(new_mode: Mode, with_sound := true) -> void:
	mode = new_mode
	if with_sound:
		Sound.play("click", -10.0)
	walk_hud.visible = mode == Mode.WALK
	solve_ui.visible = mode == Mode.SOLVE
	keypad.visible = mode == Mode.KEYPAD
	terminal.visible = mode == Mode.TERMINAL
	arcade.visible = mode == Mode.ARCADE
	dialogue.visible = mode == Mode.TALK or mode == Mode.CUTSCENE  # (Hollis's summons: a cutscene)
	radio_panel.visible = mode == Mode.SOLVE and _radio_open
	top_hud.visible = mode != Mode.CUTSCENE and mode != Mode.ARCADE and mode != Mode.TALK  # (the arcade covers the screen)
	_drag_body = null
	_orbiting = false
	if mode == Mode.WALK or mode == Mode.KEYPAD or mode == Mode.TERMINAL or mode == Mode.ARCADE:
		player.camera.current = true
	elif mode == Mode.SOLVE:
		cube.position = _cube_center()
		_hover = 0.0
		# The camera starts from the elf's eyes and glides to the cube.
		var to_player := player.global_position - _cube_center()
		yaw = atan2(to_player.x, to_player.z)
		pitch = -0.35
		distance = _default_distance()
		_cam_distance = distance
		_blend_from = player.camera.global_transform
		_blend = 0.0
		solve_camera.global_transform = _blend_from
		solve_camera.current = true
		_refresh_radio()
	_update_controls()


func _update_controls() -> void:
	player.controls_enabled = mode == Mode.WALK and not paused
	# In the car too, the mouse looks around.
	var look := (mode == Mode.WALK or mode == Mode.CUTSCENE) and not paused
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if look else Input.MOUSE_MODE_VISIBLE


## What the elf can use with E, depending on what they look at:
## {"text": ..., "do": Callable}, {"text": ...} for a plain remark, or {} for nothing.
func _find_interaction() -> Dictionary:
	if GameState.night:
		return _night_interaction()
	return _day_interaction()


## At night, nothing works: only Hollis, behind the warehouse.
func _night_interaction() -> Dictionary:
	if detective and detective.is_aimed_at(player):
		return {"text": "talk to the detective", "do": _start_night_talk}
	if not _day_interaction().is_empty():
		return {"text": "Not tonight. Hollis is waiting behind the warehouse."}
	return {}


func _day_interaction() -> Dictionary:
	if station == Station.READY and _aims_at(_cube_center(), _cube_width() * 0.75 + 0.25):
		return {"text": "solve the %dx%d cube" % [current_size, current_size], "do": _set_mode.bind(Mode.SOLVE)}
	if _aims_at_terminal():
		return {"text": "use the order terminal", "do": _open_terminal}
	if warehouse.party.is_aimed_at(player):
		return {"text": "play ELF EXPRESS '96", "do": _open_arcade}
	if house:
		var home := house.interaction(player)
		if not home.is_empty():
			return home
	var elf := warehouse.crew.elf_in_sight(player)
	if elf:
		return {"text": "talk to the elf", "do": _talk_to.bind(elf)}
	if warehouse.benji.is_aimed_at(player):
		return {"text": "talk to Benji", "do": _talk_to_benji}
	if detective and detective.is_aimed_at(player):
		return {"text": "talk to the detective", "do": _talk_to_detective}
	if victim and victim.is_lying() and _aims_at(victim.body_point(), 0.45):
		return {"text": "He isn't breathing. His eyes are still open."}
	if station == Station.EMPTY and _aims_at(Warehouse.STATION_TOP + Vector3(0, 0.3, 0), 0.6):
		return {"text": "Empty station: order a cube at the terminal"}
	if pickup and pickup.is_aimed_at(player):
		return {"text": "get in the car and go home", "do": _go_home}
	var outdoors := outside.interaction(player)
	if not outdoors.is_empty():
		return outdoors
	return gate.interaction(player)


## An elf of the crew stops, stares... and answers.
func _talk_to(elf: Elf) -> void:
	_show_message("The elf: \"%s\"" % warehouse.crew.talk(elf))


func _talk_to_benji() -> void:
	_show_message("Benji: \"%s\"" % warehouse.benji.talk(), 7.0)


## Is the elf close enough to this point (on the station), and looking at it?
func _aims_at(point: Vector3, radius: float) -> bool:
	var to_point := point - player.camera.global_position
	if Vector2(to_point.x, to_point.z).length() > USE_DISTANCE:
		return false
	return player.aims_at_point(point, radius, USE_DISTANCE + 1.0)


# --- The break corner's arcade ------------------------------------------------------------

func _open_arcade() -> void:
	arcade.open()
	_set_mode(Mode.ARCADE)


## Leaving the cabinet (in the middle of a run, what was picked up is paid).
func _close_arcade() -> void:
	arcade.stop()
	_set_mode(Mode.WALK, false)


## A run is over: its coins become gold for Santa (they count for the quota).
func _on_arcade_paid(gold: int, coins: int) -> void:
	var was_met := GameState.quota_met()
	GameState.earn_from_arcade(gold, arcade.best)
	if gold > 0:
		Sound.play("solved", -8.0)
		_show_message("ELF EXPRESS '96: %d coins, +%d gold for Santa." % [coins, gold])
	if not was_met and GameState.quota_met():
		Sound.play("twinkle", -6.0)
		_show_message("Quota met! Call the reindeer at the terminal to go home.")


## The terminal is used from the front only, close to it, looking at its screen.
func _aims_at_terminal() -> bool:
	var screen := Warehouse.TERMINAL_SCREEN
	var eye := player.camera.global_position
	if eye.z < screen.z + 0.1 or Vector2(eye.x - screen.x, eye.z - screen.z).length() > 2.6:
		return false
	return player.aims_at_point(screen, 0.4, 3.0)


# --- Loop ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	_update_atmosphere(delta)
	# When the elf takes the cube, it rises a little higher and a lamp lights it up.
	# When the elf lets go, it goes back down and the lamp fades out.
	var held := mode == Mode.SOLVE and station == Station.READY
	_held = move_toward(_held, 1.0 if held else 0.0, delta / 0.7)
	if mode == Mode.SOLVE:
		if station == Station.READY:
			cube.position = _cube_center()
		_update_solve_camera(delta)
		_update_cube_light()
		if radio_panel.visible:
			_update_radio_view(false)
		_update_witness(delta)
		return
	if mode == Mode.TALK or _summons:
		_update_talk_camera(delta)
	if mode == Mode.WALK:
		if warehouse.benji.should_scare(player.global_position):
			_benji_scare()
			return
		if _should_hear_runner():
			_start_runner()
		if _should_collapse():
			_start_collapse()
			return
		_update_witness(delta)
		if _should_summon():
			_start_summons()
		if _should_meet_hollis():
			_start_night_talk()
		if mode != Mode.WALK:
			return  # (someone came up to talk: a conversation)
		_update_walk_hud(delta)
	# The cube floats gently above the station.
	if station == Station.READY:
		_hover = minf(_hover + delta * 0.5, 1.0)
		cube.position = _cube_center() + Vector3(0, sin(_time * 1.5) * 0.04 * _hover, 0)
	_update_cube_light()


## The cube's lamp: its cone just covers the cube, and it brightens as the cube rises.
func _update_cube_light() -> void:
	_cube_light.visible = _held > 0.0 and cube.visible
	if not _cube_light.visible:
		return
	var target := cube.global_position
	var radius := _cube_width() * 0.9  # a little more than half the cube's diagonal
	var d := maxf(_cube_light.global_position.distance_to(target), radius + 0.1)
	# (the camera's own up: the cube is always in front of the camera, never straight above it)
	_cube_light.look_at(target, solve_camera.global_transform.basis.y)
	_cube_light.spot_angle = rad_to_deg(atan2(radius, d)) + 4.0
	_cube_light.spot_range = d + radius * 1.5 + 0.5
	_cube_light.light_energy = CUBE_LIGHT * smoothstep(0.0, 1.0, _held)


func _update_walk_hud(delta: float) -> void:
	var action := _find_interaction()
	prompt_label.visible = not action.is_empty()
	if prompt_label.visible:
		var text: String = action["text"]
		if action.has("do"):
			text = "%s: %s" % [Player.key_label(KEY_E), text]
		prompt_label.text = text
	if _hint_time > 0.0:
		_hint_time -= delta
		hint_label.modulate.a = clampf(_hint_time, 0.0, 1.0)


func _update_solve_camera(delta: float) -> void:
	# The camera must go neither into the belts nor into the lamps. If it would go
	# too high (or too low), it comes closer to the cube.
	var pivot := _cube_center()
	var room_up := Warehouse.CAMERA_CEILING - pivot.y
	var room_down := pivot.y - (Warehouse.BELT_TOP + 0.15)
	var min_d := _min_distance()
	pitch = clampf(pitch,
		-minf(asin(clampf(room_up / min_d, 0.0, 1.0)), 1.35),
		minf(asin(clampf(room_down / min_d, 0.0, 1.0)), 1.2))
	var height := -sin(pitch)  # > 0: the camera is above the cube
	var d := distance
	if height > 0.001:
		d = minf(d, room_up / height)
	elif height < -0.001:
		d = minf(d, room_down / -height)
	var dir := Vector3(cos(pitch) * sin(yaw), -sin(pitch), cos(pitch) * cos(yaw))
	# Something between the cube and the camera (a column, the terminal...): the
	# camera comes closer at once, and moves back smoothly.
	var query := PhysicsRayQueryParameters3D.create(pivot, pivot + dir * (d + 0.2), Props.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var hit_pos: Vector3 = hit.position
		d = maxf(minf(d, pivot.distance_to(hit_pos) - 0.2), _cube_width() * 0.9)
	if d < _cam_distance:
		_cam_distance = d
	else:
		_cam_distance = lerpf(_cam_distance, d, clampf(delta * 6.0, 0.0, 1.0))
	var target := Transform3D(Basis(), pivot + dir * _cam_distance).looking_at(pivot, Vector3.UP)
	if _blend < 1.0:
		_blend = minf(_blend + delta / 0.6, 1.0)
		solve_camera.global_transform = _blend_from.interpolate_with(target, smoothstep(0.0, 1.0, _blend))
	else:
		solve_camera.global_transform = target


# --- Input --------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo() \
			and (event as InputEventKey).keycode == KEY_ESCAPE:
		if mode == Mode.ARCADE and not paused:
			_close_arcade()
		elif (mode == Mode.KEYPAD or mode == Mode.TERMINAL) and not paused:
			_set_mode(Mode.WALK, false)  # Esc closes the keypad and the terminal
		else:
			_set_paused(not paused)
		return
	if not paused and _wake_tween and event.is_action_pressed("ui_accept"):
		_wake_tween.custom_step(60.0)  # Enter: up at once
		return
	if not paused and collapse and event.is_action_pressed("ui_accept"):
		collapse.skip()  # Enter: straight to the detective
		return
	if not paused and _summons and event.is_action_pressed("ui_accept"):
		_skip_summons()
		return
	if paused or mode == Mode.CUTSCENE:
		return  # (in the car, Enter and the mouse are handled by arrival.gd)
	if mode == Mode.TALK:
		dialogue.handle_key(event)  # (the answers: 1, 2... or a click)
		return
	if _is_quota_key(event):
		_debug_meet_quota()
		return

	if mode == Mode.KEYPAD or mode == Mode.TERMINAL:
		if event.is_action_pressed("interact"):
			_set_mode(Mode.WALK, false)
		return
	if mode == Mode.ARCADE:
		if event.is_action_pressed("interact") and not arcade.is_running():
			_close_arcade()
		return  # (the game reads its own keys)

	if mode == Mode.WALK:
		if _is_model_room_key(event):
			_toggle_model_room()
		elif event.is_action_pressed("interact"):
			var action := _find_interaction()
			if action.has("do"):
				var use: Callable = action["do"]
				use.call()
		elif event is InputEventMouseButton and event.is_pressed():
			_update_controls()  # takes the mouse back if it was released
		return

	# --- Solve mode ---
	if event.is_action_pressed("interact"):
		_set_mode(Mode.WALK)
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		var w := _cube_width()
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_start_drag(mb.position)
			else:
				_drag_body = null
				_orbiting = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_orbiting = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			distance = maxf(distance - w * 0.15, _min_distance())
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			distance = minf(distance + w * 0.15, _max_distance())

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _orbiting:
			# screen_relative: the same speed windowed and fullscreen
			var sens := 0.006 * Settings.mouse_sensitivity
			yaw -= mm.screen_relative.x * sens
			pitch = clampf(pitch - mm.screen_relative.y * sens, -1.35, 1.2)
		elif _drag_body and not _drag_used:
			var drag := mm.position - _drag_start
			if drag.length() > DRAG_THRESHOLD:
				_drag_used = true
				_apply_drag(drag)

	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		var key := event as InputEventKey
		if key.physical_keycode == KEY_B:
			_toggle_radio()
			return
		if station != Station.READY:
			return  # the cube is already leaving: hands off
		if key.keycode == KEY_Z and key.is_command_or_control_pressed():
			cube.undo()
		elif key.physical_keycode == KEY_H and GameState.easy:
			_give_hint()
		elif key.physical_keycode == KEY_QUOTELEFT or key.keycode == KEY_QUOTELEFT:
			# The ` key (top left, under Esc)
			cube.debug_solve()


## Shift + \ (debug: today's quota is met)? The \ key by its place on a QWERTY keyboard
## (above Enter), or by its letter.
static func _is_quota_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and key.shift_pressed \
		and (key.physical_keycode == KEY_BACKSLASH or key.keycode == KEY_BACKSLASH)


## Debug: today's quota is met at once (GameState.debug_meet_quota()), so the reindeer can
## be called at the terminal.
func _debug_meet_quota() -> void:
	if GameState.night:
		return  # (no work tonight)
	if GameState.quota_met():
		_show_message("Debug: today's quota is already met.")
		return
	GameState.debug_meet_quota()  # (the HUD follows: day_changed)
	Sound.play("twinkle", -6.0)
	_show_message("Debug: today's quota is met. Call the reindeer at the terminal to go home.")
	if mode == Mode.TERMINAL:
		_open_terminal()  # (its screen shows it, and its call button lights up)


## Shift + the top-left key, under Esc (` on a QWERTY keyboard, ² on an AZERTY one)?
static func _is_model_room_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and key.shift_pressed \
		and (key.physical_keycode == KEY_QUOTELEFT or key.keycode == KEY_QUOTELEFT)


## Shift + `: to the model room (every character, each on its plinth: see model_room.gd)...
## and back to where the elf was.
func _toggle_model_room() -> void:
	if ModelRoom.contains(player.position):
		_teleport(_back_from_room)
		model_room.visible = false  # (it costs nothing while nobody is in it)
		_show_message("Back to the game.")
		return
	if model_room == null:
		model_room = ModelRoom.new()
		add_child(model_room)
	model_room.visible = true
	_back_from_room = player.global_transform
	_teleport(model_room.entrance())
	_show_message("The model room. Shift + `: back to the game.")


func _teleport(to: Transform3D) -> void:
	player.global_transform = to
	player.velocity = Vector3.ZERO
	_inside = 1.0 if player.is_inside() else 0.0  # (there at once: no fade)


## Easy mode: the cube turns one move back toward solved by itself.
func _give_hint() -> void:
	if station == Station.READY and GameState.easy and not cube.is_solved():
		cube.hint()


func _start_drag(screen_pos: Vector2) -> void:
	_drag_start = screen_pos
	_drag_used = false
	if station != Station.READY:
		_orbiting = true
		return
	var from := solve_camera.project_ray_origin(screen_pos)
	var to := from + solve_camera.project_ray_normal(screen_pos) * 20.0
	var hit := get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(from, to, CUBE_LAYER))
	if hit.is_empty():
		_orbiting = true
		return
	_drag_body = hit.collider
	_drag_point = hit.position
	# The normal, rounded to the nearest main axis.
	var n: Vector3 = hit.normal
	var axis := RubikCube._axis_of(n)
	_drag_normal = Vector3.ZERO
	_drag_normal[axis] = signf(n[axis])


func _apply_drag(drag: Vector2) -> void:
	# Of the 2 axes in the face's plane, pick the one that follows the mouse best.
	var best_dir := Vector3.ZERO
	var best_dot := 0.0
	var origin := solve_camera.unproject_position(_drag_point)
	var step := _cube_width() * 0.2
	for axis in 3:
		if absf(_drag_normal[axis]) > 0.5:
			continue
		var v := Vector3.ZERO
		v[axis] = 1.0
		var screen_v := (solve_camera.unproject_position(_drag_point + v * step) - origin).normalized()
		var d := screen_v.dot(drag.normalized())
		if absf(d) > absf(best_dot):
			best_dot = d
			best_dir = v * signf(d)
	if best_dir != Vector3.ZERO:
		cube.move_from_drag(_drag_body, _drag_normal, best_dir)


# --- Interface ----------------------------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := _full_rect(Control.new())
	layer.add_child(root)

	# Gold (always visible)
	var top_margin := _full_rect(MarginContainer.new())
	for side in ["left", "right", "top", "bottom"]:
		top_margin.add_theme_constant_override("margin_" + side, 16)
	root.add_child(top_margin)
	top_hud = VBoxContainer.new()
	top_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hud.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top_hud.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top_margin.add_child(top_hud)
	money_label = _label("", 28, Color(1, 0.85, 0.3))
	top_hud.add_child(money_label)
	quota_label = _label("", 20, Color(0.9, 0.9, 0.95))
	top_hud.add_child(quota_label)

	_build_walk_hud(root)
	_build_solve_ui(root)
	_build_radio_panel(root)

	# Santa's letter
	letter_panel = PanelContainer.new()
	letter_panel.set_anchors_preset(Control.PRESET_CENTER)
	letter_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	letter_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	letter_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(0.93, 0.88, 0.75)
	paper.set_content_margin_all(24)
	paper.set_corner_radius_all(6)
	letter_panel.add_theme_stylebox_override("panel", paper)
	letter_label = _label("", 26, Color(0.25, 0.05, 0.05))
	letter_label.remove_theme_constant_override("outline_size")
	letter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter_panel.add_child(letter_label)
	letter_panel.visible = false
	root.add_child(letter_panel)

	# Short messages at the top of the screen ("The gate is locked...")
	message_label = _full_rect(_label("", 24, Color(1, 0.95, 0.8))) as Label
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	message_label.offset_top = 90
	message_label.offset_left = 120
	message_label.offset_right = -120
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # (Benji talks a lot)
	message_label.modulate.a = 0.0
	root.add_child(message_label)

	keypad = KeypadUI.new()
	keypad.visible = false
	keypad.submitted.connect(_on_code_submitted)
	root.add_child(keypad)

	terminal = TerminalUI.new()
	terminal.visible = false
	terminal.ordered.connect(_on_order)
	terminal.reindeer_called.connect(_on_call_reindeer)
	root.add_child(terminal)

	arcade = ArcadeUI.new()
	arcade.visible = false
	arcade.paid.connect(_on_arcade_paid)
	root.add_child(arcade)

	dialogue = DialogueUI.new()
	dialogue.visible = false
	dialogue.chosen.connect(_on_witness_answer)
	root.add_child(dialogue)

	# Benji's scare: a white flash, and his shout
	_flash = _full_rect(ColorRect.new()) as ColorRect
	_flash.color = Color(1, 1, 1, 0)
	root.add_child(_flash)
	_freeze_label = _full_rect(UIStyle.label("FREEZE!", 130, Color(0.95, 0.06, 0.05), 16)) as Label
	_freeze_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_freeze_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_freeze_label.offset_top = 260
	_freeze_label.modulate.a = 0.0
	root.add_child(_freeze_label)

	# Black, over the game (the eyes opening, the door of the house)
	_fade = _full_rect(ColorRect.new()) as ColorRect
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fade)
	_day_title = _full_rect(UIStyle.label("", 40, UIStyle.GOLD, 10)) as Label
	_day_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_day_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_day_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_day_title.modulate.a = 0.0
	root.add_child(_day_title)

	_build_pause_menu()


## The crosshair, the "E: ..." prompt and the controls reminder.
func _build_walk_hud(root: Control) -> void:
	walk_hud = _full_rect(Control.new())
	root.add_child(walk_hud)

	var crosshair := ColorRect.new()
	crosshair.color = Color(1, 1, 1, 0.8)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.offset_left = -3
	crosshair.offset_top = -3
	crosshair.offset_right = 3
	crosshair.offset_bottom = 3
	walk_hud.add_child(crosshair)

	prompt_label = _full_rect(_label("", 26, Color.WHITE)) as Label
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_label.offset_top = 110
	walk_hud.add_child(prompt_label)

	var keys := "%s%s%s%s" % [Player.key_label(KEY_W), Player.key_label(KEY_A),
		Player.key_label(KEY_S), Player.key_label(KEY_D)]
	hint_label = _full_rect(_label(
		"%s: walk   |   Mouse: look   |   Shift: run   |   Space: jump   |   %s: use   |   %s: zoom   |   Esc: pause"
		% [keys, Player.key_label(KEY_E), Player.key_label(KEY_C)], 18, Color.WHITE)) as Label
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	hint_label.offset_bottom = -24
	walk_hud.add_child(hint_label)


## Status, the send button and the controls (solve mode).
func _build_solve_ui(root: Control) -> void:
	solve_ui = _full_rect(MarginContainer.new())
	for side in ["left", "right", "top", "bottom"]:
		solve_ui.add_theme_constant_override("margin_" + side, 16)
	root.add_child(solve_ui)

	var vbox := _full_rect(VBoxContainer.new())
	solve_ui.add_child(vbox)

	var mid := Control.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(mid)

	status_label = _label("", 22, Color.WHITE)
	vbox.add_child(status_label)
	var tools := HBoxContainer.new()
	tools.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tools.add_theme_constant_override("separation", 12)
	vbox.add_child(tools)
	hint_button = UIStyle.button("Hint (H)", 20, Vector2(160, 48))
	hint_button.pressed.connect(_give_hint)
	hint_button.visible = GameState.easy
	tools.add_child(hint_button)
	var radio := UIStyle.button("Ask Benji (%s)" % Player.key_label(KEY_B), 20, Vector2(200, 48), "")
	radio.pressed.connect(_toggle_radio)
	tools.add_child(radio)
	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_theme_constant_override("separation", 12)
	vbox.add_child(bottom)
	send_button = UIStyle.button("Send to Santa", 22, Vector2(260, 48))
	send_button.pressed.connect(_on_send_pressed)
	bottom.add_child(send_button)
	var leave := UIStyle.button("Leave the station (%s)" % Player.key_label(KEY_E), 20, Vector2(240, 48))
	leave.pressed.connect(_set_mode.bind(Mode.WALK, false))  # the button already clicks
	bottom.add_child(leave)
	bottom.add_child(_label(
		"Left click + drag on the cube: turn a slice   |   Right click (or drag beside it): orbit\n" +
		"Wheel: zoom   |   Ctrl+Z: undo   |   %s%s: Benji's help   |   Esc: pause   |   `: solve (debug)"
		% ["H: hint   |   " if GameState.easy else "", Player.key_label(KEY_B)], 14, Color.WHITE))


## Benji's radio (solve mode, top right): the step the cube is at and how to do it, what
## the elf is looking at, and the buttons to read the other steps or the notation.
func _build_radio_panel(root: Control) -> void:
	radio_panel = PanelContainer.new()
	radio_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	radio_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	radio_panel.offset_left = -16
	radio_panel.offset_right = -16
	radio_panel.offset_top = 16
	radio_panel.mouse_filter = Control.MOUSE_FILTER_STOP  # (a click on it does not turn the cube)
	var style := UIStyle.box(Color(0.04, 0.06, 0.07, 0.9), Color(0.55, 0.75, 0.6), 2, 8)
	style.set_content_margin_all(14)
	radio_panel.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	radio_panel.add_child(column)
	column.add_child(UIStyle.label("RADIO  -  BENJI PELL", 14, Color(0.6, 0.85, 0.65), 4))
	_radio_title = UIStyle.label("", 21, UIStyle.GOLD, 5)
	_radio_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_radio_title.custom_minimum_size.x = 440
	column.add_child(_radio_title)
	_radio_view = UIStyle.label("", 15, Color(0.7, 0.85, 1.0), 4)
	column.add_child(_radio_view)
	_radio_text = RichTextLabel.new()
	_radio_text.bbcode_enabled = true
	_radio_text.scroll_active = true
	_radio_text.custom_minimum_size = Vector2(440, 330)
	_radio_text.add_theme_font_size_override("normal_font_size", 15)
	_radio_text.add_theme_font_size_override("bold_font_size", 15)
	_radio_text.add_theme_font_size_override("italics_font_size", 15)
	_radio_text.add_theme_color_override("default_color", Color(0.92, 0.92, 0.88))
	column.add_child(_radio_text)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	column.add_child(buttons)
	var back := UIStyle.button("< Step", 15, Vector2(80, 34))
	back.pressed.connect(_radio_browse.bind(-1))
	buttons.add_child(back)
	var now := UIStyle.button("Now", 15, Vector2(70, 34))
	now.pressed.connect(_radio_now)
	buttons.add_child(now)
	var next := UIStyle.button("Step >", 15, Vector2(80, 34))
	next.pressed.connect(_radio_browse.bind(1))
	buttons.add_child(next)
	_radio_notation_button = UIStyle.button("Notation", 15, Vector2(110, 34))
	_radio_notation_button.pressed.connect(_toggle_notation)
	buttons.add_child(_radio_notation_button)
	column.add_child(UIStyle.label("%s: close the radio" % Player.key_label(KEY_B), 13, Color(0.75, 0.75, 0.75), 4))
	radio_panel.visible = false
	root.add_child(radio_panel)


func _toggle_radio() -> void:
	_radio_open = not _radio_open
	Sound.play("click", -8.0)
	radio_panel.visible = mode == Mode.SOLVE and _radio_open
	if radio_panel.visible:
		_radio_step = -1
		_radio_notation = false
		_refresh_radio()


## Reads another step than the one the cube is at (delta: -1 or +1).
func _radio_browse(delta: int) -> void:
	if not _cube_readable():
		return
	var advice := _coach_advice()
	var count: int = advice["count"]
	var from: int = _radio_step if _radio_step >= 0 else mini(advice["index"], count - 1)
	_radio_step = clampi(from + delta, 0, count - 1)
	_radio_notation = false
	_refresh_radio()


## Back to the step the cube is at (followed live again).
func _radio_now() -> void:
	_radio_step = -1
	_radio_notation = false
	_refresh_radio()


func _toggle_notation() -> void:
	_radio_notation = not _radio_notation
	_refresh_radio()


## Can the cube be read now? (Not while a slice turns: its cubies are in another node.)
func _cube_readable() -> bool:
	return station == Station.READY and cube.visible and not cube.busy


## What Benji says on the radio, for the cube as it is now.
func _refresh_radio() -> void:
	if radio_panel == null or not radio_panel.visible:
		return
	_radio_notation_button.text = "The step" if _radio_notation else "Notation"
	if station != Station.READY or not cube.visible:
		_radio_title.text = "No cube on the station"
		_radio_view.text = ""
		_radio_text.text = "Order one at the terminal, and I'll help you with it."
		return
	if cube.busy:
		return  # (called again when the move is over)
	_update_radio_view(true)
	if _radio_notation:
		_radio_title.text = "The moves, and how to turn them"
		_radio_text.text = CubeCoach.NOTATION
		return
	var advice := _coach_advice()
	var count: int = advice["count"]
	var at: int = advice["index"]
	if _radio_step < 0 or _radio_step == at:
		_radio_title.text = advice["title"] if at >= count \
			else "Step %d of %d: %s" % [at + 1, count, advice["title"]]
		_radio_text.text = advice["text"]
	else:
		var step := CubeCoach.explain(cube, _radio_step)
		_radio_title.text = "Step %d of %d: %s" % [_radio_step + 1, count, step["title"]]
		var where := "it's solved" if at >= count else "at step %d" % (at + 1)
		_radio_text.text = "[i](Another step. Your cube is %s: \"Now\" goes back to it.)[/i]\n\n%s" \
			% [where, step["text"]]
	_radio_text.scroll_to_line(0)


## Benji's advice for the cube as it is (CubeCoach.advise()). In the last step, R' D' R D
## mixes the bottom up on purpose: as long as only the top, the bottom and that one side are
## turned, he stays on that step instead of starting over from the cross.
func _coach_advice() -> Dictionary:
	var advice := CubeCoach.advise(cube)
	var count: int = advice["count"]
	var at: int = advice["index"]
	if current_size == 2 or at >= count:
		_twist_start = -1
	elif at == count - 1:
		if _twist_start < 0 or _twist_start > cube.history.size():
			_twist_start = cube.history.size()
	elif CubeCoach.twist_moves_only(cube, _twist_start):
		return CubeCoach.keep_twisting(cube)
	else:
		_twist_start = -1
	return advice


## "You're looking at: front green, right red, top white" (when the camera has moved to
## another face, or always if forced).
func _update_radio_view(force: bool) -> void:
	var look := Vector2(sin(yaw), cos(yaw))  # (from the cube toward the camera)
	var front := Vector3i(0, 0, 1 if look.y > 0.0 else -1)
	if absf(look.x) > absf(look.y):
		front = Vector3i(1 if look.x > 0.0 else -1, 0, 0)
	if (front == _radio_front and not force) or not _cube_readable():
		return
	_radio_front = front
	_radio_view.text = "You're looking at: " + CubeCoach.view(cube, front)


func _build_pause_menu() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	pause_root = Control.new()
	pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_root.visible = false
	layer.add_child(pause_root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_root.add_child(center)
	pause_box = VBoxContainer.new()
	pause_box.add_theme_constant_override("separation", 16)
	center.add_child(pause_box)

	var title := UIStyle.label("Pause", 48, UIStyle.GOLD, 10)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_box.add_child(title)
	var resume := UIStyle.button("Resume")
	resume.pressed.connect(_set_paused.bind(false))
	pause_box.add_child(resume)
	var settings := UIStyle.button("Settings")
	settings.pressed.connect(_open_settings)
	pause_box.add_child(settings)
	var to_menu := UIStyle.button("Main menu")
	to_menu.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	pause_box.add_child(to_menu)


func _set_paused(value: bool) -> void:
	paused = value
	arcade.paused = value
	if is_instance_valid(arrival):
		arrival.set_paused(value)
	if is_instance_valid(pickup):
		pickup.set_paused(value)
	if is_instance_valid(runner):
		runner.set_paused(value)
	if is_instance_valid(collapse):
		collapse.set_paused(value)
	if is_instance_valid(witness):
		witness.set_paused(value)
	for tween: Tween in [_wake_tween, _home_tween, _scare_tween, _talk_tween, _summons_tween]:
		if tween and tween.is_valid():
			if value:
				tween.pause()
			else:
				tween.play()
	pause_root.visible = value
	pause_box.visible = true
	for child in pause_root.get_children():
		if child is SettingsPanel:
			child.queue_free()
	_drag_body = null
	_orbiting = false
	_update_controls()


func _open_settings() -> void:
	pause_box.visible = false
	var panel := SettingsPanel.new()
	pause_root.add_child(panel)
	panel.closed.connect(func():
		panel.queue_free()
		pause_box.visible = true)


func _full_rect(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	return l


func _refresh_ui() -> void:
	money_label.text = "Gold: %d" % GameState.money
	if GameState.night:
		quota_label.text = "Night   Meet Hollis behind the warehouse"
		quota_label.add_theme_color_override("font_color", Color(0.7, 0.78, 1.0))
		return
	var day := "Day %d   " % GameState.day
	var met := GameState.quota_met()
	if pickup:
		quota_label.text = day + ("The reindeer is waiting in front of the gate" if pickup.is_parked
			else "The reindeer is on its way...")
	elif met:
		quota_label.text = day + "Quota met! Call the reindeer at the terminal"
	else:
		quota_label.text = day + "Quota: %d / %d gold" % [GameState.day_earned, GameState.quota()]
	quota_label.add_theme_color_override("font_color", Color(0.55, 1.0, 0.6) if met else Color(0.9, 0.9, 0.95))


func _set_status(text: String) -> void:
	status_label.text = text


func _show_message(text: String, seconds := 4.0) -> void:
	message_label.text = text
	message_label.modulate.a = 1.0
	if _message_tween:
		_message_tween.kill()
	_message_tween = create_tween()
	_message_tween.tween_interval(seconds)
	_message_tween.tween_property(message_label, "modulate:a", 0.0, 1.0)


func _show_letter(text: String) -> void:
	Sound.play("letter")
	letter_label.text = "A letter from Santa:\n\n\"%s\"" % text
	letter_panel.visible = true
	letter_panel.modulate.a = 1.0
	# A new letter replaces the old one (otherwise the old one would hide it too soon).
	if _letter_tween:
		_letter_tween.kill()
	_letter_tween = create_tween()
	_letter_tween.tween_interval(3.5)
	_letter_tween.tween_property(letter_panel, "modulate:a", 0.0, 1.0)
	_letter_tween.tween_callback(func(): letter_panel.visible = false)
