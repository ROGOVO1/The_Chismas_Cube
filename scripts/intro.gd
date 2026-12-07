extends Control
## Cinématique d'introduction. Appuie sur Entrée pour la passer.
##
## Tout est dessiné en code (enveloppe, lettre, cube, pôle Nord) et animé par
## une seule « timeline » (un Tween qui enchaîne les étapes).

const NEXT_SCENE := "res://scenes/main.tscn"
const LINES := [
	"You have received a letter from your job interview...",
	"You got the job...",
	"Go to the North Pole and solve as many Rubik's cubes as possible.",
	"But remember...",
]
const FINAL_WORDS := ["santa...", "like...", "clever...", "kid..."]
const TYPE_SPEED := 0.045  ## secondes par lettre

const PAPER := Color(0.96, 0.93, 0.85)
const ENVELOPE := Color(0.93, 0.87, 0.72)
const ENVELOPE_BACK := Color(0.78, 0.7, 0.55)
const FLAP := Color(0.88, 0.81, 0.65)
const INK := Color(0.2, 0.12, 0.1)
const STAMP_RED := Color(0.8, 0.08, 0.08)
const CUBE_COLORS := [
	Color(0.95, 0.95, 0.95), Color(0.85, 0.1, 0.1), Color(0.1, 0.3, 0.85),
	Color(1.0, 0.85, 0.1), Color(1.0, 0.5, 0.05), Color(0.1, 0.65, 0.2),
]

# --- État du dessin, animé par la timeline ---
var envelope_alpha := 0.0
var flap := 0.0          ## 0 = fermée, 1 = ouverte
var letter_out := 0.0    ## 0 = dans l'enveloppe, 1 = sortie
var letter_drop := 0.0   ## 1 = lettre redescendue au centre
var letter_alpha := 0.0
var stamp := 0.0         ## le tampon « HIRED »
var cube_alpha := 0.0
var cube_solve := 0.0    ## 0 = mélangé, 1 = résolu
var pole_alpha := 0.0
var shake := 0.0

var stage: Control
var art: Control
var dark: ColorRect
var fade: ColorRect
var line_label: Label
var big_label: Label
var snow: CPUParticles2D
var timeline: Tween

var _done := false
var _last_chars := 0
var _time := 0.0
var _scrambled: Array[Color] = []
var _thresholds: Array[float] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_prepare_cube()
	_build_nodes()
	Sound.play_music("music_box", -10.0, 2.0)
	_build_timeline()


# --- Construction -------------------------------------------------------------

func _build_nodes() -> void:
	var screen := get_viewport_rect().size
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.09)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	snow = CPUParticles2D.new()
	snow.amount = 160
	snow.lifetime = 14.0
	snow.preprocess = 14.0
	snow.position = Vector2(screen.x / 2.0, -20)
	snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	snow.emission_rect_extents = Vector2(screen.x / 2.0 + 60, 10)
	snow.direction = Vector2(0.1, 1)
	snow.spread = 15.0
	snow.initial_velocity_min = 30.0
	snow.initial_velocity_max = 70.0
	snow.gravity = Vector2(0, 12)
	snow.scale_amount_min = 0.2
	snow.scale_amount_max = 0.6
	snow.texture = _flake_texture()
	add_child(snow)

	stage = _full_rect(Control.new())
	add_child(stage)
	art = _full_rect(Control.new())
	art.draw.connect(_draw_art)
	stage.add_child(art)

	dark = ColorRect.new()
	dark.color = Color(0, 0, 0, 0)
	_full_rect(dark)
	add_child(dark)

	line_label = _make_label(34, Color(0.95, 0.92, 0.85), 8)
	line_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line_label.offset_left = 80
	line_label.offset_right = -80
	line_label.offset_bottom = -90
	add_child(line_label)

	big_label = _make_label(88, Color(0.85, 0.04, 0.04), 14)
	big_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stage.add_child(big_label)

	var hint := _make_label(16, Color(1, 1, 1, 0.55), 4)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	hint.offset_right = -20
	hint.offset_bottom = -16
	hint.text = "Entrée : passer"
	add_child(hint)

	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	_full_rect(fade)
	add_child(fade)


func _full_rect(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _make_label(font_size: int, color: Color, outline: int) -> Label:
	var l := Label.new()
	_full_rect(l)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", outline)
	return l


## Un petit flocon rond et flou.
func _flake_texture() -> ImageTexture:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for x in 16:
		for y in 16:
			var d := Vector2(x - 7.5, y - 7.5).length() / 7.5
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) ** 1.5))
	return ImageTexture.create_from_image(img)


func _prepare_cube() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 25
	for i in 27:
		_scrambled.append(CUBE_COLORS[rng.randi() % CUBE_COLORS.size()])
		_thresholds.append(rng.randf_range(0.05, 0.95))


# --- La timeline --------------------------------------------------------------

func _build_timeline() -> void:
	timeline = create_tween()
	timeline.tween_property(fade, "color:a", 0.0, 1.2)

	# 1. Une lettre arrive
	timeline.tween_property(self, "envelope_alpha", 1.0, 1.0)
	timeline.parallel().tween_property(self, "letter_alpha", 1.0, 1.0)
	_type(LINES[0], 1.8)

	# 2. On l'ouvre : embauché !
	timeline.tween_property(self, "flap", 1.0, 0.6)
	timeline.tween_property(self, "letter_out", 1.0, 1.0).set_trans(Tween.TRANS_SINE)
	timeline.tween_property(self, "envelope_alpha", 0.0, 0.6)
	timeline.tween_property(self, "letter_drop", 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	timeline.tween_callback(Sound.play.bind("stamp", 0.0, 1.0))
	timeline.tween_property(self, "stamp", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	timeline.tween_callback(_shake.bind(0.4))
	_type(LINES[1], 1.8)

	# 3. Direction le pôle Nord
	timeline.tween_property(self, "letter_alpha", 0.0, 0.7)
	timeline.tween_property(self, "cube_alpha", 1.0, 0.8)
	timeline.parallel().tween_property(self, "pole_alpha", 1.0, 0.8)
	_type(LINES[2], 0.3)
	timeline.tween_property(self, "cube_solve", 1.0, 2.5)
	timeline.tween_callback(Sound.play.bind("solved", -6.0, 1.0))
	timeline.tween_interval(1.2)

	# 4. Mais souviens-toi...
	timeline.tween_callback(Sound.stop_music.bind(2.0))
	timeline.tween_property(dark, "color:a", 0.85, 2.0)
	timeline.parallel().tween_property(snow, "speed_scale", 0.15, 2.0)
	_type(LINES[3], 1.5)
	timeline.tween_callback(Sound.play_music.bind("drone", -4.0, 1.0))
	timeline.tween_property(line_label, "modulate:a", 0.0, 0.8)
	timeline.parallel().tween_property(dark, "color:a", 1.0, 0.8)

	# 5. santa... like... clever... kid...
	for i in FINAL_WORDS.size():
		timeline.tween_callback(_add_word.bind(FINAL_WORDS[i], i == FINAL_WORDS.size() - 1))
		timeline.tween_interval(1.4)
	timeline.tween_interval(1.2)
	timeline.tween_callback(Sound.stop_music.bind(1.5))
	timeline.tween_property(fade, "color:a", 1.0, 1.5)
	timeline.tween_callback(_finish)


## Ajoute à la timeline : afficher une phrase lettre par lettre, puis attendre.
func _type(text: String, hold: float) -> void:
	timeline.tween_callback(_show_line.bind(text))
	timeline.tween_property(line_label, "visible_ratio", 1.0, text.length() * TYPE_SPEED).from(0.0)
	timeline.tween_interval(hold)


func _show_line(text: String) -> void:
	line_label.text = text
	line_label.visible_ratio = 0.0
	line_label.modulate.a = 1.0
	_last_chars = 0


func _add_word(word: String, last: bool) -> void:
	big_label.text = word if big_label.text.is_empty() else big_label.text + "\n" + word
	Sound.play("boom", 0.0 if last else -3.0, 0.85 if last else 1.0)
	_shake(1.6 if last else 1.0)


func _shake(amount: float) -> void:
	shake = amount


func _finish() -> void:
	if _done:
		return
	_done = true
	if timeline:
		timeline.kill()
	Sound.stop_music(0.4)
	get_tree().change_scene_to_file(NEXT_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var key := (event as InputEventKey).keycode
		if key == KEY_ENTER or key == KEY_KP_ENTER:
			_finish()


func _process(delta: float) -> void:
	_time += delta
	# Bruit de machine à écrire pour chaque lettre qui apparaît
	var chars := line_label.visible_characters
	if chars > _last_chars:
		if line_label.text.substr(chars - 1, 1) != " ":
			Sound.play("type", -14.0, randf_range(0.9, 1.2))
		_last_chars = chars
	# Tremblement de l'écran
	shake = maxf(shake - delta * 2.5, 0.0)
	stage.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * 14.0
	big_label.modulate.a = 1.0 if shake < 0.3 or randf() > 0.25 else 0.4
	art.queue_redraw()


# --- Dessin -------------------------------------------------------------------

func _draw_art() -> void:
	var s := art.size
	var c := Vector2(s.x / 2.0, s.y * 0.4 + sin(_time * 1.5) * 6.0)
	if envelope_alpha > 0.01:
		_draw_envelope_and_letter(c)
	elif letter_alpha > 0.01:
		_draw_letter(c)
	if stamp > 0.01 and letter_alpha > 0.01:
		_draw_stamp(_letter_rect(c).get_center() + Vector2(50, 70))
	if cube_alpha > 0.01:
		_draw_cube(Vector2(s.x * 0.4, c.y + 20), 110.0)
	if pole_alpha > 0.01:
		_draw_pole(Vector2(s.x * 0.62, c.y + 190))


func _a(col: Color, alpha: float) -> Color:
	return Color(col.r, col.g, col.b, col.a * alpha)


func _letter_rect(c: Vector2) -> Rect2:
	var top := c.y - 100.0 - letter_out * 160.0 + letter_drop * 130.0
	return Rect2(c.x - 160, top, 320, 300)


func _draw_envelope_and_letter(c: Vector2) -> void:
	var ea := envelope_alpha
	var l := c.x - 190.0
	var r := c.x + 190.0
	var t := c.y - 120.0
	var b := c.y + 120.0
	# Le fond de l'enveloppe
	art.draw_rect(Rect2(l, t, 380, 240), _a(ENVELOPE_BACK, ea))
	# Rabat ouvert : derrière la lettre
	if flap > 0.5:
		var tip := Vector2(c.x, t - 130.0 * (flap * 2.0 - 1.0))
		art.draw_colored_polygon(PackedVector2Array([Vector2(l, t), Vector2(r, t), tip]), _a(FLAP, ea))
	_draw_letter(c)
	# La poche avant (avec l'encoche en V)
	var front := PackedVector2Array([Vector2(l, t), Vector2(c.x, c.y + 10), Vector2(r, t), Vector2(r, b), Vector2(l, b)])
	art.draw_colored_polygon(front, _a(ENVELOPE, ea))
	art.draw_polyline(PackedVector2Array([Vector2(l, b), Vector2(c.x, c.y + 10), Vector2(r, b)]), _a(ENVELOPE_BACK, ea), 2.0)
	# Rabat fermé : devant, avec le cachet de cire
	if flap <= 0.5:
		var tip := Vector2(c.x, t + 130.0 * (1.0 - flap * 2.0))
		art.draw_colored_polygon(PackedVector2Array([Vector2(l, t), Vector2(r, t), tip]), _a(FLAP, ea))
		art.draw_circle(tip, 18.0, _a(STAMP_RED, ea))
		art.draw_circle(tip, 11.0, _a(STAMP_RED.darkened(0.3), ea))


func _draw_letter(c: Vector2) -> void:
	var la := letter_alpha
	var rect := _letter_rect(c)
	art.draw_rect(rect, _a(PAPER, la))
	art.draw_rect(rect, _a(Color(0.7, 0.62, 0.5), la), false, 2.0)
	var font := ThemeDB.fallback_font
	var x := rect.position.x + 20
	var w := rect.size.x - 40
	var y := rect.position.y + 40
	art.draw_string(font, Vector2(x, y), "NORTH POLE WORKSHOP", HORIZONTAL_ALIGNMENT_CENTER, w, 20, _a(STAMP_RED, la))
	var lines := ["Dear applicant,", "", "We are pleased to inform you", "that you have been hired as a",
		"CUBE ELF.", "", "Report to the workshop at once."]
	for i in lines.size():
		art.draw_string(font, Vector2(x, y + 36 + i * 22), lines[i], HORIZONTAL_ALIGNMENT_LEFT, w, 15, _a(INK, la))
	art.draw_string(font, Vector2(x, rect.end.y - 24), "- S.", HORIZONTAL_ALIGNMENT_RIGHT, w, 18, _a(INK, la))


func _draw_stamp(center: Vector2) -> void:
	var zoom := lerpf(2.6, 1.0, stamp)
	var col := _a(STAMP_RED, stamp * letter_alpha)
	art.draw_set_transform(center, -0.28, Vector2(zoom, zoom))
	art.draw_rect(Rect2(-85, -32, 170, 64), col, false, 5.0)
	art.draw_string(ThemeDB.fallback_font, Vector2(-85, 14), "HIRED", HORIZONTAL_ALIGNMENT_CENTER, 170, 40, col)
	art.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Un Rubik's cube en perspective isométrique qui se résout petit à petit.
func _draw_cube(cc: Vector2, cube_size: float) -> void:
	var k := 0.866 * cube_size
	var top := cc + Vector2(0, -cube_size)
	var ur := cc + Vector2(k, -cube_size * 0.5)
	var lr := cc + Vector2(k, cube_size * 0.5)
	var bottom := cc + Vector2(0, cube_size)
	var ll := cc + Vector2(-k, cube_size * 0.5)
	var ul := cc + Vector2(-k, -cube_size * 0.5)
	var hexagon := PackedVector2Array([top, ur, lr, bottom, ll, ul])
	art.draw_colored_polygon(hexagon, _a(Color(0.05, 0.05, 0.06), cube_alpha))
	# Chaque face : origine + 2 côtés, couleur une fois résolue, ombrage
	var faces := [[ul, top - ul, cc - ul, 0, 1.0], [ul, cc - ul, ll - ul, 1, 0.82], [cc, ur - cc, bottom - cc, 2, 0.66]]
	for f in faces:
		var origin: Vector2 = f[0]
		var a: Vector2 = f[1]
		var b: Vector2 = f[2]
		var face: int = f[3]
		var shade: float = f[4]
		for i in 3:
			for j in 3:
				var idx := face * 9 + i * 3 + j
				var col: Color = CUBE_COLORS[face] if cube_solve >= _thresholds[idx] else _scrambled[idx]
				col = Color(col.r * shade, col.g * shade, col.b * shade)
				var u0 := i / 3.0 + 0.05
				var u1 := (i + 1) / 3.0 - 0.05
				var v0 := j / 3.0 + 0.05
				var v1 := (j + 1) / 3.0 - 0.05
				var quad := PackedVector2Array([
					origin + a * u0 + b * v0, origin + a * u1 + b * v0,
					origin + a * u1 + b * v1, origin + a * u0 + b * v1])
				art.draw_colored_polygon(quad, _a(col, cube_alpha))


## Le poteau du pôle Nord (rayé rouge et blanc) avec sa pancarte.
func _draw_pole(base: Vector2) -> void:
	var pa := pole_alpha
	var height := 300.0
	art.draw_set_transform(base, 0.0, Vector2(1.0, 0.3))
	art.draw_circle(Vector2.ZERO, 90.0, _a(Color(0.92, 0.95, 1.0), pa))
	art.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in 12:
		var col := STAMP_RED if i % 2 == 0 else Color.WHITE
		art.draw_rect(Rect2(base.x - 13, base.y - height + i * height / 12.0, 26, height / 12.0 + 1), _a(col, pa))
	art.draw_circle(Vector2(base.x, base.y - height - 14), 20.0, _a(Color(1, 0.8, 0.3), pa))
	var sign_rect := Rect2(base.x + 14, base.y - height + 50, 180, 48)
	art.draw_rect(sign_rect, _a(Color(0.55, 0.36, 0.2), pa))
	art.draw_rect(sign_rect, _a(Color(0.33, 0.2, 0.11), pa), false, 3.0)
	art.draw_string(ThemeDB.fallback_font, sign_rect.position + Vector2(0, 32), "NORTH POLE",
		HORIZONTAL_ALIGNMENT_CENTER, sign_rect.size.x, 24, _a(Color(1, 0.95, 0.85), pa))
