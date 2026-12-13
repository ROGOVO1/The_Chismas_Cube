class_name PartyCorner
extends Node3D
## The break corner, behind the order terminal: a little 90s party, for when the cubes
## win. A confetti carpet, a spinning mirror ball and colored lights, beanbags, a low
## table (pizza, sodas, a cassette, a lava lamp), a boombox playing a dance loop, balloons
## and streamers, a neon "BREAK CORNER" sign... and an arcade cabinet: ELF EXPRESS '96
## (arcade_ui.gd), an endless runner. Its coins become gold for Santa.
##
## Late at night (GameState.dread()), the music drags a little slower and lower.
##
## Built by warehouse.gd, in its space (the floor at Warehouse.FLOOR).

const CENTER := Vector3(5.3, 0, -3.6)        ## the middle of the carpet
const CABINET := Vector3(5.3, 0, -6.0)       ## the arcade cabinet (it faces +Z)
const SCREEN := Vector3(5.3, 1.31, -5.91)    ## the middle of its screen
const BALL := Vector3(5.0, 4.0, -3.6)        ## the mirror ball (it hangs from the girder at x = 5)
const BOOMBOX := Vector3(7.05, 0.72, -1.7)
const COIN_SIGN := Vector3(6.3, 0, -5.75)    ## "GAIN EASY COIN HERE", right of the cabinet
const PLAY_RANGE := 2.4
const NEON_PINK := Color(1.0, 0.2, 0.7)
const NEON_TEAL := Color(0.1, 0.95, 0.85)
const NEON_YELLOW := Color(1.0, 0.9, 0.15)
const NEON_PURPLE := Color(0.6, 0.3, 1.0)

var _ball: Node3D
var _sign_coin: Node3D  ## the gold coin spinning on top of the "GAIN EASY COIN HERE" sign
var _lights: Array[OmniLight3D] = []
var _screen_mat: StandardMaterial3D
var _music: AudioStreamPlayer3D
var _time := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1996
	_build_carpet(rng)
	_build_cabinet()
	_build_coin_sign()
	_build_sign()
	_build_lounge()
	_build_boombox()
	_build_balloons(rng)
	_build_ball()
	Optimize.world(self)
	_music = Sound.make_3d("party", self, BOOMBOX + Vector3(0, 0.15, 0), -7.0, 2.5, 22.0)


## Looking at the cabinet's screen, from its front: "play ELF EXPRESS '96".
func is_aimed_at(player: Player) -> bool:
	var screen := to_global(SCREEN + Vector3(0, Warehouse.FLOOR, 0))
	var eye := player.camera.global_position
	if eye.z < screen.z + 0.1 or Vector2(eye.x - screen.x, eye.z - screen.z).length() > PLAY_RANGE:
		return false
	return player.aims_at_point(screen, 0.35, PLAY_RANGE + 0.6)


func _process(delta: float) -> void:
	_time += delta
	_ball.rotation.y = fmod(_time * 0.6, TAU)
	_sign_coin.rotation.y = fmod(_time * 2.5, TAU)
	# The colored lights circle around the ball, and their colors drift
	for i in _lights.size():
		var a := _time * 0.8 + TAU * i / _lights.size()
		_lights[i].position = BALL + Vector3(cos(a) * 1.6, -1.2 + sin(_time * 1.3 + i) * 0.3, sin(a) * 1.6)
		_lights[i].light_color = Color.from_hsv(fmod(_time * 0.05 + float(i) / _lights.size(), 1.0), 0.8, 1.0)
	# The cabinet's screen: an "attract mode" glow
	_screen_mat.emission = Color.from_hsv(fmod(_time * 0.12, 1.0), 0.7, 1.0)
	_screen_mat.emission_energy_multiplier = 1.2 + 0.4 * sin(_time * 3.0)
	# Late at night the tape drags
	if _music:
		_music.pitch_scale = lerpf(1.0, 0.86, clampf((GameState.dread() - 0.6) / 0.4, 0.0, 1.0))


# --- The corner ------------------------------------------------------------------------

## A dark purple carpet with confetti shapes in neon colors, and a little sign at its edge.
func _build_carpet(rng: RandomNumberGenerator) -> void:
	var y := Warehouse.FLOOR
	Props.box(self, Vector3(4.4, 0.012, 5.6), CENTER + Vector3(0, y + 0.006, 0), Props.mat(Color(0.12, 0.05, 0.2), 1.0))
	var colors := [NEON_PINK, NEON_TEAL, NEON_YELLOW, NEON_PURPLE]
	for i in 70:
		var at := CENTER + Vector3(rng.randf_range(-2.05, 2.05), y + 0.0135, rng.randf_range(-2.65, 2.65))
		var color: Color = colors[i % colors.size()]
		var m := Props.mat(color.darkened(0.25), 0.9)
		var turn := Vector3(0, rng.randf_range(0, 180), 0)
		if i % 3 == 0:  # a squiggle (two little arcs)
			Props.no_shadow(Props.box(self, Vector3(0.12, 0.002, 0.025), at, m, turn))
			Props.no_shadow(Props.box(self, Vector3(0.12, 0.002, 0.025), at + Vector3(0.09, 0, 0.04), m,
				turn + Vector3(0, 40, 0)))
		elif i % 3 == 1:  # a triangle
			Props.no_shadow(Props.cylinder(self, 0.07, 0.07, 0.002, at, m, turn, 3))
		else:  # a dot
			Props.no_shadow(Props.cylinder(self, 0.035, 0.035, 0.002, at, m, Vector3.ZERO, 10))
	# By the way in, a sandwich board: for when a cube gets the better of you
	var board := Props.group(self, CENTER + Vector3(-1.85, y, 2.5), 25.0)
	var wood := Props.mat(Color(0.95, 0.95, 0.92), 0.8)
	Props.box(board, Vector3(0.6, 0.8, 0.03), Vector3(0, 0.45, 0.12), wood, Vector3(-12, 0, 0))
	Props.box(board, Vector3(0.6, 0.8, 0.03), Vector3(0, 0.45, -0.12), wood, Vector3(12, 0, 0))
	Props.text(board, "CUBE GOT\nYOU DOWN?\n\nTAKE A\nBREAK!", 36, Color(0.85, 0.1, 0.5), Vector3(0, 0.47, 0.142), 0.0022,
		true, Vector3(-12, 0, 0))


## The arcade cabinet: ELF EXPRESS '96, 0.8 m wide, facing +Z. Seen from the side, its
## two side panels draw its outline: the base (z up to 0.34), then the screen's part, set
## back (z up to 0.18), and the marquee on top, jutting out over the screen. Everything
## else stays inside that outline: the control panel (tilted toward the player, a
## joystick and three buttons on it), the screen (slanted back, in its bezel), a speaker
## grille, the coin door (FREE PLAY). Neon zigzags on the sides, neon trim on their
## front edges.
func _build_cabinet() -> void:
	var g := Props.group(self, CABINET + Vector3(0, Warehouse.FLOOR, 0))
	var body := Props.mat(Color(0.08, 0.06, 0.12), 0.5)
	var black := Props.mat(Color(0.02, 0.02, 0.03), 0.4)
	var metal := Props.mat(Color(0.2, 0.2, 0.23), 0.4, 0.6)
	# The side panels (x from 0.36 to 0.40), and what stands between them
	for side in [-1, 1]:
		var x: float = side * 0.38
		Props.box(g, Vector3(0.04, 0.9, 0.7), Vector3(x, 0.45, -0.01), body)    # y 0..0.9, z -0.36..0.34
		Props.box(g, Vector3(0.04, 0.84, 0.54), Vector3(x, 1.32, -0.09), body)  # y 0.9..1.74, z -0.36..0.18
	Props.box(g, Vector3(0.72, 0.9, 0.68), Vector3(0, 0.45, -0.02), body)   # the base: z -0.36..0.32
	Props.box(g, Vector3(0.72, 0.84, 0.36), Vector3(0, 1.32, -0.18), body)  # behind the screen: z -0.36..0
	# The marquee, as wide as the cabinet: a dark sign, a neon frame, the name glowing
	Props.box(g, Vector3(0.8, 0.34, 0.62), Vector3(0, 1.91, -0.05), body)   # y 1.74..2.08, z -0.36..0.26
	Props.box(g, Vector3(0.7, 0.26, 0.01), Vector3(0, 1.91, 0.265), Props.mat(Color(0.05, 0.02, 0.09), 0.5))
	var frame := Props.glow(NEON_PINK, 1.6)
	for y in [1.79, 2.03]:
		Props.no_shadow(Props.box(g, Vector3(0.66, 0.012, 0.006), Vector3(0, y, 0.273), frame))
	for x in [-0.33, 0.33]:
		Props.no_shadow(Props.box(g, Vector3(0.012, 0.252, 0.006), Vector3(x, 1.91, 0.273), frame))
	Props.text(g, "ELF EXPRESS '96", 48, NEON_YELLOW, Vector3(0, 1.91, 0.278), 0.0016, false)  # 0.59 m wide
	# A speaker grille under the marquee
	Props.box(g, Vector3(0.6, 0.09, 0.01), Vector3(0, 1.685, 0.005), metal)
	for x in [-0.2, 0.2]:
		Props.no_shadow(Props.cylinder(g, 0.032, 0.032, 0.01, Vector3(x, 1.685, 0.012), black, Vector3(90, 0, 0), 16))
	# The screen, slanted back in its bezel. Built flat in a group that is then tilted:
	# its top edge goes back to the panel behind it, its bottom rests on the control panel.
	var screen := Props.group(g, Vector3(0, 1.29, 0.07))
	screen.rotation_degrees.x = -12.0
	Props.box(screen, Vector3(0.716, 0.62, 0.04), Vector3.ZERO, black)  # front face at z 0.02
	_screen_mat = Props.glow(NEON_TEAL, 1.2, true)
	Props.box(screen, Vector3(0.56, 0.42, 0.01), Vector3(0, 0.02, 0.0245), _screen_mat)  # front at z 0.0295
	Props.text(screen, "INSERT\nNOTHING\n\nPRESS E", 40, Color(0.05, 0.02, 0.1), Vector3(0, 0.02, 0.032), 0.0015,
		false)  # 0.28 x 0.33 m
	# The control panel, tilted 10 degrees toward the player; on its top (y 0.06 in the
	# panel's own space): the joystick and the buttons
	var panel := Props.group(g, Vector3(0, 0.92, 0.25))
	panel.rotation_degrees.x = 10.0
	Props.box(panel, Vector3(0.8, 0.12, 0.36), Vector3.ZERO, body)
	Props.no_shadow(Props.box(panel, Vector3(0.8, 0.014, 0.004), Vector3(0, 0.02, 0.182), Props.glow(NEON_YELLOW, 1.0)))
	Props.cylinder(panel, 0.035, 0.035, 0.01, Vector3(-0.17, 0.064, -0.01), metal, Vector3.ZERO, 16)
	Props.limb(panel, Vector3(-0.17, 0.06, -0.01), Vector3(-0.17, 0.15, -0.01), 0.009, black)
	Props.sphere(panel, 0.03, Vector3(-0.17, 0.165, -0.01), Props.mat(Color(0.9, 0.1, 0.15), 0.3))
	var button_colors := [NEON_YELLOW, NEON_TEAL, NEON_PINK]
	for i in 3:
		Props.cylinder(panel, 0.024, 0.024, 0.024, Vector3(0.03 + i * 0.075, 0.066, -0.03), Props.glow(button_colors[i], 0.8),
			Vector3.ZERO, 12)
	# The coin door, on the front of the base
	Props.box(g, Vector3(0.24, 0.3, 0.012), Vector3(0, 0.5, 0.326), metal)
	for x in [-0.05, 0.05]:
		Props.no_shadow(Props.box(g, Vector3(0.02, 0.05, 0.004), Vector3(x, 0.58, 0.334), Props.glow(Color(1.0, 0.4, 0.1), 1.2)))
	Props.text(g, "FREE PLAY", 32, NEON_YELLOW, Vector3(0, 0.43, 0.334), 0.0011, false)  # 0.17 m wide
	# The side art: a zigzag on each side, inside the panel's outline, and a stripe low
	# down; neon trim along the front edges
	for side in [-1, 1]:
		var x: float = side * 0.403
		var neon := Props.glow(NEON_TEAL if side < 0 else NEON_PINK, 1.0)
		var points: Array[Vector3] = []
		for k in 7:
			var y := 0.12 + k * 0.25
			var front := 0.26 if y <= 0.9 else 0.1  # (8 cm inside the front edge)
			points.append(Vector3(x, y, front if k % 2 == 0 else -0.26))
		for k in 6:
			Props.no_shadow(Props.limb(g, points[k], points[k + 1], 0.012, neon))
		Props.no_shadow(Props.box(g, Vector3(0.006, 0.06, 0.64), Vector3(x, 0.2, -0.01), Props.glow(NEON_YELLOW, 0.8)))
		var trim := Props.glow(NEON_PURPLE, 1.2)
		Props.no_shadow(Props.box(g, Vector3(0.044, 0.82, 0.012), Vector3(side * 0.38, 0.43, 0.346), trim))
		Props.no_shadow(Props.box(g, Vector3(0.044, 0.75, 0.012), Vector3(side * 0.38, 1.365, 0.186), trim))
	# Its glow on the carpet
	var light := OmniLight3D.new()
	light.light_color = NEON_TEAL
	light.light_energy = 0.7
	light.omni_range = 2.5
	light.position = Vector3(0, 1.35, 0.6)
	g.add_child(light)
	Props.solid_box(g, Vector3(0.82, 2.1, 0.82), Vector3(0, 1.05, 0.03))


## Right of the cabinet, a sign on a post, turned toward the corner: "GAIN EASY COIN HERE"
## in neon, a neon arrow pointing at the cabinet, and a gold coin spinning on top.
func _build_coin_sign() -> void:
	var g := Props.group(self, COIN_SIGN + Vector3(0, Warehouse.FLOOR, 0), -24.0)
	var post := Props.mat(Color(0.1, 0.1, 0.12), 0.5, 0.5)
	Props.box(g, Vector3(0.3, 0.03, 0.3), Vector3(0, 0.015, 0), post)
	Props.box(g, Vector3(0.06, 1.9, 0.06), Vector3(0, 0.95, 0), post)
	Props.box(g, Vector3(0.8, 0.5, 0.04), Vector3(0, 1.7, 0.04), Props.mat(Color(0.05, 0.02, 0.09), 0.5))  # front at z 0.06
	var frame := Props.glow(NEON_TEAL, 1.4)
	for y in [1.46, 1.94]:
		Props.no_shadow(Props.box(g, Vector3(0.76, 0.012, 0.006), Vector3(0, y, 0.063), frame))
	for x in [-0.38, 0.38]:
		Props.no_shadow(Props.box(g, Vector3(0.012, 0.48, 0.006), Vector3(x, 1.7, 0.063), frame))
	Props.text(g, "GAIN EASY\nCOIN HERE", 64, NEON_YELLOW, Vector3(0, 1.7, 0.068), 0.00165, false)  # 0.56 x 0.29 m
	# The arrow, under the board: to the left, toward the cabinet
	var arrow := Props.glow(NEON_PINK, 1.6)
	var tip := Vector3(-0.3, 1.32, 0.05)
	Props.no_shadow(Props.limb(g, Vector3(0.25, 1.32, 0.05), tip, 0.015, arrow))
	Props.no_shadow(Props.limb(g, tip, tip + Vector3(0.12, 0.08, 0), 0.015, arrow))
	Props.no_shadow(Props.limb(g, tip, tip + Vector3(0.12, -0.08, 0), 0.015, arrow))
	# The coin, standing on the board, spinning (_process): a G on both faces
	_sign_coin = Optimize.moving(Props.group(g, Vector3(0, 2.05, 0.04)))  # (its edge on the board)
	Props.cylinder(_sign_coin, 0.1, 0.1, 0.025, Vector3.ZERO, Props.glow(Color(1.0, 0.78, 0.2), 0.9), Vector3(90, 0, 0), 24)
	for face in [-1, 1]:
		Props.text(_sign_coin, "G", 64, Color(0.45, 0.25, 0.02), Vector3(0, 0, face * 0.0135), 0.0018, false,
			Vector3(0, 0 if face > 0 else 180, 0))
	Props.solid_box(g, Vector3(0.12, 2.0, 0.12), Vector3(0, 1.0, 0))


## Behind the cabinet, a black board on two posts: "BREAK CORNER" in neon, Memphis shapes.
func _build_sign() -> void:
	var y := Warehouse.FLOOR
	var g := Props.group(self, CENTER + Vector3(0, y, -3.05))
	var post := Props.mat(Color(0.1, 0.1, 0.12), 0.5, 0.5)
	for side in [-1, 1]:
		Props.box(g, Vector3(0.08, 3.4, 0.08), Vector3(side * 1.7, 1.7, 0), post)
	Props.box(g, Vector3(3.6, 1.0, 0.05), Vector3(0, 2.9, 0), Props.mat(Color(0.04, 0.03, 0.06), 0.6))
	Props.box(g, Vector3(3.2, 0.36, 0.01), Vector3(0, 3.05, 0.031), Props.glow(NEON_PINK, 0.25))
	Props.text(g, "BREAK CORNER", 96, NEON_PINK.lightened(0.4), Vector3(0, 3.06, 0.04), 0.004, false)  # 2.9 m wide
	Props.text(g, "~ totally rad since '96 ~", 48, NEON_TEAL, Vector3(0, 2.68, 0.04), 0.0035, false)
	# Memphis shapes in the corners: a triangle, a squiggle, dots
	Props.no_shadow(Props.cylinder(g, 0.14, 0.14, 0.02, Vector3(-1.55, 3.22, 0.04), Props.glow(NEON_YELLOW, 1.0),
		Vector3(90, 0, 0), 3))
	for k in 4:
		Props.no_shadow(Props.limb(g, Vector3(1.3 + k * 0.08, 2.5 + (k % 2) * 0.08, 0.04),
			Vector3(1.38 + k * 0.08, 2.5 + ((k + 1) % 2) * 0.08, 0.04), 0.012, Props.glow(NEON_TEAL, 1.0)))
	for k in 3:
		Props.no_shadow(Props.sphere(g, 0.03, Vector3(-1.55 + k * 0.1, 2.52, 0.04), Props.glow(NEON_PURPLE, 1.0)))


## Two beanbags, a low table: an open pizza box, soda cans, a cassette, a lava lamp, glow
## sticks.
func _build_lounge() -> void:
	var y := Warehouse.FLOOR
	for bag in [[Vector3(-1.45, 0, -0.9), NEON_PURPLE], [Vector3(1.45, 0, -0.7), NEON_TEAL]]:
		var at: Vector3 = CENTER + bag[0] + Vector3(0, y, 0)
		var m := Props.mat((bag[1] as Color).darkened(0.35), 0.9)
		Props.sphere(self, 0.42, at + Vector3(0, 0.24, 0), m, Vector3(1.0, 0.6, 1.0))
		Props.sphere(self, 0.3, at + Vector3(0, 0.42, -0.18), m, Vector3(1.1, 0.7, 0.6))  # its back
		Props.solid_cylinder(self, 0.4, 0.6, at + Vector3(0, 0.3, 0))
	# The table
	var table := CENTER + Vector3(0, y, 0.3)
	var top := Props.mat(Color(0.95, 0.95, 0.95), 0.4)
	Props.box(self, Vector3(1.1, 0.05, 0.6), table + Vector3(0, 0.42, 0), top)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
		Props.cylinder(self, 0.025, 0.025, 0.4, table + Vector3(corner.x * 0.5, 0.2, corner.y * 0.25),
			Props.mat(NEON_YELLOW.darkened(0.2), 0.5), Vector3.ZERO, 8)
	Props.solid_box(self, Vector3(1.1, 0.45, 0.6), table + Vector3(0, 0.225, 0))
	var surface := table + Vector3(0, 0.445, 0)
	# The pizza box, open, half eaten
	var cardboard := Props.mat(Color(0.75, 0.6, 0.4), 0.9)
	Props.box(self, Vector3(0.36, 0.035, 0.36), surface + Vector3(-0.25, 0.0175, 0.02), cardboard)
	Props.box(self, Vector3(0.36, 0.36, 0.01), surface + Vector3(-0.25, 0.17, -0.17), cardboard, Vector3(-15, 0, 0))
	var cheese := Props.mat(Color(0.98, 0.78, 0.3), 0.7)
	for k in 4:
		var slice := Props.cylinder(self, 0.15, 0.15, 0.012, surface + Vector3(-0.25, 0.041, 0.02), cheese,
			Vector3(0, k * 60.0, 0), 3)
		slice.scale = Vector3(1.0, 1.0, 0.45)
	for k in 3:
		Props.no_shadow(Props.cylinder(self, 0.018, 0.018, 0.004, surface + Vector3(-0.3 + k * 0.05, 0.05, 0.0 + k * 0.03),
			Props.mat(Color(0.7, 0.12, 0.08), 0.6), Vector3.ZERO, 8))
	# Soda cans (one knocked over)
	var cans := [NEON_PINK, NEON_TEAL, NEON_YELLOW]
	for k in 3:
		var rot := Vector3(0, 0, 90) if k == 2 else Vector3.ZERO
		var lift := 0.033 if k == 2 else 0.06
		Props.cylinder(self, 0.033, 0.033, 0.12, surface + Vector3(0.1 + k * 0.09, lift, 0.12 - k * 0.05),
			Props.mat((cans[k] as Color).darkened(0.1), 0.3, 0.5), rot, 12)
	# A cassette tape and a lava lamp
	Props.box(self, Vector3(0.1, 0.012, 0.064), surface + Vector3(0.3, 0.006, -0.15), Props.mat(Color(0.1, 0.1, 0.1), 0.4),
		Vector3(0, 20, 0))
	Props.no_shadow(Props.box(self, Vector3(0.07, 0.002, 0.03), surface + Vector3(0.3, 0.0125, -0.15),
		Props.mat(NEON_YELLOW, 0.6), Vector3(0, 20, 0)))
	var lamp := surface + Vector3(0.45, 0, 0.1)
	Props.cylinder(self, 0.04, 0.06, 0.08, lamp + Vector3(0, 0.04, 0), Props.mat(Color(0.75, 0.75, 0.8), 0.3, 0.8), Vector3.ZERO, 12)
	Props.cylinder(self, 0.05, 0.035, 0.2, lamp + Vector3(0, 0.18, 0), Props.glow(Color(1.0, 0.35, 0.15), 0.9), Vector3.ZERO, 12)
	Props.cylinder(self, 0.02, 0.04, 0.04, lamp + Vector3(0, 0.3, 0), Props.mat(Color(0.75, 0.75, 0.8), 0.3, 0.8), Vector3.ZERO, 12)
	for k in 2:
		Props.no_shadow(Props.sphere(self, 0.022, lamp + Vector3(0.005, 0.13 + k * 0.08, 0), Props.glow(NEON_YELLOW, 1.2),
			Vector3(1.0, 1.4, 1.0)))
	# Glow sticks on the carpet
	for k in 3:
		Props.no_shadow(Props.limb(self, CENTER + Vector3(0.6 + k * 0.15, y + 0.02, 1.2 - k * 0.1),
			CENTER + Vector3(0.75 + k * 0.12, y + 0.02, 1.35 - k * 0.18), 0.008, Props.glow([NEON_TEAL, NEON_PINK, NEON_YELLOW][k], 1.5)))


## The boombox, on a crate by the way in: two speakers, a tape deck, a handle, an antenna.
func _build_boombox() -> void:
	var y := Warehouse.FLOOR
	Props.crate(self, Vector3(BOOMBOX.x, y, BOOMBOX.z), 0.7, 10.0)
	var g := Props.group(self, BOOMBOX + Vector3(0, y, 0), -30.0)
	var silver := Props.mat(Color(0.7, 0.72, 0.76), 0.35, 0.7)
	var black := Props.mat(Color(0.05, 0.05, 0.06), 0.5)
	Props.box(g, Vector3(0.6, 0.3, 0.16), Vector3(0, 0.15, 0), silver)
	for side in [-1, 1]:
		Props.cylinder(g, 0.1, 0.1, 0.02, Vector3(side * 0.19, 0.15, 0.08), black, Vector3(90, 0, 0), 16)
		Props.cylinder(g, 0.035, 0.035, 0.022, Vector3(side * 0.19, 0.15, 0.085), silver, Vector3(90, 0, 0), 12)
	Props.box(g, Vector3(0.16, 0.1, 0.01), Vector3(0, 0.15, 0.081), Props.mat(Color(0.15, 0.15, 0.17), 0.2))
	Props.no_shadow(Props.box(g, Vector3(0.14, 0.02, 0.004), Vector3(0, 0.26, 0.082), Props.glow(NEON_TEAL, 1.0)))  # the level meter
	Props.limb(g, Vector3(-0.22, 0.3, 0), Vector3(-0.22, 0.38, 0), 0.012, black)
	Props.limb(g, Vector3(0.22, 0.3, 0), Vector3(0.22, 0.38, 0), 0.012, black)
	Props.limb(g, Vector3(-0.22, 0.38, 0), Vector3(0.22, 0.38, 0), 0.015, black)  # the handle
	Props.no_shadow(Props.limb(g, Vector3(0.26, 0.3, -0.05), Vector3(0.36, 0.75, -0.1), 0.004, silver))  # the antenna


## Balloons tied to the beanbags and the sign's posts, streamers from the ball's wire.
func _build_balloons(rng: RandomNumberGenerator) -> void:
	var y := Warehouse.FLOOR
	var colors := [NEON_PINK, NEON_TEAL, NEON_YELLOW, NEON_PURPLE]
	var string := Props.mat(Color(0.9, 0.9, 0.9), 0.8)
	var anchors := [CENTER + Vector3(-1.7, y + 0.3, -1.0), CENTER + Vector3(1.75, y + 0.3, -0.8),
		CENTER + Vector3(-1.7, y + 1.2, -3.05), CENTER + Vector3(1.7, y + 1.2, -3.05)]
	for i in anchors.size():
		for k in 2:
			var tie: Vector3 = anchors[i]
			var top := tie + Vector3(rng.randf_range(-0.25, 0.25), 1.1 + k * 0.25, rng.randf_range(-0.2, 0.2))
			Props.no_shadow(Props.limb(self, tie, top, 0.003, string))
			var m := Props.mat((colors[(i + k) % colors.size()] as Color), 0.25, 0.1)
			Props.sphere(self, 0.16, top + Vector3(0, 0.17, 0), m, Vector3(0.9, 1.1, 0.9))
			Props.no_shadow(Props.cylinder(self, 0.0, 0.025, 0.03, top + Vector3(0, 0.0, 0), m, Vector3.ZERO, 6))
	# Streamers, sagging: from the top of the ball's wire (under the girder) to the tops of
	# the sign's posts, and up to the cross beams under the roof (their bottom at 6.75 m,
	# at z = -1.75 and -5.25). Each end is tied to something.
	var hook := Vector3(BALL.x, Warehouse.HEIGHT - 0.8, BALL.z)
	var beam_y := Warehouse.HEIGHT - 0.25
	var sign_z := CENTER.z - 3.05
	var ends := [Vector3(CENTER.x - 1.7, y + 3.4, sign_z), Vector3(CENTER.x + 1.7, y + 3.4, sign_z),
		Vector3(3.6, beam_y, -1.75), Vector3(6.4, beam_y, -1.75), Vector3(3.6, beam_y, -5.25), Vector3(6.4, beam_y, -5.25)]
	for i in ends.size():
		var m := Props.mat((colors[i % colors.size()] as Color), 0.8)
		_streamer(hook, ends[i], 0.45, m)


## A streamer from a to b, hanging lower in its middle (sag, in m), in a few straight pieces.
func _streamer(a: Vector3, b: Vector3, sag: float, m: Material) -> void:
	var prev := a
	for k in range(1, 7):
		var t := k / 6.0
		var p := a.lerp(b, t) - Vector3(0, 4.0 * sag * t * (1.0 - t), 0)
		Props.no_shadow(Props.limb(self, prev, p, 0.01, m))
		prev = p


## The mirror ball, hanging from the roof on a wire, and three colored lights around it.
func _build_ball() -> void:
	# (the wire goes up to the bottom of the girder above, at x = 5: 0.75 m under the roof)
	Props.limb(self, BALL + Vector3(0, 0.3, 0), Vector3(BALL.x, Warehouse.HEIGHT - 0.75, BALL.z), 0.006,
		Props.mat(Color(0.2, 0.2, 0.2), 0.5, 0.8))
	_ball = Optimize.moving(Props.group(self, BALL))
	Props.sphere(_ball, 0.3, Vector3.ZERO, Props.mat(Color(0.75, 0.78, 0.85), 0.08, 1.0))
	var glint := Props.glow(Color(1, 1, 1), 1.5)
	for i in 36:
		var lat := deg_to_rad(-60.0 + (i % 6) * 24.0)
		var lon := TAU * floori(i / 6.0) / 6.0 + (i % 2) * 0.4
		var at := Vector3(cos(lat) * sin(lon), sin(lat), cos(lat) * cos(lon)) * 0.302
		Props.no_shadow(Props.box(_ball, Vector3(0.04, 0.04, 0.004), at, glint,
			Vector3(-rad_to_deg(lat), rad_to_deg(lon), 0)))
	for i in 3:
		var light := OmniLight3D.new()
		light.light_energy = 1.6
		light.omni_range = 5.0
		light.shadow_enabled = false
		add_child(light)
		_lights.append(light)
