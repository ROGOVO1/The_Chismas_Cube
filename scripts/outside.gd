class_name Outside
extends Node3D
## L'extérieur : sol enneigé, forêt de sapins, bonhomme de neige, traîneau,
## lampadaires, la route qui arrive au portail (avec ses panneaux, ses jalons et
## ses talus de neige), un étang gelé, des traces de pas qui mènent à un bonnet
## perdu... et de la neige qui tombe autour du joueur.

const AREA := 70.0  ## Le monde va de -AREA à +AREA (des murs invisibles l'entourent)
const TREE_COUNT := 230
const POND := Vector3(14.0, 0, 48.0)
const HAT_POS := Vector3(-8.5, 0, 46.0)
const TRACKS_FROM := Vector3(-2.1, 0, 40.0)
## Endroits gardés libres (ni sapin ni rocher) : [centre (x, z), rayon]
const SPOTS := [[Vector2(14.0, 48.0), 5.5], [Vector2(-8.5, 46.0), 2.5]]

## Le joueur : la neige tombe toujours autour de lui.
var follow_target: Node3D
var snow: GPUParticles3D
var _rocks: Array[Vector3] = []  ## (x, taille, z) de chaque rocher


func _ready() -> void:
	_build_ground()
	_build_props()
	_build_roadside()
	_build_pond()
	_build_lost_hat()
	_build_trees()
	_build_bounds()
	_build_snow()


func _process(_delta: float) -> void:
	if follow_target:
		snow.global_position = follow_target.global_position + Vector3(0, 14, 0)


func _build_ground() -> void:
	Props.box(self, Vector3(AREA * 4, 0.02, AREA * 4), Vector3(0, -0.01, 0), Props.mat(Props.SNOW, 1.0))
	Props.solid_box(self, Vector3(AREA * 4, 1.0, AREA * 4), Vector3(0, -0.5, 0))
	var packed := Props.mat(Color(0.8, 0.83, 0.9), 1.0)
	# Chemin de neige tassée, de la porte de l'atelier jusqu'au portail
	var path_len := Gate.Z - 10.2
	Props.box(self, Vector3(2.4, 0.04, path_len), Vector3(0, 0.0, 10.2 + path_len / 2.0), packed)
	# La route qui arrive de la forêt jusqu'au portail, avec des traces de pneus
	var road_len := AREA * 2.0 - 1.0 - Gate.Z
	var road_mid := Gate.Z + road_len / 2.0
	Props.box(self, Vector3(3.4, 0.04, road_len), Vector3(0, 0.0, road_mid), packed)
	for x in [-0.84, 0.84]:
		Props.box(self, Vector3(0.28, 0.02, road_len), Vector3(x, 0.03, road_mid), Props.mat(Color(0.68, 0.7, 0.76), 1.0))


func _build_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1225
	# Lampadaires le long du chemin (dans la cour), puis de la route
	for z in [14.0, 22.0]:
		for x in [-1.9, 1.9]:
			Props.lamp_post(self, Vector3(x, 0, z))
	for z in [28.0, 42.0, 56.0]:
		for x in [-2.4, 2.4]:
			Props.lamp_post(self, Vector3(x, 0, z))
	# Bonshommes de neige
	Props.snowman(self, Vector3(5.5, 0, 17), -90.0)
	Props.snowman(self, Vector3(6.7, 0, 18.4), -115.0, 0.6)
	# Traîneau du Père Noël avec des cadeaux
	Props.sleigh(self, Vector3(-6.5, 0, 17), 20.0)
	Props.gift_pile(self, Vector3(-6.0, 0, 20.5), 5, rng, 0.7)
	# Bûches contre le mur gauche de l'atelier
	Props.log_pile(self, Vector3(-9.3, 0, 6.5))
	# Grand sapin décoré près du chemin
	var big_tree := Props.christmas_tree(self, Vector3(-7, 0, 27), 3.2)
	big_tree.scale = Vector3.ONE * 1.6
	# Les cadeaux à côté du grand sapin (pas dans ses branches)
	Props.gift_pile(self, Vector3(-4.8, 0, 28.8), 6, rng, 1.0, Vector3(-7, 0, 27), 1.97)
	# Boîte aux lettres pour le Père Noël
	Props.cylinder(self, 0.05, 0.05, 1.1, Vector3(2.6, 0.55, 11.8), Props.mat(Props.WOOD_DARK))
	Props.box(self, Vector3(0.45, 0.35, 0.6), Vector3(2.6, 1.25, 11.8), Props.mat(Props.RED, 0.5))
	Props.box(self, Vector3(0.5, 0.06, 0.65), Vector3(2.6, 1.45, 11.8), Props.mat(Props.SNOW, 1.0))
	# Rochers enneigés un peu partout
	var placed := 0
	while placed < 30:
		var p := Vector3(rng.randf_range(-AREA + 5, AREA - 5), 0, rng.randf_range(-AREA + 5, AREA - 5))
		if _is_reserved(p, 2.0):
			continue
		var size := rng.randf_range(0.3, 0.9)
		Props.rock(self, p, size)
		_rocks.append(Vector3(p.x, size, p.z))
		placed += 1


## Zones où on ne met ni arbres ni rochers : la cour clôturée (avec l'atelier),
## la route et ses abords, le grand sapin, l'étang et le bonnet perdu.
## Les marges sont assez grandes pour que les branches des plus gros sapins
## ne passent pas à travers la clôture, les lampadaires ou les panneaux.
func _is_reserved(p: Vector3, margin: float) -> bool:
	var m := 3.5 + margin
	if p.x > Gate.YARD_MIN.x - m and p.x < Gate.YARD_MAX.x + m \
			and p.z > Gate.YARD_MIN.y - m and p.z < Gate.YARD_MAX.y + m:
		return true
	if absf(p.x) < 6.0 + margin and p.z > 0.0:
		return true
	if p.distance_to(Vector3(-7, 0, 27.5)) < 4.5 + margin:
		return true
	for spot in SPOTS:
		if Vector2(p.x, p.z).distance_to(spot[0]) < spot[1] + margin:
			return true
	return false


## Un sapin ici rentrerait-il dans un rocher ?
func _near_rock(p: Vector3) -> bool:
	for r in _rocks:
		if Vector2(p.x - r.x, p.z - r.z).length() < r.y * 1.3 + 0.8:
			return true
	return false


# --- Le bord de la route -------------------------------------------------------

func _build_roadside() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	# Talus de neige poussée par le chasse-neige, des deux côtés de la route
	var lumps: Array[Transform3D] = []
	for side in [-1, 1]:
		var z := 34.0
		while z < 136.0:
			var r := rng.randf_range(0.4, 0.6)
			var x: float = side * rng.randf_range(2.95, 3.2)
			if _bank_is_free(side, z):
				var shape := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(r * 1.5, r * 0.6, r))
				lumps.append(Transform3D(shape, Vector3(x, -0.05, z)))
			z += rng.randf_range(0.9, 1.4)
	var lump := SphereMesh.new()
	lump.radius = 1.0
	lump.height = 2.0
	lump.radial_segments = 12
	lump.rings = 6
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = lump
	mm.instance_count = lumps.size()
	for i in lumps.size():
		mm.set_instance_transform(i, lumps[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Props.mat(Props.SNOW, 1.0)
	add_child(mmi)

	# Jalons rayés rouge et blanc, pour voir la route sous la neige
	for side in [-1, 1]:
		var z := 36.0
		while z < 130.0:
			if absf(z - 56.0) > 1.0:  # (là, il y a un lampadaire)
				_snow_pole(Vector3(side * 1.85, 0, z))
			z += 10.0

	var iron := Props.mat(Color(0.3, 0.3, 0.33), 0.5, 0.6)
	# Panneau « USINE DU PÈRE NOËL — 500 m », à droite en arrivant
	var a := Vector3(3.0, 0, 66.0)
	Props.cylinder(self, 0.05, 0.05, 2.2, a + Vector3(0, 1.1, -0.06), iron, Vector3.ZERO, 8)  # derrière le panneau
	Props.box(self, Vector3(1.5, 0.62, 0.05), a + Vector3(0, 2.0, 0), Props.mat(Color(0.08, 0.3, 0.16), 0.6))
	Props.box(self, Vector3(1.54, 0.05, 0.1), a + Vector3(0, 2.33, 0), Props.mat(Props.SNOW, 1.0))
	add_child(_sign_text("USINE DU PÈRE NOËL\n500 m", 32, Color(0.97, 0.95, 0.85), a + Vector3(0, 2.0, 0.03)))
	# Panneau triangulaire « attention, rennes », à gauche
	var b := Vector3(-3.0, 0, 84.0)
	Props.cylinder(self, 0.05, 0.05, 2.0, b + Vector3(0, 1.0, -0.06), iron, Vector3.ZERO, 8)
	Props.cylinder(self, 0.55, 0.55, 0.04, b + Vector3(0, 2.1, 0), Props.mat(Props.RED, 0.5), Vector3(-90, 0, 0), 3)
	Props.cylinder(self, 0.4, 0.4, 0.04, b + Vector3(0, 2.1, 0.015), Props.mat(Color(0.95, 0.95, 0.95), 0.6),
		Vector3(-90, 0, 0), 3)
	add_child(_sign_text("RENNES", 28, Color(0.05, 0.05, 0.05), b + Vector3(0, 2.0, 0.04)))


## Pas de talus devant un lampadaire, un panneau, ou là où passent les traces de pas.
func _bank_is_free(side: int, z: float) -> bool:
	for lamp_z in [42.0, 56.0]:
		if absf(z - lamp_z) < 1.4:
			return false
	if side > 0 and absf(z - 66.0) < 1.2:
		return false
	if side < 0 and (absf(z - 84.0) < 1.2 or (z > 38.5 and z < 41.5)):
		return false
	return true


func _snow_pole(pos: Vector3) -> void:
	for i in 6:
		var c := Props.RED if i % 2 == 0 else Color.WHITE
		Props.cylinder(self, 0.03, 0.03, 0.2, pos + Vector3(0, 0.1 + i * 0.2, 0), Props.mat(c, 0.4), Vector3.ZERO, 8)
	Props.sphere(self, 0.04, pos + Vector3(0, 1.22, 0), Props.glow(Color(1, 0.3, 0.1), 1.5))  # catadioptre


func _sign_text(text: String, font_size: int, color: Color, pos: Vector3) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = font_size
	l.pixel_size = 0.004
	l.outline_size = 0
	l.modulate = color
	l.double_sided = false
	l.position = pos
	return l


## Un étang gelé, avec un trou dans la glace... et une écharpe rouge à côté.
func _build_pond() -> void:
	var snow := Props.mat(Props.SNOW, 1.0)
	Props.cylinder(self, 4.0, 4.0, 0.02, POND + Vector3(0, 0.01, 0), Props.mat(Color(0.62, 0.8, 0.92), 0.05, 0.2),
		Vector3.ZERO, 40)
	var rim := Props.torus(self, 3.9, 4.4, POND, snow)
	rim.scale.y = 0.4
	var hole := POND + Vector3(1.2, 0, -0.8)
	Props.cylinder(self, 0.45, 0.45, 0.004, hole + Vector3(0, 0.022, 0), Props.mat(Color(0.02, 0.04, 0.08), 0.05),
		Vector3.ZERO, 16)
	var ring := Props.torus(self, 0.45, 0.6, hole + Vector3(0, 0.03, 0), snow)
	ring.scale.y = 0.5
	Props.box(self, Vector3(0.5, 0.01, 0.12), hole + Vector3(-0.9, 0.025, 0.3), Props.mat(Props.RED, 0.9), Vector3(0, 30, 0))


## Des traces de pas quittent la route vers la forêt... et s'arrêtent net,
## à côté d'un bonnet de lutin et d'un petit cube mélangé.
func _build_lost_hat() -> void:
	var print_mat := Props.mat(Color(0.74, 0.77, 0.84), 1.0)
	var to := HAT_POS + Vector3(0.6, 0, -0.4)
	var d := to - TRACKS_FROM
	var dir := d.normalized()
	var across := dir.cross(Vector3.UP)
	var yaw := rad_to_deg(atan2(dir.x, dir.z))
	for i in int(d.length() / 0.45):
		var p := TRACKS_FROM + dir * (i * 0.45) + across * (0.11 if i % 2 == 0 else -0.11)
		Props.box(self, Vector3(0.11, 0.01, 0.24), p + Vector3(0, 0.005, 0), print_mat, Vector3(0, yaw, 0))
	# Le bonnet, couché sur le côté dans la neige (pointe et bord posés au sol)
	var hat := Props.group(self, HAT_POS, 35.0)
	Props.cylinder(hat, 0.0, 0.12, 0.35, Vector3(0, 0.057, 0), Props.mat(Color(0.1, 0.5, 0.2), 0.9), Vector3(0, 0, 108.9))
	Props.torus(hat, 0.1, 0.15, Vector3(0.1656, 0.1137, 0), Props.mat(Color.WHITE, 1.0), Vector3(0, 0, 108.9))
	Props.sphere(hat, 0.05, Vector3(-0.18, 0.05, 0), Props.mat(Color.WHITE, 1.0))
	# Son petit cube, à moitié enfoncé dans la neige
	var cube := Props.group(self, HAT_POS + Vector3(0.55, 0.035, 0.35), 25.0)
	cube.rotation_degrees.x = 12.0
	Props.box(cube, Vector3.ONE * 0.11, Vector3.ZERO, Props.mat(Color(0.03, 0.03, 0.03), 0.6))
	var colors := [Color.RED, Color.WHITE, Color(0.1, 0.3, 0.9), Color.ORANGE, Color(0.1, 0.7, 0.2), Color.YELLOW]
	var crng := RandomNumberGenerator.new()
	crng.seed = 41
	for x in 2:
		for y in 2:
			for z in 2:
				Props.box(cube, Vector3.ONE * 0.056, Vector3(x - 0.5, y - 0.5, z - 0.5) * 0.06,
					Props.mat(colors[crng.randi() % colors.size()], 0.4))


## Une forêt de sapins enneigés. On utilise des MultiMesh : chaque partie
## (tronc, étages, neige) est dessinée en une seule fois pour tous les arbres.
func _build_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2412
	var trees: Array[Transform3D] = []
	var positions: Array[Vector3] = []
	var tries := 0
	while trees.size() < TREE_COUNT and tries < 20000:
		tries += 1
		var p := Vector3(rng.randf_range(-AREA + 1, AREA - 1), 0, rng.randf_range(-AREA + 1, AREA - 1))
		if _is_reserved(p, 1.0) or _near_rock(p):
			continue
		var too_close := false
		for q in positions:
			if p.distance_squared_to(q) < 9.0:
				too_close = true
				break
		if too_close:
			continue
		positions.append(p)
		var s := rng.randf_range(0.7, 1.4)
		trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p))
	# Encore des sapins au bord de la route, plus loin que le monde où l'on marche :
	# c'est ce qu'on voit de la voiture en arrivant.
	tries = 0
	var extra := 0
	while extra < 70 and tries < 5000:
		tries += 1
		var p := Vector3(rng.randf_range(-30, 30), 0, rng.randf_range(AREA, AREA + 45))
		if _is_reserved(p, 1.0) or _near_rock(p):
			continue
		var too_close := false
		for q in positions:
			if p.distance_squared_to(q) < 9.0:
				too_close = true
				break
		if too_close:
			continue
		positions.append(p)
		extra += 1
		var s := rng.randf_range(0.8, 1.4)
		trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p))

	# Un sapin « modèle » de 6 m : [forme, position, matériau]
	var bark := Props.mat(Props.WOOD_DARK)
	var needles := Props.mat(Color(0.08, 0.3, 0.15), 0.9)
	var snow := Props.mat(Props.SNOW, 1.0)
	var parts := [
		[_cyl(0.22, 0.3, 1.4), Vector3(0, 0.7, 0), bark],
		[_cyl(0.0, 2.2, 2.6), Vector3(0, 2.2, 0), needles],
		[_cyl(0.0, 1.7, 2.2), Vector3(0, 3.4, 0), needles],
		[_cyl(0.0, 1.1, 1.8), Vector3(0, 4.7, 0), needles],
	]
	# Neige sur chaque étage : un cône un peu plus large posé sur le haut de l'étage
	for tier in [[2.2, 2.6, 2.2], [1.7, 2.2, 3.4], [1.1, 1.8, 4.7]]:
		var r: float = tier[0]
		var h: float = tier[1]
		var apex: float = tier[2] + h / 2.0
		var cap_h := h * 0.45
		parts.append([_cyl(0.0, r / h * cap_h * 1.12, cap_h), Vector3(0, apex + 0.04 - cap_h / 2.0, 0), snow])

	for part in parts:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = part[0]
		mm.instance_count = trees.size()
		var local := Transform3D(Basis(), part[1])
		for i in trees.size():
			mm.set_instance_transform(i, trees[i] * local)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = part[2]
		add_child(mmi)

	# Collisions des troncs (pour ne pas traverser les arbres)
	var body := StaticBody3D.new()
	body.collision_layer = Props.LAYER_WORLD
	body.collision_mask = 0
	add_child(body)
	for t in trees:
		var shape := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.45 * t.basis.get_scale().x
		cyl.height = 3.0
		shape.shape = cyl
		shape.position = t.origin + Vector3(0, 1.5, 0)
		body.add_child(shape)


func _cyl(r_top: float, r_bottom: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bottom
	m.height = height
	m.radial_segments = 12
	m.rings = 1
	return m


## Murs invisibles au bord du monde.
func _build_bounds() -> void:
	for side in [-1, 1]:
		Props.solid_box(self, Vector3(2, 10, AREA * 2 + 4), Vector3(side * (AREA + 1), 5, 0))
		Props.solid_box(self, Vector3(AREA * 2 + 4, 10, 2), Vector3(0, 5, side * (AREA + 1)))


## La neige qui tombe. Les flocons disparaissent quand ils touchent le toit
## (comme ça il ne neige pas à l'intérieur) ou le sol.
func _build_snow() -> void:
	snow = GPUParticles3D.new()
	snow.amount = 3000
	snow.lifetime = 8.0
	snow.preprocess = 8.0
	snow.visibility_aabb = AABB(Vector3(-30, -20, -30), Vector3(60, 30, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(25, 0.5, 25)
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 12.0
	pm.initial_velocity_min = 1.2
	pm.initial_velocity_max = 2.0
	pm.gravity = Vector3(0, -0.4, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.35
	pm.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	snow.process_material = pm
	snow.collision_base_size = 0.05
	var flake := SphereMesh.new()
	flake.radius = 0.035
	flake.height = 0.07
	flake.radial_segments = 4
	flake.rings = 2
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_color = Color(1, 1, 1)
	flake.material = fm
	snow.draw_pass_1 = flake
	add_child(snow)

	# Zones où les flocons s'arrêtent : l'atelier (avec son toit) et le sol.
	var house := GPUParticlesCollisionBox3D.new()
	house.size = Vector3(Workshop.WIDTH + 2.0, Workshop.HEIGHT + 3.6, Workshop.DEPTH + 2.0)
	house.position = Vector3(0, (Workshop.HEIGHT + 3.6) / 2.0, 0)
	add_child(house)
	var ground := GPUParticlesCollisionBox3D.new()
	ground.size = Vector3(AREA * 4, 2.0, AREA * 4)
	ground.position = Vector3(0, -1.0, 0)
	add_child(ground)
