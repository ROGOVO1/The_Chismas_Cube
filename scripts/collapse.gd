class_name Collapse
extends Node
## The second morning, as the elf comes into the warehouse (main.gd starts it, once): the
## elf by the fire turns around, clutches its chest and collapses (victim.gd). A heartbeat
## pounds, the view narrows: the shock. The elf takes out their phone and calls Santa.
## It rings, twice. "Santa? It's me..." A long silence on the line. "No... it can't be
## right...?" Another silence. "All right. I'm sending somebody." Click. Black: ONE HOUR
## LATER... and a detective stands over the body (detective.gd, added by main.gd when
## detective_arrives is emitted).
##
## Everything comes from the cutscene's clock (_t): the elf's pose, the camera, the phone,
## the black bars, the fade and the subtitles are worked out from it on every frame, and
## the sounds are events at given times. So the pause only stops the clock, and Enter
## (skip()) jumps to the end.

signal detective_arrives  ## in the black, one hour later
signal finished

const GASP := 1.6           ## it stares at the elf, and gasps
const THUD := Victim.FALL_END  ## the body hits the floor
const SHOCK := 4.4          ## a heartbeat pounds, the view narrows
const PHONE_UP := 7.2
const DIAL := 7.9
const RINGS := [9.1, 11.1]
const ANSWER := 13.0
const HANGUP := 27.8
const PHONE_DOWN := 29.0
const BLACK := 29.8         ## the screen goes black (1.2 s)
const LATER := 31.0         ## "ONE HOUR LATER..." (2.6 s)
const FADE_IN := 34.2       ## the view comes back (1.4 s)
const END := 35.8
const NARROW := 0.72        ## the field of view, in the shock (part of the normal one)
## [from, to, text]: the subtitles (the elf's own words in white, Santa's in gold)
const LINES := [
	[SHOCK + 0.6, SHOCK + 2.8, "No... no, no, no..."],
	[13.3, 18.6, "You: \"Santa? It's me, at the warehouse. One of the elves... he just fell. He grabbed his chest, and... he isn't moving. I think his heart stopped.\""],
	[19.6, 22.8, "Santa: \"No... it can't be right...?\""],
	[24.6, 27.6, "Santa: \"...All right. I'm sending somebody.\""],
]
## Where the elf stands, one hour later: closer, facing the detective and the body
const LATER_SPOT := Vector3(-2.7, 0.1, 9.0)

var player: Player
var victim: Victim
var paused := false

var _t := 0.0
var _events: Array = []    ## [time, Callable], in order
var _next_event := 0
var _view := Vector2.ZERO  ## the camera's yaw and pitch, as they follow what is looked at
var _jolt := 0.0           ## the camera shakes (the body hits the floor)
var _next_beat := SHOCK
var _done := false
# On the screen: black bars, subtitles, the fade, the title, the skip hint
var _ui: CanvasLayer
var _bar_top: ColorRect
var _bar_bottom: ColorRect
var _subtitle: Label
var _fade: ColorRect
var _title: Label
# The elf's phone, in their hand, in front of the camera
var _phone: Node3D
var _status: Label3D


func _ready() -> void:
	_build_ui()
	_build_phone()
	_events = [
		[GASP, _play_at_victim.bind("gasp", 2.0)],
		[THUD, _on_thud],
		[SHOCK, Sound.stop_music.bind(2.5)],
		[DIAL, Sound.play.bind("dial", -6.0)],
		[RINGS[0], Sound.play.bind("ring", -8.0)],
		[RINGS[1], Sound.play.bind("ring", -8.0)],
		[ANSWER, Sound.play.bind("click", -4.0)],
		[19.6, Sound.play.bind("phone_voice", -3.0, 0.95)],
		[24.6, Sound.play.bind("phone_voice", -3.0, 0.88)],
		[HANGUP, Sound.play.bind("hangup", -6.0)],
		[LATER, _one_hour_later],
	]


func start() -> void:
	_view = Vector2(player.rotation.y, player.get_pitch())
	victim.start()


func set_paused(value: bool) -> void:
	paused = value


## Enter: straight to the end (the body on the floor, the detective there).
func skip() -> void:
	if _done:
		return
	if _t < LATER:
		_one_hour_later()
	_t = END
	_finish()


func _process(delta: float) -> void:
	if paused or _done:
		return
	_t += delta
	while _next_event < _events.size() and _events[_next_event][0] <= _t:
		var call: Callable = _events[_next_event][1]
		_next_event += 1
		call.call()
	if _t < LATER:
		victim.pose(minf(_t, Victim.STILL))
	_update_camera(delta)
	_update_heart()
	_update_screen()
	if _t >= END:
		_finish()


func _finish() -> void:
	_done = true
	player.fov_scale = 1.0
	player.camera.h_offset = 0.0
	player.camera.v_offset = 0.0
	_phone.queue_free()
	_ui.queue_free()
	finished.emit()


# --- Events -----------------------------------------------------------------------------

func _on_thud() -> void:
	_play_at_victim("thud", 0.0)
	_jolt = 1.0


## In the black: one hour later. The elf stands closer, the detective is there.
func _one_hour_later() -> void:
	victim.lie()
	player.global_position = LATER_SPOT
	player.velocity = Vector3.ZERO
	detective_arrives.emit()
	var look := player.view_toward(_later_target())
	_view = look
	player.set_view(look.x, look.y)


## What the camera looks at, one hour later: the detective, and the body at their feet.
func _later_target() -> Vector3:
	return (Detective.SPOT + Vector3(0, 1.3, 0)).lerp(victim.body_point(), 0.35)


## A sound at the elf by the fire (its head), placed in space.
func _play_at_victim(sound_name: String, volume_db: float) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = Sound.get_stream(sound_name)
	p.bus = "SFX"
	p.volume_db = volume_db
	p.unit_size = 4.0
	victim.add_child(p)
	p.global_position = victim.head_point()
	p.finished.connect(p.queue_free)
	p.play()


# --- Every frame ------------------------------------------------------------------------

## The camera turns to the elf by the fire, follows it down, then stays on the body; the
## view narrows in the shock, and the camera shakes when the body hits the floor.
func _update_camera(delta: float) -> void:
	var target := _later_target()
	if _t < LATER:
		target = victim.head_point()
		if _t > 4.2:
			target = target.lerp(victim.body_point(), 0.4)
	var want := player.view_toward(target)
	var rate := 3.5 if _t < 1.5 else 6.0 if _t < SHOCK else 2.0
	var k := 1.0 - exp(-rate * delta)
	_view = Vector2(lerp_angle(_view.x, want.x, k), lerpf(_view.y, want.y, k))
	player.set_view(_view.x, _view.y)
	# (it narrows in the shock, and opens a little as the phone comes up: the phone fits in)
	var narrow := smoothstep(SHOCK, SHOCK + 2.2, _t) * (1.0 - 0.75 * smoothstep(PHONE_UP - 0.4, PHONE_UP + 1.2, _t))
	if _t >= LATER:
		narrow = 0.0
	player.fov_scale = lerpf(1.0, NARROW, narrow)
	_jolt = maxf(_jolt - delta / 0.4, 0.0)
	var shake := 0.03 * _jolt * _jolt
	player.camera.h_offset = randf_range(-shake, shake)
	player.camera.v_offset = randf_range(-shake, shake) + sin(_t * 1.7) * 0.008 * narrow  # (breathing hard)


## The heart pounds from the shock on, fast and loud, then slower and softer during the call.
func _update_heart() -> void:
	if _t < SHOCK or _t > PHONE_DOWN + 0.5 or _t < _next_beat:
		return
	var calm := smoothstep(SHOCK + 2.0, HANGUP, _t)
	Sound.play("heartbeat", lerpf(-1.0, -12.0, calm))
	_next_beat = _t + lerpf(0.45, 0.8, calm)


## The bars, the subtitles, the fade, the title and the phone, from the clock.
func _update_screen() -> void:
	var bars := 80.0 * smoothstep(0.0, 0.8, _t) * (1.0 - smoothstep(END - 0.8, END, _t))
	_bar_top.offset_bottom = bars
	_bar_bottom.offset_top = -bars
	var text := ""
	for line: Array in LINES:
		if _t >= line[0] and _t < line[1]:
			text = line[2]
	_subtitle.text = text
	_subtitle.add_theme_color_override("font_color", UIStyle.GOLD if text.begins_with("Santa") else Color.WHITE)
	_fade.color.a = smoothstep(BLACK, BLACK + 1.2, _t) * (1.0 - smoothstep(FADE_IN, FADE_IN + 1.4, _t))
	_title.modulate.a = smoothstep(LATER, LATER + 0.5, _t) * (1.0 - smoothstep(LATER + 2.1, LATER + 2.6, _t))
	# The phone comes up, rings, counts the call, ends it, goes down
	var up := smoothstep(PHONE_UP, PHONE_UP + 0.6, _t) * (1.0 - smoothstep(PHONE_DOWN, PHONE_DOWN + 0.6, _t))
	_phone.visible = up > 0.0
	_phone.position = Vector3(0.22, -0.45, -0.4).lerp(Vector3(0.2, -0.075, -0.4), up)
	if _t < ANSWER:
		_status.text = "calling..."
	elif _t < HANGUP:
		_status.text = "0:%02d" % int(_t - ANSWER)
	else:
		_status.text = "call ended"


# --- Building -----------------------------------------------------------------------------

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 0  # (under the game's own interface: the pause menu stays on top)
	add_child(_ui)
	_bar_top = _black(Control.PRESET_TOP_WIDE)
	_bar_bottom = _black(Control.PRESET_BOTTOM_WIDE)
	_subtitle = UIStyle.label("", 26, Color.WHITE, 8)
	_ui.add_child(_subtitle)
	_subtitle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.offset_left = 140
	_subtitle.offset_right = -140
	_subtitle.offset_bottom = -96
	var hint := UIStyle.label("Enter: skip", 16, Color(1, 1, 1, 0.5), 4)
	_ui.add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	hint.offset_right = -24
	hint.offset_bottom = -28
	_fade = _black(Control.PRESET_FULL_RECT)
	_fade.color.a = 0.0
	_title = UIStyle.label("ONE HOUR LATER...", 40, UIStyle.GOLD, 10)
	_ui.add_child(_title)
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.modulate.a = 0.0


## A black rectangle on the screen (the bars, the fade).
func _black(preset: Control.LayoutPreset) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color.BLACK
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(r)
	r.set_anchors_and_offsets_preset(preset)
	return r


## The elf's phone, held up in front of the camera (bottom right), its screen toward the
## eyes: SANTA, and the call's state. The elf's hand and green sleeve hold it; a faint
## light from the screen falls on the hand.
func _build_phone() -> void:
	_phone = Node3D.new()
	_phone.rotation_degrees = Vector3(-20, -20, 4)
	_phone.visible = false
	player.camera.add_child(_phone)
	Props.no_shadow(Props.box(_phone, Vector3(0.075, 0.15, 0.012), Vector3.ZERO, Props.mat(Color(0.05, 0.05, 0.06), 0.4)))
	Props.no_shadow(Props.box(_phone, Vector3(0.066, 0.132, 0.002), Vector3(0, 0, 0.0065), Props.glow(Color(0.06, 0.09, 0.16), 0.8)))
	Props.no_shadow(Props.cylinder(_phone, 0.012, 0.012, 0.001, Vector3(0, 0.05, 0.0078), Props.glow(Color(0.8, 0.12, 0.1), 1.2),
		Vector3(90, 0, 0), 16))  # (Santa's picture: a red dot)
	Props.text(_phone, "SANTA", 64, Color.WHITE, Vector3(0, 0.028, 0.0082), 0.00028)
	_status = Props.text(_phone, "", 40, Color(0.7, 0.8, 0.95), Vector3(0, 0.008, 0.0082), 0.00024)
	Props.no_shadow(Props.cylinder(_phone, 0.008, 0.008, 0.001, Vector3(0, -0.045, 0.0078), Props.glow(Color(0.9, 0.15, 0.1), 1.5),
		Vector3(90, 0, 0), 16))  # (the red button: end the call)
	var skin := Props.mat(Color(0.8, 0.74, 0.68), 0.7)
	Props.no_shadow(Props.box(_phone, Vector3(0.08, 0.06, 0.024), Vector3(0.005, -0.08, -0.016), skin))  # the palm, behind
	Props.no_shadow(Props.box(_phone, Vector3(0.016, 0.045, 0.014), Vector3(0.043, -0.035, 0.004), skin, Vector3(0, 0, -20)))  # the thumb
	for i in 3:  # the fingers, around the left edge
		Props.no_shadow(Props.box(_phone, Vector3(0.01, 0.012, 0.026), Vector3(-0.039, -0.035 + i * 0.022, -0.004), skin))
	Props.no_shadow(Props.cylinder(_phone, 0.036, 0.042, 0.22, Vector3(0.02, -0.2, -0.01), Props.mat(Color(0.12, 0.32, 0.16), 0.9),
		Vector3(0, 0, 12), 12))  # the sleeve
	var light := OmniLight3D.new()
	light.light_color = Color(0.55, 0.7, 1.0)
	light.light_energy = 0.5
	light.omni_range = 0.3
	light.position = Vector3(0, 0, 0.06)
	_phone.add_child(light)
