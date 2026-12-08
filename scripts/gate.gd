class_name Gate
extends Node3D
## L'entrée de l'usine : une clôture autour de la cour, un portail fermé par un
## code... et un tapis « BIENVENUE » sous lequel le code est caché.
## Autour : une guirlande sur la clôture, une caméra qui suit le lutin des yeux,
## et la cabane du gardien (il y a quelqu'un à la fenêtre... de loin).
##
## Le portail est sur le chemin, devant l'atelier (z = 24). La cour clôturée va
## de x = -13 à 13 et de z = -15 à 24.

signal keypad_requested  ## Le lutin veut taper le code
signal mat_moved         ## Le tapis a été poussé : le code est visible
signal opened

const Z := 24.0
const HALF_OPENING := 1.55               ## Moitié de la largeur du portail
const PILLAR_X := 1.8
const YARD_MIN := Vector2(-13.0, -15.0)  ## Coins de la cour (x, z)
const YARD_MAX := Vector2(13.0, Z)
## Là où le lutin descend de la voiture (côté passager, à droite de la voiture garée).
const ARRIVAL_SPOT := Vector3(2.3, 0.1, 30.6)
const MAT_POS := Vector3(0, 0, Z + 1.3)
const MAT_SIZE := Vector3(1.2, 0.05, 0.75)
const KEYPAD_POS := Vector3(PILLAR_X, 1.3, Z + 0.28)
const FENCE_GATE_EDGE := PILLAR_X + 0.35  ## Premier poteau de la clôture, à côté du pilier
const BOOTH_POS := Vector3(4.6, 0, 21.4)

var code := ""
var is_open := false
var mat_pushed := false
## Ce que la caméra de surveillance suit (la caméra du lutin)
var watch_target: Node3D

var _leaves: Array[Node3D] = []
var _mat: Node3D
var _screen: StandardMaterial3D
var _posts := {}
var _lights: Array[StandardMaterial3D] = []
var _light_colors: Array[Color] = []
var _cam_pivot: Node3D
var _cam_tilt: Node3D
var _cam_led: StandardMaterial3D
var _guard: Node3D
var _booth_light: OmniLight3D
var _time := 0.0


func _ready() -> void:
	code = "%04d" % randi_range(0, 9999)
	_build_fence()
	_build_gate()
	_build_keypad()
	_build_mat()
	_build_lights()
	_build_camera()
	_build_booth()


# --- Ce que le lutin peut faire ici ------------------------------------------------

## Selon ce que vise le lutin : {"text": ..., "do": Callable}, ou {} si rien.
## Il faut vraiment regarder l'objet (le boîtier, ou le tapis lui-même).
func interaction(player: Player) -> Dictionary:
	if is_open:
		return {}
	if player.aims_at_point(KEYPAD_POS, 0.25, 2.4):
		return {"text": "taper le code", "do": func(): keypad_requested.emit()}
	if not mat_pushed and player.aims_at_ground_rect(MAT_POS + Vector3(0, MAT_SIZE.y + 0.02, 0),
			Vector2(MAT_SIZE.x, MAT_SIZE.z) / 2.0 + Vector2(0.05, 0.05), 0.0, 3.2):
		return {"text": "pousser le tapis", "do": push_mat}
	return {}


func check(entry: String) -> bool:
	return entry == code


## Le tapis glisse sur le côté... et dessous, il y a un papier avec le code.
func push_mat() -> void:
	if mat_pushed:
		return
	mat_pushed = true
	Sound.play("mat")
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(_mat, "position", MAT_POS + Vector3(1.15, 0, 0.15), 0.7)
	t.tween_property(_mat, "rotation_degrees:y", 17.0, 0.7)
	mat_moved.emit()


## Les deux battants s'ouvrent vers l'intérieur de la cour.
func open(instant := false) -> void:
	if is_open:
		return
	is_open = true
	_screen.albedo_color = Color(0.1, 1.0, 0.3)
	_screen.emission = Color(0.1, 1.0, 0.3)
	for i in _leaves.size():
		var target := 100.0 if i == 0 else -100.0
		if instant:
			_leaves[i].rotation_degrees.y = target
		else:
			var t := create_tween()
			t.tween_interval(0.3)
			t.tween_property(_leaves[i], "rotation_degrees:y", target, 2.2) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not instant:
		Sound.play("gate")
	opened.emit()


# --- Construction -----------------------------------------------------------------

## Une clôture en bois tout autour de la cour (avec des murs invisibles).
func _build_fence() -> void:
	var a := YARD_MIN
	var b := YARD_MAX
	var gate_edge := FENCE_GATE_EDGE  # le poteau touche presque le pilier, sans rentrer dedans
	_fence(Vector3(a.x, 0, a.y), Vector3(b.x, 0, a.y))  # fond
	_fence(Vector3(a.x, 0, a.y), Vector3(a.x, 0, b.y))  # gauche
	_fence(Vector3(b.x, 0, a.y), Vector3(b.x, 0, b.y))  # droite
	_fence(Vector3(a.x, 0, b.y), Vector3(-gate_edge, 0, b.y))  # devant, à gauche du portail
	_fence(Vector3(gate_edge, 0, b.y), Vector3(b.x, 0, b.y))   # devant, à droite


func _fence(from: Vector3, to: Vector3) -> void:
	var wood := Props.mat(Props.WOOD_DARK, 0.9)
	var snow := Props.mat(Props.SNOW, 1.0)
	var length := from.distance_to(to)
	var mid := (from + to) / 2.0
	var along_x := absf(to.x - from.x) > absf(to.z - from.z)
	var count := maxi(ceili(length / 2.2), 1)
	for i in count + 1:
		var p := from.lerp(to, float(i) / count)
		# Un seul poteau dans les coins (deux poteaux au même endroit scintilleraient)
		var key := Vector2i(roundi(p.x * 10.0), roundi(p.z * 10.0))
		if _posts.has(key):
			continue
		_posts[key] = true
		Props.box(self, Vector3(0.14, 1.7, 0.14), p + Vector3(0, 0.85, 0), wood)
		Props.box(self, Vector3(0.2, 0.06, 0.2), p + Vector3(0, 1.72, 0), snow)
	for y in [0.55, 1.25]:
		var rail := Vector3(length, 0.12, 0.05) if along_x else Vector3(0.05, 0.12, length)
		Props.box(self, rail, mid + Vector3(0, y, 0), wood)
	var wall := Vector3(length, 2.4, 0.3) if along_x else Vector3(0.3, 2.4, length)
	Props.solid_box(self, wall, mid + Vector3(0, 1.2, 0))


func _build_gate() -> void:
	var brick := Props.mat(Color(0.55, 0.22, 0.16), 0.95)
	var stone := Props.mat(Color(0.75, 0.75, 0.78), 0.9)
	var snow := Props.mat(Props.SNOW, 1.0)
	# Deux piliers en briques
	for side in [-1, 1]:
		var x: float = side * PILLAR_X
		Props.box(self, Vector3(0.5, 2.6, 0.5), Vector3(x, 1.3, Z), brick)
		Props.box(self, Vector3(0.62, 0.12, 0.62), Vector3(x, 2.66, Z), stone)
		Props.box(self, Vector3(0.58, 0.09, 0.58), Vector3(x, 2.755, Z), snow)
		Props.solid_box(self, Vector3(0.5, 2.8, 0.5), Vector3(x, 1.4, Z))
		Props.box(self, Vector3(0.1, 0.3, 0.05), Vector3(side * 1.7, 2.88, Z), Props.mat(Props.WOOD_DARK))
		# Petite couronne sur chaque pilier
		Props.wreath(self, Vector3(x, 2.1, Z + 0.25), Vector3.BACK, 0.35)
	# L'enseigne au-dessus du portail
	Props.box(self, Vector3(3.9, 0.45, 0.08), Vector3(0, 3.2, Z), Props.mat(Props.WOOD, 0.8))
	Props.box(self, Vector3(3.94, 0.06, 0.12), Vector3(0, 3.44, Z), snow)
	var board_text := Label3D.new()
	board_text.text = "USINE DU PÈRE NOËL"
	board_text.font_size = 64
	board_text.pixel_size = 0.004
	board_text.outline_size = 12
	board_text.modulate = Props.GOLD
	board_text.outline_modulate = Color(0.35, 0.05, 0.05)
	board_text.double_sided = false
	board_text.position = Vector3(0, 3.2, Z + 0.05)
	add_child(board_text)
	# Les deux battants
	_leaves.append(_build_leaf(-1))
	_leaves.append(_build_leaf(1))


## Un battant en fer forgé. side = -1 : battant de gauche (charnière à x = -1.55).
func _build_leaf(side: int) -> Node3D:
	var pivot := Props.group(self, Vector3(side * HALF_OPENING, 0, Z))
	var dir := -side  # le battant part de la charnière vers le milieu
	var length := HALF_OPENING - 0.02
	var iron := Props.mat(Color(0.08, 0.08, 0.1), 0.5, 0.6)
	var gold := Props.mat(Props.GOLD, 0.3, 0.8)
	for y in [0.2, 1.05, 1.95]:
		# (3 cm de jeu côté charnière : en tournant, le battant ne rentre pas dans le pilier)
		Props.box(pivot, Vector3(length - 0.03, 0.06, 0.05), Vector3(dir * (length + 0.03) / 2.0, y, 0), iron)
	# Des barreaux de plus en plus hauts vers le milieu : les deux battants font un arc
	var n := 10
	for i in n:
		var t := float(i) / (n - 1)
		var x := dir * (0.06 + t * (length - 0.1))
		var top := 1.95 + 0.35 * sin(t * PI / 2.0)
		Props.cylinder(pivot, 0.022, 0.022, top - 0.1, Vector3(x, (top + 0.1) / 2.0, 0), iron, Vector3.ZERO, 8)
		Props.sphere(pivot, 0.04, Vector3(x, top, 0), gold)
	# L'anneau doré est soudé DEVANT les barreaux (pas au travers)
	Props.torus(pivot, 0.2, 0.26, Vector3(dir * length / 2.0, 1.5, 0.052), gold, Vector3(90, 0, 0))
	Props.solid_box(pivot, Vector3(length, 2.3, 0.12), Vector3(dir * length / 2.0, 1.15, 0))
	return pivot


## Le boîtier à code, sur le pilier de droite. L'écran est rouge, puis vert.
func _build_keypad() -> void:
	var g := Props.group(self, KEYPAD_POS)
	Props.box(g, Vector3(0.22, 0.32, 0.06), Vector3.ZERO, Props.mat(Color(0.15, 0.15, 0.17), 0.4, 0.6))
	_screen = Props.glow(Color(1.0, 0.1, 0.05), 2.0, true)
	Props.box(g, Vector3(0.16, 0.06, 0.012), Vector3(0, 0.1, 0.035), _screen)
	var key_mat := Props.mat(Color(0.75, 0.75, 0.78), 0.4, 0.5)
	for row in 4:
		for col in 3:
			Props.box(g, Vector3(0.04, 0.03, 0.012), Vector3(-0.05 + col * 0.05, 0.03 - row * 0.045, 0.035), key_mat)
	var label := Label3D.new()
	label.text = "CODE ?"
	label.font_size = 32
	label.pixel_size = 0.003
	label.outline_size = 6
	label.double_sided = false
	label.position = Vector3(0, 0.26, -0.02)
	g.add_child(label)


## Le tapis « BIENVENUE » posé devant le portail... et le papier caché dessous.
func _build_mat() -> void:
	# Le papier est posé sur la route (dessus à y = 0.02), le tapis le recouvre entièrement.
	var note := Props.group(self, MAT_POS)
	Props.box(note, Vector3(0.56, 0.006, 0.4), Vector3(0, 0.024, 0), Props.mat(Color(0.95, 0.92, 0.82), 1.0))
	var spaced := ""
	for c in code:
		spaced += c + " "
	var text := Label3D.new()
	text.text = "CODE\n" + spaced.strip_edges()
	text.font_size = 40
	text.pixel_size = 0.003
	text.outline_size = 0
	text.modulate = Color(0.6, 0.05, 0.05)
	text.double_sided = false
	text.rotation_degrees = Vector3(-90, 0, 0)  # posé à plat, lisible en arrivant de la route
	text.position = Vector3(0, 0.032, 0)
	note.add_child(text)

	_mat = Props.group(self, MAT_POS)
	Props.box(_mat, MAT_SIZE, Vector3(0, 0.02 + MAT_SIZE.y / 2.0, 0), Props.mat(Color(0.45, 0.12, 0.1), 1.0))
	var welcome := Label3D.new()
	welcome.text = "BIENVENUE"
	welcome.font_size = 48
	welcome.pixel_size = 0.004
	welcome.outline_size = 0
	welcome.modulate = Props.GOLD
	welcome.double_sided = false
	welcome.rotation_degrees = Vector3(-90, 0, 0)
	welcome.position = Vector3(0, 0.02 + MAT_SIZE.y + 0.005, 0)
	_mat.add_child(welcome)


## Une guirlande d'ampoules sous la barre du haut de la clôture, devant la cour,
## et un panneau cloué sur la clôture.
func _build_lights() -> void:
	for c in [Color.RED, Color.GREEN, Color.GOLD, Color.DODGER_BLUE]:
		_lights.append(Props.glow(c, 2.5, true))
		_light_colors.append(c)
	var k := 0
	for side in [-1, 1]:
		var from: float = side * FENCE_GATE_EDGE
		var to: float = side * YARD_MAX.x
		var count := maxi(ceili(absf(to - from) / 2.2), 1)
		for i in count:
			# Entre deux poteaux seulement (jamais dans un poteau)
			for f in [0.25, 0.5, 0.75]:
				var x := lerpf(from, to, (i + f) / count)
				Props.sphere(self, 0.035, Vector3(x, 1.16, Z), _lights[k % _lights.size()])
				k += 1
	# « DÉFENSE D'ENTRER SANS CODE », cloué devant les barres
	var board_pos := Vector3(-5.0, 0.85, Z + 0.041)  # sous les ampoules
	Props.box(self, Vector3(0.9, 0.4, 0.03), board_pos, Props.mat(Props.WOOD, 0.9))
	var warning := Label3D.new()
	warning.text = "DÉFENSE D'ENTRER\nSANS CODE"
	warning.font_size = 36
	warning.pixel_size = 0.003
	warning.outline_size = 0
	warning.modulate = Color(0.55, 0.05, 0.05)
	warning.double_sided = false
	warning.position = board_pos + Vector3(0, 0, 0.02)
	add_child(warning)


## Une caméra de surveillance sur le pilier de gauche. Elle suit le lutin...
func _build_camera() -> void:
	var metal := Props.mat(Color(0.75, 0.76, 0.78), 0.4, 0.6)
	var outer := -PILLAR_X - 0.25  # face extérieure du pilier de gauche
	var mount := Vector3(outer - 0.32, 2.3, Z)
	Props.limb(self, Vector3(outer, 2.3, Z), mount, 0.02, metal)
	_cam_pivot = Props.group(self, mount, 180.0)  # au repos, elle regarde la route
	Props.sphere(_cam_pivot, 0.04, Vector3.ZERO, metal)
	_cam_tilt = Props.group(_cam_pivot, Vector3.ZERO)
	_cam_tilt.rotation.x = -0.25
	Props.box(_cam_tilt, Vector3(0.12, 0.1, 0.24), Vector3(0, -0.085, -0.1), Props.mat(Color(0.9, 0.9, 0.88), 0.5))
	Props.cylinder(_cam_tilt, 0.035, 0.035, 0.03, Vector3(0, -0.085, -0.23), Props.mat(Color(0.02, 0.02, 0.05), 0.1, 0.5),
		Vector3(90, 0, 0))
	_cam_led = Props.glow(Color(1, 0.05, 0.05), 3.0, true)
	Props.sphere(_cam_tilt, 0.012, Vector3(0.045, -0.055, -0.222), _cam_led)


## La cabane du gardien, dans la cour, à droite du portail. Fenêtre allumée...
func _build_booth() -> void:
	var g := Props.group(self, BOOTH_POS)
	var wood := Props.mat(Color(0.42, 0.14, 0.1), 0.85)
	Props.box(g, Vector3(1.8, 2.2, 1.8), Vector3(0, 1.1, 0), wood)
	Props.box(g, Vector3(2.1, 0.12, 2.1), Vector3(0, 2.26, 0), Props.mat(Props.WOOD_DARK, 0.8))
	Props.box(g, Vector3(2.0, 0.1, 2.0), Vector3(0, 2.37, 0), Props.mat(Props.SNOW, 1.0))
	# La fenêtre (face à la route) et son cadre
	Props.box(g, Vector3(1.02, 0.72, 0.02), Vector3(0, 1.4, 0.905), Props.mat(Color(0.95, 0.93, 0.88), 0.6))
	Props.box(g, Vector3(0.9, 0.6, 0.02), Vector3(0, 1.4, 0.92), Props.glow(Color(1.0, 0.8, 0.45), 1.6))
	# Une silhouette derrière la vitre (on ne la voit que de loin)
	_guard = Props.group(g, Vector3(0.1, 0, 0.937))
	var shadow := Props.mat(Color(0.03, 0.02, 0.02), 1.0)
	Props.sphere(_guard, 0.11, Vector3(0, 1.43, 0), shadow, Vector3(1.0, 1.2, 0.05))
	Props.sphere(_guard, 0.22, Vector3(0, 1.2, 0), shadow, Vector3(1.0, 0.45, 0.03))
	# La porte (côté chemin) et l'enseigne
	Props.box(g, Vector3(0.02, 1.8, 0.8), Vector3(-0.91, 0.9, 0.2), Props.mat(Props.WOOD_DARK, 0.7))
	Props.sphere(g, 0.03, Vector3(-0.935, 0.95, 0.5), Props.mat(Props.GOLD, 0.3, 0.8))
	var booth_sign := Label3D.new()
	booth_sign.text = "GARDIEN"
	booth_sign.font_size = 40
	booth_sign.pixel_size = 0.004
	booth_sign.outline_size = 8
	booth_sign.modulate = Props.GOLD
	booth_sign.outline_modulate = Color(0.2, 0.05, 0.03)
	booth_sign.double_sided = false
	booth_sign.position = Vector3(0, 1.95, 0.915)
	g.add_child(booth_sign)
	_booth_light = OmniLight3D.new()
	_booth_light.light_color = Color(1.0, 0.75, 0.4)
	_booth_light.light_energy = 0.9
	_booth_light.omni_range = 4.0
	_booth_light.position = Vector3(0, 1.4, 1.5)
	g.add_child(_booth_light)
	Props.solid_box(g, Vector3(1.8, 2.2, 1.8), Vector3(0, 1.1, 0))


# --- Animation -------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	var dread := GameState.dread()
	# La guirlande clignote (et vire au rouge quand le Père Noël devient bizarre)
	for i in _lights.size():
		var on := fmod(_time * 1.3 + i * 0.5, 2.0) > 0.6
		_lights[i].emission = Color(0.8, 0, 0) if dread > 0.5 else _light_colors[i]
		_lights[i].emission_energy_multiplier = 2.5 if on else 0.3
	# Le voyant de la caméra clignote
	_cam_led.emission_energy_multiplier = 3.0 if fmod(_time, 1.2) < 0.15 else 0.2
	# La lumière de la cabane vacille parfois
	_booth_light.light_energy = 0.9 if fmod(_time, 7.3) > 0.25 else 0.25 + randf() * 0.4
	if watch_target == null or not is_instance_valid(watch_target):
		return
	var eye := watch_target.global_position
	# La caméra tourne lentement pour suivre le lutin (sans se retourner contre le pilier)
	var dir := eye - _cam_pivot.global_position
	var yaw := wrapf(atan2(-dir.x, -dir.z) - PI, -PI, PI)
	yaw = PI + clampf(yaw, -1.2, 1.2)
	var w := clampf(delta * 2.0, 0.0, 1.0)
	_cam_pivot.rotation.y = lerp_angle(_cam_pivot.rotation.y, yaw, w)
	var pitch := clampf(atan2(dir.y, Vector2(dir.x, dir.z).length()), -0.45, 0.1)
	_cam_tilt.rotation.x = lerpf(_cam_tilt.rotation.x, pitch, w)
	# Le gardien à la fenêtre : il est là quand on est loin... plus quand on s'approche.
	_guard.visible = eye.distance_to(BOOTH_POS + Vector3(0, 1.4, 0)) > 7.0
