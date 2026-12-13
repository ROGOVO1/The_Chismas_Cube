extends Node
## Every sound of the game (autoload "Sound").
##   Sound.play("click")                 -> plays a sound effect
##   Sound.play_random("step_snow", 3)   -> plays step_snow_1, _2 or _3 at random
##   Sound.play_music("music_box")       -> changes the music (with a fade)
## The files are in res://sounds/ (made by tools/generate_sounds.py).

const LOOPS := ["music_box", "wind", "fire", "drone", "engine", "hum", "conveyor", "vent", "party", "pant", "sob"]
const NAMES := [
	"click", "type", "twist", "solved", "send", "letter", "stamp", "boom",
	"drone", "fire", "wind", "music_box",
	"step_snow_1", "step_snow_2", "step_snow_3",
	"step_concrete_1", "step_concrete_2", "step_concrete_3",
	"engine", "door", "gate", "beep", "error", "unlock", "mat",
	"honk", "boing", "zoom", "twinkle",
	"hum", "conveyor", "hatch", "scrap", "buzz", "order", "vent", "clunk",
	"hammer", "whisper", "scare",
	"party", "coin", "jump", "crash",
	"run_snow_1", "run_snow_2", "run_snow_3", "pant", "breath_close",
	"gasp", "thud", "heartbeat", "dial", "ring", "hangup", "phone_voice",
	"sob", "sniffle",
]

var music: AudioStreamPlayer
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music_name := ""
var _music_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for sound_name in NAMES:
		var path := "res://sounds/%s.wav" % sound_name
		if not ResourceLoader.exists(path):
			push_warning("Missing sound: " + path)
			continue
		var stream: AudioStream = load(path)
		if sound_name in LOOPS:
			make_loop(stream)
		_streams[sound_name] = stream
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	music = AudioStreamPlayer.new()
	music.bus = "Music"
	add_child(music)


func get_stream(sound_name: String) -> AudioStream:
	return _streams.get(sound_name)


## Plays a sound effect (not placed in space).
func play(sound_name: String, volume_db := 0.0, pitch := 1.0) -> void:
	var stream: AudioStream = _streams.get(sound_name)
	if stream == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func play_random(prefix: String, count: int, volume_db := 0.0) -> void:
	play("%s_%d" % [prefix, randi() % count + 1], volume_db, randf_range(0.9, 1.1))


## Changes the music with a fade (if it is already playing, only the volume changes).
func play_music(sound_name: String, volume_db := -8.0, fade := 1.5) -> void:
	if _music_tween:
		_music_tween.kill()
	if _music_name != sound_name or not music.playing:
		var stream: AudioStream = _streams.get(sound_name)
		if stream == null:
			return
		_music_name = sound_name
		music.stream = stream
		music.volume_db = -40.0
		music.play()
	_music_tween = create_tween()
	_music_tween.tween_property(music, "volume_db", volume_db, fade)


func stop_music(fade := 1.5) -> void:
	if _music_tween:
		_music_tween.kill()
	_music_name = ""
	_music_tween = create_tween()
	_music_tween.tween_property(music, "volume_db", -60.0, fade)
	_music_tween.tween_callback(music.stop)


## Makes a 3D sound that plays (in a loop, for loops) at a place (e.g. a fire).
func make_3d(sound_name: String, parent: Node3D, pos: Vector3, volume_db := 0.0,
		unit_size := 3.0, max_distance := 20.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = _streams.get(sound_name)
	p.bus = "SFX"
	p.volume_db = volume_db
	p.unit_size = unit_size
	p.max_distance = max_distance
	p.position = pos
	parent.add_child(p)
	if p.stream:
		p.play()
	return p


## Makes a 2D sound that plays in a loop (e.g. the wind).
func make_loop_player(sound_name: String, parent: Node, volume_db := 0.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _streams.get(sound_name)
	p.bus = "SFX"
	p.volume_db = volume_db
	parent.add_child(p)
	if p.stream:
		p.play()
	return p


static func make_loop(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
