class_name RubikCube
extends Node3D
## An N x N x N Rubik's cube, built entirely in code.
##
## Coordinates: each small cube ("cubie") sits at a position centred on the origin.
## A slice (layer) is identified by the coordinate times 2, rounded: that is always
## an integer, even for even-sized cubes (positions at +/-0.5, +/-1.5...).

signal solved
signal move_finished

const STICKER_COLORS := [
	Color(0.85, 0.1, 0.1),   # +X red
	Color(1.0, 0.5, 0.05),   # -X orange
	Color(0.95, 0.95, 0.95), # +Y white
	Color(1.0, 0.85, 0.1),   # -Y yellow
	Color(0.1, 0.65, 0.2),   # +Z green
	Color(0.1, 0.3, 0.85),   # -Z blue
]
const FACE_NORMALS := [
	Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD,
]
const BLOOD := Color(0.35, 0.0, 0.02)

@export var turn_duration := 0.18

var size := 3
var cubies: Array[Node3D] = []
var busy := false
## Moves played: [axis (0,1,2), slice (coord x2), direction (+1/-1)]
var history: Array = []
var scramble_length := 0
var is_scrambled := false

## Moves waiting: [axis, slice, direction, recorded?, duration]
var _queue: Array = []
var _tween: Tween
var _sticker_materials: Array[StandardMaterial3D] = []
var _body_material: StandardMaterial3D


func build(n: int) -> void:
	# A move may be turning: stop it, or it would finish on cubies that are
	# already deleted.
	if _tween:
		_tween.kill()
		_tween = null
	for child in get_children():  # the cubies, and the pivot of a move in progress
		child.queue_free()
	cubies.clear()
	history.clear()
	_queue.clear()
	busy = false
	is_scrambled = false
	scramble_length = 0
	size = n
	_make_materials()

	var half := (n - 1) / 2.0
	for x in n:
		for y in n:
			for z in n:
				# The cubies hidden inside are not created.
				if x > 0 and x < n - 1 and y > 0 and y < n - 1 and z > 0 and z < n - 1:
					continue
				var pos := Vector3(x, y, z) - Vector3.ONE * half
				cubies.append(_make_cubie(pos, half))


func _make_materials() -> void:
	_sticker_materials.clear()
	for col in STICKER_COLORS:
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 0.35
		_sticker_materials.append(m)
	_body_material = StandardMaterial3D.new()
	_body_material.albedo_color = Color(0.04, 0.04, 0.05)
	_body_material.roughness = 0.6


func _make_cubie(pos: Vector3, half: float) -> Node3D:
	var cubie := Node3D.new()
	cubie.position = pos
	add_child(cubie)

	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 0.97
	body.mesh = box
	body.material_override = _body_material
	cubie.add_child(body)

	# A collision, to click on the cube.
	var static_body := StaticBody3D.new()
	static_body.collision_layer = 2  # "cube" layer: only the mouse aims at it
	static_body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3.ONE
	shape.shape = box_shape
	static_body.add_child(shape)
	static_body.set_meta("cubie", cubie)
	cubie.add_child(static_body)

	# Stickers on the outer faces.
	for i in FACE_NORMALS.size():
		var normal: Vector3 = FACE_NORMALS[i]
		if not is_equal_approx(pos.dot(normal), half):
			continue
		var sticker := MeshInstance3D.new()
		var smesh := BoxMesh.new()
		var s := Vector3.ONE * 0.84
		s[_axis_of(normal)] = 0.02
		smesh.size = s
		sticker.mesh = smesh
		sticker.material_override = _sticker_materials[i]
		sticker.position = normal * 0.5
		sticker.set_meta("normal", normal)
		sticker.set_meta("color", i)
		cubie.add_child(sticker)
	return cubie


# --- Moves ------------------------------------------------------------------

## Adds a move to the queue (animated).
func queue_move(axis: int, layer: int, dir: int, record := true) -> void:
	if _queue.size() < 3 or not record:
		_queue.append([axis, layer, dir, record, turn_duration])


## True while a move is turning or waiting for its turn.
func has_pending_moves() -> bool:
	return busy or not _queue.is_empty()


func _process(_delta: float) -> void:
	if not busy and not _queue.is_empty():
		var m: Array = _queue.pop_front()
		_do_move(m[0], m[1], m[2], true, m[3], m[4])


func _do_move(axis: int, layer: int, dir: int, animate: bool, record: bool, duration := -1.0) -> void:
	var pivot := Node3D.new()
	add_child(pivot)
	for c in cubies:
		if roundi(c.position[axis] * 2.0) == layer:
			c.reparent(pivot)
	var axis_vec := Vector3.ZERO
	axis_vec[axis] = 1.0
	var angle := dir * PI / 2.0
	if record:
		history.append([axis, layer, dir])

	if animate:
		busy = true
		_tween = create_tween()
		_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tween.tween_method(
			func(t: float): pivot.transform.basis = Basis(axis_vec, t),
			0.0, angle, duration if duration > 0.0 else turn_duration)
		_tween.tween_callback(_finish_move.bind(pivot))
	else:
		pivot.transform.basis = Basis(axis_vec, angle)
		_finish_move(pivot)


func _finish_move(pivot: Node3D) -> void:
	for c: Node3D in pivot.get_children():
		c.reparent(self)
		# Round, so that rounding errors never add up.
		c.position = (c.position * 2.0).round() / 2.0
		var b := c.transform.basis
		c.transform.basis = Basis(b.x.round(), b.y.round(), b.z.round())
	pivot.queue_free()
	_tween = null
	busy = false
	move_finished.emit()
	if is_scrambled and is_solved():
		solved.emit()


## Scrambles the cube instantly.
func scramble(moves: int) -> void:
	var layers := valid_layers()
	var last_axis := -1
	for i in moves:
		var axis := randi() % 3
		while axis == last_axis:
			axis = randi() % 3
		last_axis = axis
		var layer: int = layers.pick_random()
		_do_move(axis, layer, [-1, 1].pick_random(), false, true)
	# Very rare: the scramble lands on a solved cube. Add one more move.
	while is_solved():
		_do_move(randi() % 3, layers.pick_random(), 1, false, true)
	scramble_length = history.size()
	is_scrambled = true


func valid_layers() -> Array:
	var out := []
	for i in size:
		out.append(2 * i - (size - 1))
	return out


## Undoes the player's last move (not the scramble's).
func undo() -> void:
	# Wait for the moves in progress to finish, or the wrong one would be undone.
	if has_pending_moves() or history.size() <= scramble_length:
		return
	var m: Array = history.pop_back()
	queue_move(m[0], m[1], -m[2], false)


## Easy mode's hint: turns the cube one move back toward solved (the last move still on
## it is undone, the player's or the scramble's). Again and again, it solves the cube.
func hint() -> void:
	if has_pending_moves() or history.is_empty():
		return
	var m: Array = history.pop_back()
	scramble_length = mini(scramble_length, history.size())  # (Ctrl+Z stops there now)
	queue_move(m[0], m[1], -m[2], false)


## Debug tool: undoes every move, the scramble included.
func debug_solve() -> void:
	_queue.clear()
	while not history.is_empty():
		var m: Array = history.pop_back()
		_queue.append([m[0], m[1], -m[2], false, 0.05])
	scramble_length = 0


## Adds random moves during the game (when "he" touches the cube).
func corrupt(moves: int) -> void:
	var layers := valid_layers()
	for i in moves:
		var axis := randi() % 3
		var layer: int = layers.pick_random()
		var dir: int = [-1, 1].pick_random()
		_queue.append([axis, layer, dir, true, turn_duration])


func is_solved() -> bool:
	var face_colors := {}
	for c in cubies:
		for child in c.get_children():
			if not child.has_meta("color"):
				continue
			var n: Vector3 = (c.transform.basis * (child.get_meta("normal") as Vector3)).round()
			var col: int = child.get_meta("color")
			if face_colors.has(n):
				if face_colors[n] != col:
					return false
			else:
				face_colors[n] = col
	return true


# --- Interaction ------------------------------------------------------------

## Turns a mouse drag into a move.
## hit_body: the StaticBody3D that was hit; hit_normal: its normal (in the cube's frame);
## drag_dir: the direction of the drag, in the cube's local coordinates.
func move_from_drag(hit_body: Node, hit_normal: Vector3, drag_dir: Vector3) -> void:
	if not hit_body.has_meta("cubie"):
		return
	var cubie: Node3D = hit_body.get_meta("cubie")
	# Turning around (normal x drag) moves the face toward the drag.
	var rot_axis := hit_normal.cross(drag_dir)
	var axis := _axis_of(rot_axis)
	var dir := 1 if rot_axis[axis] > 0 else -1
	# The cubie's position as it is seen (it may be turning).
	var layer := _layer_of(to_local(cubie.global_position)[axis])
	queue_move(axis, layer, dir)


## The slice (coordinate x2) nearest to a coordinate, always a valid one.
func _layer_of(coord: float) -> int:
	var i := clampi(roundi(coord + (size - 1) / 2.0), 0, size - 1)
	return 2 * i - (size - 1)


static func _axis_of(v: Vector3) -> int:
	var a := v.abs()
	if a.x >= a.y and a.x >= a.z:
		return 0
	return 1 if a.y >= a.z else 2


## Horror effect: the colours "bleed" as the dread rises (0..1).
func set_corruption(amount: float) -> void:
	for i in _sticker_materials.size():
		var m := _sticker_materials[i]
		m.albedo_color = STICKER_COLORS[i].lerp(BLOOD, amount * 0.6)
		m.emission_enabled = amount > 0.5
		m.emission = BLOOD
		m.emission_energy_multiplier = (amount - 0.5) * 0.6
