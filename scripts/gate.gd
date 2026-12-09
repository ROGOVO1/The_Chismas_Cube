class_name Gate
extends Node3D
## The way into the warehouse: a fence around the yard, a gate locked with a
## code... and a "WELCOME" mat with the code hidden under it.
## Around it: a string of lights on the fence, a camera whose eyes follow the elf,
## and the guard's hut (someone is at the window... from far away).
##
## The gate is on the path, in front of the warehouse (z = 24). The fenced yard goes
## from x = -13 to 13 and from z = -15 to 24.

signal keypad_requested  ## The elf wants to type the code
signal mat_moved         ## The mat was pushed: the code can be seen
signal opened

const Z := 24.0
const HALF_OPENING := 1.55               ## Half the width of the gate
const PILLAR_X := 1.8
const YARD_MIN := Vector2(-13.0, -15.0)  ## Corners of the yard (x, z)
const YARD_MAX := Vector2(29.0, Z)  ## (wider on the right: the warehouse grew that way)
## Where the elf gets out of the car (passenger side, on the right of the parked car).
const ARRIVAL_SPOT := Vector3(2.3, 0.1, 30.6)
const MAT_POS := Vector3(0, 0, Z + 1.3)
const MAT_SIZE := Vector3(1.2, 0.05, 0.75)
const KEYPAD_POS := Vector3(PILLAR_X, 1.3, Z + 0.28)
const FENCE_GATE_EDGE := PILLAR_X + 0.35  ## First fence post, next to the pillar
const BOOTH_POS := Vector3(4.6, 0, 21.4)

var code := ""
var is_open := false
var mat_pushed := false
## What the security camera follows (the elf's camera)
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
	Optimize.world(self)  # thousands of little pieces -> a few big meshes


# --- What the elf can do here ----------------------------------------------------

## Depending on what the elf aims at: {"text": ..., "do": Callable}, or {} for nothing.
## The elf must really look at the object (the keypad box, or the mat itself).
func interaction(player: Player) -> Dictionary:
	if is_open:
		return {}
	if player.aims_at_point(KEYPAD_POS, 0.25, 2.4):
		return {"text": "type the code", "do": func(): keypad_requested.emit()}
	if not mat_pushed and player.aims_at_ground_rect(MAT_POS + Vector3(0, MAT_SIZE.y + 0.02, 0),
			Vector2(MAT_SIZE.x, MAT_SIZE.z) / 2.0 + Vector2(0.05, 0.05), 0.0, 3.2):
		return {"text": "push the mat", "do": push_mat}
	return {}


func check(entry: String) -> bool:
	return entry == code


## The mat slides aside... and under it, there is a piece of paper with the code.
func push_mat() -> void:
	if mat_pushed:
		return
	mat_pushed = true
	Sound.play("mat")
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(_mat, "position", MAT_POS + Vector3(1.15, 0, 0.15), 0.7)
	t.tween_property(_mat, "rotation_degrees:y", 17.0, 0.7)
	mat_moved.emit()


## The two leaves swing open, into the yard.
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

## A wooden fence all around the yard (with invisible walls).
func _build_fence() -> void:
	var a := YARD_MIN
	var b := YARD_MAX
	var gate_edge := FENCE_GATE_EDGE  # the post almost touches the pillar, without going into it
	_fence(Vector3(a.x, 0, a.y), Vector3(b.x, 0, a.y))  # back
	_fence(Vector3(a.x, 0, a.y), Vector3(a.x, 0, b.y))  # left
	_fence(Vector3(b.x, 0, a.y), Vector3(b.x, 0, b.y))  # right
	_fence(Vector3(a.x, 0, b.y), Vector3(-gate_edge, 0, b.y))  # front, left of the gate
	_fence(Vector3(gate_edge, 0, b.y), Vector3(b.x, 0, b.y))   # front, right


func _fence(from: Vector3, to: Vector3) -> void:
	var wood := Props.mat(Props.WOOD_DARK, 0.9)
	var snow := Props.mat(Props.SNOW, 1.0)
	var length := from.distance_to(to)
	var mid := (from + to) / 2.0
	var along_x := absf(to.x - from.x) > absf(to.z - from.z)
	var count := maxi(ceili(length / 2.2), 1)
	for i in count + 1:
		var p := from.lerp(to, float(i) / count)
		# A single post in the corners (two posts in the same place would flicker)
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
	# Two brick pillars
	for side in [-1, 1]:
		var x: float = side * PILLAR_X
		Props.box(self, Vector3(0.5, 2.6, 0.5), Vector3(x, 1.3, Z), brick)
		Props.box(self, Vector3(0.62, 0.12, 0.62), Vector3(x, 2.66, Z), stone)
		Props.box(self, Vector3(0.58, 0.09, 0.58), Vector3(x, 2.755, Z), snow)
		Props.solid_box(self, Vector3(0.5, 2.8, 0.5), Vector3(x, 1.4, Z))
		Props.box(self, Vector3(0.1, 0.3, 0.05), Vector3(side * 1.7, 2.88, Z), Props.mat(Props.WOOD_DARK))
		# A small wreath on each pillar
		Props.wreath(self, Vector3(x, 2.1, Z + 0.25), Vector3.BACK, 0.35)
	# The sign above the gate
	Props.box(self, Vector3(3.9, 0.45, 0.08), Vector3(0, 3.2, Z), Props.mat(Props.WOOD, 0.8))
	Props.box(self, Vector3(3.94, 0.06, 0.12), Vector3(0, 3.44, Z), snow)
	var board_text := Label3D.new()
	board_text.text = "SANTA'S WAREHOUSE"
	board_text.font_size = 64
	board_text.pixel_size = 0.004
	board_text.outline_size = 12
	board_text.modulate = Props.GOLD
	board_text.outline_modulate = Color(0.35, 0.05, 0.05)
	board_text.double_sided = false
	board_text.position = Vector3(0, 3.2, Z + 0.05)
	add_child(board_text)
	# The two leaves
	_leaves.append(_build_leaf(-1))
	_leaves.append(_build_leaf(1))


## A wrought-iron leaf. side = -1: the left leaf (hinge at x = -1.55).
func _build_leaf(side: int) -> Node3D:
	var pivot := Optimize.moving(Props.group(self, Vector3(side * HALF_OPENING, 0, Z)))  # it swings open
	var dir := -side  # the leaf goes from its hinge toward the middle
	var length := HALF_OPENING - 0.02
	var iron := Props.mat(Color(0.08, 0.08, 0.1), 0.5, 0.6)
	var gold := Props.mat(Props.GOLD, 0.3, 0.8)
	for y in [0.2, 1.05, 1.95]:
		# (3 cm of play on the hinge side: while turning, the leaf never goes into the pillar)
		Props.box(pivot, Vector3(length - 0.03, 0.06, 0.05), Vector3(dir * (length + 0.03) / 2.0, y, 0), iron)
	# Bars higher and higher toward the middle: together the two leaves make an arch
	var n := 10
	for i in n:
		var t := float(i) / (n - 1)
		var x := dir * (0.06 + t * (length - 0.1))
		var top := 1.95 + 0.35 * sin(t * PI / 2.0)
		Props.cylinder(pivot, 0.022, 0.022, top - 0.1, Vector3(x, (top + 0.1) / 2.0, 0), iron, Vector3.ZERO, 8)
		Props.sphere(pivot, 0.04, Vector3(x, top, 0), gold)
	# The golden ring is welded IN FRONT of the bars (not through them)
	Props.torus(pivot, 0.2, 0.26, Vector3(dir * length / 2.0, 1.5, 0.052), gold, Vector3(90, 0, 0))
	Props.solid_box(pivot, Vector3(length, 2.3, 0.12), Vector3(dir * length / 2.0, 1.15, 0))
	return pivot


## The code keypad, on the right pillar. Its screen is red, then green.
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
	label.text = "CODE?"
	label.font_size = 32
	label.pixel_size = 0.003
	label.outline_size = 6
	label.double_sided = false
	label.position = Vector3(0, 0.26, -0.02)
	g.add_child(label)


## The "WELCOME" mat in front of the gate... and the paper hidden under it.
func _build_mat() -> void:
	# The paper lies on the road (its top at y = 0.02), the mat covers it entirely.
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
	text.rotation_degrees = Vector3(-90, 0, 0)  # lying flat, readable when coming from the road
	text.position = Vector3(0, 0.032, 0)
	note.add_child(text)

	_mat = Optimize.moving(Props.group(self, MAT_POS))  # it gets pushed aside
	Props.box(_mat, MAT_SIZE, Vector3(0, 0.02 + MAT_SIZE.y / 2.0, 0), Props.mat(Color(0.45, 0.12, 0.1), 1.0))
	var welcome := Label3D.new()
	welcome.text = "WELCOME"
	welcome.font_size = 48
	welcome.pixel_size = 0.004
	welcome.outline_size = 0
	welcome.modulate = Props.GOLD
	welcome.double_sided = false
	welcome.rotation_degrees = Vector3(-90, 0, 0)
	welcome.position = Vector3(0, 0.02 + MAT_SIZE.y + 0.005, 0)
	_mat.add_child(welcome)


## A string of bulbs under the top rail of the fence, at the front of the yard,
## and a sign nailed to the fence.
func _build_lights() -> void:
	for c in [Color.RED, Color.GREEN, Color.GOLD, Color.DODGER_BLUE]:
		_lights.append(Props.glow(c, 2.5, true))
		_light_colors.append(c)
	var k := 0
	for side in [-1, 1]:
		var from: float = side * FENCE_GATE_EDGE
		var to: float = YARD_MIN.x if side < 0 else YARD_MAX.x
		var count := maxi(ceili(absf(to - from) / 2.2), 1)
		for i in count:
			# Only between two posts (never inside a post)
			for f in [0.25, 0.5, 0.75]:
				var x := lerpf(from, to, (i + f) / count)
				Props.sphere(self, 0.035, Vector3(x, 1.16, Z), _lights[k % _lights.size()])
				k += 1
	# "NO ENTRY WITHOUT CODE", nailed in front of the rails
	var board_pos := Vector3(-5.0, 0.85, Z + 0.041)  # under the bulbs
	Props.box(self, Vector3(0.9, 0.4, 0.03), board_pos, Props.mat(Props.WOOD, 0.9))
	var warning := Label3D.new()
	warning.text = "NO ENTRY\nWITHOUT CODE"
	warning.font_size = 36
	warning.pixel_size = 0.003
	warning.outline_size = 0
	warning.modulate = Color(0.55, 0.05, 0.05)
	warning.double_sided = false
	warning.position = board_pos + Vector3(0, 0, 0.02)
	add_child(warning)


## A security camera on the left pillar. It follows the elf...
func _build_camera() -> void:
	var metal := Props.mat(Color(0.75, 0.76, 0.78), 0.4, 0.6)
	var outer := -PILLAR_X - 0.25  # outer face of the left pillar
	var mount := Vector3(outer - 0.32, 2.3, Z)
	Props.limb(self, Vector3(outer, 2.3, Z), mount, 0.02, metal)
	_cam_pivot = Optimize.moving(Props.group(self, mount, 180.0))  # at rest, it looks at the road
	Props.sphere(_cam_pivot, 0.04, Vector3.ZERO, metal)
	_cam_tilt = Optimize.moving(Props.group(_cam_pivot, Vector3.ZERO))
	_cam_tilt.rotation.x = -0.25
	Props.box(_cam_tilt, Vector3(0.12, 0.1, 0.24), Vector3(0, -0.085, -0.1), Props.mat(Color(0.9, 0.9, 0.88), 0.5))
	Props.cylinder(_cam_tilt, 0.035, 0.035, 0.03, Vector3(0, -0.085, -0.23), Props.mat(Color(0.02, 0.02, 0.05), 0.1, 0.5),
		Vector3(90, 0, 0))
	_cam_led = Props.glow(Color(1, 0.05, 0.05), 3.0, true)
	Props.sphere(_cam_tilt, 0.012, Vector3(0.045, -0.055, -0.222), _cam_led)


## The guard's hut, in the yard, on the right of the gate. Its window is lit...
func _build_booth() -> void:
	var g := Props.group(self, BOOTH_POS)
	var wood := Props.mat(Color(0.42, 0.14, 0.1), 0.85)
	Props.box(g, Vector3(1.8, 2.2, 1.8), Vector3(0, 1.1, 0), wood)
	Props.box(g, Vector3(2.1, 0.12, 2.1), Vector3(0, 2.26, 0), Props.mat(Props.WOOD_DARK, 0.8))
	Props.box(g, Vector3(2.0, 0.1, 2.0), Vector3(0, 2.37, 0), Props.mat(Props.SNOW, 1.0))
	# The window (facing the road) and its frame
	Props.box(g, Vector3(1.02, 0.72, 0.02), Vector3(0, 1.4, 0.905), Props.mat(Color(0.95, 0.93, 0.88), 0.6))
	Props.box(g, Vector3(0.9, 0.6, 0.02), Vector3(0, 1.4, 0.92), Props.glow(Color(1.0, 0.8, 0.45), 1.6))
	# A silhouette behind the glass (only seen from far away)
	_guard = Optimize.moving(Props.group(g, Vector3(0.1, 0, 0.937)))  # shown and hidden
	var shadow := Props.mat(Color(0.03, 0.02, 0.02), 1.0)
	Props.sphere(_guard, 0.11, Vector3(0, 1.43, 0), shadow, Vector3(1.0, 1.2, 0.05))
	Props.sphere(_guard, 0.22, Vector3(0, 1.2, 0), shadow, Vector3(1.0, 0.45, 0.03))
	# The door (path side) and the sign
	Props.box(g, Vector3(0.02, 1.8, 0.8), Vector3(-0.91, 0.9, 0.2), Props.mat(Props.WOOD_DARK, 0.7))
	Props.sphere(g, 0.03, Vector3(-0.935, 0.95, 0.5), Props.mat(Props.GOLD, 0.3, 0.8))
	var booth_sign := Label3D.new()
	booth_sign.text = "GUARD"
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
	# The lights blink (and turn red when Santa starts acting strange)
	for i in _lights.size():
		var on := fmod(_time * 1.3 + i * 0.5, 2.0) > 0.6
		_lights[i].emission = Color(0.8, 0, 0) if dread > 0.5 else _light_colors[i]
		_lights[i].emission_energy_multiplier = 2.5 if on else 0.3
	# The camera's light blinks
	_cam_led.emission_energy_multiplier = 3.0 if fmod(_time, 1.2) < 0.15 else 0.2
	# The hut's light flickers now and then
	_booth_light.light_energy = 0.9 if fmod(_time, 7.3) > 0.25 else 0.25 + randf() * 0.4
	if watch_target == null or not is_instance_valid(watch_target):
		return
	var eye := watch_target.global_position
	# The camera slowly turns to follow the elf (without turning back into the pillar)
	var dir := eye - _cam_pivot.global_position
	var yaw := wrapf(atan2(-dir.x, -dir.z) - PI, -PI, PI)
	yaw = PI + clampf(yaw, -1.2, 1.2)
	var w := clampf(delta * 2.0, 0.0, 1.0)
	_cam_pivot.rotation.y = lerp_angle(_cam_pivot.rotation.y, yaw, w)
	var pitch := clampf(atan2(dir.y, Vector2(dir.x, dir.z).length()), -0.45, 0.1)
	_cam_tilt.rotation.x = lerpf(_cam_tilt.rotation.x, pitch, w)
	# The guard at the window: there when the elf is far away... gone when they come closer.
	_guard.visible = eye.distance_to(BOOTH_POS + Vector3(0, 1.4, 0)) > 7.0
