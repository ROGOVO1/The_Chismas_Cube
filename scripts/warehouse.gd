class_name Warehouse
extends Node3D
## Santa's warehouse: a huge, dark steel shed. Cubes ordered at the terminal come in
## on a conveyor belt through a hatch in the back wall, wait on the station to be
## solved, then ride another belt out through the "TO SANTA" hatch in the left wall.
## Around them: pallet racks, a forklift, barrels, a fire in a drum, hanging chains,
## flickering lamps, a dead Christmas tree... and a counter that never stops.
## Beyond the racks, the elves' side: workbenches, bunk beds, pallets of presents.
## The elves themselves live in elf_crew.gd. In the front right corner, the people of
## the last night stand where they stood when the clock stopped (last_night.gd). One of
## them walked out: Benji Pell waits just inside the door (benji.gd).
##
## Frame: the floor is at y = 0, the warehouse goes from x = -10 to 26 and from
## z = -11 to 11. The roll-up door is in the front wall (z = +11), at x = 0. The cube
## side (station, belts, terminal) is around x = 0; the elves work beyond x = 10.

enum StationState { EMPTY, BUSY, READY }

const X_MIN := -10.0    ## the middle of the left wall (the "TO SANTA" hatch)
const X_MAX := 26.0     ## the middle of the right wall (on the elves' side)
const WIDTH := X_MAX - X_MIN      ## 36 m along x
const CENTER_X := (X_MIN + X_MAX) / 2.0
const DEPTH := 22.0     ## z
const HEIGHT := 7.0     ## height of the walls (the roof rests on them)
const WALL := 0.3       ## wall thickness
const FLOOR := 0.02     ## top of the concrete floor
const WALL_COLOR := Color(0.2, 0.23, 0.26)
const DOOR_WIDTH := 3.6
const DOOR_HEIGHT := 4.0
const SHUTTER_BOTTOM := 3.1  ## the roll-up door is stuck half open
const HATCH_WIDTH := 1.9
const HATCH_HEIGHT := 2.8
const ANNEX_HEIGHT := 3.0    ## the small sheds behind the hatches
const FRAME := 0.1           ## width of the steel frames around the openings
const BAND_HEIGHT := 1.2     ## concrete band along the bottom of the walls, inside
const LAMP_Y := 5.2

const BELT_TOP := 1.0
const BELT_SPEED := 2.0  ## m/s
const IN_BELT := 0
const OUT_BELT := 1
## The station: the cube waits above its top.
const STATION_TOP := Vector3(0, BELT_TOP, -1.0)
## Ordered cubes start here, hidden in the shed behind the back wall.
const IN_START := Vector3(0, BELT_TOP, -12.5)
## Where the hatches are (the middle of the wall): cubes come in through the back
## wall and leave through the left wall.
const IN_HATCH_Z := -11.0
const OUT_HATCH_X := X_MIN
const SCRAP_BIN := Vector3(1.7, FLOOR, -0.4)
const TERMINAL_POS := Vector3(3.4, FLOOR, 1.0)
## The middle of the terminal's screen (what the elf has to look at)
const TERMINAL_SCREEN := Vector3(3.4, 1.29, 1.14)
const BURN_BARREL := Vector3(-5.5, FLOOR, 6.5)
## The solve camera never goes higher than this (the lamps hang above).
const CAMERA_CEILING := 4.4

## The other lamps: [x, z, kind]. kind: 0 = steady, 1 = flickering, 2 = dead.
const LAMPS := [
	[0.0, 7.0, 0], [6.5, 6.5, 0], [-6.5, 1.5, 0], [7.0, -2.0, 1], [7.0, -8.0, 0],
	[-6.5, -6.5, 1], [-6.5, 6.0, 2], [2.5, -7.0, 2],
	# The elves' side: above the workbenches, the bunks, the pallets and the racks
	[13.0, 2.4, 0], [19.0, 2.4, 1], [13.0, -3.6, 0], [19.0, -3.6, 0], [17.5, -8.2, 1],
	[22.0, 8.5, 0], [23.0, -1.0, 2], [11.0, -8.5, 2],
	# Above the last night (last_night.gd), hanging from the cross beam
	[14.5, 8.75, 1],
]
const LAMP_WARM := Color(1.0, 0.86, 0.66)
## The exhaust fans in the walls: [the middle of the fan, on the inner face of a wall;
## the way it faces (rotation around y); size; kind]. kind: 0 = runs, 1 = dying (it stops,
## then starts again with a clunk), 2 = runs with daylight behind it (its blades cast
## moving shadows across the floor).
const FANS := [
	[Vector3(25.85, 3.6, 6.6), -90.0, 1.3, 2],
	[Vector3(25.85, 5.6, -4.0), -90.0, 1.2, 0],
	[Vector3(-6.5, 3.7, -10.85), 0.0, 1.2, 1],
	[Vector3(-9.85, 3.7, 6.0), 90.0, 1.2, 0],
	[Vector3(15.0, 4.2, -10.85), 0.0, 1.2, 0],
]
## Turns a second. With 4 blades, that is 2.4 "whoom"s a second, like the "vent" sound.
const FAN_SPEED := 0.6
const FAN_VOLUME := -7.0

## The elves' side (elf_crew.gd says where the elves stand to use all this).
## Workbenches: their middle (they are long along x).
const BENCHES := [Vector3(13.0, 0, 2.4), Vector3(19.0, 0, 2.4), Vector3(13.0, 0, -3.6), Vector3(19.0, 0, -3.6)]
## Bunk beds against the back wall: their middle.
const BUNKS := [Vector3(12.0, 0, -10.33), Vector3(17.5, 0, -10.33), Vector3(20.2, 0, -10.33),
	Vector3(22.9, 0, -10.33)]
## Pallets of presents waiting to be put away: their middle.
const PICKUPS := [Vector3(20.8, 0, 9.5), Vector3(23.2, 0, 9.5)]
## The rack against the right wall, where the presents go: its middle (x) and the
## middle of each of its bays (z).
const SHELF_X := 25.2
const SHELF_BAYS := [3.05, 0.35, -2.35, -5.05]
const LAMP_RED := Color(1.0, 0.22, 0.15)

var _rng := RandomNumberGenerator.new()
var _lamps: Array[Dictionary] = []
var _garland: Array[StandardMaterial3D] = []
var _garland_colors: Array[Color] = []
var _belts: Array[Dictionary] = []
var _strips: Array = [[], []]  ## the rubber strips of each hatch (pivots)
var _hatch_sounds: Array[AudioStreamPlayer3D] = []
var _station_ring: StandardMaterial3D
var _station_state := StationState.EMPTY
var _beacon: StandardMaterial3D
var _beacon_light: OmniLight3D
var _flash := 0.0
var _exit_sign: StandardMaterial3D
var _screen: Label3D
var _screen_glass: StandardMaterial3D
var _screen_text := ""
var _screen_glitch := 0.0
var _next_glitch := 8.0
var _counter: Label3D
var _shown_deliveries := -1
var _fire_light: OmniLight3D
var _flames: Array = []
var _chains: Array[Node3D] = []
var _fans: Array[Dictionary] = []
var _tint := Color.BLACK             ## the color the lamps were last given
var _garland_on: Array[int] = []     ## each garland color: -1 unknown, 0 off, 1 on
var _garland_red := -1               ## the garland turned red? (-1: unknown)
var crew: ElfCrew  ## The elves
var last_night: LastNight  ## The people who never left (front right corner)
var benji: Benji  ## The one who walked out (inside, right of the door): he helps with the cubes
var _time := 0.0


func _ready() -> void:
	_rng.seed = 1124
	_build_floor()
	_build_walls()
	_build_roof()
	_build_frame()
	_build_lamps()
	_build_garland()
	_build_belts()
	_build_station()
	_build_storage()
	_build_corner()
	_build_elf_floor()
	_build_signs()
	_build_exterior()
	_build_fans()
	_build_darkness()
	set_station_state(StationState.EMPTY)
	Sound.make_3d("fire", self, BURN_BARREL + Vector3(0, 0.9, 0), -4.0, 1.5, 12.0)
	# Thousands of little pieces -> a few big meshes. What is inside the walls and what
	# is outside are kept apart: the walls hide one from the other.
	Optimize.world(self, func(p: Vector3) -> int: return 1 if contains(p) else 0)
	crew = ElfCrew.new()
	add_child(crew)
	last_night = LastNight.new()
	add_child(last_night)
	benji = Benji.new()
	add_child(benji)


## Is this point inside the warehouse walls?
static func contains(p: Vector3) -> bool:
	return p.x > X_MIN and p.x < X_MAX and absf(p.z) < DEPTH / 2.0


## The boxes where falling snow must stop: the warehouse up to the snow on its roof,
## and the two sheds behind the hatches.
static func snow_shelters() -> Array[AABB]:
	var top := HEIGHT + 0.45
	var shed := ANNEX_HEIGHT + 0.25
	var outer_z := DEPTH / 2.0 + WALL / 2.0
	var boxes: Array[AABB] = [
		AABB(Vector3(X_MIN - 0.3, 0, -DEPTH / 2.0 - 0.3), Vector3(WIDTH + 0.6, top, DEPTH + 0.6)),
		AABB(Vector3(-1.3, 0, -outer_z - 2.3), Vector3(2.6, shed, 2.3)),
		AABB(Vector3(X_MIN - WALL / 2.0 - 2.3, 0, STATION_TOP.z - 1.3), Vector3(2.3, shed, 2.6)),
	]
	return boxes


# --- What the game can ask the warehouse to do -------------------------------------

## Starts or stops a conveyor belt (IN_BELT or OUT_BELT).
func set_belt(belt: int, on: bool) -> void:
	var b: Dictionary = _belts[belt]
	b["running"] = on
	var s: AudioStreamPlayer3D = b["sound"]
	if on and not s.playing:
		s.play()
	elif not on:
		s.stop()


## A cube goes through a hatch: its rubber strips swing out of the way, stay up for
## `hold` seconds, then fall back and wobble.
func swing_strips(belt: int, hold: float) -> void:
	_hatch_sounds[belt].play()
	# Seen from the wall, the inside is toward local -Z: a positive angle pushes the
	# strips inward (a cube coming in), a negative one outward (a cube leaving).
	var dir := 1.0 if belt == IN_BELT else -1.0
	for p: Node3D in _strips[belt]:
		var t := create_tween()
		t.tween_property(p, "rotation:x", deg_to_rad(_rng.randf_range(74.0, 84.0)) * dir, 0.18) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_interval(hold)
		t.tween_property(p, "rotation:x", 0.0, 1.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## The red beacon above the "TO SANTA" hatch flashes: a cube has been delivered.
func flash_delivery() -> void:
	_flash = 1.8


## The light ring of the station: red = empty, amber = a cube is moving, green = ready.
func set_station_state(state: StationState) -> void:
	_station_state = state


# --- Floor ---------------------------------------------------------------------------

func _build_floor() -> void:
	var concrete := Props.mat(Color(0.26, 0.26, 0.27), 0.9)
	Props.box(self, Vector3(WIDTH + WALL - 0.02, 0.02, DEPTH + WALL - 0.02), Vector3(CENTER_X, 0.01, 0), concrete)
	# Expansion joints every 4 m (the ones along z are a little higher, so the
	# crossings never flicker)
	var joint := Props.mat(Color(0.13, 0.13, 0.14), 1.0)
	for i in range(-2, 3):
		Props.box(self, Vector3(WIDTH - 0.02, 0.002, 0.03), Vector3(CENTER_X, 0.021, i * 4.0), joint)
	for i in range(-2, 7):
		Props.box(self, Vector3(0.03, 0.004, DEPTH - 0.02), Vector3(i * 4.0, 0.021, 0), joint)
	# Oil stains, away from the joints
	var oil := Props.mat(Color(0.09, 0.08, 0.07), 0.25)
	for s in [[Vector2(-2.0, 6.0), 0.5], [Vector2(6.0, 6.0), 0.7], [Vector2(2.2, -6.0), 0.45],
			[Vector2(-6.0, 2.0), 0.6], [Vector2(18.0, -6.0), 0.55], [Vector2(14.0, 6.0), 0.4]]:
		var p: Vector2 = s[0]
		var r: float = s[1]
		var stain := Props.cylinder(self, r, r, 0.002, Vector3(p.x, 0.021, p.y), oil, Vector3.ZERO, 20)
		stain.scale = Vector3(1.0, 1.0, 0.7)
	# Yellow safety paint (the highest of all the floor marks)
	var paint := Props.mat(Props.SAFETY_YELLOW, 0.7)
	Props.box(self, Vector3(0.1, 0.004, 8.8), Vector3(1.3, 0.022, -6.45), paint)    # along the incoming belt
	Props.box(self, Vector3(8.9, 0.004, 0.1), Vector3(-5.35, 0.022, 0.15), paint)   # along the outgoing belt
	var ring := Props.torus(self, 0.8, 0.9, Vector3(STATION_TOP.x, 0.022, STATION_TOP.z), paint)
	ring.scale.y = 0.04
	# A dashed line where the elves' side begins, and a warning painted on the floor
	var z2 := -9.8
	while z2 < 9.9:
		Props.box(self, Vector3(0.1, 0.004, 0.6), Vector3(10.4, 0.022, z2 + 0.3), paint)
		z2 += 1.0
	Props.text(self, "ELVES ONLY", 64, Props.SAFETY_YELLOW, Vector3(11.2, 0.026, 8.2), 0.006, true,
		Vector3(-90, -90, 0))
	# A dashed walkway from the door to the station
	var z := 10.4
	while z > 1.4:
		for x in [-1.5, 1.5]:
			Props.box(self, Vector3(0.1, 0.004, 0.6), Vector3(x, 0.022, z - 0.3), paint)
		z -= 1.0


# --- Walls ------------------------------------------------------------------------

func _build_walls() -> void:
	var hz := DEPTH / 2.0
	var steel := Props.mat(Props.STEEL, 0.5, 0.6)
	var yellow := Props.mat(Props.SAFETY_YELLOW, 0.6, 0.2)
	# Each wall is built with its outside toward local +Z; u runs along local X.
	# Front wall (z = +11): the roll-up door, at x = 0. Here u = x - CENTER_X.
	# The concrete bands of the front and back walls stop at the bands of the side walls.
	var band_x := WIDTH / 2.0 - WALL / 2.0 - 0.04
	var door_u := -CENTER_X
	var front := _wall(Vector3(CENTER_X, 0, hz), WIDTH + WALL, 0.0,
		{"u": door_u, "width": DOOR_WIDTH, "top": DOOR_HEIGHT, "frame": steel}, [door_u - 2.9, door_u + 2.9], band_x)
	_build_shutter(front, door_u)
	# Back wall (z = -11): the hatch the cubes come in through, at x = 0. Here u = CENTER_X - x.
	var back := _wall(Vector3(CENTER_X, 0, -hz), WIDTH + WALL, 180.0,
		{"u": CENTER_X, "width": HATCH_WIDTH, "top": HATCH_HEIGHT, "frame": yellow},
		[CENTER_X - 1.45, CENTER_X + 1.45], band_x)
	_strips[IN_BELT] = _strip_curtain(back, CENTER_X)
	# Left wall (x = -10): the hatch "TO SANTA". Here u = z.
	var left := _wall(Vector3(X_MIN, 0, 0), DEPTH - WALL, -90.0,
		{"u": STATION_TOP.z, "width": HATCH_WIDTH, "top": HATCH_HEIGHT, "frame": yellow},
		[STATION_TOP.z - 1.45, STATION_TOP.z + 1.45], hz)
	_strips[OUT_BELT] = _strip_curtain(left, STATION_TOP.z)
	# Right wall (x = +26): no opening. Here u = -z.
	_wall(Vector3(X_MAX, 0, 0), DEPTH - WALL, 90.0, {}, [], hz)


## A wall with (at most) one opening that goes down to the floor.
## rib_gap = [from, to]: no corrugation ribs outside between these two u.
## band_limit: the concrete band inside stops at u = +/- band_limit.
func _wall(pos: Vector3, length: float, rot_y: float, opening: Dictionary, rib_gap: Array,
		band_limit: float) -> Node3D:
	var g := Props.group(self, pos, rot_y)
	var metal := Props.mat(WALL_COLOR, 0.6, 0.3)
	if opening.is_empty():
		_wall_piece(g, -length / 2.0, length / 2.0, 0.0, HEIGHT, metal, band_limit)
	else:
		# The sheet metal stops where the steel frame starts (their faces never overlap)
		var u: float = opening["u"]
		var w: float = opening["width"]
		var top: float = opening["top"]
		var left := u - w / 2.0 - FRAME
		var right := u + w / 2.0 + FRAME
		_wall_piece(g, -length / 2.0, left, 0.0, HEIGHT, metal, band_limit)
		_wall_piece(g, left, right, top + FRAME, HEIGHT, metal, band_limit)
		_wall_piece(g, right, length / 2.0, 0.0, HEIGHT, metal, band_limit)
		_opening_frame(g, opening)
	# Corrugated sheet metal outside: a rib every 0.8 m
	var rib := Props.mat(WALL_COLOR.lightened(0.08), 0.55, 0.35)
	var rib_u := -length / 2.0 + 0.4
	while rib_u < length / 2.0 - 0.2:
		if rib_gap.is_empty() or rib_u < rib_gap[0] or rib_u > rib_gap[1]:
			Props.box(g, Vector3(0.05, HEIGHT, 0.04), Vector3(rib_u, HEIGHT / 2.0, WALL / 2.0 + 0.02), rib)
		rib_u += 0.8
	return g


func _wall_piece(g: Node3D, u0: float, u1: float, y0: float, y1: float, material: Material,
		band_limit: float) -> void:
	if u1 - u0 < 0.01 or y1 - y0 < 0.01:
		return
	var size := Vector3(u1 - u0, y1 - y0, WALL)
	var pos := Vector3((u0 + u1) / 2.0, (y0 + y1) / 2.0, 0)
	Props.box(g, size, pos, material)
	Props.solid_box(g, size, pos)
	# What is behind it is not drawn (a little smaller and thinner than the wall, so it
	# never hides what stands against it)
	if size.x > 0.3 and size.y > 0.3:
		Props.occluder(g, Vector3(size.x - 0.1, size.y - 0.1, WALL * 0.5), pos)
	# A concrete band along the bottom, inside
	var a := maxf(u0, -band_limit)
	var b := minf(u1, band_limit)
	if y0 == 0.0 and b - a > 0.01:
		Props.box(g, Vector3(b - a, BAND_HEIGHT, 0.04), Vector3((a + b) / 2.0, BAND_HEIGHT / 2.0, -WALL / 2.0 - 0.02),
			Props.mat(Color(0.32, 0.32, 0.33), 0.95))


## A steel frame around an opening (in the gap left in the sheet metal), sticking out
## a little on both sides of the wall.
func _opening_frame(g: Node3D, o: Dictionary) -> void:
	var u: float = o["u"]
	var w: float = o["width"]
	var top: float = o["top"]
	var frame: Material = o["frame"]
	var depth := WALL + 0.06
	Props.box(g, Vector3(w + FRAME * 2.0, 0.1, depth), Vector3(u, top + 0.05, 0), frame)
	for side in [-1, 1]:
		Props.box(g, Vector3(FRAME, top, depth), Vector3(u + side * (w + FRAME) / 2.0, top / 2.0, 0), frame)


## Rubber strips hanging in a hatch. Returns their pivots (at the top), to swing them.
func _strip_curtain(g: Node3D, u: float) -> Array:
	var rubber := Props.mat(Color(0.12, 0.13, 0.13), 0.5)
	var length := HATCH_HEIGHT - (BELT_TOP + 0.1)  # they stop just above the belt
	var n := 8
	var strip_w := (HATCH_WIDTH - 0.02 * (n - 1)) / n
	var pivots := []
	for i in n:
		var p := Optimize.moving(Props.group(g, Vector3(u - HATCH_WIDTH / 2.0 + strip_w / 2.0 + i * (strip_w + 0.02), HATCH_HEIGHT, 0)))
		Props.box(p, Vector3(strip_w, length, 0.012), Vector3(0, -length / 2.0, 0), rubber)
		pivots.append(p)
	# The bar they hang from
	Props.box(g, Vector3(HATCH_WIDTH, 0.06, 0.06), Vector3(u, HATCH_HEIGHT - 0.03, 0), Props.mat(Props.STEEL, 0.5, 0.6))
	return pivots


## The roll-up door, stuck half open, and the drum it rolls onto (inside, above the door).
## u: where the door is along the wall.
func _build_shutter(g: Node3D, u: float) -> void:
	var slats := Props.mat(Color(0.3, 0.32, 0.34), 0.5, 0.5)
	var h := DOOR_HEIGHT - SHUTTER_BOTTOM
	Props.box(g, Vector3(DOOR_WIDTH, h, 0.05), Vector3(u, SHUTTER_BOTTOM + h / 2.0, 0), slats)
	Props.occluder(g, Vector3(DOOR_WIDTH - 0.1, h - 0.1, 0.02), Vector3(u, SHUTTER_BOTTOM + h / 2.0, 0))
	var groove := Props.mat(Color(0.2, 0.21, 0.22), 0.6, 0.5)
	var y := SHUTTER_BOTTOM + 0.15
	while y < DOOR_HEIGHT - 0.05:
		Props.box(g, Vector3(DOOR_WIDTH, 0.025, 0.06), Vector3(u, y, 0), groove)
		y += 0.15
	# The bottom bar sticks out below the slats (its underside is the lowest face)
	Props.box(g, Vector3(DOOR_WIDTH, 0.06, 0.08), Vector3(u, SHUTTER_BOTTOM + 0.01, 0), Props.mat(Props.STEEL, 0.5, 0.6))
	Props.box(g, Vector3(0.25, 0.04, 0.03), Vector3(u, SHUTTER_BOTTOM + 0.01, 0.055), Props.mat(Props.SAFETY_YELLOW, 0.5))
	Props.box(g, Vector3(DOOR_WIDTH + 0.3, 0.5, 0.45), Vector3(u, DOOR_HEIGHT + 0.35, -WALL / 2.0 - 0.225),
		Props.mat(Props.STEEL, 0.5, 0.6))


# --- Roof and steel frame -----------------------------------------------------------

func _build_roof() -> void:
	Props.box(self, Vector3(WIDTH + 0.6, 0.3, DEPTH + 0.6), Vector3(CENTER_X, HEIGHT + 0.15, 0),
		Props.mat(Color(0.11, 0.11, 0.12), 0.9))
	Props.box(self, Vector3(WIDTH + 0.5, 0.15, DEPTH + 0.5), Vector3(CENTER_X, HEIGHT + 0.375, 0), Props.mat(Props.SNOW, 1.0))
	# Icicles along the front edge
	var ice := Props.mat(Color(0.8, 0.9, 1.0), 0.1, 0.1)
	var x := X_MIN + 0.2
	while x < X_MAX:
		var h := _rng.randf_range(0.15, 0.55)
		Props.cylinder(self, 0.035, 0.0, h, Vector3(x, HEIGHT - h / 2.0, DEPTH / 2.0 + 0.24), ice, Vector3.ZERO, 6)
		x += _rng.randf_range(0.5, 1.4)


func _build_frame() -> void:
	var steel := Props.mat(Props.STEEL, 0.5, 0.6)
	var left_x := X_MIN + WALL / 2.0          # -9.85, the inner face of the left wall
	var inner_w := WIDTH - WALL                # from one side wall to the other
	var inner_z := DEPTH / 2.0 - WALL / 2.0   # 10.85
	# Three girders along z, held by columns (on the elves' side, out of their aisles)
	for x in [-5.0, 5.0, 15.0]:
		Props.box(self, Vector3(0.3, 0.5, inner_z * 2.0), Vector3(x, HEIGHT - 0.5, 0), steel)
	for c in [Vector2(-5.0, -5.5), Vector2(-5.0, 3.0), Vector2(5.0, -5.5), Vector2(5.0, 3.0),
			Vector2(15.0, -4.0), Vector2(15.0, 4.5)]:
		_column(Vector3(c.x, 0, c.y), HEIGHT - 0.75)
	# Cross beams right under the roof, every 3.5 m
	for i in 6:
		Props.box(self, Vector3(inner_w, 0.25, 0.2), Vector3(CENTER_X, HEIGHT - 0.125, -8.75 + i * 3.5), steel)
	# Pipes along the left wall and the back wall, held by straps
	var pipe := Props.mat(Color(0.32, 0.2, 0.14), 0.6, 0.5)
	var pipe2 := Props.mat(Color(0.25, 0.27, 0.24), 0.6, 0.5)
	Props.cylinder(self, 0.1, 0.1, inner_z * 2.0, Vector3(left_x + 0.2, 6.0, 0), pipe, Vector3(90, 0, 0), 12)
	Props.cylinder(self, 0.06, 0.06, inner_z * 2.0, Vector3(left_x + 0.12, 5.65, 0), pipe2, Vector3(90, 0, 0), 10)
	Props.cylinder(self, 0.1, 0.1, inner_w, Vector3(CENTER_X, 5.3, -inner_z + 0.2), pipe, Vector3(0, 0, 90), 12)
	for i in 7:
		var z := -9.0 + i * 3.0
		Props.box(self, Vector3(0.3, 0.03, 0.05), Vector3(left_x + 0.15, 5.885, z), steel)
		Props.box(self, Vector3(0.18, 0.03, 0.05), Vector3(left_x + 0.09, 5.575, z), steel)
	for i in 12:
		Props.box(self, Vector3(0.05, 0.03, 0.3), Vector3(-7.5 + i * 3.0, 5.185, -inner_z + 0.15), steel)


func _column(pos: Vector3, h: float) -> void:
	Props.box(self, Vector3(0.3, h, 0.3), pos + Vector3(0, h / 2.0, 0), Props.mat(Props.STEEL, 0.5, 0.6))
	Props.box(self, Vector3(0.5, 0.03, 0.5), pos + Vector3(0, FLOOR + 0.015, 0), Props.mat(Props.STEEL, 0.5, 0.6))
	# A yellow guard with black stripes at the bottom (forklifts...)
	Props.box(self, Vector3(0.36, 1.0, 0.36), pos + Vector3(0, 0.5, 0), Props.mat(Props.SAFETY_YELLOW, 0.7))
	for y in [0.2, 0.5, 0.8]:
		Props.box(self, Vector3(0.37, 0.1, 0.37), pos + Vector3(0, y, 0), Props.mat(Color(0.05, 0.05, 0.05), 0.8))
	Props.solid_box(self, Vector3(0.36, h, 0.36), pos + Vector3(0, h / 2.0, 0))


# --- Lights -----------------------------------------------------------------------

func _build_lamps() -> void:
	# Above the station: brighter, narrower, with shadows
	var main := Props.industrial_lamp(self, Vector3(STATION_TOP.x, LAMP_Y, STATION_TOP.z), HEIGHT, true, true)
	var spot: SpotLight3D = main["light"]
	spot.spot_angle = 32.0
	_add_lamp(main, 0, 7.0)
	for l in LAMPS:
		var x: float = l[0]
		var z: float = l[1]
		var kind: int = l[2]
		var lamp := Props.industrial_lamp(self, Vector3(x, LAMP_Y, z), HEIGHT, kind != 2)
		if kind != 2:
			_add_lamp(lamp, kind, 4.0)


func _add_lamp(lamp: Dictionary, kind: int, energy: float) -> void:
	var light: SpotLight3D = lamp["light"]
	light.light_energy = energy
	var entry := {"light": light, "bulb": lamp["bulb"], "kind": kind, "energy": energy,
		"glitch": 0.0, "next": _rng.randf_range(2.0, 8.0)}
	# Flickering lamps buzz when they go out
	if kind == 1:
		var node: Node3D = lamp["node"]
		entry["buzz"] = _sound_player("buzz", self, node.position, -6.0)
	_lamps.append(entry)


## A string of Christmas lights along the front wall. Some bulbs are dead.
func _build_garland() -> void:
	for c in [Color.RED, Color.GREEN, Color.GOLD, Color.DODGER_BLUE]:
		_garland.append(Props.glow(c, 2.5, true))
		_garland_colors.append(c)
		_garland_on.append(-1)
	var dead := Props.mat(Color(0.3, 0.3, 0.3), 0.4)
	var socket := Props.mat(Color(0.05, 0.2, 0.08))
	var wire := Props.mat(Color(0.04, 0.12, 0.05))
	var z := DEPTH / 2.0 - WALL / 2.0 - 0.25
	var top := 5.3   # below the pipes of the left wall
	var left_end := X_MIN + 0.5
	var span := WIDTH - 1.0
	var swags := 11
	var count := 77
	var prev := Vector3.ZERO
	var k := 0
	for i in count + 1:
		var x := left_end + i * span / count
		var t := fmod((x - left_end) / (span / swags), 1.0)
		var p := Vector3(x, top - 0.45 * sin(t * PI), z)
		if i > 0:
			Props.limb(self, prev + Vector3(0, 0.07, 0), p + Vector3(0, 0.07, 0), 0.006, wire)
		prev = p
		Props.sphere(self, 0.025, p + Vector3(0, 0.06, 0), socket)
		if _rng.randf() < 0.3:
			Props.sphere(self, 0.05, p, dead)
		else:
			Props.sphere(self, 0.05, p, _garland[k % _garland.size()])
			k += 1
	# Tied to the side walls
	Props.limb(self, Vector3(X_MIN + WALL / 2.0, top + 0.07, z), Vector3(left_end, top + 0.07, z), 0.006, wire)
	Props.limb(self, Vector3(X_MAX - WALL / 2.0, top + 0.07, z), Vector3(left_end + span, top + 0.07, z), 0.006, wire)


# --- Fans -------------------------------------------------------------------------------

func _build_fans() -> void:
	for f in FANS:
		var pos: Vector3 = f[0]
		var rot_y: float = f[1]
		var size: float = f[2]
		var kind: int = f[3]
		_build_fan(pos, rot_y, size, kind)


## A big exhaust fan in a wall: a steel box, a dark duct, four blades and a grille.
## pos is on the inner face of the wall; the fan faces local +Z (into the room).
func _build_fan(pos: Vector3, rot_y: float, size: float, kind: int) -> void:
	var g := Props.group(self, pos, rot_y)
	var steel := Props.mat(Color(0.2, 0.22, 0.23), 0.55, 0.6)
	var motor := Props.mat(Color(0.12, 0.13, 0.13), 0.5, 0.6)
	var half := size / 2.0
	var side := 0.07    # thickness of the box's sides
	var depth := 0.42   # how far the box sticks out (it starts 12 mm off the wall)
	var inner := half - side
	var front := 0.012 + depth
	# The back of the duct: black... except behind the fan with daylight: a pale glow
	var back: Material = Props.glow(Color(0.62, 0.72, 0.85), 1.3) if kind == 2 \
		else Props.mat(Color(0.015, 0.015, 0.018), 1.0)
	Props.box(g, Vector3(inner * 2.0, inner * 2.0, 0.02), Vector3(0, 0, 0.022), back)
	for s in [-1, 1]:
		Props.box(g, Vector3(size, side, depth), Vector3(0, s * (half - side / 2.0), 0.012 + depth / 2.0), steel)
		Props.box(g, Vector3(side, inner * 2.0, depth), Vector3(s * (half - side / 2.0), 0, 0.012 + depth / 2.0), steel)
	# The motor, held by two struts (one a little thicker: their faces never meet)
	Props.box(g, Vector3(inner * 2.0, 0.05, 0.03), Vector3(0, 0, 0.08), steel)
	Props.box(g, Vector3(0.05, inner * 2.0, 0.036), Vector3(0, 0, 0.08), steel)
	Props.cylinder(g, 0.1, 0.1, 0.16, Vector3(0, 0, 0.12), motor, Vector3(90, 0, 0), 16)
	Props.cylinder(g, 0.03, 0.03, 0.08, Vector3(0, 0, 0.23), steel, Vector3(90, 0, 0), 8)
	# The blades turn around local Z
	var pivot := Optimize.moving(Props.group(g, Vector3(0, 0, 0.27)))
	var blade := Props.mat(Color(0.34, 0.32, 0.29), 0.6, 0.5)
	var length := inner - 0.16
	for i in 4:
		var arm := Props.group(pivot, Vector3.ZERO)
		arm.rotation_degrees.z = 45.0 + i * 90.0
		Props.box(arm, Vector3(0.2, length, 0.014), Vector3(0, 0.07 + length / 2.0, 0), blade, Vector3(0, 28, 0))
	Props.sphere(pivot, 0.11, Vector3.ZERO, motor, Vector3(1, 1, 0.6))
	# A ring around the blades, and the grille in front
	Props.torus(g, inner - 0.06, inner - 0.005, Vector3(0, 0, front - 0.07), steel, Vector3(90, 0, 0))
	var bar := Props.mat(Color(0.16, 0.17, 0.17), 0.5, 0.6)
	var y := -inner + 0.06
	while y < inner - 0.03:
		Props.cylinder(g, 0.008, 0.008, inner * 2.0 + 0.02, Vector3(0, y, front - 0.022), bar, Vector3(0, 0, 90), 6)
		y += 0.09
	for x in [-inner / 2.0, inner / 2.0]:
		Props.cylinder(g, 0.008, 0.008, inner * 2.0 + 0.02, Vector3(x, 0, front - 0.035), bar, Vector3.ZERO, 6)
	# Years of grime, running down the wall below it
	Props.box(g, Vector3(size * 0.45, 0.9, 0.004), Vector3(0, -half - 0.45, 0.004), Props.mat(Color(0.11, 0.1, 0.08), 0.95))
	if kind == 2:
		# Daylight comes in behind the blades: their shadows sweep the floor
		var day := SpotLight3D.new()
		day.light_color = Color(0.7, 0.8, 1.0)
		day.light_energy = 2.5
		day.spot_range = 11.0
		day.spot_angle = 30.0
		day.shadow_enabled = true
		day.position = Vector3(0, 0.28, 0.13)  # behind the blades, above the motor
		day.rotation_degrees = Vector3(-35.0, 180.0, 0)  # into the room, and down
		g.add_child(day)
	# Its heavy drone (each fan a little different, so they never sound in step)
	var pitch := _rng.randf_range(0.93, 1.07)
	var drone := _sound_player("vent", self, g.transform * Vector3(0, 0, 0.3), FAN_VOLUME)
	drone.unit_size = 4.0
	drone.max_distance = 20.0
	drone.pitch_scale = pitch
	if drone.stream:
		drone.play(_rng.randf_range(0.0, drone.stream.get_length()))
	var entry := {"pivot": pivot, "kind": kind, "base": FAN_SPEED * pitch, "speed": FAN_SPEED * pitch,
		"sound": drone, "dying": false, "next": _rng.randf_range(5.0, 10.0)}
	if kind == 1:
		entry["clunk"] = _sound_player("clunk", self, g.transform * Vector3(0, 0, 0.3), 0.0)
	_fans.append(entry)


## The inside of the warehouse gets its own, very dark ambient light (the sky does not
## light it any more).
func _build_darkness() -> void:
	var probe := ReflectionProbe.new()
	probe.size = Vector3(WIDTH - 0.4, HEIGHT, DEPTH - 0.4)
	probe.position = Vector3(CENTER_X, HEIGHT / 2.0, 0)
	probe.interior = true
	probe.box_projection = true
	probe.blend_distance = 0.5
	probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	probe.ambient_color = Color(0.05, 0.05, 0.07)
	probe.ambient_color_energy = 1.0
	add_child(probe)


# --- Conveyor belts and station ---------------------------------------------------------

func _build_belts() -> void:
	# Incoming: from the shed behind the back wall to the station
	_belts.append(_belt(Vector3(0, 0, -13.0), 0.0, 11.1, 1.6, IN_HATCH_Z + 13.0, 9.9))
	# Outgoing: from the station to the shed behind the left wall
	_belts.append(_belt(Vector3(-0.75, 0, STATION_TOP.z), -90.0, 11.35, 1.5, -0.75 - OUT_HATCH_X, 2.2))
	_hatch_sounds.append(_sound_player("hatch", self, Vector3(0, 1.8, IN_HATCH_Z + 0.4), 0.0))
	_hatch_sounds.append(_sound_player("hatch", self, Vector3(OUT_HATCH_X + 0.4, 1.8, STATION_TOP.z), 0.0))


## A conveyor belt that starts at `start` and runs toward its local +Z.
## wall_at: where it goes through a wall (no legs there); motor_at: where its motor is.
func _belt(start: Vector3, rot_y: float, length: float, width: float, wall_at: float,
		motor_at: float) -> Dictionary:
	var g := Props.group(self, start, rot_y)
	var rubber := Props.mat(Color(0.07, 0.07, 0.075), 0.7)
	var steel := Props.mat(Props.STEEL, 0.5, 0.6)
	var hw := width / 2.0
	Props.box(g, Vector3(width, 0.06, length), Vector3(0, BELT_TOP - 0.03, length / 2.0), rubber)
	Props.box(g, Vector3(width - 0.1, 0.04, length), Vector3(0, 0.45, length / 2.0), rubber)  # the return side
	for side in [-1, 1]:
		Props.box(g, Vector3(0.08, 0.22, length), Vector3(side * (hw + 0.04), BELT_TOP - 0.06, length / 2.0), steel)
	# Legs every 2 m, never inside the wall
	var z := length - 0.3
	while z > 0.2:
		if absf(z - wall_at) > 0.5:
			for side in [-1, 1]:
				Props.box(g, Vector3(0.08, BELT_TOP - 0.17, 0.08),
					Vector3(side * (hw + 0.04), (BELT_TOP - 0.17) / 2.0, z), steel)
		z -= 2.0
	# Rollers at both ends (their top stays just under the belt)
	for end in [0.0, length]:
		Props.cylinder(g, 0.065, 0.065, width, Vector3(0, BELT_TOP - 0.07, end), steel, Vector3(0, 0, 90), 12)
	# The motor, on the side
	Props.box(g, Vector3(0.32, 0.3, 0.45), Vector3(hw + 0.24, 0.75, motor_at), Props.mat(Color(0.14, 0.28, 0.18), 0.5, 0.4))
	Props.cylinder(g, 0.1, 0.1, 0.2, Vector3(hw + 0.24, 0.75, motor_at - 0.325), steel, Vector3(90, 0, 0), 12)
	# Cleats on the belt: they move when it runs
	var cleat_mat := Props.mat(Color(0.16, 0.16, 0.17), 0.6, 0.4)
	var cleats: Array[Node3D] = []
	var count := int(length / 0.55)
	for i in count:
		cleats.append(Optimize.keep(Props.box(g, Vector3(width - 0.04, 0.012, 0.05),
			Vector3(0, BELT_TOP + 0.006, i * length / count), cleat_mat)))
	Props.solid_box(g, Vector3(width + 0.16, BELT_TOP + 0.05, length), Vector3(0, (BELT_TOP + 0.05) / 2.0, length / 2.0))
	var sound := _sound_player("conveyor", g, Vector3(0, 0.8, length / 2.0), -6.0)
	return {"cleats": cleats, "length": length, "running": false, "offset": 0.0, "sound": sound}


## The station: a steel pedestal level with the belts, with a light ring around its top.
func _build_station() -> void:
	var g := Props.group(self, Vector3(STATION_TOP.x, FLOOR, STATION_TOP.z))
	var steel := Props.mat(Props.STEEL, 0.45, 0.7)
	var h := STATION_TOP.y - FLOOR
	Props.cylinder(g, 0.6, 0.6, 0.06, Vector3(0, 0.03, 0), steel, Vector3.ZERO, 24)
	Props.cylinder(g, 0.22, 0.28, h - 0.12, Vector3(0, h / 2.0, 0), Props.mat(Color(0.45, 0.07, 0.07), 0.5, 0.3),
		Vector3.ZERO, 20)
	Props.cylinder(g, 0.55, 0.55, 0.06, Vector3(0, h - 0.03, 0), steel, Vector3.ZERO, 24)
	_station_ring = Props.glow(Color.RED, 1.0, true)
	Props.torus(g, 0.55, 0.6, Vector3(0, h - 0.03, 0), _station_ring)
	Props.solid_cylinder(g, 0.6, h, Vector3(0, h / 2.0, 0))
	# The terminal, and the bin for scrapped cubes
	var term := Props.terminal(self, TERMINAL_POS)
	_screen = term["screen"]
	_screen_glass = term["glass"]
	Props.scrap_bin(self, SCRAP_BIN, 0.0)


# --- Storage -------------------------------------------------------------------------

func _build_storage() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7041
	# A rack between the cube side and the elves' side, and one along the back wall
	Props.pallet_rack(self, Vector3(9.2, FLOOR, -2.85), -90.0, 5, rng)
	Props.pallet_rack(self, Vector3(5.3, FLOOR, -10.25), 0.0, 2, rng)
	# Behind the belts, out of reach: boxes nobody ever opened...
	Props.box_stack(self, Vector3(-2.2, FLOOR, -9.8), 0.0, 2, rng)
	Props.box_stack(self, Vector3(-3.6, FLOOR, -9.8), 0.0, 3, rng)
	Props.crate(self, Vector3(-5.6, FLOOR, -9.9), 1.0, 12.0)
	Props.crate(self, Vector3(-5.6, FLOOR + 1.016, -9.9), 0.6, -20.0)  # on the top band of the big one
	Props.box_stack(self, Vector3(-6.8, FLOOR, -3.4), 90.0, 2, rng)
	for i in 5:
		Props.pallet(self, Vector3(-8.6, FLOOR + i * 0.125, -5.0), 90.0 + i * 3.0)
	Props.crate(self, Vector3(-3.2, FLOOR, -3.3), 0.8, 25.0)
	_lost_hat(Vector3(-3.25, FLOOR + 0.816, -3.25))
	_tarp()
	# Front right: a forklift and its pallets
	Props.box_stack(self, Vector3(8.6, FLOOR, 9.6), 0.0, 3, rng)
	Props.box_stack(self, Vector3(8.6, FLOOR, 8.3), 0.0, 2, rng)
	Props.forklift(self, Vector3(6.2, FLOOR, 7.2), -131.0)
	# Chains hanging from the cross beams (they sway a little)
	for c in [[Vector3(-3.0, HEIGHT - 0.25, -5.25), 3.4], [Vector3(3.0, HEIGHT - 0.25, -8.75), 3.0],
			[Vector3(7.5, HEIGHT - 0.25, 5.25), 3.6]]:
		_chains.append(Props.chain(self, c[0], c[1]))


## An elf hat, left on top of a crate.
func _lost_hat(pos: Vector3) -> void:
	var hat := Props.group(self, pos, 35.0)
	Props.cylinder(hat, 0.0, 0.12, 0.35, Vector3(0, 0.057, 0), Props.mat(Color(0.1, 0.5, 0.2), 0.9), Vector3(0, 0, 108.9))
	Props.torus(hat, 0.1, 0.15, Vector3(0.1656, 0.1137, 0), Props.mat(Color.WHITE, 1.0), Vector3(0, 0, 108.9))
	Props.sphere(hat, 0.05, Vector3(-0.18, 0.05, 0), Props.mat(Color.WHITE, 1.0))


## Something big under a tarp, in the dark corner. An antler sticks out.
func _tarp() -> void:
	var cloth := Props.mat(Color(0.18, 0.24, 0.28), 0.9)
	Props.sphere(self, 1.0, Vector3(-7.9, 0.3, -9.2), cloth, Vector3(1.1, 0.7, 0.9))
	Props.sphere(self, 0.6, Vector3(-7.4, 0.62, -9.5), cloth, Vector3(1.0, 0.9, 1.1))
	var bone := Props.mat(Color(0.82, 0.76, 0.62), 0.7)
	var base := Vector3(-8.3, 0.85, -9.0)
	var tip := Vector3(-8.65, 1.4, -8.75)
	Props.limb(self, base, tip, 0.025, bone)
	Props.limb(self, base.lerp(tip, 0.55), Vector3(-8.4, 1.35, -8.6), 0.018, bone)
	Props.limb(self, base.lerp(tip, 0.75), Vector3(-8.9, 1.42, -8.95), 0.016, bone)


# --- The elves' side ----------------------------------------------------------------------

func _build_elf_floor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2512
	for i in BENCHES.size():
		var b: Vector3 = BENCHES[i]
		Props.workbench(self, Vector3(b.x, FLOOR, b.z), 0.0, 31 + i)
	# The bunk beds. Some are taken, even now.
	var blankets := [Color(0.2, 0.28, 0.2), Color(0.42, 0.12, 0.1), Color(0.2, 0.28, 0.2), Color(0.25, 0.22, 0.35)]
	var sleepers := [[1], [], [0, 2], []]
	for i in BUNKS.size():
		var b: Vector3 = BUNKS[i]
		Props.bunk_bed(self, Vector3(b.x, FLOOR, b.z), 0.0, blankets[i], sleepers[i])
	for p: Vector3 in PICKUPS:
		Props.box_stack(self, Vector3(p.x, FLOOR, p.z), 0.0, 3, rng)
	Props.pallet_rack(self, Vector3(SHELF_X, FLOOR, -1.0), -90.0, 4, rng)
	var inner_z := DEPTH / 2.0 - WALL / 2.0
	var inner_x := X_MAX - WALL / 2.0
	var dark := Color(0.08, 0.06, 0.04)
	# Above the bunks: a sign, and the days someone counted on the wall
	Props.box(self, Vector3(2.2, 0.3, 0.04), Vector3(17.5, 2.7, -inner_z + 0.02), Props.mat(Props.SAFETY_YELLOW, 0.6))
	Props.text(self, "ELF QUARTERS", 48, dark, Vector3(17.5, 2.7, -inner_z + 0.045), 0.004, true)
	Props.text(self, "IIII IIII IIII IIII IIII IIII\nIIII IIII IIII IIII IIII II", 28, Color(0.36, 0.36, 0.34),
		Vector3(12.0, 2.5, -inner_z + 0.005), 0.004, true)
	# The quota board, on the right wall
	Props.box(self, Vector3(0.04, 1.4, 2.2), Vector3(inner_x - 0.02, 2.3, 8.6), Props.mat(Color(0.07, 0.09, 0.08), 0.9))
	Props.text(self, "DAILY QUOTA: 10 000 CUBES\nTODAY: 9 412\n\nNO TALKING\nNO STOPPING\nNO LEAVING", 32,
		Color(0.85, 0.85, 0.8), Vector3(inner_x - 0.045, 2.3, 8.6), 0.0035, true, Vector3(0, -90, 0))


# --- The front left corner -----------------------------------------------------------------

func _build_corner() -> void:
	Props.dead_tree(self, Vector3(-8.2, FLOOR, 9.2))
	# Old drums, one lying on its side
	Props.barrel(self, Vector3(-9.3, FLOOR, 6.94), Color(0.2, 0.3, 0.45))
	Props.barrel(self, Vector3(-9.3, FLOOR, 6.26), Color(0.5, 0.1, 0.08))
	Props.barrel(self, Vector3(-8.71, FLOOR, 6.6), Color(0.18, 0.3, 0.2))
	Props.barrel(self, Vector3(-7.6, FLOOR + 0.32, 4.6), Color(0.5, 0.1, 0.08), Vector3(0, 30, 90))
	# A fire in a drum. Who lit it?
	var fire := Props.burn_barrel(self, BURN_BARREL)
	_fire_light = fire["light"]
	_flames = fire["flames"]
	# Lockers against the left wall (the concrete band sticks out 4 cm)
	var x := X_MIN + WALL / 2.0 + 0.04 + 0.25
	Props.locker(self, Vector3(x, FLOOR, 0.7), 90.0, "39")
	Props.locker(self, Vector3(x, FLOOR, 1.32), 90.0, "40")
	Props.locker(self, Vector3(x, FLOOR, 1.94), 90.0, "41", true)
	_build_poster(Vector3(X_MIN + WALL / 2.0, 1.9, 3.2), 90.0)
	_build_clock(Vector3(-4.5, 3.4, DEPTH / 2.0 - WALL / 2.0), 180.0)


## A clock on the front wall... stopped at one minute to midnight.
func _build_clock(pos: Vector3, rot_y: float) -> void:
	var g := Props.group(self, pos, rot_y)  # its face toward local +Z
	Props.cylinder(g, 0.3, 0.3, 0.05, Vector3(0, 0, 0.025), Props.mat(Props.STEEL, 0.5, 0.6), Vector3(90, 0, 0), 24)
	Props.cylinder(g, 0.26, 0.26, 0.01, Vector3(0, 0, 0.055), Props.mat(Color(0.85, 0.83, 0.75), 0.7),
		Vector3(90, 0, 0), 24)
	var ink := Props.mat(Color(0.08, 0.06, 0.05), 0.6)
	for i in 12:
		var a := TAU * i / 12.0
		var major := i % 3 == 0
		Props.box(g, Vector3(0.015, 0.05 if major else 0.03, 0.006),
			Vector3(sin(a), cos(a), 0) * 0.215 + Vector3(0, 0, 0.063), ink, Vector3(0, 0, -rad_to_deg(a)))
	_clock_hand(g, 0.13, 0.018, -0.5, 0.069, ink)  # hours: almost midnight
	_clock_hand(g, 0.2, 0.012, -6.0, 0.075, ink)   # minutes: 59
	Props.sphere(g, 0.018, Vector3(0, 0, 0.075), Props.mat(Props.GOLD, 0.3, 0.8))


func _clock_hand(g: Node3D, length: float, width: float, angle_deg: float, z: float, material: Material) -> void:
	var a := deg_to_rad(angle_deg)
	Props.box(g, Vector3(width, length, 0.006), Vector3(sin(a), cos(a), 0) * length / 2.0 + Vector3(0, 0, z),
		material, Vector3(0, 0, -angle_deg))


## An "EMPLOYEE OF THE MONTH" poster. The photo is crossed out...
func _build_poster(pos: Vector3, rot_y: float) -> void:
	var g := Props.group(self, pos, rot_y)  # its front toward local +Z
	Props.box(g, Vector3(0.62, 0.84, 0.006), Vector3(0, 0, 0.004), Props.mat(Color(0.93, 0.88, 0.72), 0.9))
	Props.box(g, Vector3(0.42, 0.42, 0.004), Vector3(0, 0.02, 0.01), Props.mat(Color(0.35, 0.38, 0.42), 0.8))
	# The elf's portrait (face + hat), all flat
	Props.sphere(g, 0.08, Vector3(0, 0.0, 0.016), Props.mat(Color(0.95, 0.78, 0.65), 0.8), Vector3(1, 1, 0.02))
	var hat := Props.cone(g, 0.09, 0.16, Vector3(0, 0.15, 0.019), Props.mat(Color(0.1, 0.5, 0.2), 0.8))
	hat.scale.z = 0.02
	# A big red cross over it
	for s in [-1, 1]:
		Props.box(g, Vector3(0.5, 0.03, 0.003), Vector3(0, 0.02, 0.0245 + s * 0.0005), Props.mat(Color(0.75, 0.05, 0.05), 0.7),
			Vector3(0, 0, s * 45))
	for corner in [Vector2(-0.27, 0.38), Vector2(0.27, 0.38), Vector2(-0.27, -0.38), Vector2(0.27, -0.38)]:
		Props.sphere(g, 0.012, Vector3(corner.x, corner.y, 0.008), Props.mat(Props.RED, 0.4))  # pins
	Props.text(g, "EMPLOYEE\nOF THE MONTH", 22, Color(0.2, 0.12, 0.05), Vector3(0, 0.33, 0.009), 0.0025, true)
	Props.text(g, "Elf #41\nMISSING", 26, Color(0.7, 0.05, 0.05), Vector3(0, -0.3, 0.009), 0.0025, true)


# --- Signs ---------------------------------------------------------------------------

func _build_signs() -> void:
	var inner_z := DEPTH / 2.0 - WALL / 2.0
	var left_x := X_MIN + WALL / 2.0
	var dark := Color(0.08, 0.06, 0.04)
	var yellow := Props.mat(Props.SAFETY_YELLOW, 0.6)
	# EXIT, glowing green above the door (facing the inside)
	_exit_sign = Props.glow(Color(0.1, 0.75, 0.3), 1.6, true)
	Props.box(self, Vector3(0.8, 0.3, 0.06), Vector3(0, 4.95, inner_z - 0.03), _exit_sign)
	Props.text(self, "EXIT", 64, Color(0.95, 1.0, 0.95), Vector3(0, 4.95, inner_z - 0.065), 0.004, false, Vector3(0, 180, 0))
	var exit_light := OmniLight3D.new()
	exit_light.light_color = Color(0.2, 1.0, 0.4)
	exit_light.light_energy = 0.5
	exit_light.omni_range = 3.0
	exit_light.position = Vector3(0, 4.95, inner_z - 0.5)
	add_child(exit_light)
	# Above the back hatch: INCOMING, the counter, and a message painted on the wall
	Props.box(self, Vector3(1.4, 0.3, 0.04), Vector3(0, 3.2, -inner_z + 0.02), yellow)
	Props.text(self, "INCOMING", 48, dark, Vector3(0, 3.2, -inner_z + 0.045), 0.004, true)
	Props.box(self, Vector3(2.4, 0.36, 0.05), Vector3(0, 3.78, -inner_z + 0.025), Props.mat(Color(0.03, 0.03, 0.03), 0.4))
	_counter = Props.text(self, "", 48, Color(1.0, 0.15, 0.08), Vector3(0, 3.78, -inner_z + 0.055), 0.004)
	Props.text(self, "SANTA IS WATCHING", 96, Color(0.42, 0.03, 0.03), Vector3(0, 4.5, -inner_z + 0.005), 0.0045, true)
	# Above the left hatch: TO SANTA, and its red beacon
	Props.box(self, Vector3(0.04, 0.3, 1.4), Vector3(left_x + 0.02, 3.2, STATION_TOP.z), yellow)
	Props.text(self, "TO SANTA", 48, dark, Vector3(left_x + 0.045, 3.2, STATION_TOP.z), 0.004, true, Vector3(0, 90, 0))
	_beacon = Props.glow(Color(1.0, 0.1, 0.05), 0.3, true)
	Props.sphere(self, 0.1, Vector3(left_x + 0.1, 3.62, STATION_TOP.z), _beacon)
	_beacon_light = OmniLight3D.new()
	_beacon_light.light_color = Color(1.0, 0.1, 0.05)
	_beacon_light.light_energy = 0.0
	_beacon_light.omni_range = 6.0
	_beacon_light.position = Vector3(left_x + 0.5, 3.6, STATION_TOP.z)
	add_child(_beacon_light)


# --- Outside ---------------------------------------------------------------------------

func _build_exterior() -> void:
	var outer_z := DEPTH / 2.0 + WALL / 2.0
	# The sign above the door
	Props.box(self, Vector3(5.2, 1.0, 0.06), Vector3(0, 5.1, outer_z + 0.03), Props.mat(Color(0.1, 0.1, 0.11), 0.6, 0.3))
	Props.text(self, "SANTA'S WAREHOUSE", 96, Color(0.85, 0.78, 0.55), Vector3(0, 5.25, outer_z + 0.065), 0.0045, true)
	Props.text(self, "NO ELF LEAVES BEFORE THE QUOTA IS MET", 32, Color(0.75, 0.2, 0.15),
		Vector3(0, 4.82, outer_z + 0.065), 0.0045, true)
	# A lamp above the door
	var iron := Props.mat(Color(0.08, 0.08, 0.1), 0.5, 0.6)
	Props.limb(self, Vector3(0, 6.0, outer_z), Vector3(0, 6.0, outer_z + 0.55), 0.025, iron)
	Props.cylinder(self, 0.05, 0.22, 0.18, Vector3(0, 5.885, outer_z + 0.55), iron)  # under the arm
	Props.sphere(self, 0.06, Vector3(0, 5.78, outer_z + 0.55), Props.glow(Color(1, 0.8, 0.5), 3.0))
	var lamp := SpotLight3D.new()
	lamp.light_color = Color(1, 0.8, 0.55)
	lamp.light_energy = 2.5
	lamp.spot_range = 9.0
	lamp.spot_angle = 55.0
	lamp.position = Vector3(0, 5.7, outer_z + 0.55)
	lamp.rotation_degrees.x = -90.0
	add_child(lamp)
	# Yellow bollards on each side of the door
	for x in [-2.3, 2.3]:
		Props.cylinder(self, 0.1, 0.1, 1.0, Vector3(x, 0.5, outer_z + 0.45), Props.mat(Props.SAFETY_YELLOW, 0.6))
		Props.cylinder(self, 0.105, 0.105, 0.12, Vector3(x, 0.75, outer_z + 0.45), Props.mat(Color(0.05, 0.05, 0.05), 0.8))
		Props.solid_cylinder(self, 0.1, 1.0, Vector3(x, 0.5, outer_z + 0.45))
	# The sheds behind the two hatches
	_annex(Vector3(0, 0, -outer_z), 180.0)
	_annex(Vector3(X_MIN - WALL / 2.0, 0, STATION_TOP.z), -90.0)


## A small dark shed against the outside of a wall (pos: on the wall's outer face),
## its inside toward local +Z. A dim red light glows inside.
func _annex(pos: Vector3, rot_y: float) -> void:
	var g := Props.group(self, pos, rot_y)
	var metal := Props.mat(Color(0.16, 0.18, 0.2), 0.6, 0.3)
	for x in [-1.15, 1.15]:
		Props.box(g, Vector3(0.2, ANNEX_HEIGHT, 2.25), Vector3(x, ANNEX_HEIGHT / 2.0, 1.125), metal)
	Props.box(g, Vector3(2.1, ANNEX_HEIGHT, 0.2), Vector3(0, ANNEX_HEIGHT / 2.0, 2.15), metal)
	Props.box(g, Vector3(2.5, 0.15, 2.25), Vector3(0, ANNEX_HEIGHT + 0.075, 1.125), metal)
	Props.box(g, Vector3(2.6, 0.1, 2.3), Vector3(0, ANNEX_HEIGHT + 0.2, 1.15), Props.mat(Props.SNOW, 1.0))
	Props.solid_box(g, Vector3(2.5, ANNEX_HEIGHT + 0.15, 2.25), Vector3(0, (ANNEX_HEIGHT + 0.15) / 2.0, 1.125))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.12, 0.08)
	light.light_energy = 0.5
	light.omni_range = 2.6
	light.position = Vector3(0, 2.4, 1.2)
	g.add_child(light)


## A 3D sound at a place, ready to be played (it does not start on its own).
func _sound_player(sound_name: String, parent: Node3D, pos: Vector3, volume_db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = Sound.get_stream(sound_name)
	p.bus = "SFX"
	p.volume_db = volume_db
	p.unit_size = 3.0
	p.max_distance = 25.0
	p.position = pos
	parent.add_child(p)
	return p


# --- Animation ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	var dread := GameState.dread()
	_update_lamps(delta, dread)
	_update_belts(delta)
	_update_fans(delta, dread)
	_update_station()
	_update_screen(delta, dread)
	# The garland blinks (and turns red when Santa starts acting strange...). Only
	# what changed is sent to the renderer.
	var red := 1 if dread > 0.5 else 0
	for i in _garland.size():
		var on := 1 if fmod(_time * 1.5 + i * 0.5, 2.0) > 0.5 else 0
		if red != _garland_red:
			_garland[i].emission = Color(0.8, 0, 0) if red == 1 else _garland_colors[i]
		if on != _garland_on[i]:
			_garland_on[i] = on
			_garland[i].emission_energy_multiplier = 2.5 if on == 1 else 0.3
	_garland_red = red
	# The fire crackles
	_fire_light.light_energy = 1.6 + sin(_time * 13.0) * 0.25 + _rng.randf() * 0.4
	for i in _flames.size():
		var f: MeshInstance3D = _flames[i]
		f.scale = Vector3(1, 0.8 + 0.35 * absf(sin(_time * (6.0 + i) + i)), 1)
	# The chains sway, ever so slightly
	for i in _chains.size():
		_chains[i].rotation = Vector3(sin(_time * 0.6 + i * 1.7), 0, sin(_time * 0.45 + i * 2.3)) * 0.03
	# The EXIT sign goes out for a moment, now and then
	_exit_sign.emission_energy_multiplier = 0.2 if fmod(_time, 13.0) < 0.15 else 1.6
	# The delivery beacon
	if _flash > 0.0:
		_flash -= delta
		var lit := fmod(_flash, 0.3) > 0.15
		_beacon.emission_energy_multiplier = 6.0 if lit else 0.3
		_beacon_light.light_energy = 2.5 if lit else 0.0
	else:
		_beacon.emission_energy_multiplier = 0.3
		_beacon_light.light_energy = 0.0
	# The counter above the back hatch
	if GameState.deliveries != _shown_deliveries:
		_shown_deliveries = GameState.deliveries
		_counter.text = "DELIVERED: %d" % _shown_deliveries


## Flickering lamps go out now and then. When dread rises, every lamp starts to
## glitch, and their light turns red.
func _update_lamps(delta: float, dread: float) -> void:
	var tint := LAMP_WARM.lerp(LAMP_RED, clampf((dread - 0.3) / 0.7, 0.0, 1.0) * 0.8)
	var retint := not tint.is_equal_approx(_tint)
	_tint = tint
	for lamp in _lamps:
		var flickery: bool = lamp["kind"] == 1
		var next: float = lamp["next"] - delta
		var glitch: float = lamp["glitch"] - delta
		if next <= 0.0:
			if flickery:
				glitch = _rng.randf_range(0.2, 1.2)
				next = _rng.randf_range(2.0, 7.0)
				if lamp.has("buzz"):
					(lamp["buzz"] as AudioStreamPlayer3D).play()
			else:
				if dread >= 0.2:
					glitch = _rng.randf_range(0.1, 0.4)
				next = lerpf(40.0, 5.0, dread) * _rng.randf_range(0.6, 1.4)
		lamp["next"] = next
		lamp["glitch"] = glitch
		var on := glitch <= 0.0 or _rng.randf() > 0.55
		var light: SpotLight3D = lamp["light"]
		var bulb: StandardMaterial3D = lamp["bulb"]
		# (Only what changed is sent to the renderer)
		if on != lamp.get("on", not on):
			lamp["on"] = on
			light.light_energy = lamp["energy"] * (1.0 if on else 0.04)
			bulb.emission_energy_multiplier = 5.0 if on else 0.2
		if retint:
			light.light_color = tint
			bulb.emission = tint


## The fans turn, and their drone follows their speed. The dying one stops now and
## then, and jerks back into motion with a clunk. As dread rises, every fan slows
## down: the drone gets deeper and heavier.
func _update_fans(delta: float, dread: float) -> void:
	var slow := lerpf(1.0, 0.7, dread)
	for fan in _fans:
		var base: float = fan["base"]
		var speed: float = fan["speed"]
		var target := base * slow
		var dying_kind: bool = fan["kind"] == 1
		if dying_kind:
			var next: float = fan["next"] - delta
			var dying: bool = fan["dying"]
			if next <= 0.0:
				dying = not dying
				if dying:
					next = _rng.randf_range(3.0, 6.0)
				else:
					next = _rng.randf_range(7.0, 15.0)
					speed = maxf(speed, base * 0.35)  # the jolt
					(fan["clunk"] as AudioStreamPlayer3D).play()
				fan["dying"] = dying
			fan["next"] = next
			if dying:
				target = 0.0
		# A fan takes a while to spin up, and even longer to stop
		speed = move_toward(speed, target, delta * (0.08 if target < speed else 0.25))
		fan["speed"] = speed
		var pivot: Node3D = fan["pivot"]
		pivot.rotation.z = fmod(pivot.rotation.z + speed * TAU * delta, TAU)
		if dying_kind:
			pivot.rotation.x = sin(pivot.rotation.z) * 0.02 * minf(speed / base, 1.0)  # it wobbles
		var drone: AudioStreamPlayer3D = fan["sound"]
		drone.pitch_scale = maxf(speed / FAN_SPEED, 0.25)
		drone.volume_db = FAN_VOLUME + linear_to_db(clampf(speed / base, 0.08, 1.0))


func _update_belts(delta: float) -> void:
	for b in _belts:
		if not b["running"]:
			continue
		var length: float = b["length"]
		var offset: float = fmod(b["offset"] + BELT_SPEED * delta, length)
		b["offset"] = offset
		var cleats: Array = b["cleats"]
		for i in cleats.size():
			var c: Node3D = cleats[i]
			c.position.z = fmod(i * length / cleats.size() + offset, length)


func _update_station() -> void:
	var color := Color(1.0, 0.08, 0.05)
	var energy := 0.6 + 0.5 * sin(_time * 2.0)
	match _station_state:
		StationState.BUSY:
			color = Color(1.0, 0.55, 0.05)
			energy = 2.5 if fmod(_time, 0.5) < 0.25 else 0.4
		StationState.READY:
			color = Color(0.15, 1.0, 0.3)
			energy = 2.0
	_station_ring.albedo_color = color
	_station_ring.emission = color
	_station_ring.emission_energy_multiplier = energy


## The terminal's screen: the station's status and a blinking cursor. Late at night,
## it sometimes shows something else...
func _update_screen(delta: float, dread: float) -> void:
	var status := "EMPTY\n> ORDER A CUBE"
	match _station_state:
		StationState.BUSY:
			status = "BUSY\n> PLEASE WAIT"
		StationState.READY:
			status = "READY\n> SOLVE IT"
	var text := "CUBE ORDER SYSTEM\n\nSTATION: " + status + ("_" if fmod(_time, 1.0) < 0.5 else " ")
	_next_glitch -= delta
	if _next_glitch <= 0.0:
		_next_glitch = _rng.randf_range(6.0, 14.0)
		if dread > 0.6:
			_screen_glitch = 0.25
	if _screen_glitch > 0.0:
		_screen_glitch -= delta
		text = "\n  HE SEES YOU\n  HE SEES YOU\n  HE SEES YOU"
	_screen_glass.emission_energy_multiplier = 0.6 + _rng.randf() * 0.08
	if text != _screen_text:
		_screen_text = text
		_screen.text = text
		_screen.modulate = Color(1.0, 0.2, 0.15) if _screen_glitch > 0.0 else Color(0.4, 1.0, 0.5)
