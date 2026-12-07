class_name SettingsPanel
extends CenterContainer
## Panneau « Paramètres », utilisé dans le menu d'accueil et dans le menu pause.

signal closed

var _reset_button: Button
var _reset_armed := false
var _fullscreen: CheckButton


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var panel := UIStyle.panel()
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var title := UIStyle.label("Paramètres", 40, UIStyle.GOLD, 8)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	_add_slider(vbox, "Volume", "master_volume", 0.0, 1.0, 0.05, true)
	_add_slider(vbox, "Musique", "music_volume", 0.0, 1.0, 0.05, true)
	_add_slider(vbox, "Luminosité", "brightness", 0.6, 1.6, 0.05, true)
	_add_slider(vbox, "Sensibilité souris", "mouse_sensitivity", 0.3, 2.0, 0.05, true)

	var fs_row := HBoxContainer.new()
	vbox.add_child(fs_row)
	var fs_label := UIStyle.label("Plein écran (F11)", 22)
	fs_label.custom_minimum_size.x = 240
	fs_row.add_child(fs_label)
	_fullscreen = CheckButton.new()
	_fullscreen.focus_mode = Control.FOCUS_NONE
	_fullscreen.button_pressed = Settings.fullscreen
	_fullscreen.toggled.connect(func(on: bool): Settings.set_value("fullscreen", on))
	fs_row.add_child(_fullscreen)
	if not Settings.can_change_window_mode():
		# Dans l'onglet « Jeu » de l'éditeur, la fenêtre ne peut pas changer de mode.
		_fullscreen.disabled = true
		fs_row.add_child(UIStyle.label("(pas dans l'éditeur)", 16, Color(1, 1, 1, 0.6), 4))
	# F11 peut changer le plein écran pendant que le panneau est ouvert.
	Settings.changed.connect(func(): _fullscreen.set_pressed_no_signal(Settings.fullscreen))

	_reset_button = UIStyle.button("Effacer la sauvegarde", 20, Vector2(0, 44))
	_reset_button.pressed.connect(_on_reset_pressed)
	vbox.add_child(_reset_button)

	var back := UIStyle.button("Retour", 24, Vector2(0, 52))
	back.pressed.connect(func(): closed.emit())
	vbox.add_child(back)


func _add_slider(parent: Control, text: String, key: String, min_v: float, max_v: float,
		step: float, as_percent: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var l := UIStyle.label(text, 22)
	l.custom_minimum_size.x = 240
	row.add_child(l)
	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step
	slider.value = Settings.get(key)
	slider.custom_minimum_size = Vector2(260, 32)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	row.add_child(slider)
	var value_label := UIStyle.label("", 20, UIStyle.GOLD)
	value_label.custom_minimum_size.x = 70
	row.add_child(value_label)
	var update_text := func(v: float):
		value_label.text = ("%d %%" % roundi(v * 100.0)) if as_percent else str(v)
	update_text.call(slider.value)
	slider.value_changed.connect(func(v: float):
		update_text.call(v)
		Settings.set_value(key, v))


## Il faut cliquer deux fois pour effacer, pour éviter les accidents.
func _on_reset_pressed() -> void:
	if not _reset_armed:
		_reset_armed = true
		_reset_button.text = "Sûr ? Clique encore pour effacer"
		return
	GameState.reset_save()
	_reset_armed = false
	_reset_button.text = "Sauvegarde effacée"
	_reset_button.disabled = true
