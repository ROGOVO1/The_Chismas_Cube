extends Node
## Paramètres du joueur (autoload « Settings »), sauvegardés dans user://settings.cfg

signal changed

const SAVE_PATH := "user://settings.cfg"

var master_volume := 0.8      ## 0..1
var brightness := 1.0         ## 0.6..1.6
var mouse_sensitivity := 1.0  ## 0.3..2.0
var fullscreen := false


func _ready() -> void:
	load_settings()
	apply()


func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master_volume, 0.0001)))
	AudioServer.set_bus_mute(0, master_volume <= 0.0)
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	changed.emit()


func set_value(key: String, value: Variant) -> void:
	set(key, value)
	apply()
	save_settings()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "master_volume", master_volume)
	cfg.set_value("settings", "brightness", brightness)
	cfg.set_value("settings", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("settings", "fullscreen", fullscreen)
	cfg.save(SAVE_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	master_volume = cfg.get_value("settings", "master_volume", master_volume)
	brightness = cfg.get_value("settings", "brightness", brightness)
	mouse_sensitivity = cfg.get_value("settings", "mouse_sensitivity", mouse_sensitivity)
	fullscreen = cfg.get_value("settings", "fullscreen", fullscreen)
