class_name Props
## Fabrique de modèles 3D faits de formes simples (boîtes, cylindres, sphères...).
## Toutes les mesures sont en mètres. Les matériaux et les formes sont partagés
## (mis en cache) pour que le jeu reste rapide.

const LAYER_WORLD := 1

static var _materials := {}
static var _meshes := {}


# --- Matériaux --------------------------------------------------------------

static func mat(color: Color, roughness := 0.8, metallic := 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f" % [color.to_html(), roughness, metallic]
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = roughness
		m.metallic = metallic
		_materials[key] = m
	return _materials[key]


## Matériau lumineux. unique = true pour pouvoir l'animer sans toucher aux autres.
static func glow(color: Color, energy := 2.0, unique := false) -> StandardMaterial3D:
	var key := "glow|%s|%.2f" % [color.to_html(), energy]
	if unique or not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = energy
		if unique:
			return m
		_materials[key] = m
	return _materials[key]


static func glass() -> StandardMaterial3D:
	if not _materials.has("glass"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.75, 0.88, 1.0, 0.18)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.05
		m.metallic = 0.3
		_materials["glass"] = m
	return _materials["glass"]


# --- Formes de base ---------------------------------------------------------

static func box(parent: Node3D, size: Vector3, pos: Vector3, material: Material,
		rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var key := "box|%s" % size
	if not _meshes.has(key):
		var m := BoxMesh.new()
		m.size = size
		_meshes[key] = m
	return _instance(parent, _meshes[key], pos, material, rot_deg)


static func cylinder(parent: Node3D, r_top: float, r_bottom: float, height: float,
		pos: Vector3, material: Material, rot_deg := Vector3.ZERO, segments := 16) -> MeshInstance3D:
	var key := "cyl|%.3f|%.3f|%.3f|%d" % [r_top, r_bottom, height, segments]
	if not _meshes.has(key):
		var m := CylinderMesh.new()
		m.top_radius = r_top
		m.bottom_radius = r_bottom
		m.height = height
		m.radial_segments = segments
		m.rings = 1
		_meshes[key] = m
	return _instance(parent, _meshes[key], pos, material, rot_deg)


static func cone(parent: Node3D, radius: float, height: float, pos: Vector3,
		material: Material) -> MeshInstance3D:
	return cylinder(parent, 0.0, radius, height, pos, material)


static func sphere(parent: Node3D, radius: float, pos: Vector3, material: Material,
		scale := Vector3.ONE) -> MeshInstance3D:
	var key := "sph|%.3f" % radius
	if not _meshes.has(key):
		var m := SphereMesh.new()
		m.radius = radius
		m.height = radius * 2.0
		m.radial_segments = 16
		m.rings = 8
		_meshes[key] = m
	var mi := _instance(parent, _meshes[key], pos, material)
	mi.scale = scale
	return mi


static func torus(parent: Node3D, inner: float, outer: float, pos: Vector3,
		material: Material, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var key := "tor|%.3f|%.3f" % [inner, outer]
	if not _meshes.has(key):
		var m := TorusMesh.new()
		m.inner_radius = inner
		m.outer_radius = outer
		m.rings = 24
		m.ring_segments = 10
		_meshes[key] = m
	return _instance(parent, _meshes[key], pos, material, rot_deg)


static func _instance(parent: Node3D, mesh: Mesh, pos: Vector3, material: Material,
		rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


## Un cylindre tendu entre deux points (bras, pattes, tiges...).
static func limb(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mi := cylinder(parent, radius, radius, a.distance_to(b), (a + b) / 2.0, material, Vector3.ZERO, 8)
	# Le cylindre est vertical (axe Y) : on construit une base dont l'axe Y va de a vers b.
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD)
	if side.length() < 0.01:
		side = up.cross(Vector3.RIGHT)
	side = side.normalized()
	mi.basis = Basis(side, up, side.cross(up))
	return mi


## Collision invisible en forme de boîte (pour que le joueur ne traverse pas).
static func solid_box(parent: Node3D, size: Vector3, pos: Vector3, rot_deg := Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	body.position = pos
	body.rotation_degrees = rot_deg
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	body.add_child(shape)
	parent.add_child(body)
	return body


static func solid_cylinder(parent: Node3D, radius: float, height: float, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	body.position = pos
	var shape := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = radius
	c.height = height
	shape.shape = c
	body.add_child(shape)
	parent.add_child(body)
	return body


## Crée un groupe (Node3D) placé et tourné, pour y construire un modèle.
static func group(parent: Node3D, pos: Vector3, rot_y_deg := 0.0) -> Node3D:
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees.y = rot_y_deg
	parent.add_child(g)
	return g


# --- Couleurs ---------------------------------------------------------------

const WOOD := Color(0.55, 0.36, 0.2)
const WOOD_DARK := Color(0.33, 0.2, 0.11)
const SNOW := Color(0.94, 0.96, 1.0)
const PINE := Color(0.1, 0.36, 0.18)
const RED := Color(0.75, 0.08, 0.1)
const GOLD := Color(1.0, 0.78, 0.3)
const GIFT_COLORS := [
	Color(0.8, 0.1, 0.12), Color(0.1, 0.5, 0.25), Color(0.15, 0.35, 0.8),
	Color(0.95, 0.8, 0.2), Color(0.6, 0.2, 0.7), Color(0.95, 0.95, 0.95),
]


# --- Modèles ----------------------------------------------------------------

## Un paquet cadeau avec ruban et nœud.
static func gift(parent: Node3D, pos: Vector3, size: Vector3, color: Color,
		ribbon: Color = GOLD, rot_y := 0.0) -> Node3D:
	var g := group(parent, pos, rot_y)
	box(g, size, Vector3(0, size.y / 2, 0), mat(color, 0.5))
	var rm := mat(ribbon, 0.4, 0.3)
	# Les rubans dépassent nettement de la boîte, et l'un est plus haut que l'autre :
	# sinon deux surfaces se superposent et « scintillent » (z-fighting).
	box(g, Vector3(size.x + 0.03, size.y + 0.03, size.z * 0.18), Vector3(0, size.y / 2, 0), rm)
	box(g, Vector3(size.x * 0.18, size.y + 0.05, size.z + 0.03), Vector3(0, size.y / 2, 0), rm)
	var bow := minf(size.x, size.z) * 0.18
	sphere(g, bow, Vector3(-bow * 0.8, size.y + 0.025 + bow * 0.4, 0), rm, Vector3(1.2, 0.6, 0.7))
	sphere(g, bow, Vector3(bow * 0.8, size.y + 0.025 + bow * 0.4, 0), rm, Vector3(1.2, 0.6, 0.7))
	return g


## Une pile de cadeaux au hasard autour d'un point.
static func gift_pile(parent: Node3D, pos: Vector3, count: int, rng: RandomNumberGenerator,
		spread := 0.8) -> void:
	for i in count:
		var s := Vector3(rng.randf_range(0.25, 0.55), rng.randf_range(0.2, 0.45), rng.randf_range(0.25, 0.55))
		var offset := Vector3(rng.randf_range(-spread, spread), 0, rng.randf_range(-spread, spread))
		gift(parent, pos + offset, s, GIFT_COLORS[rng.randi() % GIFT_COLORS.size()],
			[GOLD, Color.WHITE, RED][rng.randi() % 3], rng.randf_range(0, 90))


## Un sapin de Noël décoré (boules lumineuses + étoile).
static func christmas_tree(parent: Node3D, pos: Vector3, height := 3.2) -> Node3D:
	var g := group(parent, pos)
	cylinder(g, 0.12, 0.15, 0.5, Vector3(0, 0.25, 0), mat(WOOD_DARK))
	box(g, Vector3(0.5, 0.3, 0.5), Vector3(0, 0.17, 0), mat(RED, 0.6))  # pot
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var colors := [Color.RED, Color.GOLD, Color.DODGER_BLUE, Color.MAGENTA, Color.WHITE]
	for i in 4:
		var r := (1.2 - i * 0.25) * height / 3.2
		var h := height * 0.38
		var y := 0.4 + i * height * 0.2 + h / 2
		cone(g, r, h, Vector3(0, y, 0), mat(PINE, 0.9))
		# Boules de Noël autour de l'étage
		for j in 7:
			var a := TAU * j / 7.0 + i
			var rr := r * 0.75
			var p := Vector3(cos(a) * rr, y - h * 0.25, sin(a) * rr)
			sphere(g, 0.06, p, glow(colors[(i + j) % colors.size()], 1.5))
	sphere(g, 0.14, Vector3(0, 0.4 + height * 0.8 + height * 0.2, 0), glow(GOLD, 4.0))
	solid_cylinder(g, 0.8, 2.0, Vector3(0, 1.0, 0))
	return g


## Un établi de lutin avec outils et petits cubes.
static func workbench(parent: Node3D, pos: Vector3, rot_y := 0.0) -> Node3D:
	var g := group(parent, pos, rot_y)
	var wood := mat(WOOD, 0.7)
	box(g, Vector3(2.0, 0.08, 0.8), Vector3(0, 0.9, 0), wood)
	for x in [-0.9, 0.9]:
		for z in [-0.32, 0.32]:
			box(g, Vector3(0.08, 0.9, 0.08), Vector3(x, 0.45, z), mat(WOOD_DARK))
	box(g, Vector3(1.9, 0.04, 0.7), Vector3(0, 0.25, 0), wood)  # étagère du bas
	# Étau
	box(g, Vector3(0.25, 0.15, 0.2), Vector3(-0.7, 1.02, 0.25), mat(Color(0.3, 0.3, 0.35), 0.4, 0.8))
	# Marteau
	cylinder(g, 0.02, 0.02, 0.35, Vector3(0.1, 0.96, 0.1), mat(WOOD_DARK), Vector3(0, 0, 90))
	box(g, Vector3(0.06, 0.06, 0.14), Vector3(0.28, 0.96, 0.1), mat(Color(0.35, 0.35, 0.4), 0.3, 0.9))
	# Petits cubes colorés posés dessus
	var colors := [Color(0.85, 0.1, 0.1), Color(0.1, 0.65, 0.2), Color(0.1, 0.3, 0.85), Color(1, 0.85, 0.1)]
	for i in 4:
		box(g, Vector3.ONE * 0.12, Vector3(0.45 + i * 0.16, 1.0, -0.15), mat(colors[i], 0.4), Vector3(0, i * 20, 0))
	gift(g, Vector3(-0.2, 0.94, -0.15), Vector3(0.3, 0.2, 0.25), GIFT_COLORS[2], GOLD, 10)
	solid_box(g, Vector3(2.0, 0.95, 0.8), Vector3(0, 0.475, 0))
	return g


## Une étagère remplie de cadeaux.
static func shelf(parent: Node3D, pos: Vector3, rot_y := 0.0, rng_seed := 1) -> Node3D:
	var g := group(parent, pos, rot_y)
	var wood := mat(WOOD_DARK, 0.8)
	for x in [-0.95, 0.95]:
		box(g, Vector3(0.06, 2.2, 0.5), Vector3(x, 1.1, 0), wood)
	box(g, Vector3(1.96, 2.2, 0.04), Vector3(0, 1.1, -0.23), mat(WOOD, 0.9))
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	for i in 4:
		var y := 0.1 + i * 0.6
		box(g, Vector3(1.9, 0.04, 0.48), Vector3(0, y, 0), mat(WOOD, 0.7))
		var x := -0.75
		while x < 0.7:
			var w := rng.randf_range(0.2, 0.35)
			gift(g, Vector3(x + w / 2, y + 0.02, 0), Vector3(w, rng.randf_range(0.18, 0.38), 0.3),
				GIFT_COLORS[rng.randi() % GIFT_COLORS.size()], [GOLD, Color.WHITE][rng.randi() % 2])
			x += w + 0.08
	solid_box(g, Vector3(2.0, 2.2, 0.5), Vector3(0, 1.1, 0))
	return g


## Une caisse en bois.
static func crate(parent: Node3D, pos: Vector3, size := 0.8, rot_y := 0.0) -> Node3D:
	var g := group(parent, pos, rot_y)
	box(g, Vector3.ONE * size, Vector3(0, size / 2, 0), mat(WOOD, 0.9))
	var dark := mat(WOOD_DARK)
	var t := size * 0.08
	for y in [t / 2 + 0.01, size - t / 2 + 0.015]:
		box(g, Vector3(size + 0.04, t, size + 0.04), Vector3(0, y, 0), dark)
	box(g, Vector3(size + 0.04, t, size + 0.04), Vector3(0, size / 2, 0), dark, Vector3(0, 0, 45))
	solid_box(g, Vector3.ONE * size, Vector3(0, size / 2, 0))
	return g


## Un tabouret.
static func stool(parent: Node3D, pos: Vector3) -> Node3D:
	var g := group(parent, pos)
	cylinder(g, 0.22, 0.22, 0.06, Vector3(0, 0.6, 0), mat(RED, 0.6))
	for i in 3:
		var a := TAU * i / 3.0
		cylinder(g, 0.025, 0.03, 0.6, Vector3(cos(a) * 0.15, 0.3, sin(a) * 0.15), mat(WOOD_DARK))
	return g


## Une cheminée en briques avec du feu. Renvoie la lumière et les flammes pour les animer.
static func fireplace(parent: Node3D, pos: Vector3, rot_y: float, ceiling: float) -> Dictionary:
	var g := group(parent, pos, rot_y)
	var brick := mat(Color(0.6, 0.25, 0.18), 0.95)
	var brick_dark := mat(Color(0.45, 0.18, 0.13), 0.95)
	# Le foyer (ouvert vers +Z local)
	box(g, Vector3(2.4, 0.2, 1.0), Vector3(0, 0.1, 0), brick_dark)
	box(g, Vector3(0.5, 1.3, 1.0), Vector3(-0.95, 0.85, 0), brick)
	box(g, Vector3(0.5, 1.3, 1.0), Vector3(0.95, 0.85, 0), brick)
	box(g, Vector3(2.4, 0.4, 1.0), Vector3(0, 1.7, 0), brick)
	box(g, Vector3(1.4, 1.3, 0.1), Vector3(0, 0.85, -0.45), mat(Color(0.08, 0.06, 0.06)))
	# Manteau en bois + chaussettes de Noël
	box(g, Vector3(2.7, 0.12, 1.2), Vector3(0, 1.96, 0.05), mat(WOOD_DARK, 0.6))
	for i in 3:
		var x := -0.8 + i * 0.8
		var c: Color = [RED, Color(0.1, 0.5, 0.25), RED][i]
		box(g, Vector3(0.2, 0.4, 0.06), Vector3(x, 1.68, 0.6), mat(c, 0.9))
		box(g, Vector3(0.3, 0.14, 0.1), Vector3(x + 0.05, 1.48, 0.6), mat(c, 0.9))
		box(g, Vector3(0.26, 0.1, 0.12), Vector3(x, 1.86, 0.6), mat(Color.WHITE, 1.0))
	# Le conduit jusqu'au plafond
	var chimney_h := ceiling - 2.02
	box(g, Vector3(1.6, chimney_h, 0.9), Vector3(0, 2.02 + chimney_h / 2, -0.05), brick)
	# Bûches + flammes
	var wood_log := mat(WOOD_DARK)
	cylinder(g, 0.08, 0.08, 1.0, Vector3(0, 0.3, -0.1), wood_log, Vector3(0, 0, 90))
	cylinder(g, 0.08, 0.08, 0.9, Vector3(0, 0.3, 0.12), wood_log, Vector3(0, 20, 90))
	var flames: Array[MeshInstance3D] = []
	var flame_colors := [Color(1, 0.45, 0.05), Color(1, 0.75, 0.2), Color(1, 0.3, 0.02)]
	for i in 5:
		var f := cone(g, 0.12 + (i % 2) * 0.05, 0.5, Vector3(-0.4 + i * 0.2, 0.6, 0.0),
			glow(flame_colors[i % 3], 4.0))
		flames.append(f)
	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.55, 0.2)
	light.light_energy = 2.0
	light.omni_range = 7.0
	light.position = Vector3(0, 0.8, 0.7)
	g.add_child(light)
	solid_box(g, Vector3(2.4, 2.0, 1.0), Vector3(0, 1.0, 0))
	return {"light": light, "flames": flames, "node": g}


## Une lampe suspendue au plafond.
static func hanging_lamp(parent: Node3D, pos: Vector3, ceiling: float, shadows := false) -> OmniLight3D:
	var g := group(parent, pos)
	var cord := ceiling - pos.y
	cylinder(g, 0.01, 0.01, cord, Vector3(0, cord / 2, 0), mat(Color(0.1, 0.1, 0.1)))
	cylinder(g, 0.06, 0.35, 0.3, Vector3(0, 0.0, 0), mat(Color(0.15, 0.35, 0.2), 0.5, 0.3))
	sphere(g, 0.09, Vector3(0, -0.1, 0), glow(Color(1, 0.9, 0.7), 5.0))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.85, 0.65)
	light.light_energy = 1.6
	light.omni_range = 10.0
	light.shadow_enabled = shadows
	light.position = Vector3(0, -0.2, 0)
	g.add_child(light)
	return light


## Le socle sur lequel flotte le cube à résoudre.
static func pedestal(parent: Node3D, pos: Vector3) -> Node3D:
	var g := group(parent, pos)
	cylinder(g, 0.55, 0.6, 0.15, Vector3(0, 0.075, 0), mat(WOOD_DARK, 0.6), Vector3.ZERO, 24)
	cylinder(g, 0.3, 0.35, 0.75, Vector3(0, 0.525, 0), mat(RED, 0.5), Vector3.ZERO, 24)
	cylinder(g, 0.5, 0.45, 0.1, Vector3(0, 0.95, 0), mat(WOOD_DARK, 0.6), Vector3.ZERO, 24)
	torus(g, 0.46, 0.52, Vector3(0, 1.0, 0), glow(GOLD, 2.0))
	solid_cylinder(g, 0.55, 1.0, Vector3(0, 0.5, 0))
	return g


## Un tapis rond.
static func rug(parent: Node3D, pos: Vector3, radius: float) -> void:
	cylinder(parent, radius, radius, 0.02, pos + Vector3(0, 0.035, 0), mat(Color(0.6, 0.08, 0.1), 1.0), Vector3.ZERO, 32)
	torus(parent, radius * 0.8, radius * 0.86, pos + Vector3(0, 0.045, 0), mat(GOLD, 0.8))


## Un sucre d'orge géant.
static func candy_cane(parent: Node3D, pos: Vector3, height := 1.2) -> Node3D:
	var g := group(parent, pos)
	var seg := height / 8.0
	for i in 8:
		var c := RED if i % 2 == 0 else Color.WHITE
		cylinder(g, 0.05, 0.05, seg, Vector3(0, seg * (i + 0.5), 0), mat(c, 0.3))
	torus(g, 0.1, 0.2, Vector3(0.15, height, 0), mat(RED, 0.3), Vector3(90, 0, 0))
	return g


## Une couronne de Noël accrochée à un mur. facing = direction vers laquelle elle regarde.
static func wreath(parent: Node3D, pos: Vector3, facing: Vector3) -> void:
	var rot := Vector3(90, 0, 0) if absf(facing.z) > 0.5 else Vector3(0, 0, 90)
	torus(parent, 0.3, 0.5, pos, mat(PINE, 0.9), rot)
	sphere(parent, 0.1, pos + Vector3(0, -0.42, 0) + facing * 0.08, mat(RED, 0.5), Vector3(1.6, 0.8, 1.6))


## Un bonhomme de neige.
static func snowman(parent: Node3D, pos: Vector3, rot_y := 0.0, size := 1.0) -> Node3D:
	var g := group(parent, pos, rot_y)
	g.scale = Vector3.ONE * size
	var snow := mat(SNOW, 1.0)
	var coal := mat(Color(0.05, 0.05, 0.05), 0.9)
	sphere(g, 0.6, Vector3(0, 0.5, 0), snow)
	sphere(g, 0.42, Vector3(0, 1.3, 0), snow)
	sphere(g, 0.3, Vector3(0, 1.92, 0), snow)
	for x in [-0.1, 0.1]:
		sphere(g, 0.04, Vector3(x, 2.0, 0.27), coal)
	cylinder(g, 0.0, 0.045, 0.3, Vector3(0, 1.92, 0.42), mat(Color(1, 0.5, 0.1)), Vector3(90, 0, 0))
	for i in 3:
		sphere(g, 0.035, Vector3(0, 1.45 - i * 0.15, 0.4), coal)
	torus(g, 0.22, 0.32, Vector3(0, 1.66, 0), mat(RED, 0.9))
	box(g, Vector3(0.12, 0.35, 0.04), Vector3(0.18, 1.45, 0.3), mat(RED, 0.9), Vector3(0, 0, -15))
	cylinder(g, 0.3, 0.3, 0.04, Vector3(0, 2.17, 0), coal)
	cylinder(g, 0.2, 0.2, 0.35, Vector3(0, 2.35, 0), coal)
	# Bras en bois
	for side in [-1, 1]:
		cylinder(g, 0.02, 0.03, 0.8, Vector3(side * 0.65, 1.45, 0), mat(WOOD_DARK), Vector3(0, 0, -side * 60))
	solid_cylinder(g, 0.6, 2.0, Vector3(0, 1.0, 0))
	return g


## Un traîneau rouge chargé d'un sac de cadeaux.
static func sleigh(parent: Node3D, pos: Vector3, rot_y := 0.0) -> Node3D:
	var g := group(parent, pos, rot_y)
	var red := mat(RED, 0.4, 0.1)
	var gold := mat(GOLD, 0.3, 0.8)
	for x in [-0.6, 0.6]:
		box(g, Vector3(0.06, 0.06, 2.6), Vector3(x, 0.05, 0), gold)
		torus(g, 0.12, 0.18, Vector3(x, 0.2, 1.3), gold, Vector3(0, 0, 90))
		for z in [-0.8, 0.0, 0.8]:
			box(g, Vector3(0.05, 0.35, 0.05), Vector3(x, 0.25, z), gold)
	box(g, Vector3(1.4, 0.5, 2.0), Vector3(0, 0.65, -0.1), red)
	box(g, Vector3(1.46, 0.8, 0.15), Vector3(0, 1.1, -1.07), red)
	box(g, Vector3(1.45, 0.06, 2.05), Vector3(0, 0.92, -0.1), gold)
	sphere(g, 0.55, Vector3(0, 1.3, -0.4), mat(Color(0.45, 0.3, 0.18), 1.0), Vector3(1, 0.9, 1))
	gift(g, Vector3(0.35, 0.9, 0.5), Vector3(0.3, 0.3, 0.3), GIFT_COLORS[1], GOLD, 20)
	gift(g, Vector3(-0.35, 0.9, 0.45), Vector3(0.35, 0.25, 0.3), GIFT_COLORS[2], Color.WHITE, -15)
	solid_box(g, Vector3(1.5, 1.4, 2.7), Vector3(0, 0.7, 0))
	return g


## Un lampadaire de rue (avec sa lumière).
static func lamp_post(parent: Node3D, pos: Vector3) -> OmniLight3D:
	var g := group(parent, pos)
	var iron := mat(Color(0.08, 0.08, 0.1), 0.5, 0.6)
	cylinder(g, 0.12, 0.16, 0.3, Vector3(0, 0.15, 0), iron)
	cylinder(g, 0.05, 0.05, 2.8, Vector3(0, 1.6, 0), iron)
	box(g, Vector3(0.3, 0.4, 0.3), Vector3(0, 3.15, 0), glow(Color(1, 0.85, 0.55), 3.0))
	cylinder(g, 0.0, 0.25, 0.2, Vector3(0, 3.45, 0), iron, Vector3.ZERO, 4)
	cylinder(g, 0.0, 0.2, 0.12, Vector3(0, 3.6, 0), mat(SNOW, 1.0), Vector3.ZERO, 4)
	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.8, 0.5)
	light.light_energy = 1.5
	light.omni_range = 8.0
	light.position = Vector3(0, 3.0, 0)
	g.add_child(light)
	solid_cylinder(g, 0.15, 3.0, Vector3(0, 1.5, 0))
	return light


## Un rocher couvert de neige.
static func rock(parent: Node3D, pos: Vector3, size: float) -> void:
	sphere(parent, size, pos, mat(Color(0.42, 0.42, 0.46), 1.0), Vector3(1.3, 0.6, 1.0))
	sphere(parent, size * 0.9, pos + Vector3(0, size * 0.25, 0), mat(SNOW, 1.0), Vector3(1.25, 0.4, 0.95))
	solid_cylinder(parent, size * 1.1, size, pos)


## Une pile de bûches sous la neige.
static func log_pile(parent: Node3D, pos: Vector3, rot_y := 0.0) -> Node3D:
	var g := group(parent, pos, rot_y)
	var bark := mat(WOOD_DARK)
	var rows := [4, 3, 2]
	for r in rows.size():
		var n: int = rows[r]
		for i in n:
			var x := (i - (n - 1) / 2.0) * 0.32
			cylinder(g, 0.15, 0.15, 1.8, Vector3(x, 0.15 + r * 0.27, 0), bark, Vector3(90, 0, 0), 10)
	box(g, Vector3(0.9, 0.08, 1.8), Vector3(0, 0.82, 0), mat(SNOW, 1.0))
	solid_box(g, Vector3(1.3, 0.9, 1.8), Vector3(0, 0.45, 0))
	return g


## Un renne assis (au volant !). L'origine est le dessus du siège, il regarde vers -Z.
## Renvoie {"node", "head"} : la tête peut tourner pour suivre quelqu'un du regard...
static func reindeer_driver(parent: Node3D, pos: Vector3, hands: Vector3) -> Dictionary:
	var g := group(parent, pos)
	g.scale = Vector3.ONE * 0.8
	var fur := mat(Color(0.45, 0.29, 0.17), 0.95)
	var light_fur := mat(Color(0.82, 0.72, 0.58), 0.95)
	var dark := mat(Color(0.05, 0.04, 0.04), 0.3)
	var antler := mat(Color(0.86, 0.8, 0.66), 0.7)
	# Corps, ventre clair, écharpe rouge
	sphere(g, 0.22, Vector3(0, 0.3, 0.05), fur, Vector3(1.0, 1.35, 0.85))
	sphere(g, 0.16, Vector3(0, 0.28, -0.08), light_fur, Vector3(0.9, 1.2, 0.55))
	torus(g, 0.07, 0.14, Vector3(0, 0.56, 0), mat(RED, 0.9))
	cylinder(g, 0.07, 0.08, 0.22, Vector3(0, 0.62, -0.02), fur)
	# Pattes avant jusqu'au volant (hands : position des mains, repère du renne non réduit)
	var h := hands / 0.8
	for side in [-1, 1]:
		var shoulder := Vector3(side * 0.17, 0.42, -0.05)
		var hand := h + Vector3(side * 0.13, 0, 0)
		limb(g, shoulder, hand, 0.045, fur)
		sphere(g, 0.05, hand, dark)
		# Pattes arrière, repliées sous le volant
		limb(g, Vector3(side * 0.12, 0.1, 0.0), Vector3(side * 0.13, 0.14, -0.38), 0.06, fur)
	# La tête (dans un pivot, pour qu'elle puisse tourner)
	var head := group(g, Vector3(0, 0.72, -0.02))
	sphere(head, 0.13, Vector3(0, 0.04, -0.02), fur, Vector3(0.85, 0.9, 1.1))
	sphere(head, 0.08, Vector3(0, -0.01, -0.15), light_fur, Vector3(0.85, 0.75, 1.2))
	sphere(head, 0.035, Vector3(0, 0.0, -0.245), dark)
	for side in [-1, 1]:
		sphere(head, 0.026, Vector3(side * 0.07, 0.07, -0.115), dark)
		sphere(head, 0.009, Vector3(side * 0.078, 0.082, -0.137), mat(Color.WHITE, 0.2))
		var ear := sphere(head, 0.05, Vector3(side * 0.12, 0.1, 0.02), fur, Vector3(0.5, 1.2, 0.3))
		ear.rotation_degrees.z = -side * 50
		# Bois : une tige principale et deux branches
		var base := Vector3(side * 0.06, 0.13, 0.01)
		var top := Vector3(side * 0.16, 0.26, 0.05)  # sous le toit de la voiture !
		limb(head, base, top, 0.016, antler)
		limb(head, base.lerp(top, 0.45), Vector3(side * 0.07, 0.23, -0.04), 0.012, antler)
		limb(head, base.lerp(top, 0.7), Vector3(side * 0.22, 0.23, -0.03), 0.012, antler)
	return {"node": g, "head": head}


## Une petite voiture rouge (vue de l'intérieur par le passager), conduite par un renne.
## L'origine est au sol, au centre ; elle avance vers -Z.
## Renvoie {"node", "wheels", "eye", "head"} : eye = place des yeux du passager.
static func car(parent: Node3D, pos: Vector3) -> Dictionary:
	var g := group(parent, pos)
	var paint := mat(Color(0.7, 0.07, 0.09), 0.25, 0.3)
	var chrome := mat(Color(0.82, 0.82, 0.86), 0.2, 0.9)
	var inside := mat(Color(0.13, 0.11, 0.1), 0.8)
	var leather := mat(Color(0.36, 0.2, 0.12), 0.7)
	var tire := mat(Color(0.05, 0.05, 0.05), 0.9)
	# Carrosserie
	box(g, Vector3(1.64, 0.5, 4.2), Vector3(0, 0.55, 0), paint)
	box(g, Vector3(1.6, 0.18, 1.3), Vector3(0, 0.89, -1.45), paint)  # capot
	box(g, Vector3(1.6, 0.2, 0.6), Vector3(0, 0.9, 1.8), paint)      # coffre
	for side in [-1, 1]:
		box(g, Vector3(0.06, 0.32, 2.3), Vector3(side * 0.79, 0.96, 0.35), paint)  # portières
		box(g, Vector3(0.07, 0.742, 0.07), Vector3(side * 0.77, 1.4225, -0.65), paint, Vector3(32.6, 0, 0))
		box(g, Vector3(0.07, 0.62, 0.08), Vector3(side * 0.77, 1.425, 0.45), paint)
		box(g, Vector3(0.07, 0.686, 0.07), Vector3(side * 0.77, 1.4275, 1.3475), paint, Vector3(-26.4, 0, 0))
		box(g, Vector3(0.02, 0.6, 1.75), Vector3(side * 0.785, 1.43, 0.35), glass())
	box(g, Vector3(1.6, 0.05, 1.65), Vector3(0, 1.76, 0.37), paint)  # toit
	box(g, Vector3(1.5, 0.06, 1.4), Vector3(0, 1.81, 0.4), mat(SNOW, 1.0))  # neige sur le toit
	box(g, Vector3(1.5, 0.742, 0.02), Vector3(0, 1.4225, -0.65), glass(), Vector3(32.6, 0, 0))  # pare-brise
	box(g, Vector3(1.5, 0.686, 0.02), Vector3(0, 1.4275, 1.3475), glass(), Vector3(-26.4, 0, 0))
	# Pare-chocs, calandre, phares
	for z in [-2.13, 2.13]:
		box(g, Vector3(1.7, 0.12, 0.1), Vector3(0, 0.38, z), chrome)
	box(g, Vector3(0.8, 0.2, 0.02), Vector3(0, 0.6, -2.115), mat(Color(0.1, 0.1, 0.1), 0.5, 0.5))
	for side in [-1, 1]:
		sphere(g, 0.09, Vector3(side * 0.6, 0.66, -2.1), glow(Color(1, 0.95, 0.8), 3.0), Vector3(1, 1, 0.5))
		box(g, Vector3(0.25, 0.1, 0.03), Vector3(side * 0.6, 0.66, 2.12), glow(Color(1, 0.1, 0.05), 2.0))
		var beam := SpotLight3D.new()
		beam.light_color = Color(1, 0.95, 0.8)
		beam.light_energy = 2.0
		beam.spot_range = 22.0
		beam.spot_angle = 24.0
		beam.position = Vector3(side * 0.6, 0.66, -2.2)
		g.add_child(beam)
	# Intérieur : plancher, tableau de bord, sièges, volant, rétroviseur
	box(g, Vector3(1.5, 0.02, 2.2), Vector3(0, 0.815, 0.35), inside)
	box(g, Vector3(1.5, 0.25, 0.4), Vector3(0, 0.985, -0.7), inside)
	for x in [-0.38, 0.38]:
		box(g, Vector3(0.5, 0.12, 0.55), Vector3(x, 0.88, 0.15), leather)
		box(g, Vector3(0.5, 0.65, 0.12), Vector3(x, 1.25, 0.47), leather, Vector3(10, 0, 0))
		box(g, Vector3(0.3, 0.16, 0.1), Vector3(x, 1.64, 0.55), leather)
	box(g, Vector3(1.4, 0.12, 0.5), Vector3(0, 0.88, 1.15), leather)
	box(g, Vector3(1.4, 0.55, 0.12), Vector3(0, 1.2, 1.42), leather, Vector3(10, 0, 0))
	gift(g, Vector3(0.3, 0.94, 1.1), Vector3(0.32, 0.26, 0.3), GIFT_COLORS[1], GOLD, 20)
	limb(g, Vector3(-0.38, 1.0, -0.75), Vector3(-0.38, 1.18, -0.45), 0.025, chrome)
	torus(g, 0.13, 0.16, Vector3(-0.38, 1.19, -0.43), inside, Vector3(59, 0, 0))
	box(g, Vector3(0.25, 0.07, 0.03), Vector3(0, 1.66, -0.47), inside)
	limb(g, Vector3(0, 1.62, -0.47), Vector3(0, 1.52, -0.47), 0.003, mat(Color.WHITE))
	cone(g, 0.035, 0.09, Vector3(0, 1.48, -0.47), mat(PINE, 0.9))  # petit sapin parfumé
	# Roues (dans des pivots pour pouvoir les faire tourner)
	var wheels: Array[Node3D] = []
	for x in [-0.84, 0.84]:
		for z in [-1.35, 1.35]:
			var w := group(g, Vector3(x, 0.34, z))
			cylinder(w, 0.34, 0.34, 0.22, Vector3.ZERO, tire, Vector3(0, 0, 90), 20)
			cylinder(w, 0.16, 0.16, 0.24, Vector3.ZERO, chrome, Vector3(0, 0, 90), 6)
			wheels.append(w)
	# Le conducteur : un renne, les pattes sur le volant
	var driver := reindeer_driver(g, Vector3(-0.38, 0.94, 0.12), Vector3(0, 0.25, -0.55))
	var eye := group(g, Vector3(0.38, 1.45, 0.2))
	solid_box(g, Vector3(1.7, 1.8, 4.3), Vector3(0, 0.9, 0))
	# La neige ne tombe pas dans la voiture
	var shelter := GPUParticlesCollisionBox3D.new()
	shelter.size = Vector3(1.8, 1.9, 4.4)
	shelter.position = Vector3(0, 0.95, 0)
	g.add_child(shelter)
	return {"node": g, "wheels": wheels, "eye": eye, "head": driver["head"]}
