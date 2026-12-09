class_name Outside
extends Node3D
## The outside: snowy ground, a pine forest, snowmen, a sleigh, lamp posts, the
## road that leads to the gate (with its signs, its snow poles and its snowbanks),
## a frozen pond, footprints that lead to a lost hat... and snow falling around
## the player.

const AREA := 70.0  ## The world goes from -AREA to +AREA (invisible walls surround it)
const TREE_COUNT := 230
const FOREST_CELL := 35.0  ## m: the forest is drawn in squares this big (the ones out of sight are skipped)
const SNOW_HIDDEN := 9.0   ## m: deeper than this in the warehouse, the snow outside cannot be seen
const POND := Vector3(14.0, 0, 48.0)
const HAT_POS := Vector3(-8.5, 0, 46.0)
const TRACKS_FROM := Vector3(-2.1, 0, 40.0)
## Places kept free (no tree, no rock): [center (x, z), radius]
const SPOTS := [[Vector2(14.0, 48.0), 5.5], [Vector2(-8.5, 46.0), 2.5]]

## The player: the snow always falls around them.
var follow_target: Node3D
var snow: GPUParticles3D
var _rocks: Array[Vector3] = []  ## (x, size, z) of each rock
var _noses: Array[Node3D] = []   ## the snowmen's carrot noses still in place


func _ready() -> void:
	_build_ground()
	_build_props()
	_build_roadside()
	_build_pond()
	_build_lost_hat()
	_build_trees()
	_build_bounds()
	_build_snow()
	Optimize.world(self)  # thousands of little pieces -> a few big meshes


func _process(_delta: float) -> void:
	if follow_target == null:
		return
	var p := follow_target.global_position
	snow.global_position = p + Vector3(0, 14, 0)
	# Deep in the warehouse (or in the model room), the snow outside cannot be seen: it
	# stops falling (and costs nothing). Back near the door, it falls again at once (as
	# if it never stopped).
	var from_door := Vector2(p.x, p.z - Warehouse.DEPTH / 2.0).length()
	var hidden := ModelRoom.contains(p) or House.contains(p) or (Warehouse.contains(p) \
		and from_door > (SNOW_HIDDEN - 2.0 if not snow.visible else SNOW_HIDDEN))
	if hidden and snow.visible:
		snow.visible = false
		snow.emitting = false
	elif not hidden and not snow.visible:
		snow.visible = true
		snow.restart()
		snow.emitting = true


## What the elf can do outside with E (see main.gd): knock a snowman's carrot nose off.
func interaction(player: Player) -> Dictionary:
	for nose in _noses:
		if player.aims_at_point(nose.global_position, 0.15, 2.2):
			return {"text": "knock the carrot nose off", "do": _drop_nose.bind(nose)}
	return {}


## The carrot nose falls off: flicked forward, it tumbles over the snowman's belly and
## lands on its side in the snow, in front of it. (All in the snowman's own space: it
## may be smaller than 1 m per unit, so its gravity is stronger there.)
func _drop_nose(nose: Node3D) -> void:
	_noses.erase(nose)
	var gravity := 9.8 / nose.get_parent_node_3d().scale.y
	var start := nose.position
	var push := Vector3(randf_range(-0.25, 0.25), 0.6, 1.0)  # (enough to clear its belly, whatever its size)
	var rest_y := 0.025  # lying on the side of its cone
	var fall := (push.y + sqrt(push.y * push.y + 2.0 * gravity * (start.y - rest_y))) / gravity
	var from := nose.rotation
	# It nose-dives: half a turn, then lies on its side (its tip just touching the snow)
	var to := Vector3(PI * 1.5 - 0.15, randf_range(-0.8, 0.8), 0.0)
	var place := func(t: float) -> void:  # t: the time since it was flicked
		nose.position = start + push * t + Vector3.DOWN * 0.5 * gravity * t * t
		nose.rotation = from.lerp(to, t / fall)
	var tween := create_tween()
	tween.tween_method(place, 0.0, fall, fall)
	tween.tween_callback(Sound.play_random.bind("step_snow", 3, -8.0))
	# A little bounce, and it settles
	var landed := start + push * fall + Vector3.DOWN * 0.5 * gravity * fall * fall
	tween.tween_property(nose, "position:y", landed.y + 0.05, 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(nose, "position:y", landed.y, 0.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _build_ground() -> void:
	Props.box(self, Vector3(AREA * 4, 0.02, AREA * 4), Vector3(0, -0.01, 0), Props.mat(Props.SNOW, 1.0))
	Props.solid_box(self, Vector3(AREA * 4, 1.0, AREA * 4), Vector3(0, -0.5, 0))
	var packed := Props.mat(Color(0.8, 0.83, 0.9), 1.0)
	# A path of packed snow, from the warehouse door to the gate. It starts where the
	# warehouse floor ends (their tops are at the same height, side by side).
	var path_start := Warehouse.DEPTH / 2.0 + Warehouse.WALL / 2.0 - 0.01
	var path_len := Gate.Z - path_start
	Props.box(self, Vector3(2.4, 0.04, path_len), Vector3(0, 0.0, path_start + path_len / 2.0), packed)
	# The road from the forest to the gate, with tyre tracks
	var road_len := AREA * 2.0 - 1.0 - Gate.Z
	var road_mid := Gate.Z + road_len / 2.0
	Props.box(self, Vector3(3.4, 0.04, road_len), Vector3(0, 0.0, road_mid), packed)
	for x in [-0.84, 0.84]:
		Props.box(self, Vector3(0.28, 0.02, road_len), Vector3(x, 0.03, road_mid), Props.mat(Color(0.68, 0.7, 0.76), 1.0))


func _build_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1225
	# Lamp posts along the path (in the yard), then along the road
	for z in [14.0, 22.0]:
		for x in [-1.9, 1.9]:
			Props.lamp_post(self, Vector3(x, 0, z))
	for z in [28.0, 42.0, 56.0]:
		for x in [-2.4, 2.4]:
			Props.lamp_post(self, Vector3(x, 0, z))
	# Snowmen
	_noses.append(Props.snowman(self, Vector3(5.5, 0, 17), -90.0)["carrot"])
	_noses.append(Props.snowman(self, Vector3(6.7, 0, 18.4), -115.0, 0.6)["carrot"])
	# Santa's sleigh with presents
	Props.sleigh(self, Vector3(-6.5, 0, 17), 20.0)
	Props.gift_pile(self, Vector3(-6.0, 0, 20.5), 5, rng, 0.7)
	# Logs against the left wall of the warehouse
	Props.log_pile(self, Vector3(-10.95, 0, 4.0))
	# A big decorated tree near the path
	var big_tree := Props.christmas_tree(self, Vector3(-7, 0, 27), 3.2)
	big_tree.scale = Vector3.ONE * 1.6
	# The presents next to the big tree (not in its branches)
	Props.gift_pile(self, Vector3(-4.8, 0, 28.8), 6, rng, 1.0, Vector3(-7, 0, 27), 1.97)
	# A mailbox for Santa
	Props.cylinder(self, 0.05, 0.05, 1.1, Vector3(2.6, 0.55, 12.6), Props.mat(Props.WOOD_DARK))
	Props.box(self, Vector3(0.45, 0.35, 0.6), Vector3(2.6, 1.25, 12.6), Props.mat(Props.RED, 0.5))
	Props.box(self, Vector3(0.5, 0.06, 0.65), Vector3(2.6, 1.45, 12.6), Props.mat(Props.SNOW, 1.0))
	# Snowy rocks here and there
	var placed := 0
	while placed < 30:
		var p := Vector3(rng.randf_range(-AREA + 5, AREA - 5), 0, rng.randf_range(-AREA + 5, AREA - 5))
		if _is_reserved(p, 2.0):
			continue
		var size := rng.randf_range(0.3, 0.9)
		Props.rock(self, p, size)
		_rocks.append(Vector3(p.x, size, p.z))
		placed += 1


## Areas with no trees and no rocks: the fenced yard (with the warehouse), the road
## and its sides, the big tree, the pond and the lost hat. The margins are big enough
## that the branches of the biggest trees never go through the fence, the lamp posts
## or the signs.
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


## Would a tree here go into a rock?
func _near_rock(p: Vector3) -> bool:
	for r in _rocks:
		if Vector2(p.x - r.x, p.z - r.z).length() < r.y * 1.3 + 0.8:
			return true
	return false


# --- The roadside -------------------------------------------------------------

func _build_roadside() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	# Snowbanks left by the snowplough, on both sides of the road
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

	# Red and white snow poles, to find the road under the snow
	for side in [-1, 1]:
		var z := 36.0
		while z < 130.0:
			if absf(z - 56.0) > 1.0:  # (there is a lamp post there)
				_snow_pole(Vector3(side * 1.85, 0, z))
			z += 10.0

	var iron := Props.mat(Color(0.3, 0.3, 0.33), 0.5, 0.6)
	# A "SANTA'S WAREHOUSE - 500 m" sign, on the right when arriving
	var a := Vector3(3.0, 0, 66.0)
	Props.cylinder(self, 0.05, 0.05, 2.2, a + Vector3(0, 1.1, -0.06), iron, Vector3.ZERO, 8)  # behind the sign
	Props.box(self, Vector3(1.5, 0.62, 0.05), a + Vector3(0, 2.0, 0), Props.mat(Color(0.08, 0.3, 0.16), 0.6))
	Props.box(self, Vector3(1.54, 0.05, 0.1), a + Vector3(0, 2.33, 0), Props.mat(Props.SNOW, 1.0))
	add_child(_sign_text("SANTA'S WAREHOUSE\n500 m", 32, Color(0.97, 0.95, 0.85), a + Vector3(0, 2.0, 0.03)))
	# A triangular "beware of reindeer" sign, on the left
	var b := Vector3(-3.0, 0, 84.0)
	Props.cylinder(self, 0.05, 0.05, 2.0, b + Vector3(0, 1.0, -0.06), iron, Vector3.ZERO, 8)
	Props.cylinder(self, 0.55, 0.55, 0.04, b + Vector3(0, 2.1, 0), Props.mat(Props.RED, 0.5), Vector3(-90, 0, 0), 3)
	Props.cylinder(self, 0.4, 0.4, 0.04, b + Vector3(0, 2.1, 0.015), Props.mat(Color(0.95, 0.95, 0.95), 0.6),
		Vector3(-90, 0, 0), 3)
	add_child(_sign_text("REINDEER", 24, Color(0.05, 0.05, 0.05), b + Vector3(0, 2.0, 0.04)))


## No snowbank in front of a lamp post or a sign, or where the footprints cross.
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
	Props.sphere(self, 0.04, pos + Vector3(0, 1.22, 0), Props.glow(Color(1, 0.3, 0.1), 1.5))  # reflector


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


## A frozen pond, with a hole in the ice... and a red scarf next to it.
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


## Footprints leave the road toward the forest... and stop dead, next to an elf's
## hat and a small scrambled cube.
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
	# The hat, lying on its side in the snow (its tip and its brim touch the ground)
	var hat := Props.group(self, HAT_POS, 35.0)
	Props.cylinder(hat, 0.0, 0.12, 0.35, Vector3(0, 0.057, 0), Props.mat(Color(0.1, 0.5, 0.2), 0.9), Vector3(0, 0, 108.9))
	Props.torus(hat, 0.1, 0.15, Vector3(0.1656, 0.1137, 0), Props.mat(Color.WHITE, 1.0), Vector3(0, 0, 108.9))
	Props.sphere(hat, 0.05, Vector3(-0.18, 0.05, 0), Props.mat(Color.WHITE, 1.0))
	# Its little cube, half sunk in the snow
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


## A forest of snowy pine trees. MultiMeshes are used: the tree is made of three
## meshes (bark, needles, snow), each drawn at once for all the trees of a square of
## the forest. The squares out of sight are not drawn.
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
	# More trees along the road, beyond the walkable world: this is what is seen
	# from the car when arriving.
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

	# A 6 m "model" tree: [shape, position, material]
	var bark := Props.mat(Props.WOOD_DARK)
	var needles := Props.mat(Color(0.08, 0.3, 0.15), 0.9)
	var snow := Props.mat(Props.SNOW, 1.0)
	var parts := [
		[_cyl(0.22, 0.3, 1.4), Vector3(0, 0.7, 0), bark],
		[_cyl(0.0, 2.2, 2.6), Vector3(0, 2.2, 0), needles],
		[_cyl(0.0, 1.7, 2.2), Vector3(0, 3.4, 0), needles],
		[_cyl(0.0, 1.1, 1.8), Vector3(0, 4.7, 0), needles],
	]
	# Snow on each tier: a slightly wider cone resting on the top of the tier
	for tier in [[2.2, 2.6, 2.2], [1.7, 2.2, 3.4], [1.1, 1.8, 4.7]]:
		var r: float = tier[0]
		var h: float = tier[1]
		var apex: float = tier[2] + h / 2.0
		var cap_h := h * 0.45
		parts.append([_cyl(0.0, r / h * cap_h * 1.12, cap_h), Vector3(0, apex + 0.04 - cap_h / 2.0, 0), snow])

	# One mesh per material (the trunk, the three tiers, the three snow caps)
	var models := {}  # material -> [[mesh, transform], ...]
	for part in parts:
		var material: Material = part[2]
		if not models.has(material):
			models[material] = []
		(models[material] as Array).append([part[0], Transform3D(Basis(), part[1])])
	# The trees of each square of the forest
	var squares := {}  # Vector2i -> Array[Transform3D]
	for t in trees:
		var key := Vector2i(floori(t.origin.x / FOREST_CELL), floori(t.origin.z / FOREST_CELL))
		if not squares.has(key):
			squares[key] = []
		(squares[key] as Array).append(t)
	for material: Material in models:
		var mesh := Optimize.combine(models[material])
		for key: Vector2i in squares:
			var here: Array = squares[key]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = here.size()
			for i in here.size():
				mm.set_instance_transform(i, here[i])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.material_override = material
			add_child(mmi)

	# Trunk collisions (so nobody walks through the trees)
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


## Invisible walls at the edge of the world.
func _build_bounds() -> void:
	for side in [-1, 1]:
		Props.solid_box(self, Vector3(2, 10, AREA * 2 + 4), Vector3(side * (AREA + 1), 5, 0))
		Props.solid_box(self, Vector3(AREA * 2 + 4, 10, 2), Vector3(0, 5, side * (AREA + 1)))


## The falling snow. The flakes vanish when they touch a roof (so it never snows
## inside) or the ground.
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

	# Where the flakes stop: the warehouse and its sheds (up to their roofs), and the ground.
	for box in Warehouse.snow_shelters():
		var shelter := GPUParticlesCollisionBox3D.new()
		shelter.size = box.size
		shelter.position = box.get_center()
		add_child(shelter)
	var ground := GPUParticlesCollisionBox3D.new()
	ground.size = Vector3(AREA * 4, 2.0, AREA * 4)
	ground.position = Vector3(0, -1.0, 0)
	add_child(ground)
