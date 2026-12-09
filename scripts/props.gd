class_name Props
## A factory of 3D models made from simple shapes (boxes, cylinders, spheres...).
## Every size is in meters. Materials and meshes are shared (cached) so the game
## stays fast.

const LAYER_WORLD := 1
const LAYER_NPC := 8  ## The elves (the player bumps into them; the cameras ignore them)

static var _materials := {}
static var _meshes := {}


# --- Materials --------------------------------------------------------------

static func mat(color: Color, roughness := 0.8, metallic := 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f" % [color.to_html(), roughness, metallic]
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = roughness
		m.metallic = metallic
		_materials[key] = m
	return _materials[key]


## A glowing material. unique = true to animate it without touching the others.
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


## Glass seen from both sides (for windows made of a single face).
static func glass_two_sided() -> StandardMaterial3D:
	if not _materials.has("glass2"):
		var m := glass().duplicate() as StandardMaterial3D
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials["glass2"] = m
	return _materials["glass2"]


## A material seen from both sides (the inside of a lamp shade).
static func two_sided(color: Color, roughness := 0.6, metallic := 0.3) -> StandardMaterial3D:
	var key := "2s|%s|%.2f|%.2f" % [color.to_html(), roughness, metallic]
	if not _materials.has(key):
		var m := mat(color, roughness, metallic).duplicate() as StandardMaterial3D
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials[key] = m
	return _materials[key]


# --- Basic shapes -----------------------------------------------------------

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


## A box that hides what is behind it from the camera (occlusion culling): what it
## hides is not drawn. Put it inside a solid wall, a little smaller and thinner than
## the wall, so that it never hides what stands in front of it.
static func occluder(parent: Node3D, size: Vector3, pos: Vector3) -> OccluderInstance3D:
	var box := BoxOccluder3D.new()
	box.size = size
	var o := OccluderInstance3D.new()
	o.occluder = box
	o.position = pos
	parent.add_child(o)
	return o


## No shadow from this: a detail too small for its shadow to be worth drawing.
static func no_shadow(mi: MeshInstance3D) -> MeshInstance3D:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A flat convex polygon, from its corners in order (cut-out windows...).
static func polygon(parent: Node3D, points: PackedVector3Array, material: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var normal := (points[1] - points[0]).cross(points[2] - points[0]).normalized()
	for i in range(1, points.size() - 1):
		for p: Vector3 in [points[0], points[i], points[i + 1]]:
			st.set_normal(normal)
			st.add_vertex(p)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = material
	parent.add_child(mi)
	return mi


## A cylinder stretched between two points (arms, legs, rods...).
static func limb(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mi := cylinder(parent, radius, radius, a.distance_to(b), (a + b) / 2.0, material, Vector3.ZERO, 8)
	# The cylinder stands along Y: build a basis whose Y axis goes from a to b.
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD)
	if side.length() < 0.01:
		side = up.cross(Vector3.RIGHT)
	side = side.normalized()
	mi.basis = Basis(side, up, side.cross(up))
	return mi


## An invisible box-shaped collision (so the player cannot walk through).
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


## Creates a group (Node3D), placed and turned, to build a model in.
static func group(parent: Node3D, pos: Vector3, rot_y_deg := 0.0) -> Node3D:
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees.y = rot_y_deg
	parent.add_child(g)
	return g


## A flat text (a sign, a label, a poster). shaded = true: lit like a painted surface;
## false: it glows on its own, whatever the light.
static func text(parent: Node3D, value: String, font_size: int, color: Color, pos: Vector3,
		pixel_size := 0.004, shaded := false, rot_deg := Vector3.ZERO) -> Label3D:
	var l := Label3D.new()
	l.text = value
	l.font_size = font_size
	l.pixel_size = pixel_size
	l.outline_size = 0
	l.modulate = color
	l.double_sided = false
	l.shaded = shaded
	l.position = pos
	l.rotation_degrees = rot_deg
	parent.add_child(l)
	return l


# --- Colors -----------------------------------------------------------------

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
const STEEL := Color(0.22, 0.23, 0.25)
const SAFETY_YELLOW := Color(0.9, 0.68, 0.06)
const CARDBOARD := [
	Color(0.6, 0.44, 0.27), Color(0.55, 0.4, 0.25), Color(0.66, 0.5, 0.32), Color(0.5, 0.38, 0.24),
]


# --- Outdoor and Christmas models ---------------------------------------------

## A wrapped present with a ribbon and a bow.
static func gift(parent: Node3D, pos: Vector3, size: Vector3, color: Color,
		ribbon: Color = GOLD, rot_y := 0.0) -> Node3D:
	var g := group(parent, pos, rot_y)
	box(g, size, Vector3(0, size.y / 2, 0), mat(color, 0.5))
	var rm := mat(ribbon, 0.4, 0.3)
	# The ribbons stick out clearly from the box, and one is taller than the other:
	# otherwise two surfaces overlap and "shimmer" (z-fighting).
	box(g, Vector3(size.x + 0.03, size.y + 0.03, size.z * 0.18), Vector3(0, size.y / 2, 0), rm)
	box(g, Vector3(size.x * 0.18, size.y + 0.05, size.z + 0.03), Vector3(0, size.y / 2, 0), rm)
	var bow := minf(size.x, size.z) * 0.18
	sphere(g, bow, Vector3(-bow * 0.8, size.y + 0.025 + bow * 0.4, 0), rm, Vector3(1.2, 0.6, 0.7))
	sphere(g, bow, Vector3(bow * 0.8, size.y + 0.025 + bow * 0.4, 0), rm, Vector3(1.2, 0.6, 0.7))
	return g


## A random pile of presents around a point, without them going into each other.
## avoid_center / avoid_radius: an area to keep free (the tree, for instance).
static func gift_pile(parent: Node3D, pos: Vector3, count: int, rng: RandomNumberGenerator,
		spread := 0.8, avoid_center := Vector3.ZERO, avoid_radius := 0.0) -> void:
	var placed: Array[Vector3] = []  # (x, z, radius) of the presents already placed
	for i in count:
		var s := Vector3(rng.randf_range(0.25, 0.55), rng.randf_range(0.2, 0.45), rng.randf_range(0.25, 0.55))
		var color: Color = GIFT_COLORS[rng.randi() % GIFT_COLORS.size()]
		var ribbon: Color = [GOLD, Color.WHITE, RED][rng.randi() % 3]
		var rot := rng.randf_range(0, 90)
		# The circle around the present, whatever its rotation (ribbons included)
		var radius := Vector2(s.x + 0.03, s.z + 0.03).length() / 2.0 + 0.02
		for attempt in 40:
			var reach := spread * (1.0 + attempt * 0.01)  # if it is crowded, move out a little
			var p := pos + Vector3(rng.randf_range(-reach, reach), 0, rng.randf_range(-reach, reach))
			if _gift_fits(p, radius, placed, avoid_center, avoid_radius):
				placed.append(Vector3(p.x, p.z, radius))
				gift(parent, p, s, color, ribbon, rot)
				break


static func _gift_fits(p: Vector3, radius: float, placed: Array[Vector3], avoid_center: Vector3,
		avoid_radius: float) -> bool:
	if avoid_radius > 0.0 and Vector2(p.x - avoid_center.x, p.z - avoid_center.z).length() < avoid_radius + radius:
		return false
	for c in placed:
		if Vector2(p.x - c.x, p.z - c.y).length() < radius + c.z:
			return false
	return true


## A decorated Christmas tree (glowing baubles + a star).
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
		# Baubles around the tier
		for j in 7:
			var a := TAU * j / 7.0 + i
			var rr := r * 0.75
			var p := Vector3(cos(a) * rr, y - h * 0.25, sin(a) * rr)
			sphere(g, 0.06, p, glow(colors[(i + j) % colors.size()], 1.5))
	sphere(g, 0.14, Vector3(0, 0.4 + height * 0.8 + height * 0.2, 0), glow(GOLD, 4.0))
	solid_cylinder(g, 0.8, 2.0, Vector3(0, 1.0, 0))
	return g


## A wooden crate.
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


## A Christmas wreath hung on a wall. pos = a point ON the wall surface,
## facing = the direction it looks at: it rests against the wall, not inside it.
static func wreath(parent: Node3D, pos: Vector3, facing: Vector3, size := 1.0) -> void:
	var rot := Vector3(90, 0, 0) if absf(facing.z) > 0.5 else Vector3(0, 0, 90)
	var center := pos + facing * (0.1 * size + 0.01)
	torus(parent, 0.3 * size, 0.5 * size, center, mat(PINE, 0.9), rot)
	# The red bow at the bottom, in front of the wreath
	sphere(parent, 0.1 * size, pos + Vector3(0, -0.42 * size, 0) + facing * (0.18 * size + 0.01),
		mat(RED, 0.5), Vector3(1.6, 0.8, 1.6))
	# A few red berries
	var side := facing.cross(Vector3.UP).normalized()
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		var p := center + (Vector3.UP * sin(a) + side * cos(a)) * 0.4 * size + facing * 0.09 * size
		sphere(parent, 0.035 * size, p, glow(Color(0.9, 0.05, 0.05), 0.6))


## A snowman. Returns {"node", "carrot"}: its carrot nose (on its own, so that it can
## fall: see Outside).
static func snowman(parent: Node3D, pos: Vector3, rot_y := 0.0, size := 1.0) -> Dictionary:
	var g := group(parent, pos, rot_y)
	g.scale = Vector3.ONE * size
	var snow := mat(SNOW, 1.0)
	var coal := mat(Color(0.05, 0.05, 0.05), 0.9)
	sphere(g, 0.6, Vector3(0, 0.5, 0), snow)
	sphere(g, 0.42, Vector3(0, 1.3, 0), snow)
	sphere(g, 0.3, Vector3(0, 1.92, 0), snow)
	for x in [-0.1, 0.1]:
		sphere(g, 0.04, Vector3(x, 2.0, 0.27), coal)
	var carrot := Optimize.keep(cylinder(g, 0.0, 0.045, 0.3, Vector3(0, 1.92, 0.42), mat(Color(1, 0.5, 0.1)),
		Vector3(90, 0, 0)))  # (its tip toward +Z)
	# Buttons resting on the surface of the middle ball
	for i in 3:
		var dy := 0.15 - i * 0.15
		sphere(g, 0.035, Vector3(0, 1.3 + dy, sqrt(0.42 * 0.42 - dy * dy) + 0.01), coal)
	torus(g, 0.22, 0.32, Vector3(0, 1.66, 0), mat(RED, 0.9))
	# The end of the scarf hangs IN FRONT of the belly (it used to go into the snow)
	var a := Vector3(0.15, 1.63, 0.31)
	var b := Vector3(0.2, 1.3, 0.44)
	var tail := box(g, Vector3(0.12, a.distance_to(b), 0.04), (a + b) / 2.0, mat(RED, 0.9))
	var up := (b - a).normalized()
	var across := (Vector3.RIGHT - up * up.dot(Vector3.RIGHT)).normalized()
	tail.basis = Basis(across, up, across.cross(up))
	cylinder(g, 0.3, 0.3, 0.04, Vector3(0, 2.17, 0), coal)
	cylinder(g, 0.2, 0.2, 0.35, Vector3(0, 2.35, 0), coal)
	# Wooden arms
	for side in [-1, 1]:
		cylinder(g, 0.02, 0.03, 0.8, Vector3(side * 0.65, 1.45, 0), mat(WOOD_DARK), Vector3(0, 0, -side * 60))
	solid_cylinder(g, 0.6, 2.0, Vector3(0, 1.0, 0))
	return {"node": g, "carrot": carrot}


## A red sleigh loaded with a sack of presents.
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
	# Gold trim all around the edge (a frame, not a plate: the load stays visible)
	for x in [-0.7, 0.7]:
		box(g, Vector3(0.06, 0.06, 1.95), Vector3(x, 0.92, -0.075), gold)
	box(g, Vector3(1.46, 0.06, 0.06), Vector3(0, 0.92, 0.9), gold)
	sphere(g, 0.55, Vector3(0, 1.3, -0.4), mat(Color(0.45, 0.3, 0.18), 1.0), Vector3(1, 0.9, 1))
	gift(g, Vector3(0.35, 0.9, 0.5), Vector3(0.3, 0.3, 0.3), GIFT_COLORS[1], GOLD, 20)
	gift(g, Vector3(-0.35, 0.9, 0.45), Vector3(0.35, 0.25, 0.3), GIFT_COLORS[2], Color.WHITE, -15)
	solid_box(g, Vector3(1.5, 1.4, 2.7), Vector3(0, 0.7, 0))
	return g


## A street lamp (with its light).
static func lamp_post(parent: Node3D, pos: Vector3) -> OmniLight3D:
	var g := group(parent, pos)
	var iron := mat(Color(0.08, 0.08, 0.1), 0.5, 0.6)
	cylinder(g, 0.12, 0.16, 0.3, Vector3(0, 0.15, 0), iron)
	cylinder(g, 0.05, 0.05, 2.8, Vector3(0, 1.6, 0), iron)
	box(g, Vector3(0.3, 0.4, 0.3), Vector3(0, 3.15, 0), glow(Color(1, 0.85, 0.55), 3.0))
	cylinder(g, 0.0, 0.25, 0.2, Vector3(0, 3.45, 0), iron, Vector3.ZERO, 4)
	# A snow cap resting on the lamp's roof (less pointed than the roof)
	cylinder(g, 0.0, 0.17, 0.1, Vector3(0, 3.51, 0), mat(SNOW, 1.0), Vector3.ZERO, 4)
	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.8, 0.5)
	light.light_energy = 1.5
	light.omni_range = 8.0
	light.position = Vector3(0, 3.0, 0)
	g.add_child(light)
	solid_cylinder(g, 0.15, 3.0, Vector3(0, 1.5, 0))
	return light


## A snow-covered rock.
static func rock(parent: Node3D, pos: Vector3, size: float) -> void:
	sphere(parent, size, pos, mat(Color(0.42, 0.42, 0.46), 1.0), Vector3(1.3, 0.6, 1.0))
	sphere(parent, size * 0.9, pos + Vector3(0, size * 0.25, 0), mat(SNOW, 1.0), Vector3(1.25, 0.4, 0.95))
	solid_cylinder(parent, size * 1.1, size, pos)


## A pile of logs under the snow.
static func log_pile(parent: Node3D, pos: Vector3, rot_y := 0.0) -> Node3D:
	var g := group(parent, pos, rot_y)
	var bark := mat(WOOD_DARK)
	var rows := [4, 3, 2]
	for r in rows.size():
		var n: int = rows[r]
		for i in n:
			var x := (i - (n - 1) / 2.0) * 0.32
			cylinder(g, 0.15, 0.15, 1.8, Vector3(x, 0.15 + r * 0.27, 0), bark, Vector3(90, 0, 0), 10)
	# The snow rests ON the top logs (their top is at y = 0.84)
	box(g, Vector3(0.6, 0.05, 1.7), Vector3(0, 0.865, 0), mat(SNOW, 1.0))
	solid_box(g, Vector3(1.3, 0.9, 1.8), Vector3(0, 0.45, 0))
	return g


# --- The car and its driver ---------------------------------------------------

## A sitting reindeer (at the wheel!). The origin is the top of the seat; it looks toward -Z.
## Returns {"node", "head"}: the head can turn to follow someone with its eyes...
static func reindeer_driver(parent: Node3D, pos: Vector3, hands: Vector3) -> Dictionary:
	var g := group(parent, pos)
	g.scale = Vector3.ONE * 0.8
	var fur := mat(Color(0.45, 0.29, 0.17), 0.95)
	var light_fur := mat(Color(0.82, 0.72, 0.58), 0.95)
	var dark := mat(Color(0.05, 0.04, 0.04), 0.3)
	var antler := mat(Color(0.86, 0.8, 0.66), 0.7)
	# Body, light belly, red scarf
	sphere(g, 0.22, Vector3(0, 0.3, 0.05), fur, Vector3(1.0, 1.35, 0.85))
	sphere(g, 0.16, Vector3(0, 0.28, -0.08), light_fur, Vector3(0.9, 1.2, 0.55))
	torus(g, 0.07, 0.14, Vector3(0, 0.56, 0), mat(RED, 0.9))
	cylinder(g, 0.07, 0.08, 0.22, Vector3(0, 0.62, -0.02), fur)
	# Front legs up to the steering wheel (hands: wheel center, in the unscaled reindeer space)
	var h := hands / 0.8
	for side in [-1, 1]:
		var shoulder := Vector3(side * 0.17, 0.42, -0.05)
		var hand := h + Vector3(side * 0.18, 0, 0)  # the hooves hold the rim of the wheel
		limb(g, shoulder, hand, 0.045, fur)
		sphere(g, 0.05, hand, dark)
		# Hind legs: the thigh on the seat, then the shin down to the floor
		var hip := Vector3(side * 0.12, 0.1, 0.0)
		var knee := Vector3(side * 0.13, 0.14, -0.38)
		var foot := Vector3(side * 0.13, -0.09, -0.44)
		limb(g, hip, knee, 0.06, fur)
		sphere(g, 0.06, knee, fur)
		limb(g, knee, foot, 0.05, fur)
		sphere(g, 0.055, foot, dark, Vector3(1.0, 0.7, 1.3))
	# The head (in a pivot, so it can turn)
	var head := group(g, Vector3(0, 0.7, -0.02))
	sphere(head, 0.13, Vector3(0, 0.04, -0.02), fur, Vector3(0.85, 0.9, 1.1))
	sphere(head, 0.08, Vector3(0, -0.01, -0.15), light_fur, Vector3(0.85, 0.75, 1.2))
	sphere(head, 0.035, Vector3(0, 0.0, -0.245), dark)
	for side in [-1, 1]:
		sphere(head, 0.026, Vector3(side * 0.07, 0.07, -0.115), dark)
		sphere(head, 0.009, Vector3(side * 0.078, 0.082, -0.137), mat(Color.WHITE, 0.2))
		var ear := sphere(head, 0.05, Vector3(side * 0.12, 0.1, 0.02), fur, Vector3(0.5, 1.2, 0.3))
		ear.rotation_degrees.z = -side * 50
		# Antlers: one main beam and two tines
		var base := Vector3(side * 0.06, 0.13, 0.01)
		var top := Vector3(side * 0.16, 0.26, 0.05)  # below the car roof!
		limb(head, base, top, 0.016, antler)
		limb(head, base.lerp(top, 0.45), Vector3(side * 0.07, 0.23, -0.04), 0.012, antler)
		limb(head, base.lerp(top, 0.7), Vector3(side * 0.22, 0.23, -0.03), 0.012, antler)
	return {"node": g, "head": head}


## A small red car (seen from the inside by the passenger), driven by a reindeer.
## The origin is on the ground, in the middle; it drives toward -Z.
## Returns {"node", "wheels", "eye", "head", "body"}: eye = where the passenger's eyes are,
## body = the car's collision (removed when it flies away).
static func car(parent: Node3D, pos: Vector3) -> Dictionary:
	var g := group(parent, pos)
	var paint := mat(Color(0.7, 0.07, 0.09), 0.25, 0.3)
	var chrome := mat(Color(0.82, 0.82, 0.86), 0.2, 0.9)
	var inside := mat(Color(0.13, 0.11, 0.1), 0.8)
	var leather := mat(Color(0.36, 0.2, 0.12), 0.7)
	var tire := mat(Color(0.05, 0.05, 0.05), 0.9)
	# Body (y = 0.35 to 0.8). It is narrower at the wheels: those are the wheel
	# arches, so the tires do not go into the sheet metal.
	box(g, Vector3(1.66, 0.45, 0.36), Vector3(0, 0.575, -1.92), paint)  # front
	box(g, Vector3(1.66, 0.45, 1.9), Vector3(0, 0.575, 0), paint)       # middle
	box(g, Vector3(1.66, 0.45, 0.36), Vector3(0, 0.575, 1.92), paint)   # back
	for z in [-1.345, 1.345]:
		box(g, Vector3(1.4, 0.45, 0.79), Vector3(0, 0.575, z), inside)  # back of the wheel arch
		for side in [-1, 1]:
			box(g, Vector3(0.26, 0.09, 0.79), Vector3(side * 0.81, 0.755, z), paint)  # fender above the tire
	box(g, Vector3(1.6, 0.18, 1.2), Vector3(0, 0.89, -1.5), paint)   # hood
	box(g, Vector3(1.6, 0.14, 0.1), Vector3(0, 1.05, -0.93), paint)  # below the windshield
	box(g, Vector3(1.6, 0.2, 0.6), Vector3(0, 0.9, 1.8), paint)      # trunk
	box(g, Vector3(1.6, 0.14, 0.06), Vector3(0, 1.06, 1.5), paint)   # below the rear window
	for side in [-1, 1]:
		box(g, Vector3(0.06, 0.32, 2.4), Vector3(side * 0.79, 0.96, 0.3), paint)  # doors
		box(g, Vector3(0.05, 0.03, 0.16), Vector3(side * 0.835, 1.04, 0.0), chrome)  # handle
		box(g, Vector3(0.07, 0.742, 0.07), Vector3(side * 0.77, 1.4225, -0.65), paint, Vector3(32.6, 0, 0))
		box(g, Vector3(0.07, 0.62, 0.08), Vector3(side * 0.77, 1.425, 0.45), paint)
		box(g, Vector3(0.07, 0.686, 0.07), Vector3(side * 0.77, 1.4275, 1.3475), paint, Vector3(-26.4, 0, 0))
		# Side window: cut to follow the pillars (it no longer sticks out at the front)
		var x: float = side * 0.785
		polygon(g, PackedVector3Array([Vector3(x, 1.12, -0.82), Vector3(x, 1.12, 1.47),
			Vector3(x, 1.72, 1.2), Vector3(x, 1.72, -0.46)]), glass_two_sided())
	box(g, Vector3(1.6, 0.05, 1.65), Vector3(0, 1.76, 0.37), paint)  # roof
	box(g, Vector3(1.5, 0.06, 1.4), Vector3(0, 1.81, 0.4), mat(SNOW, 1.0))  # snow on the roof
	box(g, Vector3(1.5, 0.742, 0.02), Vector3(0, 1.4225, -0.65), glass(), Vector3(32.6, 0, 0))  # windshield
	box(g, Vector3(1.5, 0.686, 0.02), Vector3(0, 1.4275, 1.3475), glass(), Vector3(-26.4, 0, 0))
	# Bumpers, grille, headlights, license plate
	for z in [-2.15, 2.15]:
		box(g, Vector3(1.7, 0.12, 0.1), Vector3(0, 0.38, z), chrome)
	box(g, Vector3(0.8, 0.2, 0.02), Vector3(0, 0.6, -2.12), mat(Color(0.1, 0.1, 0.1), 0.5, 0.5))
	box(g, Vector3(0.42, 0.11, 0.015), Vector3(0, 0.53, 2.108), mat(Color(0.95, 0.95, 0.9), 0.6))
	var plate := Label3D.new()
	plate.text = "XMAS-01"
	plate.font_size = 32
	plate.pixel_size = 0.0022
	plate.outline_size = 0
	plate.modulate = Color(0.1, 0.1, 0.4)
	plate.double_sided = false
	plate.position = Vector3(0, 0.53, 2.118)
	g.add_child(plate)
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
	# Interior: floor, dashboard, seats, steering wheel, rear-view mirror
	box(g, Vector3(1.52, 0.02, 2.35), Vector3(0, 0.815, 0.275), inside)
	box(g, Vector3(1.5, 0.25, 0.4), Vector3(0, 0.985, -0.7), inside)
	box(g, Vector3(0.22, 0.07, 0.015), Vector3(0.05, 1.0, -0.494), glow(Color(0.3, 0.9, 1.0), 1.5))  # radio
	cylinder(g, 0.06, 0.06, 0.012, Vector3(-0.38, 1.03, -0.495), glow(Color(1.0, 0.6, 0.2), 1.2),
		Vector3(90, 0, 0))  # speedometer
	for x in [-0.38, 0.38]:
		box(g, Vector3(0.5, 0.12, 0.55), Vector3(x, 0.88, 0.15), leather)
		box(g, Vector3(0.5, 0.65, 0.12), Vector3(x, 1.25, 0.47), leather, Vector3(10, 0, 0))
		box(g, Vector3(0.3, 0.16, 0.1), Vector3(x, 1.64, 0.55), leather)
	# Back seat: its backrest stays in front of the rear window
	box(g, Vector3(1.4, 0.12, 0.6), Vector3(0, 0.88, 1.05), leather)
	box(g, Vector3(1.4, 0.4, 0.12), Vector3(0, 1.12, 1.28), leather, Vector3(8, 0, 0))
	gift(g, Vector3(0.3, 0.94, 0.98), Vector3(0.3, 0.24, 0.26), GIFT_COLORS[1], GOLD, 15)
	limb(g, Vector3(-0.38, 1.0, -0.75), Vector3(-0.38, 1.18, -0.45), 0.025, chrome)
	torus(g, 0.13, 0.16, Vector3(-0.38, 1.19, -0.43), inside, Vector3(59, 0, 0))
	box(g, Vector3(0.25, 0.07, 0.03), Vector3(0, 1.66, -0.44), inside)  # rear-view mirror
	limb(g, Vector3(0, 1.69, -0.44), Vector3(0, 1.745, -0.43), 0.008, inside)
	limb(g, Vector3(0, 1.625, -0.44), Vector3(0, 1.53, -0.44), 0.003, mat(Color.WHITE))
	cone(g, 0.035, 0.09, Vector3(0, 1.485, -0.44), mat(PINE, 0.9))  # little tree air freshener
	# Wheels (in pivots so they can spin)
	var wheels: Array[Node3D] = []
	for x in [-0.84, 0.84]:
		for z in [-1.35, 1.35]:
			var w := group(g, Vector3(x, 0.34, z))
			cylinder(w, 0.34, 0.34, 0.22, Vector3.ZERO, tire, Vector3(0, 0, 90), 20)
			cylinder(w, 0.16, 0.16, 0.24, Vector3.ZERO, chrome, Vector3(0, 0, 90), 6)
			wheels.append(w)
	# The driver: a reindeer, hooves on the wheel
	var driver := reindeer_driver(g, Vector3(-0.38, 0.94, 0.12), Vector3(0, 0.25, -0.55))
	var eye := group(g, Vector3(0.38, 1.45, 0.2))
	var body := solid_box(g, Vector3(1.7, 1.8, 4.3), Vector3(0, 0.9, 0))
	# The snow does not fall inside the car
	var shelter := GPUParticlesCollisionBox3D.new()
	shelter.size = Vector3(1.8, 1.9, 4.4)
	shelter.position = Vector3(0, 0.95, 0)
	g.add_child(shelter)
	return {"node": g, "wheels": wheels, "eye": eye, "head": driver["head"], "body": body}


# --- Warehouse models -----------------------------------------------------------

## A wooden pallet (1.2 x 1.0 m, its top at y = 0.125).
static func pallet(parent: Node3D, pos: Vector3, rot_y := 0.0) -> Node3D:
	var g := group(parent, pos, rot_y)
	var wood := mat(Color(0.6, 0.48, 0.32), 0.95)
	for x in [-0.55, 0.0, 0.55]:
		box(g, Vector3(0.1, 0.1, 1.0), Vector3(x, 0.05, 0), wood)
	box(g, Vector3(1.2, 0.025, 1.0), Vector3(0, 0.1125, 0), wood)
	return g


## A cardboard box standing on pos. tape = a strip of tape across the top.
static func cardboard_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, tape := true) -> void:
	box(parent, size, pos + Vector3(0, size.y / 2.0, 0), mat(color, 0.95))
	if tape:
		box(parent, Vector3(size.x * 0.16, 0.004, size.z + 0.004), pos + Vector3(0, size.y + 0.002, 0),
			mat(Color(0.76, 0.63, 0.42), 0.5))


## A pallet with `layers` layers of 2 x 2 cardboard boxes. The boxes leave small gaps
## between them, so they never touch.
static func box_stack(parent: Node3D, pos: Vector3, rot_y: float, layers: int,
		rng: RandomNumberGenerator, tape := true) -> Node3D:
	var g := pallet(parent, pos, rot_y)
	var y := 0.125
	for layer in layers:
		var h := rng.randf_range(0.32, 0.48)
		for x in [-0.29, 0.29]:
			for z in [-0.24, 0.24]:
				var color: Color = CARDBOARD[rng.randi() % CARDBOARD.size()]
				cardboard_box(g, Vector3(x, y, z), Vector3(0.55, h, 0.46), color, tape and layer == layers - 1)
		y += h
	return g


## A steel pallet rack: `bays` bays side by side, 4.4 m high, with beams at 1.5 m
## and 3 m. Its length runs along local X and its front faces local +Z.
static func pallet_rack(parent: Node3D, pos: Vector3, rot_y: float, bays: int,
		rng: RandomNumberGenerator) -> Node3D:
	const BAY := 2.7
	const HEIGHT := 4.4
	var levels := [1.5, 3.0]
	var g := group(parent, pos, rot_y)
	var length := bays * BAY
	var upright := mat(Color(0.12, 0.24, 0.52), 0.5, 0.4)
	var beam := mat(Color(0.85, 0.38, 0.07), 0.5, 0.3)
	for i in bays + 1:
		var x := -length / 2.0 + i * BAY
		for z in [-0.45, 0.45]:
			box(g, Vector3(0.08, HEIGHT, 0.08), Vector3(x, HEIGHT / 2.0, z), upright)
		for y in [0.8, 2.2, 3.6]:
			box(g, Vector3(0.04, 0.04, 0.82), Vector3(x, y, 0), upright)
	for i in bays:
		var cx := -length / 2.0 + (i + 0.5) * BAY
		for level: float in levels:
			for z in [-0.45, 0.45]:
				box(g, Vector3(BAY - 0.08, 0.12, 0.05), Vector3(cx, level - 0.06, z), beam)
		# What stands on each level: room = free height up to the next beam
		var floors := [0.0, 1.5, 3.0]
		for f in floors.size():
			var level: float = floors[f]
			var room: float = (floors[f + 1] - 0.12 if f + 1 < floors.size() else HEIGHT) - level - 0.05
			for side in [-1, 1]:
				_rack_load(g, Vector3(cx + side * 0.65, level, 0), room, rng)
	solid_box(g, Vector3(length + 0.08, HEIGHT, 1.0), Vector3(0, HEIGHT / 2.0, 0))
	return g


static func _rack_load(g: Node3D, pos: Vector3, room: float, rng: RandomNumberGenerator) -> void:
	match rng.randi() % 5:
		0:
			pass  # an empty spot
		1, 2:
			var layers := clampi(int((room - 0.125) / 0.5), 1, 2)
			box_stack(g, pos, 0.0, layers, rng, false)
		3:
			# A pallet wrapped in plastic film
			pallet(g, pos)
			var h := minf(room - 0.25, rng.randf_range(0.7, 1.0))
			box(g, Vector3(1.15, h, 0.95), pos + Vector3(0, 0.125 + h / 2.0, 0), mat(Color(0.78, 0.8, 0.83), 0.25))
		4:
			pallet(g, pos)
			crate(g, pos + Vector3(0, 0.125, 0), 0.8, rng.randf_range(-8.0, 8.0))


## A yellow forklift. Its forks point toward local -Z.
static func forklift(parent: Node3D, pos: Vector3, rot_y := 0.0) -> Node3D:
	var g := group(parent, pos, rot_y)
	var paint := mat(Color(0.88, 0.62, 0.08), 0.5, 0.2)
	var dark := mat(Color(0.08, 0.08, 0.09), 0.6, 0.4)
	var tire := mat(Color(0.04, 0.04, 0.04), 0.9)
	var steel := mat(Color(0.3, 0.3, 0.32), 0.4, 0.8)
	# Chassis (narrow, between the wheels), upper body and counterweight
	box(g, Vector3(0.84, 0.35, 1.6), Vector3(0, 0.425, 0.2), dark)
	box(g, Vector3(1.1, 0.35, 1.6), Vector3(0, 0.775, 0.2), paint)
	box(g, Vector3(1.1, 0.7, 0.35), Vector3(0, 0.65, 1.175), dark)
	# Seat, steering wheel
	box(g, Vector3(0.5, 0.12, 0.45), Vector3(0, 1.01, 0.45), dark)
	box(g, Vector3(0.5, 0.45, 0.1), Vector3(0, 1.3, 0.72), dark)
	limb(g, Vector3(0, 0.95, -0.3), Vector3(0, 1.33, -0.22), 0.02, dark)
	torus(g, 0.1, 0.13, Vector3(0, 1.35, -0.21), dark, Vector3(-60, 0, 0))
	# Overhead guard: four posts and a roof frame
	for x in [-0.5, 0.5]:
		for z in [-0.45, 0.85]:
			limb(g, Vector3(x, 0.95, z), Vector3(x, 2.15, z), 0.03, dark)
		box(g, Vector3(0.04, 0.04, 1.3), Vector3(x, 2.168, 0.2), dark)  # 2 mm lower than the cross bars
	for z in [-0.45, 0.2, 0.85]:
		box(g, Vector3(1.06, 0.05, 0.05), Vector3(0, 2.175, z), dark)
	sphere(g, 0.07, Vector3(0, 2.27, 0.85), mat(Color(0.8, 0.35, 0.05), 0.4))  # beacon (switched off)
	# Mast, carriage and forks
	for x in [-0.3, 0.3]:
		box(g, Vector3(0.08, 2.2, 0.1), Vector3(x, 1.2, -0.68), steel)
	box(g, Vector3(0.52, 0.08, 0.1), Vector3(0, 2.26, -0.68), steel)
	box(g, Vector3(0.7, 0.45, 0.04), Vector3(0, 0.35, -0.76), dark)
	for x in [-0.22, 0.22]:
		box(g, Vector3(0.12, 0.05, 1.0), Vector3(x, 0.06, -1.28), steel)
		box(g, Vector3(0.12, 0.415, 0.05), Vector3(x, 0.2925, -0.805), steel)
	# Wheels: big at the front, small at the back
	for x in [-0.53, 0.53]:
		cylinder(g, 0.25, 0.25, 0.2, Vector3(x, 0.25, -0.35), tire, Vector3(0, 0, 90), 20)
		cylinder(g, 0.12, 0.12, 0.22, Vector3(x, 0.25, -0.35), steel, Vector3(0, 0, 90), 8)
		cylinder(g, 0.2, 0.2, 0.2, Vector3(x, 0.2, 0.75), tire, Vector3(0, 0, 90), 20)
	solid_box(g, Vector3(1.1, 2.2, 3.15), Vector3(0, 1.1, -0.2))
	return g


## An oil drum. rot: to lay it down (then pos.y must be its radius, 0.3).
static func barrel(parent: Node3D, pos: Vector3, color: Color, rot := Vector3.ZERO) -> Node3D:
	var g := group(parent, pos)
	g.rotation_degrees = rot
	var paint := mat(color, 0.5, 0.4)
	cylinder(g, 0.3, 0.3, 0.9, Vector3(0, 0.45, 0), paint, Vector3.ZERO, 20)
	for y in [0.3, 0.6]:
		torus(g, 0.29, 0.32, Vector3(0, y, 0), mat(color.darkened(0.3), 0.5, 0.5))
	cylinder(g, 0.04, 0.04, 0.02, Vector3(0.15, 0.91, 0), mat(color.darkened(0.4), 0.5, 0.5), Vector3.ZERO, 8)
	return g


## A rusty drum with a fire in it. Returns {"node", "light", "flames"} to animate them.
static func burn_barrel(parent: Node3D, pos: Vector3) -> Dictionary:
	var g := group(parent, pos)
	var rust := mat(Color(0.33, 0.17, 0.09), 0.9, 0.3)
	cylinder(g, 0.3, 0.3, 0.9, Vector3(0, 0.45, 0), rust, Vector3.ZERO, 20)
	torus(g, 0.28, 0.32, Vector3(0, 0.9, 0), mat(Color(0.2, 0.1, 0.06), 0.9, 0.3))
	cylinder(g, 0.27, 0.27, 0.01, Vector3(0, 0.905, 0), mat(Color(0.06, 0.05, 0.05), 1.0), Vector3.ZERO, 20)
	# Glowing holes punched in the side
	for i in 5:
		var a := TAU * i / 5.0 + 0.4
		sphere(g, 0.035, Vector3(cos(a) * 0.3, 0.25 + (i % 2) * 0.12, sin(a) * 0.3),
			glow(Color(1.0, 0.45, 0.08), 3.0), Vector3(1, 1, 1))
	var flames: Array[MeshInstance3D] = []
	var colors := [Color(1, 0.45, 0.05), Color(1, 0.75, 0.2), Color(1, 0.3, 0.02)]
	for i in 5:
		var a := TAU * i / 5.0
		var r := 0.12 if i % 2 == 0 else 0.09
		var f := cone(g, r, 0.5, Vector3(cos(a) * 0.1, 1.15, sin(a) * 0.1), glow(colors[i % 3], 4.0))
		# They flicker (so they stay apart from the merged meshes), and they cast no
		# shadow: in the fire's own light, they would make it redraw its shadows
		# on every frame
		Optimize.keep(no_shadow(f))
		flames.append(f)
	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.5, 0.18)
	light.light_energy = 1.8
	light.omni_range = 7.0
	light.shadow_enabled = true
	light.position = Vector3(0, 1.6, 0)
	g.add_child(light)
	# Embers that drift up
	var embers := CPUParticles3D.new()
	embers.amount = 18
	embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	embers.lifetime = 1.8
	embers.position = Vector3(0, 1.0, 0)
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = 0.15
	embers.direction = Vector3.UP
	embers.spread = 20.0
	embers.initial_velocity_min = 0.6
	embers.initial_velocity_max = 1.3
	embers.gravity = Vector3(0, 0.2, 0)
	var spark := SphereMesh.new()
	spark.radius = 0.012
	spark.height = 0.024
	spark.radial_segments = 4
	spark.rings = 2
	spark.material = glow(Color(1, 0.55, 0.1), 5.0)
	embers.mesh = spark
	g.add_child(embers)
	solid_cylinder(g, 0.32, 1.0, Vector3(0, 0.5, 0))
	return {"node": g, "light": light, "flames": flames}


## An industrial lamp hanging from the ceiling, lighting straight down.
## Returns {"node", "light" (null if the lamp is dead), "bulb"} to make it flicker.
static func industrial_lamp(parent: Node3D, pos: Vector3, ceiling: float, on := true,
		shadows := false) -> Dictionary:
	var g := group(parent, pos)
	var cord := ceiling - pos.y
	cylinder(g, 0.012, 0.012, cord, Vector3(0, cord / 2.0, 0), mat(Color(0.05, 0.05, 0.05)), Vector3.ZERO, 6)
	cylinder(g, 0.06, 0.06, 0.12, Vector3(0, 0.08, 0), mat(Color(0.1, 0.1, 0.1), 0.5, 0.6), Vector3.ZERO, 10)
	# The shade is open underneath (no bottom cap) so the bulb shows
	if not _meshes.has("lamp_shade"):
		var m := CylinderMesh.new()
		m.top_radius = 0.07
		m.bottom_radius = 0.45
		m.height = 0.3
		m.radial_segments = 20
		m.rings = 1
		m.cap_bottom = false
		_meshes["lamp_shade"] = m
	_instance(g, _meshes["lamp_shade"], Vector3(0, -0.13, 0), two_sided(Color(0.16, 0.24, 0.2), 0.5, 0.5))
	var bulb: StandardMaterial3D
	var light: SpotLight3D = null
	if on:
		bulb = glow(Color(1.0, 0.86, 0.62), 5.0, true)
		light = SpotLight3D.new()
		light.light_color = Color(1.0, 0.86, 0.66)
		light.light_energy = 4.0
		light.spot_range = 9.5
		light.spot_angle = 50.0
		light.shadow_enabled = shadows
		light.position = Vector3(0, -0.32, 0)  # below the bulb, or the bulb would cast a shadow
		light.rotation_degrees.x = -90.0  # pointing down
		g.add_child(light)
	else:
		bulb = mat(Color(0.25, 0.24, 0.22), 0.3)
	sphere(g, 0.09, Vector3(0, -0.2, 0), bulb)
	return {"node": g, "light": light, "bulb": bulb}


## A Christmas tree that died a long time ago: dry, sagging, almost bare.
## Its last two lights still glow, barely.
static func dead_tree(parent: Node3D, pos: Vector3, height := 2.6) -> Node3D:
	var g := group(parent, pos)
	cylinder(g, 0.08, 0.11, 0.5, Vector3(0, 0.25, 0), mat(WOOD_DARK))
	cylinder(g, 0.28, 0.22, 0.35, Vector3(0, 0.175, 0), mat(Color(0.3, 0.3, 0.32), 0.6, 0.6))  # bucket
	var dry := mat(Color(0.3, 0.26, 0.15), 1.0)
	for i in 4:
		var r := (1.0 - i * 0.2) * height / 2.6
		var h := height * 0.36
		var y := 0.4 + i * height * 0.19 + h / 2
		var tier := cone(g, r, h, Vector3(0, y, 0), dry)
		tier.rotation_degrees = Vector3([4.0, -6.0, 7.0, -9.0][i], 0, [-5.0, 3.0, -4.0, 10.0][i])
		# A few dull baubles... and two lights that still work
		for j in 3:
			var a := TAU * j / 3.0 + i * 1.3
			var p := Vector3(cos(a) * r * 0.7, y - h * 0.25, sin(a) * r * 0.7)
			var lit := (i == 1 and j == 0) or (i == 2 and j == 2)
			sphere(g, 0.05, p, glow(Color(0.9, 0.15, 0.1), 0.8) if lit else mat(Color(0.35, 0.32, 0.3), 0.4, 0.5))
	# The star has fallen over to one side
	var star := group(g, Vector3(0.12, 0.4 + height * 0.94, 0))
	star.rotation_degrees.z = -55.0
	var dull_gold := mat(Color(0.5, 0.4, 0.2), 0.6, 0.6)
	box(star, Vector3(0.24, 0.05, 0.03), Vector3.ZERO, dull_gold)
	box(star, Vector3(0.05, 0.24, 0.03), Vector3.ZERO, dull_gold)
	# Fallen needles all around (above the floor paint)
	cylinder(g, 1.15, 1.15, 0.003, Vector3(0, 0.0035, 0), mat(Color(0.28, 0.22, 0.12), 1.0), Vector3.ZERO, 24)
	# Old dusty presents that nobody opened
	gift(g, Vector3(0.55, 0, 0.3), Vector3(0.35, 0.25, 0.3), Color(0.42, 0.2, 0.2), Color(0.5, 0.45, 0.35), 15)
	gift(g, Vector3(-0.45, 0, 0.45), Vector3(0.3, 0.2, 0.3), Color(0.22, 0.32, 0.25), Color(0.5, 0.45, 0.35), -20)
	gift(g, Vector3(0.1, 0, -0.6), Vector3(0.4, 0.3, 0.35), Color(0.25, 0.28, 0.4), Color(0.5, 0.45, 0.35), 40)
	solid_cylinder(g, 0.6, 2.0, Vector3(0, 1.0, 0))
	return g


## A chain hanging from top, ending in a ring. Returns the pivot (to make it sway).
## The links interlock: each one goes through the hole of the next one.
static func chain(parent: Node3D, top: Vector3, length: float) -> Node3D:
	var pivot := Optimize.moving(group(parent, top))  # it sways
	var steel := mat(Color(0.32, 0.31, 0.3), 0.5, 0.8)
	var n := int(length / 0.068)
	for i in n:
		torus(pivot, 0.036, 0.068, Vector3(0, -0.052 - i * 0.068, 0), steel, Vector3(0, 90 * (i % 2), 90))
	# The ring at the end goes through the last link too (without touching it)
	torus(pivot, 0.07, 0.1, Vector3(0, -0.071 - n * 0.068, 0), steel, Vector3(0, 90 * (n % 2), 90))
	return pivot


## A metal locker (0.6 m wide, its front toward local +Z). ajar: its door is open a little.
static func locker(parent: Node3D, pos: Vector3, rot_y: float, number: String, ajar := false) -> Node3D:
	var g := group(parent, pos, rot_y)
	var paint := mat(Color(0.3, 0.36, 0.38), 0.5, 0.5)
	box(g, Vector3(0.6, 1.9, 0.02), Vector3(0, 0.95, -0.24), paint)  # back
	for x in [-0.29, 0.29]:
		box(g, Vector3(0.02, 1.9, 0.48), Vector3(x, 0.95, 0.01), paint)
	box(g, Vector3(0.56, 0.02, 0.48), Vector3(0, 1.89, 0.01), paint)  # top
	box(g, Vector3(0.56, 0.12, 0.48), Vector3(0, 0.06, 0.01), paint)  # bottom
	box(g, Vector3(0.56, 0.02, 0.46), Vector3(0, 1.55, 0.0), paint)  # shelf
	# The door turns around its hinge (front left corner)
	var hinge := group(g, Vector3(-0.3, 0, 0.25), -35.0 if ajar else 0.0)
	box(hinge, Vector3(0.6, 1.88, 0.02), Vector3(0.3, 0.95, 0.01), paint)
	var slot := mat(Color(0.08, 0.08, 0.09), 0.8)
	for i in 3:
		box(hinge, Vector3(0.3, 0.02, 0.004), Vector3(0.3, 1.7 - i * 0.05, 0.022), slot)
	box(hinge, Vector3(0.03, 0.12, 0.02), Vector3(0.52, 1.0, 0.03), mat(Color(0.6, 0.6, 0.62), 0.3, 0.8))
	text(hinge, number, 32, Color(0.9, 0.9, 0.85), Vector3(0.3, 1.45, 0.021), 0.003, true)
	if ajar:
		# Someone's green coat is still on its hanger, and their hat is on the shelf
		limb(g, Vector3(0, 1.425, 0), Vector3(0, 1.54, 0), 0.006, mat(Color(0.5, 0.5, 0.5), 0.4, 0.8))
		cone(g, 0.17, 0.75, Vector3(0, 1.05, 0), mat(Color(0.1, 0.4, 0.18), 0.9))
		cone(g, 0.1, 0.25, Vector3(0.1, 1.685, 0), mat(Color(0.1, 0.4, 0.18), 0.9))
		sphere(g, 0.04, Vector3(0.1, 1.81, 0), mat(Color.WHITE, 1.0))
	solid_box(g, Vector3(0.6, 1.9, 0.5), Vector3(0, 0.95, 0))
	return g


## The order terminal: an old computer on a steel stand, its screen toward local +Z.
## Returns {"node", "screen" (Label3D), "glass" (material)} to animate the screen.
static func terminal(parent: Node3D, pos: Vector3, rot_y := 0.0) -> Dictionary:
	var g := group(parent, pos, rot_y)
	var steel := mat(STEEL, 0.5, 0.6)
	var beige := mat(Color(0.62, 0.6, 0.52), 0.7)
	box(g, Vector3(0.9, 0.05, 0.6), Vector3(0, 0.025, 0), steel)  # foot
	box(g, Vector3(0.3, 0.9, 0.3), Vector3(0, 0.5, 0), steel)  # column
	box(g, Vector3(0.9, 0.06, 0.7), Vector3(0, 0.98, 0.05), steel)  # desk (top at 1.01)
	box(g, Vector3(0.55, 0.03, 0.18), Vector3(0, 1.035, 0.24), beige, Vector3(6, 0, 0))  # keyboard
	# The monitor: a big old CRT
	box(g, Vector3(0.6, 0.48, 0.45), Vector3(0, 1.25, -0.1), beige)
	box(g, Vector3(0.45, 0.36, 0.2), Vector3(0, 1.25, -0.42), beige)
	var glass_mat := glow(Color(0.05, 0.25, 0.08), 0.6, true)
	box(g, Vector3(0.46, 0.34, 0.01), Vector3(0, 1.27, 0.13), glass_mat)
	var screen := text(g, "", 22, Color(0.4, 1.0, 0.5), Vector3(0, 1.27, 0.137), 0.0014)
	screen.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	screen.width = 300.0
	screen.autowrap_mode = TextServer.AUTOWRAP_OFF
	# A small yellow plate on top
	limb(g, Vector3(0, 1.49, -0.1), Vector3(0, 1.56, -0.1), 0.015, steel)
	box(g, Vector3(0.62, 0.14, 0.02), Vector3(0, 1.63, -0.1), mat(SAFETY_YELLOW, 0.6))
	text(g, "ORDER TERMINAL", 32, Color(0.08, 0.06, 0.04), Vector3(0, 1.63, -0.089), 0.0022, true)
	# The cable down to the floor
	limb(g, Vector3(0, 1.1, -0.52), Vector3(0, 0.05, -0.6), 0.015, mat(Color(0.05, 0.05, 0.05)))
	var light := OmniLight3D.new()
	light.light_color = Color(0.4, 1.0, 0.5)
	light.light_energy = 0.6
	light.omni_range = 2.4
	light.position = Vector3(0, 1.3, 0.45)
	g.add_child(light)
	solid_box(g, Vector3(0.9, 1.5, 0.95), Vector3(0, 0.75, -0.075))
	return {"node": g, "screen": screen, "glass": glass_mat}


## An open steel bin for scrapped cubes, with a few broken ones already inside.
static func scrap_bin(parent: Node3D, pos: Vector3, rot_y := 0.0) -> Node3D:
	var g := group(parent, pos, rot_y)
	var steel := mat(Color(0.28, 0.3, 0.3), 0.6, 0.6)
	for z in [-0.475, 0.475]:
		box(g, Vector3(1.0, 0.85, 0.05), Vector3(0, 0.425, z), steel)
	for x in [-0.475, 0.475]:
		box(g, Vector3(0.05, 0.85, 0.9), Vector3(x, 0.425, 0), steel)
	box(g, Vector3(0.9, 0.05, 0.9), Vector3(0, 0.025, 0), steel)
	box(g, Vector3(0.7, 0.16, 0.005), Vector3(0, 0.6, 0.5025), mat(SAFETY_YELLOW, 0.6))
	text(g, "SCRAP", 48, Color(0.08, 0.06, 0.04), Vector3(0, 0.6, 0.5055), 0.0028, true)
	# Broken cubes: dark blocks with a few faded stickers, never touching each other
	var colors := [Color(0.5, 0.1, 0.1), Color(0.6, 0.55, 0.1), Color(0.1, 0.25, 0.5), Color(0.6, 0.6, 0.6)]
	var spots := [Vector3(-0.2, 0.05, -0.2), Vector3(0.2, 0.05, -0.2), Vector3(-0.2, 0.05, 0.2),
		Vector3(0.2, 0.05, 0.2), Vector3(0.0, 0.31, 0.0)]
	var dark := mat(Color(0.05, 0.05, 0.06), 0.6)
	for i in spots.size():
		var piece := group(g, spots[i], i * 17.0)
		box(piece, Vector3(0.25, 0.25, 0.25), Vector3(0, 0.125, 0), dark)
		box(piece, Vector3(0.2, 0.01, 0.2), Vector3(0, 0.255, 0), mat(colors[i % colors.size()], 0.6))
	solid_box(g, Vector3(1.0, 0.85, 1.0), Vector3(0, 0.425, 0))
	return g


# --- The elves' side -------------------------------------------------------------

## A long workbench (along local X): a worn wooden top on steel legs, a shelf below,
## a vise, a hammer, loose cubies and a cube being repaired. Elf-sized: its top is at
## 0.72 m.
static func workbench(parent: Node3D, pos: Vector3, rot_y := 0.0, seed_value := 0) -> Node3D:
	var g := group(parent, pos, rot_y)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var steel := mat(STEEL, 0.5, 0.6)
	var dark := mat(Color(0.1, 0.11, 0.12), 0.5, 0.6)
	box(g, Vector3(2.4, 0.06, 0.9), Vector3(0, 0.69, 0), mat(Color(0.4, 0.29, 0.19), 0.85))
	for x in [-1.1, 1.1]:
		for z in [-0.37, 0.37]:
			box(g, Vector3(0.07, 0.66, 0.07), Vector3(x, 0.33, z), steel)
	box(g, Vector3(2.2, 0.03, 0.74), Vector3(0, 0.2, 0), mat(Color(0.3, 0.22, 0.15), 0.9))
	# A vise at one end (its jaw a little apart from its body)
	box(g, Vector3(0.18, 0.12, 0.22), Vector3(-0.95, 0.78, 0), dark)
	box(g, Vector3(0.04, 0.1, 0.2), Vector3(-0.83, 0.77, 0), dark)
	limb(g, Vector3(-0.95, 0.8, -0.2), Vector3(-0.95, 0.8, 0.2), 0.01, steel)
	# A hammer, lying on the bench
	var hammer := group(g, Vector3(rng.randf_range(0.0, 0.4), 0.72, rng.randf_range(0.05, 0.3)), rng.randf_range(-40.0, 40.0))
	cylinder(hammer, 0.015, 0.015, 0.3, Vector3(0, 0.015, 0), mat(WOOD, 0.8), Vector3(0, 0, 90), 6)
	box(hammer, Vector3(0.05, 0.05, 0.12), Vector3(0.16, 0.025, 0), dark)
	# Loose cubies, never touching each other
	var colors := [Color.RED, Color.WHITE, Color(0.1, 0.3, 0.9), Color.ORANGE, Color(0.1, 0.7, 0.2), Color.YELLOW]
	for i in 5:
		var x := -0.6 + i * 0.22 + rng.randf_range(-0.04, 0.04)
		var cubie := group(g, Vector3(x, 0.72, rng.randf_range(-0.3, -0.1)), rng.randf_range(0.0, 90.0))
		box(cubie, Vector3.ONE * 0.05, Vector3(0, 0.025, 0), mat(Color(0.04, 0.04, 0.04), 0.6))
		box(cubie, Vector3(0.04, 0.004, 0.04), Vector3(0, 0.052, 0), mat(colors[rng.randi() % colors.size()], 0.5))
	# A cube being repaired: a few stickers are still missing
	var cube := group(g, Vector3(0.75, 0.72, -0.05), rng.randf_range(-30.0, 30.0))
	box(cube, Vector3.ONE * 0.15, Vector3(0, 0.075, 0), mat(Color(0.04, 0.04, 0.04), 0.6))
	for i in 9:
		if rng.randf() < 0.35:
			continue
		box(cube, Vector3(0.04, 0.004, 0.04), Vector3((i % 3 - 1) * 0.048, 0.152, (floori(i / 3.0) - 1) * 0.048),
			mat(colors[rng.randi() % colors.size()], 0.5))
	solid_box(g, Vector3(2.4, 0.72, 0.9), Vector3(0, 0.36, 0))
	return g


## A three-tier steel bunk bed (along local X), with stained mattresses, thin blankets
## and flat pillows. Some are taken: a shape lies under the blanket, a hat on the pillow.
static func bunk_bed(parent: Node3D, pos: Vector3, rot_y := 0.0, blanket := Color(0.2, 0.28, 0.2),
		sleepers: Array = []) -> Node3D:
	var g := group(parent, pos, rot_y)
	var steel := mat(Color(0.25, 0.27, 0.28), 0.5, 0.6)
	var mattress := mat(Color(0.52, 0.5, 0.44), 0.95)
	var cloth := mat(blanket, 0.95)
	var pillow := mat(Color(0.66, 0.64, 0.58), 0.95)
	for x in [-0.97, 0.97]:
		for z in [-0.42, 0.42]:
			box(g, Vector3(0.06, 2.1, 0.06), Vector3(x, 1.05, z), steel)
	var tiers := [0.35, 1.05, 1.75]
	for t in tiers.size():
		var y: float = tiers[t]
		for z in [-0.42, 0.42]:
			box(g, Vector3(1.88, 0.06, 0.04), Vector3(0, y - 0.03, z), steel)  # between the posts
		box(g, Vector3(1.88, 0.12, 0.8), Vector3(0, y + 0.06, 0), mattress)
		box(g, Vector3(1.1, 0.025, 0.84), Vector3(0.35, y + 0.1325, 0), cloth)
		box(g, Vector3(0.35, 0.08, 0.5), Vector3(-0.7, y + 0.16, 0), pillow)
		if t in sleepers:
			# Someone sleeps here (or something), under the blanket, face to the wall
			sphere(g, 0.5, Vector3(0.2, y + 0.2, 0), cloth, Vector3(1.4, 0.22, 0.5))
			cylinder(g, 0.0, 0.1, 0.26, Vector3(-0.62, y + 0.3, -0.05), mat(Color(0.1, 0.42, 0.18), 0.9),
				Vector3(0, 0, 70), 10)
	solid_box(g, Vector3(2.0, 2.1, 0.9), Vector3(0, 1.05, 0))
	return g


## An elf, standing with its feet at `pos` and facing local +Z. About 1.2 m tall, pale
## from never seeing the sun. Returns its moving parts: {"node", "body", "head",
## "arm_l", "arm_r", "leg_l", "leg_r", "present" (held in front of it, hidden),
## "eyes" (their own material, to make them glow)}.
static func elf(parent: Node3D, pos: Vector3, tunic: Color, hat: Color, present: Color) -> Dictionary:
	var g := group(parent, pos)
	var skin := mat(Color(0.8, 0.74, 0.68), 0.7)
	var cloth := mat(tunic, 0.9)
	var tights := mat(Color(0.12, 0.1, 0.09), 0.9)
	var shoe := mat(Color(0.24, 0.13, 0.07), 0.6)
	var white := mat(Color(0.86, 0.86, 0.82), 1.0)
	# Legs, from the hips; pointy shoes curling up at the tip
	var legs: Array[Node3D] = []
	for side in [-1, 1]:
		var hip := group(g, Vector3(side * 0.08, 0.5, 0))
		cylinder(hip, 0.045, 0.04, 0.44, Vector3(0, -0.24, 0), tights, Vector3.ZERO, 8)
		box(hip, Vector3(0.09, 0.06, 0.16), Vector3(0, -0.47, 0.03), shoe)
		no_shadow(cylinder(hip, 0.0, 0.032, 0.12, Vector3(0, -0.45, 0.16), shoe, Vector3(70, 0, 0), 6))
		legs.append(hip)
	# The body bobs as it walks: tunic, belt, buckle, fur collar, arms and head
	var body := group(g, Vector3.ZERO)
	cylinder(body, 0.13, 0.2, 0.42, Vector3(0, 0.7, 0), cloth, Vector3.ZERO, 12)
	cylinder(body, 0.186, 0.186, 0.05, Vector3(0, 0.62, 0), mat(Color(0.1, 0.07, 0.05), 0.6), Vector3.ZERO, 12)
	no_shadow(box(body, Vector3(0.07, 0.055, 0.02), Vector3(0, 0.62, 0.19), mat(GOLD, 0.3, 0.8)))
	torus(body, 0.09, 0.15, Vector3(0, 0.91, 0), white)
	var arms: Array[Node3D] = []
	for side in [-1, 1]:
		var shoulder := group(body, Vector3(side * 0.17, 0.86, 0))
		cylinder(shoulder, 0.045, 0.055, 0.34, Vector3(0, -0.17, 0), cloth, Vector3.ZERO, 8)
		no_shadow(sphere(shoulder, 0.045, Vector3(0, -0.36, 0), skin))
		arms.append(shoulder)
	var head := group(body, Vector3(0, 0.93, 0))
	sphere(head, 0.13, Vector3(0, 0.13, 0), skin)
	for side in [-1, 1]:  # pointy ears
		no_shadow(cylinder(head, 0.0, 0.035, 0.14, Vector3(side * 0.16, 0.15, -0.01), skin, Vector3(0, 0, -side * 75), 6))
	var eyes := StandardMaterial3D.new()
	eyes.albedo_color = Color(0.02, 0.02, 0.02)
	eyes.roughness = 0.2
	eyes.emission_enabled = true
	eyes.emission = Color(1.0, 0.1, 0.05)
	eyes.emission_energy_multiplier = 0.0
	for side in [-1, 1]:
		no_shadow(sphere(head, 0.026, Vector3(side * 0.045, 0.15, 0.113), eyes))
	no_shadow(sphere(head, 0.024, Vector3(0, 0.115, 0.128), mat(Color(0.82, 0.6, 0.56), 0.7)))  # nose
	no_shadow(box(head, Vector3(0.07, 0.008, 0.01), Vector3(0, 0.075, 0.118), mat(Color(0.25, 0.08, 0.08), 0.8)))  # a thin smile
	# The hat, tilted back, with its fur brim and its pompom
	var hat_g := group(head, Vector3(0, 0.21, 0.01))
	hat_g.rotation_degrees.x = -15.0
	cylinder(hat_g, 0.0, 0.135, 0.32, Vector3(0, 0.15, 0), mat(hat, 0.9), Vector3.ZERO, 12)
	torus(hat_g, 0.11, 0.15, Vector3.ZERO, white)
	no_shadow(sphere(hat_g, 0.04, Vector3(0, 0.31, 0), white))
	# A present, held in both hands (shown only while it carries one)
	var held := group(body, Vector3(0, 0.58, 0.3))
	gift(held, Vector3.ZERO, Vector3(0.3, 0.22, 0.24), present)
	held.visible = false
	return {"node": g, "body": body, "head": head, "arm_l": arms[0], "arm_r": arms[1],
		"leg_l": legs[0], "leg_r": legs[1], "present": held, "eyes": eyes}


## The guard: never more than a dark silhouette (head and shoulders), flat against the
## lit window of its hut. Facing +Z, its middle 7 mm in front of the lit glass. Returns its
## group (to show or hide it).
static func guard_silhouette(parent: Node3D, pos: Vector3) -> Node3D:
	var g := group(parent, pos)
	var shadow := mat(Color(0.03, 0.02, 0.02), 1.0)
	sphere(g, 0.11, Vector3(0, 1.43, 0), shadow, Vector3(1.0, 1.2, 0.05))
	sphere(g, 0.22, Vector3(0, 1.2, 0), shadow, Vector3(1.0, 0.45, 0.03))
	return g
