class_name SettingsPanel
extends CenterContainer
## The "Settings" panel, used in the main menu and in the pause menu.

signal closed

var _reset_button: Button
var _reset_armed := false
var _fullscreen: CheckButton


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # (the whole screen: the panel in its middle)
	var panel := UIStyle.panel()
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var title := UIStyle.label("Settings", 40, UIStyle.GOLD, 8)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	_add_slider(vbox, "Volume", "master_volume", 0.0, 1.0, 0.05, true)
	_add_slider(vbox, "Music", "music_volume", 0.0, 1.0, 0.05, true)
	_add_slider(vbox, "Brightness", "brightness", 0.6, 1.6, 0.05, true)
	_add_slider(vbox, "Mouse sensitivity", "mouse_sensitivity", 0.3, 2.0, 0.05, true)
	_add_slider(vbox, "Field of view", "fov", 60.0, 110.0, 1.0, false, "°")
	_add_choice(vbox, "Graphics", "quality", ["Low", "Medium", "High"])

	var fs_row := HBoxContainer.new()
	vbox.add_child(fs_row)
	var fs_label := UIStyle.label("Fullscreen (F11)", 22)
	fs_label.custom_minimum_size.x = 240
	fs_row.add_child(fs_label)
	_fullscreen = CheckButton.new()
	_fullscreen.focus_mode = Control.FOCUS_NONE
	_fullscreen.button_pressed = Settings.fullscreen
	_fullscreen.toggled.connect(func(on: bool): Settings.set_value("fullscreen", on))
	fs_row.add_child(_fullscreen)
	if not Settings.can_change_window_mode():
		# In the editor's "Game" tab, the window cannot change its mode.
		_fullscreen.disabled = true
		fs_row.add_child(UIStyle.label("(not in the editor)", 16, Color(1, 1, 1, 0.6), 4))
	# F11 can toggle fullscreen while the panel is open.
	Settings.changed.connect(func(): _fullscreen.set_pressed_no_signal(Settings.fullscreen))

	_reset_button = UIStyle.button("Erase save", 20, Vector2(0, 44))
	_reset_button.pressed.connect(_on_reset_pressed)
	vbox.add_child(_reset_button)

	var back := UIStyle.button("Back", 24, Vector2(0, 52))
	back.pressed.connect(func(): closed.emit())
	vbox.add_child(back)


func _add_slider(parent: Control, text: String, key: String, min_v: float, max_v: float,
		step: float, as_percent: bool, unit := "") -> void:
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
		value_label.text = ("%d %%" % roundi(v * 100.0)) if as_percent else "%d%s" % [roundi(v), unit]
	update_text.call(slider.value)
	slider.value_changed.connect(func(v: float):
		update_text.call(v)
		Settings.set_value(key, v))


## A row of buttons, only one of them pressed (the value is its number).
func _add_choice(parent: Control, text: String, key: String, names: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var l := UIStyle.label(text, 22)
	l.custom_minimum_size.x = 240
	row.add_child(l)
	var group := ButtonGroup.new()
	for i in names.size():
		var b := UIStyle.button(names[i], 20, Vector2(104, 40))
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.button_pressed = int(Settings.get(key)) == i
		b.pressed.connect(func(): Settings.set_value(key, i))
		row.add_child(b)


## Erasing takes two clicks, to avoid accidents.
func _on_reset_pressed() -> void:
	if not _reset_armed:
		_reset_armed = true
		_reset_button.text = "Sure? Click again to erase"
		return
	GameState.reset_save()
	_reset_armed = false
	_reset_button.text = "Save erased"
	_reset_button.disabled = true
