extends Node
## The player's settings (autoload "Settings"), saved to user://settings.cfg

signal changed

## Graphics quality:
##   HIGH:   everything (ambient occlusion, soft shadows, 4 sun shadow cascades outside)
##   MEDIUM: no ambient occlusion, 2 sun shadow cascades
##   LOW:    no glow either, hard shadows, smaller shadow maps, and the 3D drawn at
##           70 % of the screen's resolution, then scaled up (AMD FSR)
enum Quality { LOW, MEDIUM, HIGH }

const SAVE_PATH := "user://settings.cfg"

var master_volume := 0.8      ## 0..1
var music_volume := 0.7       ## 0..1
var brightness := 1.0         ## 0.6..1.6
var mouse_sensitivity := 1.0  ## 0.3..2.0
var fov := 75.0               ## 60..110 degrees: the field of view, in first person
var fullscreen := false
var quality: int = Quality.HIGH  ## a Quality
var _applied_quality := -1       ## (the graphics are only set again when it changes)


func _ready() -> void:
	load_settings()
	apply()


func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master_volume, 0.0001)))
	AudioServer.set_bus_mute(0, master_volume <= 0.0)
	var music_bus := ensure_bus("Music")
	AudioServer.set_bus_volume_db(music_bus, linear_to_db(maxf(music_volume, 0.0001)))
	AudioServer.set_bus_mute(music_bus, music_volume <= 0.0)
	ensure_bus("SFX")
	_apply_window_mode()
	_apply_graphics()
	changed.emit()


## What costs the most to draw (the environment's effects are set by the game itself).
func _apply_graphics() -> void:
	if quality == _applied_quality:
		return
	_applied_quality = quality
	var root := get_tree().root
	var low := quality == Quality.LOW
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if low else Viewport.SCALING_3D_MODE_BILINEAR
	root.scaling_3d_scale = 0.7 if low else 1.0
	root.positional_shadow_atlas_size = 2048 if low else 4096
	var soft := RenderingServer.SHADOW_QUALITY_HARD if low else RenderingServer.SHADOW_QUALITY_SOFT_LOW
	RenderingServer.directional_soft_shadow_filter_set_quality(soft)
	RenderingServer.positional_soft_shadow_filter_set_quality(soft)
	RenderingServer.directional_shadow_atlas_set_size(2048 if low else 4096, true)


## Fullscreen. The window is only touched when really needed: before, a maximised
## window went back to its small size every time a volume was changed.
func _apply_window_mode() -> void:
	if not can_change_window_mode():
		return
	var mode := DisplayServer.window_get_mode()
	var is_fullscreen := mode == DisplayServer.WINDOW_MODE_FULLSCREEN \
		or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if fullscreen and not is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not fullscreen and is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


## When the game is shown inside the Godot editor ("Game" tab), its window cannot
## go fullscreen.
static func can_change_window_mode() -> bool:
	if Engine.has_method("is_embedded_in_editor") and Engine.call("is_embedded_in_editor"):
		return false
	return DisplayServer.get_name() != "headless"


## F11: fullscreen, anywhere in the game.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_F11 and can_change_window_mode():
		get_viewport().set_input_as_handled()
		set_value("fullscreen", not fullscreen)


## Creates an audio bus (sent to "Master") if it does not exist yet.
static func ensure_bus(bus_name: String) -> int:
	var index := AudioServer.get_bus_index(bus_name)
	if index == -1:
		AudioServer.add_bus()
		index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, "Master")
	return index


func set_value(key: String, value: Variant) -> void:
	set(key, value)
	apply()
	save_settings()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "master_volume", master_volume)
	cfg.set_value("settings", "music_volume", music_volume)
	cfg.set_value("settings", "brightness", brightness)
	cfg.set_value("settings", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("settings", "fov", fov)
	cfg.set_value("settings", "fullscreen", fullscreen)
	cfg.set_value("settings", "quality", quality)
	cfg.save(SAVE_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	master_volume = cfg.get_value("settings", "master_volume", master_volume)
	music_volume = cfg.get_value("settings", "music_volume", music_volume)
	brightness = cfg.get_value("settings", "brightness", brightness)
	mouse_sensitivity = cfg.get_value("settings", "mouse_sensitivity", mouse_sensitivity)
	var saved_fov: Variant = cfg.get_value("settings", "fov", fov)
	fov = clampf(float(saved_fov), 60.0, 110.0) if (saved_fov is float or saved_fov is int) else 75.0
	fullscreen = cfg.get_value("settings", "fullscreen", fullscreen)
	quality = clampi(cfg.get_value("settings", "quality", quality), Quality.LOW, Quality.HIGH)
