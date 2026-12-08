class_name Gate
extends Node3D
## L'entrée de l'usine : une clôture autour de la cour, un portail fermé par un
## code... et un tapis « BIENVENUE » sous lequel le code est caché.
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
## Là où le lutin descend de la voiture (côté passager), face au portail.
const ARRIVAL_SPOT := Vector3(1.75, 0.1, 31.0)
const MAT_POS := Vector3(0, 0, Z + 1.3)
const KEYPAD_POS := Vector3(PILLAR_X, 1.3, Z + 0.285)

var code := ""
var is_open := false
var mat_pushed := false

var _leaves: Array[Node3D] = []
var _mat: Node3D
var _screen: StandardMaterial3D
var _posts := {}


func _ready() -> void:
	code = "%04d" % randi_range(0, 9999)
	_build_fence()
	_build_gate()
	_build_keypad()
	_build_mat()


# --- Ce que le lutin peut faire ici ------------------------------------------------

## Selon ce que regarde la caméra : {"text": ..., "do": Callable}, ou {} si rien.
func interaction(camera: Camera3D) -> Dictionary:
	if is_open:
		return {}
	if _looks_at(camera, KEYPAD_POS, 2.3, 0.85):
		return {"text": "taper le code", "do": func(): keypad_requested.emit()}
	if not mat_pushed and _looks_at(camera, MAT_POS + Vector3(0, 0.08, 0), 2.8, 0.8):
		return {"text": "pousser le tapis", "do": push_mat}
	return {}


static func _looks_at(camera: Camera3D, point: Vector3, max_dist: float, min_dot: float) -> bool:
	var to_point := point - camera.global_position
	if to_point.length() > max_dist:
		return false
	return (-camera.global_transform.basis.z).dot(to_point.normalized()) > min_dot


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
	var gate_edge := PILLAR_X + 0.25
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
		Props.box(self, Vector3(0.1, 0.3, 0.1), Vector3(side * 1.7, 2.88, Z), Props.mat(Props.WOOD_DARK))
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
		Props.box(pivot, Vector3(length, 0.06, 0.05), Vector3(dir * length / 2.0, y, 0), iron)
	# Des barreaux de plus en plus hauts vers le milieu : les deux battants font un arc
	var n := 10
	for i in n:
		var t := float(i) / (n - 1)
		var x := dir * (0.06 + t * (length - 0.1))
		var top := 1.95 + 0.35 * sin(t * PI / 2.0)
		Props.cylinder(pivot, 0.022, 0.022, top - 0.1, Vector3(x, (top + 0.1) / 2.0, 0), iron, Vector3.ZERO, 8)
		Props.sphere(pivot, 0.04, Vector3(x, top, 0), gold)
	Props.torus(pivot, 0.2, 0.26, Vector3(dir * length / 2.0, 1.5, 0), gold, Vector3(90, 0, 0))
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
	var note := Props.group(self, MAT_POS)
	Props.box(note, Vector3(0.56, 0.006, 0.4), Vector3(0, 0.028, 0), Props.mat(Color(0.95, 0.92, 0.82), 1.0))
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
	text.position = Vector3(0, 0.04, 0)
	note.add_child(text)

	_mat = Props.group(self, MAT_POS)
	Props.box(_mat, Vector3(1.2, 0.03, 0.75), Vector3(0, 0.06, 0), Props.mat(Color(0.45, 0.12, 0.1), 1.0))
	var welcome := Label3D.new()
	welcome.text = "BIENVENUE"
	welcome.font_size = 48
	welcome.pixel_size = 0.004
	welcome.outline_size = 0
	welcome.modulate = Props.GOLD
	welcome.double_sided = false
	welcome.rotation_degrees = Vector3(-90, 0, 0)
	welcome.position = Vector3(0, 0.085, 0)
	_mat.add_child(welcome)
