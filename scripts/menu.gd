extends Node3D
## Main menu: Start, Settings, Quit.
## In the background: a cube that floats and scrambles itself in the snow.

const GAME_SCENE := "res://scenes/intro.tscn"  ## The intro cutscene, then the game

var cube: RubikCube
var env: Environment
var lamp: OmniLight3D
var menu_box: VBoxContainer
var mode_box: VBoxContainer  ## Start: Easy or Normal?
var ui_root: Control
var title: Label
var info_label: Label
var _time := 0.0
var _move_timer := 0.0
var _flicker := 0.0
var _next_flicker := 8.0


func _ready() -> void:
	randomize()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_world()
	_build_ui()
	Settings.changed.connect(_apply_settings)
	_apply_settings()
	Sound.play_music("music_box", -8.0)


func _build_world() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.42, 0.5, 0.62)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.88, 0.95)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color(0.6, 0.65, 0.75)
	env.fog_density = 0.02
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var camera := Camera3D.new()
	camera.fov = 55
	camera.position = Vector3(0, 0.8, 9)
	add_child(camera)
	camera.look_at(Vector3(0, 0, 0))

	var sun := DirectionalLight3D.new()
	sun.light_energy = 0.9
	sun.rotation_degrees = Vector3(-40, 25, 0)
	add_child(sun)

	lamp = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.85, 0.6)
	lamp.light_energy = 2.5
	lamp.omni_range = 20
	lamp.position = Vector3(4, 4, 4)
	add_child(lamp)

	cube = RubikCube.new()
	cube.position = Vector3(2.8, 0, 0)
	add_child(cube)
	cube.build(3)

	add_child(make_snow())


## Snowflakes falling gently (the game uses them too).
static func make_snow() -> GPUParticles3D:
	var snow := GPUParticles3D.new()
	snow.amount = 500
	snow.lifetime = 12.0
	snow.preprocess = 12.0
	snow.position = Vector3(0, 9, -2)
	snow.visibility_aabb = AABB(Vector3(-20, -25, -15), Vector3(40, 30, 30))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(16, 0.5, 10)
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 15.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0, -0.3, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	snow.process_material = pm
	var flake := SphereMesh.new()
	flake.radius = 0.05
	flake.height = 0.1
	flake.radial_segments = 6
	flake.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 1, 1, 0.9)
	flake.material = mat
	snow.draw_pass_1 = flake
	return snow


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	ui_root = Control.new()
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(ui_root)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 90)
	ui_root.add_child(margin)

	menu_box = VBoxContainer.new()
	menu_box.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	menu_box.add_theme_constant_override("separation", 18)
	margin.add_child(menu_box)

	title = UIStyle.label("The_Chrismas_Cube", 64, UIStyle.GOLD, 12)
	menu_box.add_child(title)
	var subtitle := UIStyle.label("Order. Solve. Send. Don't look back.", 22, Color.WHITE, 6)
	menu_box.add_child(subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size.y = 24
	menu_box.add_child(spacer)

	var start := UIStyle.button("Start")
	start.pressed.connect(_show_modes.bind(true))
	menu_box.add_child(start)

	var settings := UIStyle.button("Settings")
	settings.pressed.connect(_open_settings)
	menu_box.add_child(settings)

	var quit := UIStyle.button("Quit")
	quit.pressed.connect(func(): get_tree().quit())
	menu_box.add_child(quit)

	info_label = UIStyle.label("", 18, Color(1, 1, 1, 0.85), 5)
	menu_box.add_child(info_label)
	_refresh_info()

	# Start: first the mode (it can be changed each time the game starts)
	mode_box = VBoxContainer.new()
	mode_box.alignment = BoxContainer.ALIGNMENT_CENTER
	mode_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mode_box.add_theme_constant_override("separation", 10)
	mode_box.visible = false
	margin.add_child(mode_box)
	mode_box.add_child(UIStyle.label("Choose your mode", 44, UIStyle.GOLD, 10))
	_add_mode("Easy", "For people who don't know how to solve a cube", true)
	_add_mode("Normal", "For people who know how to solve a cube", false)
	var back := UIStyle.button("Back", 22, Vector2(200, 48))
	back.pressed.connect(_show_modes.bind(false))
	mode_box.add_child(back)
	# Updated if the save is erased in the settings.
	GameState.money_changed.connect(func(_m): _refresh_info())


## A mode: its button (it starts the game), and who it is for below it.
func _add_mode(title_text: String, who: String, easy: bool) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 8
	mode_box.add_child(spacer)
	var b := UIStyle.button(title_text)
	b.pressed.connect(_start.bind(easy))
	mode_box.add_child(b)
	mode_box.add_child(UIStyle.label(who, 18, Color(1, 1, 1, 0.85), 5))


func _show_modes(open: bool) -> void:
	mode_box.visible = open
	menu_box.visible = not open


func _start(easy: bool) -> void:
	GameState.set_easy(easy)
	get_tree().change_scene_to_file(GAME_SCENE)


func _refresh_info() -> void:
	info_label.text = "Day %d   |   Gold: %d   |   Cubes delivered: %d   |   %s mode" % [GameState.day,
		GameState.money, GameState.deliveries, "Easy" if GameState.easy else "Normal"]
	info_label.visible = GameState.deliveries > 0 or GameState.money > 0 or GameState.day > 1


func _open_settings() -> void:
	menu_box.visible = false
	var panel := SettingsPanel.new()
	ui_root.add_child(panel)
	panel.closed.connect(func():
		panel.queue_free()
		menu_box.visible = true)


func _apply_settings() -> void:
	env.adjustment_enabled = true
	env.adjustment_brightness = Settings.brightness


func _process(delta: float) -> void:
	_time += delta
	cube.rotation.y += delta * 0.35
	cube.rotation.x = sin(_time * 0.5) * 0.35
	cube.position.y = sin(_time * 1.2) * 0.15

	# The cube scrambles itself...
	_move_timer -= delta
	if _move_timer <= 0.0:
		_move_timer = 0.9
		cube.corrupt(1)

	# ... and sometimes, the light flickers.
	_next_flicker -= delta
	if _next_flicker <= 0.0:
		_next_flicker = randf_range(7.0, 15.0)
		_flicker = 0.25
	_flicker = maxf(_flicker - delta, 0.0)
	var dark := _flicker > 0.0 and randf() < 0.7
	lamp.light_energy = 0.2 if dark else 2.5
	title.add_theme_color_override("font_color", Color(0.8, 0.05, 0.05) if dark else UIStyle.GOLD)
