class_name DialogueUI
extends Control
## A conversation box at the bottom of the screen: who speaks, what they say (it comes
## out letter by letter), and, for a question, the answers to choose from (click one, or
## press its number). main.gd opens it (Mode.TALK) and passes the answer on.

signal chosen(index: int)

const REVEAL := 38.0  ## letters per second

var _panel: PanelContainer
var _speaker: Label
var _line: Label
var _choices: VBoxContainer
var _answers: Array = []  ## the answers waiting for the line to be out
var _shown := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := UIStyle.panel()
	_panel = panel
	panel.visible = false  # (until someone speaks)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.custom_minimum_size = Vector2(760, 0)
	panel.offset_left = -380
	panel.offset_right = 380
	panel.offset_bottom = -48
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)
	_speaker = UIStyle.label("", 20, UIStyle.GOLD, 6)
	vbox.add_child(_speaker)
	_line = UIStyle.label("", 24, Color.WHITE, 6)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING  # (laid out whole: no reflow as it types)
	_line.custom_minimum_size = Vector2(700, 0)
	vbox.add_child(_line)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 8)
	vbox.add_child(_choices)


## Someone speaks, and the elf answers with one of `answers` (chosen is emitted).
func ask(speaker: String, line: String, answers: Array) -> void:
	say(speaker, line)
	_answers = answers


## Someone speaks (no answer to give). speaker "": a description, in grey.
func say(speaker: String, line: String) -> void:
	_clear_choices()
	_answers = []
	_panel.visible = true
	_speaker.text = speaker
	_speaker.visible = speaker != ""
	_line.text = line
	_line.add_theme_color_override("font_color", Color.WHITE if speaker != "" else Color(0.75, 0.75, 0.8))
	_line.visible_characters = 0
	_shown = 0.0
	_panel.offset_top = _panel.offset_bottom  # (it grows back up to fit, from the bottom: a shorter line, a smaller box)


func close() -> void:
	_clear_choices()
	_answers = []
	_line.text = ""
	_panel.visible = false


func _process(delta: float) -> void:
	if not visible or _line.text == "":
		return
	var total := _line.text.length()
	if _line.visible_characters >= 0 and _line.visible_characters < total:
		_shown += delta * REVEAL
		_line.visible_characters = mini(int(_shown), total)
		return
	if not _answers.is_empty() and _choices.get_child_count() == 0:
		_show_choices()


## The answers, once the line is out: a button each, numbered.
func _show_choices() -> void:
	for i in _answers.size():
		var b := UIStyle.button("%d.  %s" % [i + 1, _answers[i]], 20, Vector2(700, 46))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_choose.bind(i))
		_choices.add_child(b)


func _choose(index: int) -> void:
	if _answers.is_empty() or index >= _answers.size():
		return
	_answers = []
	_clear_choices()
	chosen.emit(index)


func _clear_choices() -> void:
	for c in _choices.get_children():
		_choices.remove_child(c)
		c.queue_free()


## Keys (main.gd passes them on while the box is open): 1, 2... choose; Enter or Space
## shows the whole line at once.
func handle_key(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if _line.visible_characters >= 0 and _line.visible_characters < _line.text.length():
		if key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER or key.keycode == KEY_SPACE:
			_shown = _line.text.length()
		return
	var digit := KeypadUI.digit_of(key)
	if digit >= 1 and _choices.get_child_count() > 0:
		Sound.play("click", -4.0)
		_choose(digit - 1)
