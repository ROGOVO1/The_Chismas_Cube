class_name Workshop
extends Node3D
## L'atelier du Père Noël : une cabane en bois avec fenêtres, porte, toit enneigé,
## cheminée, sapin, établis, étagères... et le socle où flotte le cube.
##
## Repère : le sol est à y = 0, l'atelier va de x = -8 à 8 et de z = -10 à 10.
## La porte est au milieu du mur avant (z = +10).

const WIDTH := 16.0     # x
const DEPTH := 20.0     # z
const HEIGHT := 4.0     # hauteur des murs
const WALL := 0.3       # épaisseur des murs
const WALL_COLOR := Color(0.6, 0.4, 0.24)

const WIN_WIDTH := 1.8
const WIN_BOTTOM := 1.0
const WIN_TOP := 2.4

## Le dessus du socle : le cube flotte juste au-dessus.
const STATION_TOP := Vector3(0, 1.0, -1.5)
## Le cube envoyé part dans le feu puis monte dans la cheminée.
const FIREPLACE_MOUTH := Vector3(-7.25, 0.8, -3.0)
const CHIMNEY_TOP := Vector3(-7.4, HEIGHT + 3.4, -3.0)

var _garland_materials: Array[StandardMaterial3D] = []
var _garland_colors: Array[Color] = []
var _fire_light: OmniLight3D
var _flames: Array = []
var _time := 0.0


func _ready() -> void:
	_build_shell()
	_build_roof()
	_build_interior()
	_build_garland()
	_build_exterior_details()


# --- Murs, sol, toit ----------------------------------------------------------

func _build_shell() -> void:
	var hx := WIDTH / 2.0
	var hz := DEPTH / 2.0
	# Plancher
	Props.box(self, Vector3(WIDTH, 0.02, DEPTH), Vector3(0, 0.01, 0), Props.mat(Color(0.45, 0.28, 0.15), 0.8))
	for i in 20:
		var x := -hx + 0.4 + i * 0.8
		Props.box(self, Vector3(0.03, 0.02, DEPTH - 0.02), Vector3(x, 0.02, 0), Props.mat(Color(0.32, 0.19, 0.1)))

	var win := func(u: float) -> Dictionary:
		return {"u": u, "width": WIN_WIDTH, "bottom": WIN_BOTTOM, "top": WIN_TOP, "glass": true}
	# Chaque mur est construit avec son côté extérieur vers +Z local.
	# Mur avant (z = +10) : la porte + 2 fenêtres. Ici u = x.
	_wall(Vector3(0, 0, hz), WIDTH + WALL, 0.0, [
		{"u": 0.0, "width": 1.6, "bottom": 0.0, "top": 2.4, "glass": false},
		win.call(-4.5), win.call(4.5)])
	# Mur du fond (z = -10) : 2 fenêtres. Ici u = -x.
	_wall(Vector3(0, 0, -hz), WIDTH + WALL, 180.0, [win.call(1.5), win.call(-3.5)])
	# Mur gauche (x = -8) : 1 fenêtre (la cheminée est collée contre). Ici u = z.
	_wall(Vector3(-hx, 0, 0), DEPTH - WALL, -90.0, [win.call(4.5)])
	# Mur droit (x = +8) : 2 fenêtres. Ici u = -z.
	_wall(Vector3(hx, 0, 0), DEPTH - WALL, 90.0, [win.call(5.0), win.call(-3.0)])

	# Poutres au plafond
	for z in [-7.5, -2.5, 2.5, 7.5]:
		Props.box(self, Vector3(WIDTH, 0.22, 0.25), Vector3(0, HEIGHT - 0.11, z), Props.mat(Props.WOOD_DARK))


func _wall(pos: Vector3, length: float, rot_y: float, openings: Array) -> void:
	var g := Props.group(self, pos, rot_y)
	var wall_mat := Props.mat(WALL_COLOR, 0.9)
	openings.sort_custom(func(a, b): return a["u"] < b["u"])
	var cursor := -length / 2.0
	for o in openings:
		var left: float = o["u"] - o["width"] / 2.0
		var right: float = o["u"] + o["width"] / 2.0
		_wall_piece(g, cursor, left, 0.0, HEIGHT, wall_mat)
		_wall_piece(g, left, right, 0.0, o["bottom"], wall_mat)
		_wall_piece(g, left, right, o["top"], HEIGHT, wall_mat)
		_opening_frame(g, o)
		cursor = right
	_wall_piece(g, cursor, length / 2.0, 0.0, HEIGHT, wall_mat)


func _wall_piece(g: Node3D, u0: float, u1: float, y0: float, y1: float, material: Material) -> void:
	if u1 - u0 < 0.01 or y1 - y0 < 0.01:
		return
	var size := Vector3(u1 - u0, y1 - y0, WALL)
	var pos := Vector3((u0 + u1) / 2.0, (y0 + y1) / 2.0, 0)
	Props.box(g, size, pos, material)
	Props.solid_box(g, size, pos)
	# Plinthe côté intérieur, seulement en bas des murs (pas en travers de la porte)
	if y0 == 0.0:
		Props.box(g, Vector3(u1 - u0, 0.15, 0.04), Vector3(pos.x, 0.075, -WALL / 2 - 0.02), Props.mat(Props.WOOD_DARK))


## Cadre en bois autour d'une fenêtre ou de la porte (+ vitre et neige sur le rebord).
func _opening_frame(g: Node3D, o: Dictionary) -> void:
	var u: float = o["u"]
	var w: float = o["width"]
	var bottom: float = o["bottom"]
	var top: float = o["top"]
	var h := top - bottom
	var frame := Props.mat(Color(0.95, 0.93, 0.88), 0.6)
	var depth := WALL + 0.06
	Props.box(g, Vector3(w + 0.2, 0.1, depth), Vector3(u, top + 0.05, 0), frame)
	for side in [-1, 1]:
		Props.box(g, Vector3(0.1, h, depth), Vector3(u + side * (w / 2 + 0.05), bottom + h / 2, 0), frame)
	if not o["glass"]:
		return
	Props.box(g, Vector3(w + 0.2, 0.1, depth), Vector3(u, bottom - 0.05, 0), frame)
	# Vitre + croisillons
	Props.box(g, Vector3(w, h, 0.02), Vector3(u, bottom + h / 2, 0), Props.glass())
	Props.box(g, Vector3(0.05, h, 0.05), Vector3(u, bottom + h / 2, 0), frame)
	Props.box(g, Vector3(w, 0.05, 0.05), Vector3(u, bottom + h / 2, 0), frame)
	Props.solid_box(g, Vector3(w, h, 0.05), Vector3(u, bottom + h / 2, 0))
	# Rebords : intérieur en bois, extérieur couvert de neige
	Props.box(g, Vector3(w + 0.34, 0.06, 0.28), Vector3(u, bottom - 0.12, -WALL / 2 - 0.12), Props.mat(Props.WOOD_DARK))
	Props.box(g, Vector3(w + 0.34, 0.06, 0.28), Vector3(u, bottom - 0.12, WALL / 2 + 0.12), Props.mat(Props.WOOD_DARK))
	Props.box(g, Vector3(w + 0.26, 0.06, 0.24), Vector3(u, bottom - 0.06, WALL / 2 + 0.13), Props.mat(Props.SNOW, 1.0))


func _build_roof() -> void:
	# Toit en bois (on voit son dessous depuis l'intérieur = le plafond)
	var wood := PrismMesh.new()
	wood.size = Vector3(WIDTH + 1.2, 2.8, DEPTH + 1.2)
	var roof := MeshInstance3D.new()
	roof.mesh = wood
	roof.material_override = Props.mat(Color(0.4, 0.24, 0.13), 0.9)
	roof.position = Vector3(0, HEIGHT + 1.4, 0)
	add_child(roof)
	# Couche de neige par-dessus
	var snow := PrismMesh.new()
	snow.size = Vector3(WIDTH + 1.7, 2.95, DEPTH + 1.7)
	var snow_roof := MeshInstance3D.new()
	snow_roof.mesh = snow
	snow_roof.material_override = Props.mat(Props.SNOW, 1.0)
	snow_roof.position = Vector3(0, HEIGHT + 0.12 + 1.475, 0)
	add_child(snow_roof)
	# Conduit de cheminée qui sort du toit
	var brick := Props.mat(Color(0.6, 0.25, 0.18), 0.95)
	Props.box(self, Vector3(1.0, 3.6, 1.0), Vector3(CHIMNEY_TOP.x, HEIGHT + 2.0, CHIMNEY_TOP.z), brick)
	Props.box(self, Vector3(1.2, 0.15, 1.2), Vector3(CHIMNEY_TOP.x, HEIGHT + 3.85, CHIMNEY_TOP.z), Props.mat(Props.SNOW, 1.0))


# --- Intérieur ----------------------------------------------------------------

func _build_interior() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2512

	# Le poste de travail : socle + tapis + lampe au-dessus
	Props.rug(self, Vector3(STATION_TOP.x, 0, STATION_TOP.z), 1.8)
	Props.pedestal(self, Vector3(STATION_TOP.x, 0, STATION_TOP.z))
	Props.hanging_lamp(self, Vector3(0, 3.35, STATION_TOP.z), HEIGHT, true)
	Props.hanging_lamp(self, Vector3(0, 3.35, 6.0), HEIGHT)
	Props.hanging_lamp(self, Vector3(4.5, 3.35, -6.0), HEIGHT)
	Props.hanging_lamp(self, Vector3(-4.0, 3.35, 3.0), HEIGHT)

	# Sapin de Noël dans le coin, avec des cadeaux
	Props.christmas_tree(self, Vector3(-5.8, 0, -7.8), 3.2)
	Props.gift_pile(self, Vector3(-5.6, 0, -7.0), 6, rng, 0.9)

	# Cheminée contre le mur gauche, ouverte vers l'intérieur (+X)
	var fire := Props.fireplace(self, Vector3(-WIDTH / 2 + WALL / 2 + 0.5, 0, FIREPLACE_MOUTH.z), 90.0, HEIGHT)
	_fire_light = fire["light"]
	_flames = fire["flames"]
	# Sac de cadeaux près du feu
	Props.sphere(self, 0.45, Vector3(-6.8, 0.4, -0.4), Props.mat(Color(0.45, 0.3, 0.18), 1.0), Vector3(1, 0.9, 1))
	Props.gift_pile(self, Vector3(-6.4, 0, 0.9), 4, rng, 0.4)

	# Établis contre le mur droit, avec tabourets
	Props.workbench(self, Vector3(7.4, 0, -1.0), -90.0)
	Props.workbench(self, Vector3(7.4, 0, 7.2), -90.0)
	Props.stool(self, Vector3(6.3, 0, -1.2))
	Props.stool(self, Vector3(6.3, 0, 7.0))

	# Étagères pleines de cadeaux
	Props.shelf(self, Vector3(6.3, 0, -9.55), 0.0, 3)
	Props.shelf(self, Vector3(-2.2, 0, 9.55), 180.0, 4)
	Props.shelf(self, Vector3(2.2, 0, 9.55), 180.0, 5)

	# Caisses dans le coin avant gauche
	Props.crate(self, Vector3(-6.9, 0, 8.9), 0.9, 10)
	Props.crate(self, Vector3(-6.95, 0.9, 8.9), 0.6, -15)
	Props.crate(self, Vector3(-5.9, 0, 9.1), 0.7, 30)

	# Couronne au-dessus de la porte et enseigne au fond
	Props.wreath(self, Vector3(0, 3.05, DEPTH / 2 - WALL / 2 - 0.06), Vector3.FORWARD)
	var board := Label3D.new()
	board.text = "Atelier du Père Noël"
	board.font_size = 96
	board.pixel_size = 0.004
	board.outline_size = 18
	board.modulate = Props.GOLD
	board.outline_modulate = Color(0.35, 0.05, 0.05)
	board.position = Vector3(-1.0, 3.25, -DEPTH / 2 + WALL / 2 + 0.03)
	add_child(board)


## Guirlande lumineuse qui fait le tour de la pièce, près du plafond.
func _build_garland() -> void:
	var colors := [Color.RED, Color.GREEN, Color.GOLD, Color.DODGER_BLUE]
	for c in colors:
		_garland_materials.append(Props.glow(c, 2.5, true))
		_garland_colors.append(c)
	var inset := WALL / 2 + 0.12
	var hx := WIDTH / 2 - inset
	var hz := DEPTH / 2 - inset
	var corners := [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]
	var wire := Props.mat(Color(0.05, 0.25, 0.08))
	var k := 0
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		var n := int(a.distance_to(b) / 0.7)
		for j in n:
			var t := float(j) / n
			var p := a.lerp(b, t)
			p.y = HEIGHT - 0.35 - 0.18 * sin(t * PI * n / 4.0) ** 2
			Props.sphere(self, 0.06, p, _garland_materials[k % 4])
			Props.sphere(self, 0.03, p + Vector3(0, 0.07, 0), wire)
			k += 1


# --- Extérieur de la cabane ---------------------------------------------------

func _build_exterior_details() -> void:
	var hx := WIDTH / 2 + WALL / 2
	var hz := DEPTH / 2 + WALL / 2
	# Rondins aux quatre coins
	for x in [-hx, hx]:
		for z in [-hz, hz]:
			Props.cylinder(self, 0.22, 0.22, HEIGHT + 0.2, Vector3(x, HEIGHT / 2, z), Props.mat(Props.WOOD_DARK, 0.9), Vector3.ZERO, 10)
	# Paillasson, sucres d'orge et couronne à l'entrée
	Props.box(self, Vector3(1.4, 0.03, 0.7), Vector3(0, 0.035, hz + 0.45), Props.mat(Color(0.5, 0.1, 0.1), 1.0))
	Props.candy_cane(self, Vector3(-1.2, 0, hz + 0.4), 1.3)
	Props.candy_cane(self, Vector3(1.2, 0, hz + 0.4), 1.3)
	Props.wreath(self, Vector3(0, 3.1, hz + 0.06), Vector3.BACK)
	# Porte ouverte, plaquée contre le mur intérieur
	Props.box(self, Vector3(0.08, 2.35, 1.55), Vector3(0.95, 1.18, DEPTH / 2 - WALL / 2 - 0.8), Props.mat(Color(0.55, 0.12, 0.1), 0.7))
	Props.solid_box(self, Vector3(0.08, 2.35, 1.55), Vector3(0.95, 1.18, DEPTH / 2 - WALL / 2 - 0.8))


# --- Animation ----------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	var dread := GameState.dread()
	# La guirlande clignote (et vire au rouge quand le Père Noël devient bizarre...)
	for i in _garland_materials.size():
		var m := _garland_materials[i]
		var on := fmod(_time * 1.5 + i * 0.5, 2.0) > 0.5
		m.emission = Color(0.8, 0, 0) if dread > 0.5 else _garland_colors[i]
		m.emission_energy_multiplier = 2.5 if on else 0.4
	# Le feu crépite
	if _fire_light:
		_fire_light.light_energy = 1.8 + sin(_time * 13.0) * 0.25 + randf() * 0.35
	for i in _flames.size():
		var f: MeshInstance3D = _flames[i]
		f.scale = Vector3(1, 0.85 + 0.3 * absf(sin(_time * (6.0 + i) + i)), 1)
