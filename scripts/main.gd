extends Node3D
## Scène principale : l'atelier, la caméra, l'interface et la montée de la peur.

## Temps (en secondes) avant que « quelque chose » ne vienne toucher ton cube.
const TIME_LIMIT := {2: 60.0, 3: 150.0, 4: 240.0, 5: 360.0}
const SCRAMBLE_MOVES := {2: 10, 3: 20, 4: 35, 5: 50}
const DRAG_THRESHOLD := 12.0

var cube: RubikCube
var current_size := 2
var tension := 0.0
var delivering := false

# Caméra
var camera: Camera3D
var yaw := 0.6
var pitch := -0.45
var distance := 9.0
var _shake := 0.0

# Souris
var _drag_start := Vector2.ZERO
var _drag_body: Node = null
var _drag_normal := Vector3.ZERO
var _drag_point := Vector3.ZERO
var _drag_used := false
var _orbiting := false

# Décor
var lamp: OmniLight3D
var env: Environment
var eyes: Node3D
var fill_light: DirectionalLight3D
var halo: MeshInstance3D
var garland: Array[MeshInstance3D] = []
var _time := 0.0
var _blackout := 0.0

# Interface
var money_label: Label
var status_label: Label
var send_button: Button
var fear_bar: ProgressBar
var letter_panel: PanelContainer
var letter_label: Label
var size_buttons := {}
var pause_root: Control
var pause_box: VBoxContainer
var paused := false


func _ready() -> void:
	randomize()
	_build_world()
	_build_ui()
	GameState.money_changed.connect(func(_m): _refresh_ui())
	GameState.sizes_changed.connect(_refresh_ui)
	cube = RubikCube.new()
	add_child(cube)
	cube.solved.connect(_on_cube_solved)
	cube.move_finished.connect(_on_move_finished)
	_new_cube(GameState.unlocked_sizes.max())
	_refresh_ui()
	Settings.changed.connect(_apply_settings)
	_apply_settings()


func _apply_settings() -> void:
	env.adjustment_enabled = true
	env.adjustment_brightness = Settings.brightness


# --- Monde ------------------------------------------------------------------

func _build_world() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.42, 0.5, 0.62)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.88, 0.95)
	env.ambient_light_energy = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.55, 0.5, 0.55)
	env.fog_density = 0.008
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	camera = Camera3D.new()
	camera.fov = 55
	add_child(camera)

	lamp = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.8, 0.55)
	lamp.omni_range = 25
	lamp.shadow_enabled = true
	lamp.position = Vector3(1.5, 6, 3)
	add_child(lamp)

	# Lumière d'ambiance douce pour que le cube reste toujours bien lisible.
	fill_light = DirectionalLight3D.new()
	fill_light.light_energy = 0.8
	fill_light.rotation_degrees = Vector3(-35, 30, 0)
	add_child(fill_light)

	# Sol
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	floor_mesh.mesh = plane
	floor_mesh.material_override = _mat(Color(0.5, 0.32, 0.2), 0.9)
	floor_mesh.position.y = -6
	add_child(floor_mesh)

	# Mur du fond
	var wall := MeshInstance3D.new()
	var wall_box := BoxMesh.new()
	wall_box.size = Vector3(60, 30, 1)
	wall.mesh = wall_box
	wall.material_override = _mat(Color(0.72, 0.6, 0.52), 0.95)
	wall.position = Vector3(0, 8, -14)
	add_child(wall)

	# Anneau doré sous le cube : il flotte dans les airs, sans table.
	halo = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.0
	halo.mesh = torus
	halo.material_override = _emissive(Color(1, 0.8, 0.35), 2.0)
	add_child(halo)

	_build_tree(Vector3(-9, -6, -8))
	_build_garland()
	_build_eyes()


func _mat(color: Color, roughness := 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m


func _emissive(color: Color, energy := 3.0) -> StandardMaterial3D:
	var m := _mat(color)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


func _build_tree(base: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.4
	tm.bottom_radius = 0.5
	tm.height = 1.5
	trunk.mesh = tm
	trunk.material_override = _mat(Color(0.25, 0.13, 0.05))
	trunk.position = base + Vector3(0, 0.75, 0)
	add_child(trunk)
	for i in 3:
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 3.0 - i * 0.8
		cm.height = 3.0
		cone.mesh = cm
		cone.material_override = _mat(Color(0.08, 0.4, 0.15), 0.8)
		cone.position = base + Vector3(0, 2.8 + i * 1.6, 0)
		add_child(cone)
	var star := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.35
	sm.height = 0.7
	star.mesh = sm
	star.material_override = _emissive(Color(1, 0.85, 0.3), 4.0)
	star.position = base + Vector3(0, 7.8, 0)
	add_child(star)


func _build_garland() -> void:
	var colors := [Color.RED, Color.GREEN, Color.GOLD, Color.DODGER_BLUE]
	for i in 25:
		var bulb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.15
		sm.height = 0.3
		bulb.mesh = sm
		bulb.material_override = _emissive(colors[i % colors.size()], 2.5)
		var x := -12.0 + i
		bulb.position = Vector3(x, 7.0 - 0.6 * sin(float(i) / 24.0 * PI * 4.0) ** 2, -13.3)
		add_child(bulb)
		garland.append(bulb)


## Deux yeux rouges dans le noir...
func _build_eyes() -> void:
	eyes = Node3D.new()
	for side in [-1, 1]:
		var eye := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.12
		sm.height = 0.12
		eye.mesh = sm
		eye.material_override = _emissive(Color(1, 0.05, 0.02), 8.0)
		eye.position.x = side * 0.35
		eyes.add_child(eye)
	eyes.visible = false
	add_child(eyes)


# --- Cube -------------------------------------------------------------------

func _new_cube(size: int) -> void:
	current_size = size
	cube.position = Vector3.ZERO
	cube.scale = Vector3.ONE
	cube.build(size)
	cube.scramble(SCRAMBLE_MOVES[size])
	cube.set_corruption(GameState.dread())
	halo.position = Vector3(0, -size / 2.0 - 0.9, 0)
	halo.scale = Vector3.ONE * (size * 0.6 + 0.4)
	distance = size * 2.2 + 5.0
	tension = 0.0
	delivering = false
	send_button.disabled = true
	_set_status("Résous le cube %dx%d (récompense : %d or)" % [size, size, GameState.reward_for(size)])
	_refresh_ui()


func _on_cube_solved() -> void:
	if delivering:
		return
	send_button.disabled = false
	_set_status("Cube résolu ! Envoie-le au Père Noël.")


func _on_move_finished() -> void:
	if not delivering:
		send_button.disabled = not cube.is_solved()


func _on_send_pressed() -> void:
	if delivering or not cube.is_solved():
		return
	delivering = true
	send_button.disabled = true
	_set_status("Envoi par la cheminée...")
	var tween := create_tween().set_parallel()
	tween.tween_property(cube, "position", Vector3(0, 20, -4), 1.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(cube, "scale", Vector3.ONE * 0.2, 1.4)
	tween.tween_property(cube, "rotation", Vector3(0, TAU * 2, 0), 1.4)
	await tween.finished
	cube.rotation = Vector3.ZERO
	var letter := GameState.deliver(current_size)
	_show_letter(letter)
	_new_cube(current_size)


func _on_size_pressed(size: int) -> void:
	if delivering or cube.busy:
		return
	if GameState.is_unlocked(size):
		_new_cube(size)
	elif GameState.try_unlock(size):
		_new_cube(size)
	else:
		_set_status("Pas assez d'or pour le %dx%d (il faut %d)." % [size, size, GameState.price_for(size)])


# --- Boucle -----------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	var dread := GameState.dread()

	# La peur monte tant que le cube n'est pas résolu.
	if cube.is_scrambled and not delivering and not paused and send_button.disabled:
		tension += delta / TIME_LIMIT[current_size] * (1.0 + dread)
		if tension >= 1.0:
			_scare()
	fear_bar.value = tension * 100.0

	_update_lamp(delta, dread)
	_update_eyes(dread)
	_update_garland(dread)
	_update_camera(delta)
	(halo.material_override as StandardMaterial3D).emission_energy_multiplier = 1.6 + 0.6 * sin(_time * 2.0)


func _update_lamp(delta: float, dread: float) -> void:
	_blackout = maxf(_blackout - delta, 0.0)
	var energy := lerpf(3.0, 1.0, tension) * lerpf(1.0, 0.7, dread)
	var flicker_chance := 0.005 + tension * 0.08 + dread * 0.03
	if _blackout > 0.0:
		energy = 0.0
	elif randf() < flicker_chance:
		energy *= randf_range(0.0, 0.4)
	lamp.light_energy = energy
	# Le jeu reste clair, mais s'assombrit un peu quand la peur monte.
	var gloom := maxf(tension, dread * 0.5)
	env.ambient_light_energy = 0.1 if _blackout > 0.0 else lerpf(1.0, 0.45, gloom)
	fill_light.light_energy = 0.05 if _blackout > 0.0 else lerpf(0.8, 0.4, gloom)


func _update_eyes(dread: float) -> void:
	var threshold := 0.45 - dread * 0.3
	var blink := fmod(_time, 4.0) < 0.12
	eyes.visible = (tension > threshold or _blackout > 0.0) and not blink
	var t := clampf((tension - threshold) / (1.0 - threshold), 0.0, 1.0)
	if _blackout > 0.0:
		t = 1.0
	eyes.position = Vector3(lerpf(-6, -1.5, t), lerpf(1.5, 0.8, t), lerpf(-12, -3, t))
	eyes.look_at(camera.global_position)


func _update_garland(dread: float) -> void:
	for i in garland.size():
		var m: StandardMaterial3D = garland[i].material_override
		var on := fmod(_time * 2.0 + i * 0.37, 2.0) > 0.4
		if dread > 0.5:
			m.emission = Color(0.8, 0, 0)
		m.emission_energy_multiplier = 2.5 if on else 0.3


func _update_camera(delta: float) -> void:
	_shake = maxf(_shake - delta * 2.0, 0.0)
	var offset := Vector3(
		cos(pitch) * sin(yaw), -sin(pitch), cos(pitch) * cos(yaw)) * distance
	var jitter := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.3
	camera.position = offset + jitter
	camera.look_at(Vector3.ZERO)


## Quand la peur atteint 100 %, « il » vient toucher ton cube.
func _scare() -> void:
	tension = 0.35
	_blackout = 1.2
	_shake = 1.0
	cube.corrupt(current_size + 1)
	_set_status("... quelque chose a touché ton cube.")


# --- Entrées ----------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo() \
			and (event as InputEventKey).keycode == KEY_ESCAPE:
		_set_paused(not paused)
		return
	if paused:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_start_drag(mb.position)
			else:
				_drag_body = null
				_orbiting = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_orbiting = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			distance = maxf(distance - 0.6, current_size + 2.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			distance = minf(distance + 0.6, 30.0)

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _orbiting:
			var sens := 0.006 * Settings.mouse_sensitivity
			yaw -= mm.relative.x * sens
			pitch = clampf(pitch - mm.relative.y * sens, -1.4, 1.4)
		elif _drag_body and not _drag_used:
			var drag := mm.position - _drag_start
			if drag.length() > DRAG_THRESHOLD:
				_drag_used = true
				_apply_drag(drag)

	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		var key := event as InputEventKey
		if key.keycode == KEY_Z and key.ctrl_pressed:
			cube.undo()
		elif key.physical_keycode == KEY_QUOTELEFT or key.keycode == KEY_QUOTELEFT:
			# Touche ` (en haut à gauche, sous Échap : ² sur un clavier AZERTY)
			cube.debug_solve()


func _start_drag(screen_pos: Vector2) -> void:
	_drag_start = screen_pos
	_drag_used = false
	if delivering:
		return
	var from := camera.project_ray_origin(screen_pos)
	var to := from + camera.project_ray_normal(screen_pos) * 100.0
	var hit := get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(from, to))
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
	# On cherche, parmi les 2 axes du plan de la face, celui qui suit le mieux la souris.
	var best_dir := Vector3.ZERO
	var best_dot := 0.0
	var origin := camera.unproject_position(_drag_point)
	for axis in 3:
		if absf(_drag_normal[axis]) > 0.5:
			continue
		var v := Vector3.ZERO
		v[axis] = 1.0
		var screen_v := (camera.unproject_position(_drag_point + v * 0.5) - origin).normalized()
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
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	root.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(vbox)

	# Haut : argent + tailles
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top)
	money_label = _label("", 28, Color(1, 0.85, 0.3))
	top.add_child(money_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)
	for size in GameState.CUBES:
		var b := Button.new()
		b.custom_minimum_size = Vector2(120, 40)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_on_size_pressed.bind(size))
		top.add_child(b)
		size_buttons[size] = b

	# Jauge de peur
	var fear_box := HBoxContainer.new()
	fear_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(fear_box)
	fear_box.add_child(_label("Peur", 18, Color(0.9, 0.3, 0.3)))
	fear_bar = ProgressBar.new()
	fear_bar.custom_minimum_size = Vector2(260, 20)
	fear_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.6, 0.0, 0.05)
	fear_bar.add_theme_stylebox_override("fill", fill)
	fear_box.add_child(fear_bar)

	var mid := Control.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(mid)

	# Bas : statut, bouton d'envoi, aide
	status_label = _label("", 22, Color.WHITE)
	vbox.add_child(status_label)
	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(bottom)
	send_button = Button.new()
	send_button.text = "Envoyer au Père Noël"
	send_button.custom_minimum_size = Vector2(260, 48)
	send_button.focus_mode = Control.FOCUS_NONE
	send_button.pressed.connect(_on_send_pressed)
	bottom.add_child(send_button)
	var help := _label(
		"  Clic gauche + glisser sur le cube : tourner une tranche   |   Clic droit (ou glisser dans le vide) : caméra\n" +
		"  Molette : zoom   |   Ctrl+Z : annuler   |   Échap : pause   |   ` : résoudre (debug)", 14, Color(0.95, 0.95, 1.0))
	bottom.add_child(help)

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


func _open_settings() -> void:
	pause_box.visible = false
	var panel := SettingsPanel.new()
	pause_root.add_child(panel)
	panel.closed.connect(func():
		panel.queue_free()
		pause_box.visible = true)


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
	letter_label.text = "Lettre du Père Noël :\n\n« %s »" % text
	letter_panel.visible = true
	letter_panel.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(3.5)
	tween.tween_property(letter_panel, "modulate:a", 0.0, 1.0)
	tween.tween_callback(func(): letter_panel.visible = false)
