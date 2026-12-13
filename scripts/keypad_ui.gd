class_name KeypadUI
extends CenterContainer
## The gate's code keypad. Type with the mouse or with the keyboard's number keys
## (Backspace to erase, Enter to confirm). Esc or E to close.

signal submitted(code: String)

const LENGTH := 4
const SCREEN_GREEN := Color(0.4, 1.0, 0.5)
const SCREEN_RED := Color(1.0, 0.25, 0.2)

var _entry := ""
var _display: Label
var _locked := false  ## while "WRONG CODE" or "OPEN" is shown


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # (the whole screen: the panel in its middle)
	var panel := UIStyle.panel()
	add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var title := UIStyle.label("Gate code", 30, UIStyle.GOLD, 8)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	# The little screen
	var screen := PanelContainer.new()
	screen.add_theme_stylebox_override("panel", UIStyle.box(Color(0.02, 0.05, 0.03), Color(0.3, 0.3, 0.3), 2, 6))
	vbox.add_child(screen)
	_display = UIStyle.label("", 44, SCREEN_GREEN, 4)
	_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_display.custom_minimum_size = Vector2(0, 60)
	screen.add_child(_display)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	vbox.add_child(grid)
	for k in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "C", "0", "OK"]:
		var b := UIStyle.button(k, 28, Vector2(86, 62), "")
		b.pressed.connect(_press.bind(k))
		grid.add_child(b)

	var hint := UIStyle.label("Number keys   |   Enter: confirm   |   Esc: close", 14, Color(1, 1, 1, 0.7), 4)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(hint)
	_refresh()


## Clears the keypad when it opens.
func open() -> void:
	_entry = ""
	_locked = false
	_refresh()


func _press(k: String) -> void:
	if _locked:
		return
	match k:
		"C":
			_entry = ""
			Sound.play("beep", -6.0, 0.8)
		"OK":
			if _entry.length() < LENGTH:
				Sound.play("error", -10.0)
				return
			Sound.play("beep", -6.0, 1.2)
			submitted.emit(_entry)
			return
		_:
			if _entry.length() < LENGTH:
				_entry += k
				Sound.play("beep", -6.0)
	_refresh()


func show_error() -> void:
	_locked = true
	Sound.play("error", -4.0)
	_display.text = "WRONG CODE"
	_display.add_theme_color_override("font_color", SCREEN_RED)
	await get_tree().create_timer(0.9).timeout
	_locked = false
	_entry = ""
	_refresh()


func show_success() -> void:
	_locked = true
	Sound.play("unlock")
	_display.text = "OPEN"
	_display.add_theme_color_override("font_color", SCREEN_GREEN)


func _refresh() -> void:
	var shown := PackedStringArray()
	for i in LENGTH:
		shown.append(_entry[i] if i < _entry.length() else "_")
	_display.text = " ".join(shown)
	_display.add_theme_color_override("font_color", SCREEN_GREEN)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var digit := digit_of(key)
	if digit >= 0:
		_press(str(digit))
	elif key.keycode == KEY_BACKSPACE:
		if not _locked and not _entry.is_empty():
			_entry = _entry.substr(0, _entry.length() - 1)
			Sound.play("beep", -8.0, 0.9)
			_refresh()
	elif key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		_press("OK")
	else:
		return  # Esc and E are handled by the game (they close the keypad)
	get_viewport().set_input_as_handled()


## The digit of a key (top row or numeric keypad), or -1.
static func digit_of(key: InputEventKey) -> int:
	for k: int in [key.keycode, key.physical_keycode]:
		if k >= KEY_0 and k <= KEY_9:
			return k - KEY_0
		if k >= KEY_KP_0 and k <= KEY_KP_9:
			return k - KEY_KP_0
	return -1
