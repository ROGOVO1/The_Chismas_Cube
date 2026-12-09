class_name Optimize
extends RefCounted
## Makes a built part of the world cheaper to draw, once it is built (Optimize.world()).
##
## The world is made of thousands of little boxes, cylinders and spheres, and each one
## costs a draw call (and another one for each shadow it casts). So:
##   - the pieces that never move are melted into a few big meshes: one per material,
##     in each square of the floor. The camera still leaves out the squares it does
##     not see, and the walls hide the rest (occlusion culling, see Props.occluder()).
##   - small details (bolts, cubies, grille bars...) get smaller squares of their own,
##     which are not drawn any more when far away: a few pixels, in the dark. (Not the
##     ones that glow: in the dark, they are seen from afar.)
##   - small texts vanish when they are too far away to be read.
##   - lights fade out when far away, and their shadows even sooner.
##
## Left as they are:
##   - nodes marked with keep(): a script changes them directly,
##   - nodes with a script of their own (an elf, the cube...), and hidden nodes,
##   - see-through or billboard materials (they must be sorted one by one).
## A node marked with moving() (it turns, slides or hides) gets the pieces under it
## merged on their own, under it: it still moves as one.

const CELL := 10.0           ## m: the side of the squares the big pieces are merged in
const DETAIL_CELL := 5.0     ## m: ...and the squares of the small details
const DETAIL := 0.3          ## m: smaller than this, a piece is a detail
const TINY := 0.12           ## m: smaller than this, a detail casts no shadow
const DETAIL_RANGE := 24.0   ## m: details further than this are not drawn
const TEXT_RANGE := 150.0    ## a text is not drawn beyond 150 times its height...
const TEXT_MIN_RANGE := 12.0 ## ...but always up to 12 m
const LIGHT_FADE := 40.0     ## m: lights fade out beyond this...
const SHADOW_FADE := 24.0    ## m: ...and their shadows beyond this

## The arrays of each mesh already used (one read for all its copies):
## "mesh id:surface" -> [vertices, normals], one vertex per corner of each triangle.
static var _arrays := {}


## Leaves this node (and everything under it) as it is: a script changes it directly.
static func keep(node: Node3D) -> Node3D:
	node.set_meta(&"optimize_keep", true)
	return node


## This node moves (it turns, slides or hides): the pieces under it are merged on
## their own, under it.
static func moving(node: Node3D) -> Node3D:
	node.set_meta(&"optimize_moving", true)
	return node


## Optimizes everything under root (call it once it is built). zone (optional): gives a
## number for a point in root's space; pieces in different zones are never merged
## together (the inside and the outside of a building: one can be hidden by its walls
## while the other is seen).
static func world(root: Node3D, zone := Callable()) -> void:
	_merge(root, true, zone)


static func _merge(unit: Node3D, squares: bool, zone: Callable) -> void:
	var groups := {}
	var merged: Array[MeshInstance3D] = []
	_gather(unit, Transform3D.IDENTITY, squares, zone, groups, merged)
	for key: String in groups:
		_build(unit, groups[key])
	for mi in merged:
		if mi.get_child_count() == 0:
			mi.free()
		else:
			mi.mesh = null  # something hangs from it: it stays, but draws nothing


## Walks down the tree, sorting the pieces to merge. xform: from the node to the unit.
static func _gather(node: Node3D, xform: Transform3D, squares: bool, zone: Callable,
		groups: Dictionary, merged: Array[MeshInstance3D]) -> void:
	for child in node.get_children():
		var n := child as Node3D
		if n == null or not n.visible or n.top_level or n.get_script() != null \
				or n.has_meta(&"optimize_keep"):
			continue
		if n.has_meta(&"optimize_moving"):
			_merge(n, false, Callable())
			continue
		var t := xform * n.transform
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if _mergeable(mi):
				_add(mi, t, squares, zone, groups)
				merged.append(mi)
		elif n is Label3D:
			_limit_text(n as Label3D)
		elif n is Light3D and not (n is DirectionalLight3D):
			_fade_light(n as Light3D)
		_gather(n, t, squares, zone, groups, merged)


static func _mergeable(mi: MeshInstance3D) -> bool:
	var mesh := mi.mesh
	if mesh == null or not (mesh is PrimitiveMesh or mesh is ArrayMesh):
		return false
	if mi.skin != null or mi.material_overlay != null or mi.transparency > 0.0 \
			or mi.visibility_range_begin > 0.0 or mi.visibility_range_end > 0.0:
		return false
	if mesh is PointMesh:
		return false  # (the other primitive meshes are made of triangles)
	for s in mesh.get_surface_count():
		if mesh is ArrayMesh:  # (only an ArrayMesh can tell what it is made of)
			var array_mesh := mesh as ArrayMesh
			if array_mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				return false
			var needed := Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL
			if (array_mesh.surface_get_format(s) & needed) != needed:
				return false
		var material := mi.get_active_material(s)
		if material is ShaderMaterial:
			return false  # it might move its vertices itself
		var base := material as BaseMaterial3D
		if base and (base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED \
				or base.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED):
			return false
	return true


## Puts a piece in its group: same material, same shadow, same square (and zone).
static func _add(mi: MeshInstance3D, t: Transform3D, squares: bool, zone: Callable,
		groups: Dictionary) -> void:
	var box := t * mi.mesh.get_aabb()
	var size := box.get_longest_axis_size()
	var c := box.get_center()
	var shadow := mi.cast_shadow
	if size < TINY:
		shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s in mi.mesh.get_surface_count():
		var material := mi.get_active_material(s)
		var detail := squares and size < DETAIL and not _glows(material)
		var where := ""
		if squares:
			var side := DETAIL_CELL if detail else CELL
			where = "%d,%d" % [floori(c.x / side), floori(c.z / side)]
			if zone.is_valid():
				where += ",%d" % int(zone.call(c))
		var key := "%d|%d|%d|%s|%s" % [material.get_instance_id() if material else 0, shadow,
			mi.layers, detail, where]
		if not groups.has(key):
			groups[key] = {"material": material, "shadow": shadow, "layers": mi.layers,
				"detail": detail, "parts": []}
		(groups[key]["parts"] as Array).append([mi.mesh, s, t])


## One big mesh for a group, under the unit.
static func _build(unit: Node3D, group: Dictionary) -> void:
	var mesh := _mesh_of(group["parts"])
	if mesh == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = group["material"]
	mi.cast_shadow = group["shadow"]
	mi.layers = group["layers"]
	if group["detail"]:
		mi.visibility_range_end = DETAIL_RANGE
		mi.visibility_range_end_margin = 2.0
	unit.add_child(mi)


## One mesh made of several pieces, for a model drawn many times at once (a MultiMesh):
## pieces = [[mesh, transform], ...], all drawn with the same material.
static func combine(pieces: Array) -> ArrayMesh:
	var parts := []
	for piece: Array in pieces:
		var mesh: Mesh = piece[0]
		for s in mesh.get_surface_count():
			parts.append([mesh, s, piece[1]])
	return _mesh_of(parts, false)


## parts = [[mesh, surface, transform], ...] -> one mesh with all their triangles.
## remember: keep the arrays of these meshes for next time (meshes used again and again).
static func _mesh_of(parts: Array, remember := true) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	for part: Array in parts:
		var t: Transform3D = part[2]
		var flat := _flat(part[0], part[1], remember)
		var v: PackedVector3Array = flat[0]
		var n: PackedVector3Array = flat[1]
		v = t * v
		n = _turn_normals(n, t.basis)
		if t.basis.determinant() < 0.0:
			var turned := _turn_around(v, n)
			v = turned[0]
			n = turned[1]
		vertices.append_array(v)
		normals.append_array(n)
	if vertices.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Does this material glow (a bulb, a screen, a LED)?
static func _glows(material: Material) -> bool:
	var base := material as BaseMaterial3D
	return base != null and (base.emission_enabled \
		or base.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED)


## The triangles of a mesh surface, one vertex per corner (so they can be copied
## without renumbering anything), made only once per mesh.
static func _flat(mesh: Mesh, surface: int, remember := true) -> Array:
	var key := "%d:%d" % [mesh.get_instance_id(), surface]
	if _arrays.has(key):
		return _arrays[key]
	# Boxes, cylinders, spheres and rings are made again from their sizes: reading a
	# mesh back from the graphics card makes it stop and wait, every time.
	var made := _shape(mesh)
	if not made.is_empty():
		if remember:
			_arrays[key] = made
		return made
	var arrays := mesh.surface_get_arrays(surface)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	if arrays[Mesh.ARRAY_INDEX] != null:
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if not index.is_empty():
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			v.resize(index.size())
			n.resize(index.size())
			for i in index.size():
				v[i] = vertices[index[i]]
				n[i] = normals[index[i]]
			vertices = v
			normals = n
	var entry := [vertices, normals]
	if remember:
		_arrays[key] = entry
	return entry


## The triangles of a box, cylinder (or cone), sphere or ring, made like Godot makes them
## (same corners, same normals; front faces clockwise). [] for any other mesh.
static func _shape(mesh: Mesh) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var tris := []  # [a, b, c, normal at a, at b, at c]
	if mesh.get_class() == "BoxMesh":
		var box := mesh as BoxMesh
		if box.subdivide_width != 0 or box.subdivide_height != 0 or box.subdivide_depth != 0:
			return []
		var h := box.size / 2.0
		for axis in 3:
			for side: float in [-1.0, 1.0]:
				var normal := Vector3.ZERO
				normal[axis] = side
				var a := Vector3.ZERO
				var b := Vector3.ZERO
				a[(axis + 1) % 3] = h[(axis + 1) % 3] * side  # (a x b points out of the face)
				b[(axis + 2) % 3] = h[(axis + 2) % 3]
				var c := normal * h[axis]
				for p: Vector3 in [c - a - b, c + a + b, c + a - b, c - a - b, c - a + b, c + a + b]:
					v.push_back(p)
					n.push_back(normal)
	elif mesh.get_class() == "CylinderMesh":
		var cyl := mesh as CylinderMesh
		if cyl.height <= 0.0 or cyl.radial_segments < 3:
			return []
		var rt := cyl.top_radius
		var rb := cyl.bottom_radius
		var top := Vector3(0, cyl.height / 2.0, 0)
		var slope := (rb - rt) / cyl.height
		var segments := cyl.radial_segments
		for i in segments:
			var d0 := Vector3(sin(TAU * i / segments), 0, cos(TAU * i / segments))
			var d1 := Vector3(sin(TAU * (i + 1) / segments), 0, cos(TAU * (i + 1) / segments))
			var n0 := Vector3(d0.x, slope, d0.z).normalized()
			var n1 := Vector3(d1.x, slope, d1.z).normalized()
			var a := d0 * rt + top
			var b := d1 * rt + top
			var c := d0 * rb - top
			var d := d1 * rb - top
			if rt > 0.0:
				tris.append([a, b, c, n0, n1, n0])
				if cyl.cap_top:
					tris.append([top, b, a, Vector3.UP, Vector3.UP, Vector3.UP])
			if rb > 0.0:
				tris.append([b, d, c, n1, n1, n0])
				if cyl.cap_bottom:
					tris.append([-top, c, d, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN])
	elif mesh.get_class() == "SphereMesh":
		var sph := mesh as SphereMesh
		if sph.is_hemisphere or sph.height <= 0.0 or sph.radial_segments < 3:
			return []
		var r := sph.radius
		var scale := sph.height / 2.0
		var segments := sph.radial_segments
		var bands := sph.rings + 1
		var grid := []  # (bands + 1) rows of (segments + 1) [point, normal]
		for j in bands + 1:
			var w := sin(PI * j / bands)
			var y := scale * cos(PI * j / bands)
			var row := []
			for i in segments + 1:
				var x := sin(TAU * i / segments)
				var z := cos(TAU * i / segments)
				row.append([Vector3(x * r * w, y, z * r * w),
					Vector3(x * w * scale, r * (y / scale), z * w * scale).normalized()])
			grid.append(row)
		for j in bands:
			for i in segments:
				var a: Array = grid[j][i]
				var b: Array = grid[j][i + 1]
				var c: Array = grid[j + 1][i]
				var d: Array = grid[j + 1][i + 1]
				if j > 0:  # (the first band's other triangles are flat: at the pole)
					tris.append([a[0], b[0], c[0], a[1], b[1], c[1]])
				if j < bands - 1:
					tris.append([b[0], d[0], c[0], b[1], d[1], c[1]])
	elif mesh.get_class() == "TorusMesh":
		var tor := mesh as TorusMesh
		if tor.rings < 3 or tor.ring_segments < 3:
			return []
		var low := minf(tor.inner_radius, tor.outer_radius)
		var r := (maxf(tor.inner_radius, tor.outer_radius) - low) / 2.0
		var grid := []  # (rings + 1) rows of (ring_segments + 1) [point, normal]
		for i in tor.rings + 1:
			var ai := TAU * i / tor.rings
			var ni := Vector2(-sin(ai), -cos(ai))
			var row := []
			for j in tor.ring_segments + 1:
				var aj := TAU * j / tor.ring_segments
				var nj := Vector2(-cos(aj), sin(aj))
				var k := nj * r + Vector2(low + r, 0)
				row.append([Vector3(ni.x * k.x, k.y, ni.y * k.x), Vector3(ni.x * nj.x, nj.y, ni.y * nj.x)])
			grid.append(row)
		for i in tor.rings:
			for j in tor.ring_segments:
				var a: Array = grid[i][j]
				var b: Array = grid[i + 1][j]
				var c: Array = grid[i][j + 1]
				var d: Array = grid[i + 1][j + 1]
				tris.append([a[0], b[0], c[0], a[1], b[1], c[1]])
				tris.append([b[0], d[0], c[0], b[1], d[1], c[1]])
	else:
		return []
	for t: Array in tris:
		v.push_back(t[0])
		v.push_back(t[1])
		v.push_back(t[2])
		n.push_back(t[3])
		n.push_back(t[4])
		n.push_back(t[5])
	return [v, n]


## The normals of a piece, turned like the piece. A piece that is stretched (or
## mirrored) needs more care: its normals must be bent the other way, then
## straightened.
static func _turn_normals(normals: PackedVector3Array, b: Basis) -> PackedVector3Array:
	if _rigid(b):
		return Transform3D(b, Vector3.ZERO) * normals
	var bend := b.inverse().transposed()
	var out := PackedVector3Array()
	out.resize(normals.size())
	for i in normals.size():
		out[i] = (bend * normals[i]).normalized()
	return out


## A mirrored piece: each of its triangles is turned around (or its back would face out).
static func _turn_around(v: PackedVector3Array, n: PackedVector3Array) -> Array:
	var v2 := v.duplicate()
	var n2 := n.duplicate()
	for i in range(0, v.size() - 2, 3):
		v2[i + 1] = v[i + 2]
		v2[i + 2] = v[i + 1]
		n2[i + 1] = n[i + 2]
		n2[i + 2] = n[i + 1]
	return [v2, n2]


## Just turned (no stretch, no mirror)?
static func _rigid(b: Basis) -> bool:
	return absf(b.x.length() - 1.0) < 0.001 and absf(b.y.length() - 1.0) < 0.001 \
		and absf(b.z.length() - 1.0) < 0.001 and absf(b.x.dot(b.y)) < 0.001 \
		and absf(b.x.dot(b.z)) < 0.001 and absf(b.y.dot(b.z)) < 0.001 and b.determinant() > 0.0


## A text vanishes when it is too far away to be read.
static func _limit_text(label: Label3D) -> void:
	if label.visibility_range_end > 0.0:
		return
	var height := label.font_size * label.pixel_size * label.scale.y
	var reach := maxf(height * TEXT_RANGE, TEXT_MIN_RANGE)
	if reach < 40.0:  # big signs can always be seen
		label.visibility_range_end = reach
		label.visibility_range_end_margin = 1.0


## A light fades out when far away, its shadow even sooner.
static func _fade_light(light: Light3D) -> void:
	if light.distance_fade_enabled:
		return
	light.distance_fade_enabled = true
	light.distance_fade_begin = LIGHT_FADE
	light.distance_fade_length = 8.0
	light.distance_fade_shadow = SHADOW_FADE
