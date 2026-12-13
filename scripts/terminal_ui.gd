class_name TerminalUI
extends CenterContainer
## The order terminal's screen. Pick a cube size to order it: it comes in on the
## conveyor belt. A size that is still locked is unlocked (with gold) and ordered in
## one go. Number keys 2 to 5 order a size too. Once today's quota is earned, the
## reindeer can be called from here (R) to go home. Esc or E close the screen (the game
## handles them).

signal ordered(size: int)
signal reindeer_called

const GREEN := Color(0.4, 1.0, 0.5)
const DIM := Color(0.2, 0.55, 0.28)
const AMBER := Color(1.0, 0.72, 0.2)
const RED := Color(1.0, 0.3, 0.22)
const SCREEN_BG := Color(0.01, 0.035, 0.02, 0.97)

var _info := {}
var _buttons := {}  ## size -> Button
var _status: Label
var _warning: Label
var _credit: Label
var _footer: Label
var _quota: Label
var _call_button: Button
var _locked := false  ## while an answer ("ORDER ACCEPTED", an error) is shown


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # (the whole screen: the panel in its middle)
	# An old computer: a monospaced font everywhere on the screen
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Courier New", "DejaVu Sans Mono", "Liberation Mono", "Consolas", "monospace"])
	var screen_theme := Theme.new()
	screen_theme.default_font = mono
	theme = screen_theme

	var panel := PanelContainer.new()
	var frame := UIStyle.box(SCREEN_BG, DIM, 3, 6)
	frame.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", frame)
	add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	vbox.add_child(_text("SANTA'S WAREHOUSE  -  CUBE ORDER SYSTEM v1.2", 22, GREEN))
	vbox.add_child(_text("=".repeat(46), 22, DIM))
	_status = _text("", 22, GREEN)
	vbox.add_child(_status)
	_credit = _text("", 22, GREEN)
	vbox.add_child(_credit)
	_quota = _text("", 22, GREEN)
	vbox.add_child(_quota)
	vbox.add_child(_text("", 10, GREEN))

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 8)
	vbox.add_child(grid)
	for size: int in GameState.CUBES:
		grid.add_child(_text("[%d]  %dx%d CUBE" % [size, size, size], 22, GREEN))
		grid.add_child(_text("REWARD %4d G" % GameState.reward_for(size), 22, DIM))
		var b := _button()
		b.pressed.connect(_press.bind(size))
		grid.add_child(b)
		_buttons[size] = b

	vbox.add_child(_text("", 10, GREEN))
	_call_button = _button()
	_call_button.custom_minimum_size = Vector2(640, 44)
	_call_button.pressed.connect(_press_call)
	vbox.add_child(_call_button)
	vbox.add_child(_text("", 6, GREEN))
	_warning = _text("", 20, AMBER)
	_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warning.custom_minimum_size = Vector2(640, 0)
	vbox.add_child(_warning)
	_footer = _text("", 16, DIM)
	vbox.add_child(_footer)
	vbox.add_child(_text("Click or press 2-5: order   |   R: call the reindeer   |   Esc / E: close", 16,
		Color(0.7, 0.85, 0.72)))


## Shows the screen. info: {"busy", "has_cube", "cube_size", "cube_solved", "reindeer_called"}.
func open(info: Dictionary) -> void:
	_info = info
	_locked = false
	_refresh()


## A refusal (not enough gold, station busy...).
func show_error(text: String) -> void:
	_locked = true
	Sound.play("error", -4.0)
	_status.text = "> ERROR: " + text
	_status.add_theme_color_override("font_color", RED)
	await get_tree().create_timer(1.2).timeout
	if _status.text == "> ERROR: " + text:
		_locked = false
		_refresh()


func show_accepted(size: int, scrapping: bool) -> void:
	_locked = true
	_status.text = "> ORDER ACCEPTED: %dx%d CUBE. IT IS ON ITS WAY." % [size, size]
	_status.add_theme_color_override("font_color", GREEN)
	_warning.text = "> THE OLD CUBE GOES TO THE SCRAP BIN." if scrapping else ""
	for b: Button in _buttons.values():
		b.disabled = true
	_call_button.disabled = true


func show_called() -> void:
	_locked = true
	Sound.play("order", -2.0)
	_status.text = "> REINDEER CALLED. ITS CAR WILL WAIT IN FRONT OF THE GATE."
	_status.add_theme_color_override("font_color", GREEN)
	_warning.text = ""
	for b: Button in _buttons.values():
		b.disabled = true
	_call_button.text = "REINDEER ON ITS WAY"
	_call_button.disabled = true


func _refresh() -> void:
	var busy: bool = _info.get("busy", false)
	var has_cube: bool = _info.get("has_cube", false)
	var n: int = _info.get("cube_size", 2)
	if busy:
		_status.text = "> STATION BUSY. PLEASE WAIT."
	elif has_cube:
		_status.text = "> STATION: A %dx%d CUBE IS WAITING." % [n, n]
	else:
		_status.text = "> STATION EMPTY. SELECT A CUBE."
	_status.add_theme_color_override("font_color", AMBER if busy else GREEN)
	_credit.text = "> CREDIT: %d G" % GameState.money
	var met := GameState.quota_met()
	_quota.text = "> DAY %d QUOTA: %d / %d G%s" % [GameState.day, mini(GameState.day_earned, GameState.quota()),
		GameState.quota(), "  -  MET" if met else ""]
	_quota.add_theme_color_override("font_color", GREEN if met else AMBER)
	if _info.get("reindeer_called", false):
		_call_button.text = "REINDEER ON ITS WAY"
		_call_button.disabled = true
	elif met:
		_call_button.text = "[R] CALL THE REINDEER AND GO HOME"
		_call_button.disabled = false
	else:
		_call_button.text = "[R] CALL THE REINDEER (QUOTA NOT MET)"
		_call_button.disabled = true
	if has_cube and not busy:
		_warning.text = "WARNING: A NEW ORDER SENDS THE CUBE ON THE STATION TO THE SCRAP BIN." \
			+ (" IT IS SOLVED: SEND IT TO SANTA INSTEAD!" if _info.get("cube_solved", false) else "")
	else:
		_warning.text = ""
	_footer.text = "ALL ORDERS ARE FINAL." + (" ALL ELVES ARE FINAL." if GameState.dread() > 0.6 else "")
	for size: int in _buttons:
		var b: Button = _buttons[size]
		if GameState.is_unlocked(size):
			b.text = "ORDER"
			b.disabled = busy
		else:
			b.text = "UNLOCK + ORDER  %d G" % GameState.price_for(size)
			b.disabled = busy or GameState.money < GameState.price_for(size)


func _press(size: int) -> void:
	if _locked or not visible:
		return
	var b: Button = _buttons[size]
	if b.disabled:
		Sound.play("error", -10.0)
		return
	Sound.play("beep", -6.0)
	ordered.emit(size)


func _press_call() -> void:
	if _locked or not visible:
		return
	if _call_button.disabled:
		Sound.play("error", -10.0)
		return
	Sound.play("beep", -6.0)
	reindeer_called.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_R or key.keycode == KEY_R:
		_press_call()
		get_viewport().set_input_as_handled()
		return
	var digit := KeypadUI.digit_of(key)
	if not GameState.CUBES.has(digit):
		return  # Esc and E are handled by the game (they close the screen)
	_press(digit)
	get_viewport().set_input_as_handled()


func _text(value: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


## A green-on-black screen button.
func _button() -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(250, 40)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_color_override("font_color", GREEN)
	b.add_theme_color_override("font_hover_color", Color.BLACK)
	b.add_theme_color_override("font_pressed_color", Color.BLACK)
	b.add_theme_color_override("font_disabled_color", Color(0.2, 0.35, 0.22))
	b.add_theme_stylebox_override("normal", UIStyle.box(Color(0.02, 0.1, 0.04), GREEN, 2, 2))
	b.add_theme_stylebox_override("hover", UIStyle.box(GREEN, GREEN, 2, 2))
	b.add_theme_stylebox_override("pressed", UIStyle.box(DIM, GREEN, 2, 2))
	b.add_theme_stylebox_override("disabled", UIStyle.box(Color(0.01, 0.04, 0.02), Color(0.12, 0.25, 0.14), 2, 2))
	return b
