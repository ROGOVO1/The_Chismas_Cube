extends Node3D
## Le jeu : on se promène dans l'atelier et dehors, puis on résout des cubes au socle.
##
## Deux modes :
##   WALK  : le lutin marche (WASD + souris). E près du socle pour résoudre.
##   SOLVE : caméra autour du cube, on le tourne à la souris. E pour repartir.

enum Mode { WALK, SOLVE }

const SCRAMBLE_MOVES := {2: 10, 3: 20, 4: 35, 5: 50}
const DRAG_THRESHOLD := 12.0
const CUBIE_SIZE := 0.25          ## Taille d'un petit cube en mètres
const CUBE_LAYER := 2             ## Couche de collision du cube (voir rubik_cube.gd)
const PLAYER_START := Vector3(0, 0.1, 7.0)
const USE_DISTANCE := 2.8

var mode := Mode.WALK
var paused := false

var player: Player
var workshop: Workshop
var outside: Outside
var env: Environment
var solve_camera: Camera3D

var cube: RubikCube
var current_size := 2
var delivering := false
var cube_home := Vector3.ZERO

# Caméra de résolution (tourne autour du cube)
var yaw := 0.0
var pitch := -0.35
var distance := 2.0
var _blend := 1.0
var _blend_from := Transform3D()
var _time := 0.0

# Souris en mode résolution
var _drag_start := Vector2.ZERO
var _drag_body: Node = null
var _drag_normal := Vector3.ZERO
var _drag_point := Vector3.ZERO
var _drag_used := false
var _orbiting := false

# Interface
var money_label: Label
var walk_hud: Control
var prompt_label: Label
var hint_label: Label
var solve_ui: Control
var status_label: Label
var send_button: Button
var size_buttons := {}
var letter_panel: PanelContainer
var letter_label: Label
var pause_root: Control
var pause_box: VBoxContainer
var _hint_time := 14.0
var _letter_tween: Tween
var wind: AudioStreamPlayer


func _ready() -> void:
	randomize()
	Player.ensure_input_actions()
	_build_environment()

	workshop = Workshop.new()
	add_child(workshop)
	outside = Outside.new()
	add_child(outside)

	player = Player.new()
	player.position = PLAYER_START
	add_child(player)
	outside.follow_target = player

	solve_camera = Camera3D.new()
	solve_camera.fov = 50.0
	solve_camera.near = 0.02
	add_child(solve_camera)

	cube = RubikCube.new()
	add_child(cube)
	cube.solved.connect(_on_cube_solved)
	cube.move_finished.connect(_on_move_finished)

	_build_ui()
	GameState.money_changed.connect(func(_m): _refresh_ui())
	GameState.sizes_changed.connect(_on_sizes_changed)
	Settings.changed.connect(_apply_settings)
	_apply_settings()

	_new_cube(GameState.unlocked_sizes.max())
	_set_mode(Mode.WALK, false)

	# Sons d'ambiance : musique douce, feu de cheminée (en 3D), vent dehors
	Sound.play_music("music_box", -16.0, 3.0)
	Sound.make_3d("fire", self, Workshop.FIREPLACE_MOUTH + Vector3(0.4, 0, 0), 0.0, 2.0, 16.0)
	wind = Sound.make_loop_player("wind", self, -30.0)


func _apply_settings() -> void:
	env.adjustment_enabled = true
	env.adjustment_brightness = Settings.brightness


# --- Ciel, lumière ------------------------------------------------------------

func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.4, 0.56, 0.78)
	sky_mat.sky_horizon_color = Color(0.82, 0.86, 0.92)
	sky_mat.ground_horizon_color = Color(0.85, 0.88, 0.92)
	sky_mat.ground_bottom_color = Color(0.78, 0.8, 0.84)
	var sky := Sky.new()
	sky.sky_material = sky_mat

	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.ssao_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color(0.85, 0.88, 0.93)
	env.fog_density = 0.012
	env.fog_sky_affect = 0.3
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.95, 0.88)
	sun.light_energy = 1.1
	sun.rotation_degrees = Vector3(-35, -40, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)


# --- Cube -------------------------------------------------------------------

func _cube_width() -> float:
	return current_size * CUBIE_SIZE


func _default_distance() -> float:
	return _cube_width() * 2.6 + 0.5


func _min_distance() -> float:
	return _cube_width() * 1.4 + 0.3


func _max_distance() -> float:
	return _cube_width() * 4.5 + 1.5


func _new_cube(size: int) -> void:
	current_size = size
	cube.rotation = Vector3.ZERO
	cube.scale = Vector3.ONE * CUBIE_SIZE
	cube.build(size)
	cube.scramble(SCRAMBLE_MOVES[size])
	cube.set_corruption(GameState.dread())
	cube_home = Workshop.STATION_TOP + Vector3(0, 0.3 + _cube_width() / 2.0, 0)
	cube.position = cube_home
	distance = _default_distance()
	delivering = false
	send_button.disabled = true
	_set_status("Résous le cube %dx%d (récompense : %d or)" % [size, size, GameState.reward_for(size)])
	_refresh_ui()


func _on_cube_solved() -> void:
	if delivering:
		return
	Sound.play("solved", -2.0)
	send_button.disabled = false
	_set_status("Cube résolu ! Envoie-le au Père Noël.")


func _on_move_finished() -> void:
	if cube.is_scrambled:
		Sound.play("twist", -6.0, randf_range(0.9, 1.15))
	if not delivering:
		send_button.disabled = not cube.is_solved()


## Le cube rétrécit, file dans le feu de la cheminée et monte vers le Père Noël.
func _on_send_pressed() -> void:
	# Pas pendant qu'un coup tourne encore : le cube pourrait être mélangé à l'arrivée.
	if delivering or cube.has_pending_moves() or not cube.is_solved():
		return
	delivering = true
	send_button.disabled = true
	Sound.play("send")
	_set_status("Envoi par la cheminée...")
	var tween := create_tween().set_parallel()
	tween.tween_property(cube, "scale", Vector3.ONE * CUBIE_SIZE * 0.35, 1.1)
	tween.tween_property(cube, "rotation", Vector3(0, TAU, 0), 1.1)
	tween.tween_property(cube, "position", Workshop.FIREPLACE_MOUTH, 1.1) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.chain().tween_property(cube, "position", Workshop.CHIMNEY_TOP, 0.9) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tween.finished
	var letter := GameState.deliver(current_size)
	_show_letter(letter)
	# (si la sauvegarde a été effacée pendant l'envoi, cette taille n'est plus débloquée)
	_new_cube(current_size if GameState.is_unlocked(current_size) else GameState.unlocked_sizes.max())


func _on_size_pressed(size: int) -> void:
	if delivering:
		return
	if GameState.is_unlocked(size) or GameState.try_unlock(size):
		_new_cube(size)
	else:
		_set_status("Pas assez d'or pour le %dx%d (il faut %d)." % [size, size, GameState.price_for(size)])


## Appelé quand on débloque une taille... ou quand la sauvegarde est effacée
## depuis le menu pause : dans ce cas on revient à un cube encore débloqué.
func _on_sizes_changed() -> void:
	_refresh_ui()
	if not delivering and not GameState.is_unlocked(current_size):
		_new_cube(GameState.unlocked_sizes.max())


# --- Modes --------------------------------------------------------------------

func _set_mode(new_mode: Mode, with_sound := true) -> void:
	mode = new_mode
	if with_sound:
		Sound.play("click", -10.0)
	var walking := mode == Mode.WALK
	walk_hud.visible = walking
	solve_ui.visible = not walking
	_drag_body = null
	_orbiting = false
	if walking:
		player.camera.current = true
	else:
		if not delivering:
			cube.position = cube_home
		# La caméra part de la vue du lutin et glisse jusqu'au cube.
		var to_player := player.global_position - cube_home
		yaw = atan2(to_player.x, to_player.z)
		pitch = -0.35
		distance = _default_distance()
		_blend_from = player.camera.global_transform
		_blend = 0.0
		solve_camera.global_transform = _blend_from
		solve_camera.current = true
	_update_controls()


func _update_controls() -> void:
	player.controls_enabled = mode == Mode.WALK and not paused
	if player.controls_enabled:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Le lutin est-il assez près du socle, et le regarde-t-il ?
func _can_use_station() -> bool:
	if delivering:
		return false
	var eye := player.camera.global_position
	var to_cube := cube_home - eye
	if Vector2(to_cube.x, to_cube.z).length() > USE_DISTANCE:
		return false
	var forward := -player.camera.global_transform.basis.z
	return forward.dot(to_cube.normalized()) > 0.6


# --- Boucle -----------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	# Le vent est fort dehors et étouffé dans l'atelier
	var wind_target := -26.0 if player.is_inside() else -9.0
	wind.volume_db = lerpf(wind.volume_db, wind_target, clampf(delta * 2.0, 0.0, 1.0))
	if mode == Mode.SOLVE:
		_update_solve_camera(delta)
	else:
		_update_walk_hud(delta)
		# Le cube flotte doucement au-dessus du socle.
		if not delivering:
			cube.position = cube_home + Vector3(0, sin(_time * 1.5) * 0.04, 0)


func _update_walk_hud(delta: float) -> void:
	var near := _can_use_station()
	prompt_label.visible = near
	if near:
		prompt_label.text = "%s : résoudre le cube %dx%d" % [Player.key_label(KEY_E), current_size, current_size]
	if _hint_time > 0.0:
		_hint_time -= delta
		hint_label.modulate.a = clampf(_hint_time, 0.0, 1.0)


func _update_solve_camera(delta: float) -> void:
	# La caméra ne doit passer ni sous le plancher ni dans le plafond.
	# Si elle irait trop haut (ou trop bas), elle se rapproche du cube.
	var room_up := Workshop.HEIGHT - 0.4 - cube_home.y
	var room_down := cube_home.y - 0.25
	var min_d := _min_distance()
	pitch = clampf(pitch,
		-minf(asin(clampf(room_up / min_d, 0.0, 1.0)), 1.35),
		minf(asin(clampf(room_down / min_d, 0.0, 1.0)), 1.2))
	var height := -sin(pitch)  # > 0 : la caméra est au-dessus du cube
	var d := distance
	if height > 0.001:
		d = minf(d, room_up / height)
	elif height < -0.001:
		d = minf(d, room_down / -height)
	var offset := Vector3(cos(pitch) * sin(yaw), -sin(pitch), cos(pitch) * cos(yaw)) * d
	var target := Transform3D(Basis(), cube_home + offset).looking_at(cube_home, Vector3.UP)
	if _blend < 1.0:
		_blend = minf(_blend + delta / 0.6, 1.0)
		solve_camera.global_transform = _blend_from.interpolate_with(target, smoothstep(0.0, 1.0, _blend))
	else:
		solve_camera.global_transform = target


# --- Entrées ----------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo() \
			and (event as InputEventKey).keycode == KEY_ESCAPE:
		_set_paused(not paused)
		return
	if paused:
		return

	if mode == Mode.WALK:
		if event.is_action_pressed("interact") and _can_use_station():
			_set_mode(Mode.SOLVE)
		elif event is InputEventMouseButton and event.is_pressed():
			_update_controls()  # reprend la souris si elle avait été libérée
		return

	# --- Mode résolution ---
	if event.is_action_pressed("interact"):
		_set_mode(Mode.WALK)
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		var w := _cube_width()
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_start_drag(mb.position)
			else:
				_drag_body = null
				_orbiting = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_orbiting = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			distance = maxf(distance - w * 0.15, _min_distance())
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			distance = minf(distance + w * 0.15, _max_distance())

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _orbiting:
			# screen_relative : même vitesse en fenêtre et en plein écran
			var sens := 0.006 * Settings.mouse_sensitivity
			yaw -= mm.screen_relative.x * sens
			pitch = clampf(pitch - mm.screen_relative.y * sens, -1.35, 1.2)
		elif _drag_body and not _drag_used:
			var drag := mm.position - _drag_start
			if drag.length() > DRAG_THRESHOLD:
				_drag_used = true
				_apply_drag(drag)

	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		if delivering:
			return  # le cube est déjà parti : on n'y touche plus
		var key := event as InputEventKey
		if key.keycode == KEY_Z and key.is_command_or_control_pressed():
			cube.undo()
		elif key.physical_keycode == KEY_QUOTELEFT or key.keycode == KEY_QUOTELEFT:
			# Touche ` (en haut à gauche, sous Échap)
			cube.debug_solve()


func _start_drag(screen_pos: Vector2) -> void:
	_drag_start = screen_pos
	_drag_used = false
	if delivering:
		_orbiting = true
		return
	var from := solve_camera.project_ray_origin(screen_pos)
	var to := from + solve_camera.project_ray_normal(screen_pos) * 20.0
	var hit := get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(from, to, CUBE_LAYER))
	if hit.is_empty():
		_orbiting = true
		return
	_drag_body = hit.collider
	_drag_point = hit.position
	# Normale arrondie à l'axe principal le plus proche.
	var n: Vector3 = hit.normal
	var axis := RubikCube._axis_of(n)
	_drag_normal = Vector3.ZERO
	_drag_normal[axis] = signf(n[axis])


func _apply_drag(drag: Vector2) -> void:
	# Parmi les 2 axes du plan de la face, on prend celui qui suit le mieux la souris.
	var best_dir := Vector3.ZERO
	var best_dot := 0.0
	var origin := solve_camera.unproject_position(_drag_point)
	var step := _cube_width() * 0.2
	for axis in 3:
		if absf(_drag_normal[axis]) > 0.5:
			continue
		var v := Vector3.ZERO
		v[axis] = 1.0
		var screen_v := (solve_camera.unproject_position(_drag_point + v * step) - origin).normalized()
		var d := screen_v.dot(drag.normalized())
		if absf(d) > absf(best_dot):
			best_dot = d
			best_dir = v * signf(d)
	if best_dir != Vector3.ZERO:
		cube.move_from_drag(_drag_body, _drag_normal, best_dir)


# --- Interface --------------------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := _full_rect(Control.new())
	layer.add_child(root)

	# Or (toujours visible)
	var top_margin := _full_rect(MarginContainer.new())
	for side in ["left", "right", "top", "bottom"]:
		top_margin.add_theme_constant_override("margin_" + side, 16)
	root.add_child(top_margin)
	money_label = _label("", 28, Color(1, 0.85, 0.3))
	money_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	money_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top_margin.add_child(money_label)

	_build_walk_hud(root)
	_build_solve_ui(root)

	# Lettre du Père Noël
	letter_panel = PanelContainer.new()
	letter_panel.set_anchors_preset(Control.PRESET_CENTER)
	letter_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	letter_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	letter_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(0.93, 0.88, 0.75)
	paper.set_content_margin_all(24)
	paper.set_corner_radius_all(6)
	letter_panel.add_theme_stylebox_override("panel", paper)
	letter_label = _label("", 26, Color(0.25, 0.05, 0.05))
	letter_label.remove_theme_constant_override("outline_size")
	letter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter_panel.add_child(letter_label)
	letter_panel.visible = false
	root.add_child(letter_panel)

	_build_pause_menu()


## Viseur, message « E : résoudre » et rappel des touches.
func _build_walk_hud(root: Control) -> void:
	walk_hud = _full_rect(Control.new())
	root.add_child(walk_hud)

	var crosshair := ColorRect.new()
	crosshair.color = Color(1, 1, 1, 0.8)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.offset_left = -3
	crosshair.offset_top = -3
	crosshair.offset_right = 3
	crosshair.offset_bottom = 3
	walk_hud.add_child(crosshair)

	prompt_label = _full_rect(_label("", 26, Color.WHITE)) as Label
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_label.offset_top = 110
	walk_hud.add_child(prompt_label)

	var keys := "%s%s%s%s" % [Player.key_label(KEY_W), Player.key_label(KEY_A),
		Player.key_label(KEY_S), Player.key_label(KEY_D)]
	hint_label = _full_rect(_label(
		"%s : marcher   |   Souris : regarder   |   Maj : courir   |   Espace : sauter   |   %s : utiliser   |   Échap : pause"
		% [keys, Player.key_label(KEY_E)], 18, Color.WHITE)) as Label
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	hint_label.offset_bottom = -24
	walk_hud.add_child(hint_label)


## Boutons de taille, statut, bouton d'envoi et aide (mode résolution).
func _build_solve_ui(root: Control) -> void:
	solve_ui = _full_rect(MarginContainer.new())
	for side in ["left", "right", "top", "bottom"]:
		solve_ui.add_theme_constant_override("margin_" + side, 16)
	root.add_child(solve_ui)

	var vbox := _full_rect(VBoxContainer.new())
	solve_ui.add_child(vbox)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)
	for size in GameState.CUBES:
		var b := Button.new()
		b.custom_minimum_size = Vector2(120, 40)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_on_size_pressed.bind(size))
		b.pressed.connect(func(): Sound.play("click", -4.0))
		top.add_child(b)
		size_buttons[size] = b

	var mid := Control.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(mid)

	status_label = _label("", 22, Color.WHITE)
	vbox.add_child(status_label)
	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_theme_constant_override("separation", 12)
	vbox.add_child(bottom)
	send_button = UIStyle.button("Envoyer au Père Noël", 22, Vector2(260, 48))
	send_button.pressed.connect(_on_send_pressed)
	bottom.add_child(send_button)
	var leave := UIStyle.button("Quitter le poste (%s)" % Player.key_label(KEY_E), 20, Vector2(220, 48))
	leave.pressed.connect(_set_mode.bind(Mode.WALK, false))  # le bouton fait déjà « clic »
	bottom.add_child(leave)
	bottom.add_child(_label(
		"Clic gauche + glisser sur le cube : tourner une tranche   |   Clic droit (ou glisser à côté) : tourner autour\n" +
		"Molette : zoom   |   Ctrl+Z : annuler   |   Échap : pause   |   ` : résoudre (debug)", 14, Color.WHITE))


func _build_pause_menu() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	pause_root = Control.new()
	pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_root.visible = false
	layer.add_child(pause_root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_root.add_child(center)
	pause_box = VBoxContainer.new()
	pause_box.add_theme_constant_override("separation", 16)
	center.add_child(pause_box)

	var title := UIStyle.label("Pause", 48, UIStyle.GOLD, 10)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_box.add_child(title)
	var resume := UIStyle.button("Reprendre")
	resume.pressed.connect(_set_paused.bind(false))
	pause_box.add_child(resume)
	var settings := UIStyle.button("Paramètres")
	settings.pressed.connect(_open_settings)
	pause_box.add_child(settings)
	var to_menu := UIStyle.button("Menu principal")
	to_menu.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	pause_box.add_child(to_menu)


func _set_paused(value: bool) -> void:
	paused = value
	pause_root.visible = value
	pause_box.visible = true
	for child in pause_root.get_children():
		if child is SettingsPanel:
			child.queue_free()
	_drag_body = null
	_orbiting = false
	_update_controls()


func _open_settings() -> void:
	pause_box.visible = false
	var panel := SettingsPanel.new()
	pause_root.add_child(panel)
	panel.closed.connect(func():
		panel.queue_free()
		pause_box.visible = true)


func _full_rect(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	return l


func _refresh_ui() -> void:
	money_label.text = "Or : %d" % GameState.money
	for size in size_buttons:
		var b: Button = size_buttons[size]
		if GameState.is_unlocked(size):
			b.text = "%dx%d" % [size, size] + ("  <" if size == current_size else "")
		else:
			b.text = "%dx%d  (%d or)" % [size, size, GameState.price_for(size)]


func _set_status(text: String) -> void:
	status_label.text = text


func _show_letter(text: String) -> void:
	Sound.play("letter")
	letter_label.text = "Lettre du Père Noël :\n\n« %s »" % text
	letter_panel.visible = true
	letter_panel.modulate.a = 1.0
	# Une nouvelle lettre remplace l'ancienne (sinon l'ancienne la ferait disparaître trop tôt).
	if _letter_tween:
		_letter_tween.kill()
	_letter_tween = create_tween()
	_letter_tween.tween_interval(3.5)
	_letter_tween.tween_property(letter_panel, "modulate:a", 0.0, 1.0)
	_letter_tween.tween_callback(func(): letter_panel.visible = false)
