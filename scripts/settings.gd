extends Node
## Paramètres du joueur (autoload « Settings »), sauvegardés dans user://settings.cfg

signal changed

const SAVE_PATH := "user://settings.cfg"

var master_volume := 0.8      ## 0..1
var music_volume := 0.7       ## 0..1
var brightness := 1.0         ## 0.6..1.6
var mouse_sensitivity := 1.0  ## 0.3..2.0
var fullscreen := false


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
	changed.emit()


## Plein écran. On ne touche à la fenêtre que si c'est vraiment nécessaire :
## avant, une fenêtre agrandie reprenait sa petite taille à chaque réglage de volume.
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


## Quand le jeu est affiché à l'intérieur de l'éditeur Godot (onglet « Jeu »),
## sa fenêtre ne peut pas passer en plein écran.
static func can_change_window_mode() -> bool:
	if Engine.has_method("is_embedded_in_editor") and Engine.call("is_embedded_in_editor"):
		return false
	return DisplayServer.get_name() != "headless"


## F11 : plein écran, partout dans le jeu.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_F11 and can_change_window_mode():
		get_viewport().set_input_as_handled()
		set_value("fullscreen", not fullscreen)


## Crée un canal audio (envoyé vers « Master ») s'il n'existe pas encore.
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
	cfg.set_value("settings", "fullscreen", fullscreen)
	cfg.save(SAVE_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	master_volume = cfg.get_value("settings", "master_volume", master_volume)
	music_volume = cfg.get_value("settings", "music_volume", music_volume)
	brightness = cfg.get_value("settings", "brightness", brightness)
	mouse_sensitivity = cfg.get_value("settings", "mouse_sensitivity", mouse_sensitivity)
	fullscreen = cfg.get_value("settings", "fullscreen", fullscreen)
