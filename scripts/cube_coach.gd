class_name CubeCoach
extends RefCounted
## Benji's help on the radio (the radio panel of main.gd: B at the station). It reads a cube as it is, finds which step
## of a beginner's method it has reached, and says how to do that step with the real moves,
## in standard notation (R U R' U'...). Every sequence it gives was checked on a simulated
## cube (with the conventions of rubik_cube.gd) before being written here, and a simulated
## player who follows these texts to the letter solves random cubes: tools/check_coach.py.
##
## The method builds the cube from the bottom up. (The camera only circles the cube, it
## never turns it over, so the last steps, the ones with the most moves, are done on the
## top, where they are easy to see.)
##   2x2: the bottom layer, the top face, the top corners. 3 steps.
##   3x3: the bottom cross, the bottom corners, the middle layer, the top cross, the top
##        edges, the top corners' places, their twist. 7 steps.
##   4x4, 5x5: the centers, the edges (pairing), then the 3x3's 7 steps, with the 4x4's two
##        "parities" and the 5x5's last-edge one when they show up. 9 steps.
##
## The cube's frame: +Y is up (U), -Y down (D); the sides are +Z, +X, -Z, -X. Positions
## are counted x2, like the slices (from -(n-1) to n-1). The bigger cubes are read as a 3x3
## (one piece stands for each center and each edge) once their centers and edges are done.

const COLOR_NAMES := ["red", "orange", "white", "yellow", "green", "blue"]  ## (RubikCube.STICKER_COLORS)
const NORMALS := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0),
	Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
const UP := Vector3i(0, 1, 0)
const DOWN := Vector3i(0, -1, 0)
## The four sides, going around: the next one is always on the right of the one before
## (seen from outside, the top up). The corner i is between SIDES[i] and SIDES[i + 1].
const SIDES := [Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(0, 0, -1), Vector3i(-1, 0, 0)]

const STEPS_2 := ["layer", "top_face", "top_corners_2x2"]
const STEPS_3 := ["cross", "corners", "middle", "top_cross", "top_edges", "top_corners", "twist"]
const STEPS_BIG := ["centers", "edges", "cross", "corners", "middle", "top_cross", "top_edges", "top_corners", "twist"]

const ALG_COLOR := "#ffd75a"

## How to read the moves, and how to do them with the mouse (checked on rubik_cube.gd's
## move_from_drag(): R moves the front's right column up, and so on).
const NOTATION := """[b]How to read the moves[/b]
The face toward you is the front (F). The others: right (R), left (L), the top (U, "up"), the bottom (D, "down") and the back (B).
- A letter alone: turn that face a quarter turn clockwise, as if you were looking straight at it.
- With a ' (R'): the other way. With a 2 (R2): a half turn.
- Read a sequence from left to right, one move at a time, without moving the camera in between.
- "Circle around" (right click + drag): another face comes in front. The cube itself never turns over.

[b]How to do them here[/b] (drag a sticker of the front face; for F and B, of the top face)
- R: the right column, up. R': down.
- L: the left column, down. L': up.
- U: the top row, to the left. U': to the right.
- D: the bottom row, to the right. D': to the left.
- F: on the top face, the row nearest you, to the right. F': to the left.
- B: on the top face, the row furthest from you, to the left. B': to the right.

[b]On a 4x4 or a 5x5[/b]
- r, l, u: the inner layer just next to R, L, U (the second column or row), turned the same way as R, L, U.
- Uw, Dw: two layers at once. Here, that's two drags: Uw is U then u, Dw is D then d.
- The very middle layers (on a 3x3 or a 5x5) can turn too, but leave them alone: their centers tell which color goes where."""

var n := 3
var h := 2
var _st := {}       ## position x2 * 4 + normal -> color
var _cells := []    ## [position x2, normal, color] of every sticker


## The steps of a cube of this size (their ids).
static func steps_for(size: int) -> Array:
	if size == 2:
		return STEPS_2
	if size == 3:
		return STEPS_3
	return STEPS_BIG


## Advice for the cube as it is now (not while a move turns): {"index" (from 0; the
## number of steps when it is solved), "count", "title", "text" (BBCode)}.
static func advise(cube: RubikCube) -> Dictionary:
	var coach := CubeCoach.new(cube)
	return coach._advice()


## How to do one step (to read ahead or back), without the cube's progress.
static func explain(cube: RubikCube, index: int) -> Dictionary:
	var coach := CubeCoach.new(cube)
	return coach._describe(index, "")


## The last step again, while it is being done: R' D' R D mixes the bottom up on purpose,
## so the cube looks like an early step. main.gd uses this as long as only the top, the
## bottom and one side have been turned since the cube reached it (twist_moves_only()).
static func keep_twisting(cube: RubikCube) -> Dictionary:
	var coach := CubeCoach.new(cube)
	return coach._describe(steps_for(coach.n).size() - 1, "[b]Keep going![/b] The bottom gets mixed up while you twist: it comes back by itself once every top corner shows {top} on top. (Lost? Ctrl+Z takes your moves back.)")


## Have only the top, the bottom and one side (R, seen from where the elf stands) been
## turned since the move number `start` of cube.history?
static func twist_moves_only(cube: RubikCube, start: int) -> bool:
	if start < 0 or start > cube.history.size():
		return false
	var outer := cube.size - 1
	var side := Vector2i(-1, 0)  # (axis, slice) of the side turned
	for i in range(start, cube.history.size()):
		var m: Array = cube.history[i]
		var axis: int = m[0]
		var layer: int = m[1]
		if absi(layer) != outer:
			return false  # an inner layer
		if axis == 1:
			continue  # the top or the bottom
		if side.x < 0:
			side = Vector2i(axis, layer)
		elif side != Vector2i(axis, layer):
			return false
	return true


## The color in the middle of a face (-1 if its center is not one color yet).
static func face_color(cube: RubikCube, normal: Vector3i) -> int:
	var coach := CubeCoach.new(cube)
	return coach._middle_color(normal)


## What the elf sees from this side: "front green, right red, top white".
static func view(cube: RubikCube, front: Vector3i) -> String:
	var coach := CubeCoach.new(cube)
	return "front %s, right %s, top %s" % [color_name(coach._middle_color(front)),
		color_name(coach._middle_color(right_of(front))), color_name(coach._middle_color(UP))]


static func color_name(color: int) -> String:
	if color < 0 or color >= COLOR_NAMES.size():
		return "mixed"
	return COLOR_NAMES[color]


## The face on the right of this one (seen from outside, the top up).
static func right_of(front: Vector3i) -> Vector3i:
	return Vector3i(front.z, 0, -front.x)


func _init(cube: RubikCube) -> void:
	n = cube.size
	h = n - 1
	for c in cube.cubies:
		var p := Vector3i((c.position * 2.0).round())
		for child in c.get_children():
			if child.has_meta("color"):
				var normal: Vector3 = child.get_meta("normal")
				var nn := Vector3i((c.transform.basis * normal).round())
				var color: int = child.get_meta("color")
				_st[p * 4 + nn] = color
				_cells.append([p, nn, color])


# --- Reading the cube ----------------------------------------------------------------

func _col(p: Vector3i, nn: Vector3i) -> int:
	return _st.get(p * 4 + nn, -1)


## A 3x3 position (-1, 0 or 1 on each axis) -> the piece that stands for it on this cube.
func _rep(v: int) -> int:
	if v != 0:
		return h * v
	return 0 if n % 2 == 1 else 1


func _c3(p: Vector3i, nn: Vector3i) -> int:
	return _col(Vector3i(_rep(p.x), _rep(p.y), _rep(p.z)), nn)


func _center(nn: Vector3i) -> int:
	return _c3(nn, nn)


## The colors on a face (as the keys): all of its stickers, or only its center block.
func _face_colors(nn: Vector3i, inner: bool) -> Dictionary:
	var out := {}
	for cell: Array in _cells:
		var normal: Vector3i = cell[1]
		if normal != nn:
			continue
		var p: Vector3i = cell[0]
		if inner and not _in_center(p, nn):
			continue
		out[cell[2]] = true
	return out


## The color of a face's center (of all of it on a 2x2), or -1 if it is mixed.
func _middle_color(nn: Vector3i) -> int:
	var colors := _face_colors(nn, n > 2)
	if colors.size() != 1:
		return -1
	return colors.keys()[0]


func _in_center(p: Vector3i, nn: Vector3i) -> bool:
	return (nn.x != 0 or absi(p.x) < h) and (nn.y != 0 or absi(p.y) < h) and (nn.z != 0 or absi(p.z) < h)


func _solved() -> bool:
	for nn: Vector3i in NORMALS:
		if _face_colors(nn, false).size() != 1:
			return false
	return true


# --- The 3x3 steps (the big cubes too, once reduced) ---------------------------------

func _cross() -> int:
	var k := 0
	for s: Vector3i in SIDES:
		if _c3(DOWN + s, DOWN) == _center(DOWN) and _c3(DOWN + s, s) == _center(s):
			k += 1
	return k


func _bottom_corners() -> int:
	var k := 0
	for i in 4:
		var a: Vector3i = SIDES[i]
		var b: Vector3i = SIDES[(i + 1) % 4]
		var p := DOWN + a + b
		if _c3(p, DOWN) == _center(DOWN) and _c3(p, a) == _center(a) and _c3(p, b) == _center(b):
			k += 1
	return k


func _middle() -> int:
	var k := 0
	for i in 4:
		var a: Vector3i = SIDES[i]
		var b: Vector3i = SIDES[(i + 1) % 4]
		if _c3(a + b, a) == _center(a) and _c3(a + b, b) == _center(b):
			k += 1
	return k


func _top_cross() -> int:
	var k := 0
	for s: Vector3i in SIDES:
		if _c3(UP + s, UP) == _center(UP):
			k += 1
	return k


## x: how many top edges match the center below them now; y: the most that match after
## some turn of the top.
func _top_edges() -> Vector2i:
	var now := 0
	var best := 0
	for turn in 4:
		var m := 0
		for i in 4:
			var s: Vector3i = SIDES[i]
			var t: Vector3i = SIDES[(i + turn) % 4]
			if _c3(UP + s, s) == _center(t):
				m += 1
		if turn == 0:
			now = m
		best = maxi(best, m)
	return Vector2i(now, best)


## Is the top corner i in its place (the colors of the three centers around it), twisted or not?
func _top_corner_placed(i: int) -> bool:
	return _top_corner_target(i) == i


## The place where the top corner now at i belongs (-1: not a top corner).
func _top_corner_target(i: int) -> int:
	var a: Vector3i = SIDES[i]
	var b: Vector3i = SIDES[(i + 1) % 4]
	var p := UP + a + b
	var have := [_c3(p, UP), _c3(p, a), _c3(p, b)]
	have.sort()
	for j in 4:
		var want := [_center(UP), _center(SIDES[j]), _center(SIDES[(j + 1) % 4])]
		want.sort()
		if have == want:
			return j
	return -1


func _top_corners_placed() -> int:
	var k := 0
	for i in 4:
		if _top_corner_placed(i):
			k += 1
	return k


## 4x4 only: the top edges and the top corners need an odd and an even shuffle (or the
## other way round), which no 3x3 sequence can do: the "PLL parity".
func _parity_mismatch() -> bool:
	var edges: Array[int] = []
	var corners: Array[int] = []
	for i in 4:
		var s: Vector3i = SIDES[i]
		var color := _c3(UP + s, s)
		var target := -1
		for j in 4:
			if _center(SIDES[j]) == color:
				target = j
		edges.append(target)
		corners.append(_top_corner_target(i))
	if not _is_permutation(edges) or not _is_permutation(corners):
		return false
	return _parity(edges) != _parity(corners)


static func _is_permutation(values: Array[int]) -> bool:
	var seen := {}
	for v in values:
		if v < 0:
			return false
		seen[v] = true
	return seen.size() == values.size()


static func _parity(values: Array[int]) -> int:
	var swaps := 0
	for i in values.size():
		for j in range(i + 1, values.size()):
			if values[i] > values[j]:
				swaps += 1
	return swaps % 2


# --- The big cubes: centers and edges --------------------------------------------------

func _centers_done() -> int:
	var k := 0
	for nn: Vector3i in NORMALS:
		if _face_colors(nn, true).size() == 1:
			k += 1
	return k


## The finished centers are where a solved cube would have them: opposite colors opposite,
## and turning the right way (white on top and green in front: red on the right).
func _centers_in_order() -> bool:
	var colors := {}
	for nn: Vector3i in NORMALS:
		colors[nn] = _face_colors(nn, true).keys()[0]
	for i in 3:
		var color_a: int = colors[NORMALS[i * 2]]
		var color_b: int = colors[NORMALS[i * 2 + 1]]
		if (color_a ^ 1) != color_b:
			return false
	# Where the colors now on R, U and F are on a solved cube: that must be a turn, not a mirror.
	var x: Vector3i = NORMALS[colors[NORMALS[0]]]
	var y: Vector3i = NORMALS[colors[NORMALS[2]]]
	var z: Vector3i = NORMALS[colors[NORMALS[4]]]
	var det := x.x * (y.y * z.z - y.z * z.y) - x.y * (y.x * z.z - y.z * z.x) + x.z * (y.x * z.y - y.y * z.x)
	return det == 1


## How many of the 12 edges have all their pieces together.
func _edges_paired() -> int:
	var k := 0
	for i in NORMALS.size():
		for j in range(i + 1, NORMALS.size()):
			var a: Vector3i = NORMALS[i]
			var b: Vector3i = NORMALS[j]
			if a + b == Vector3i.ZERO:
				continue  # (opposite faces share no edge)
			var along := Vector3i.ONE - a.abs() - b.abs()
			var pairs := {}
			for t in range(-h + 2, h - 1, 2):
				var p := (a + b) * h + along * t
				pairs[Vector2i(_col(p, a), _col(p, b))] = true
			if pairs.size() == 1:
				k += 1
	return k


# --- The 2x2 -----------------------------------------------------------------------------

## The two stickers of a side's top row (y = 1) or bottom row (y = -1).
func _row_2x2(s: Vector3i, y: int) -> Array:
	var along := Vector3i(s.z, 0, -s.x)
	return [_col(s + along + Vector3i(0, y, 0), s), _col(s - along + Vector3i(0, y, 0), s)]


func _layer_done_2x2() -> bool:
	var bottom := {}
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			bottom[_col(Vector3i(x, -1, z), DOWN)] = true
	if bottom.size() != 1:
		return false
	for s: Vector3i in SIDES:
		var row := _row_2x2(s, -1)
		if row[0] != row[1]:
			return false
	return true


func _top_face_done() -> bool:
	return _face_colors(UP, false).size() == 1


## Only a turn of the top is left (2x2).
func _only_top_turn_left_2x2() -> bool:
	for turn in 4:
		var ok := true
		for i in 4:
			var top := _row_2x2(SIDES[i], 1)
			var bottom := _row_2x2(SIDES[(i + turn) % 4], -1)
			if top[0] != top[1] or top[0] != bottom[0]:
				ok = false
		if ok:
			return true
	return false


func _headlights_2x2() -> int:
	var k := 0
	for s: Vector3i in SIDES:
		var top := _row_2x2(s, 1)
		if top[0] == top[1]:
			k += 1
	return k


# --- The advice ----------------------------------------------------------------------

func _advice() -> Dictionary:
	var steps := steps_for(n)
	if _solved():
		return {"index": steps.size(), "count": steps.size(), "title": "Solved!",
			"text": "That's it, it's solved! Send it to Santa.\nAnd if his letter says anything about me... don't read it out loud."}
	var step := ""
	var progress := ""
	if n == 2:
		if not _layer_done_2x2():
			step = "layer"
		elif not _top_face_done():
			step = "top_face"
			progress = "The top shows %d of 4 corners the right color." % _corners_up_2x2()
		else:
			step = "top_corners_2x2"
			if _only_top_turn_left_2x2():
				progress = "[b]Almost: just turn the top (U) until every side matches.[/b]"
			elif _headlights_2x2() > 0:
				progress = "I see a pair of headlights: put them at the back."
			else:
				progress = "No headlights yet: do the sequence once from any side."
		return _describe(steps.find(step), progress)
	if n >= 4:
		var centers := _centers_done()
		if centers < 6:
			return _describe(0, "Centers done: %d of 6." % centers)
		if not _centers_in_order():
			return _describe(0, "[b]All six centers are one color, but two are in the wrong place.[/b] Look at the order below and swap them (move their pieces across with the inner layers).")
		var edges := _edges_paired()
		if edges < 12:
			progress = "Edges done: %d of 12." % edges
			if edges == 11 and n == 5:
				progress += "\n[b]Only one left, and its two side pieces are swapped:[/b] that's the 5x5's edge parity. Put that edge at the front of the top and do " \
					+ _alg("r2 B2 U2 l U2 r' U2 r U2 F2 r F2 l' B2 r2") + ". It swaps those two pieces and nothing else."
			return _describe(1, progress)
	var k := _cross()
	if k < 4:
		return _describe(steps.find("cross"), "Cross pieces done: %d of 4." % k)
	k = _bottom_corners()
	if k < 4:
		return _describe(steps.find("corners"), "Bottom corners done: %d of 4." % k)
	k = _middle()
	if k < 4:
		return _describe(steps.find("middle"), "Middle edges done: %d of 4." % k)
	k = _top_cross()
	if k < 4:
		progress = "%s edges up on top: %d of 4." % [color_name(_center(UP)).capitalize(), k]
		if k % 2 == 1:
			progress += "\n[b]%d? That can't happen on a 3x3: it's the 4x4's \"parity\".[/b] Put a wrong edge (its %s facing you) at the front of the top and do %s. It flips that one edge and nothing else. Then carry on." \
				% [k, color_name(_center(UP)), _alg("r2 B2 U2 l U2 r' U2 r U2 F2 r F2 l' B2 r2")]
		return _describe(steps.find("top_cross"), progress)
	var edges_now := _top_edges()
	if n == 4 and _parity_mismatch():
		progress = "[b]This one needs the 4x4's other parity:[/b] two top edges are swapped, and no 3x3 sequence can swap just two. From any side, do %s: it swaps the front and the back top edges. Then carry on with this step." \
			% _alg("r2 U2 r2 Uw2 r2 u2")
		return _describe(steps.find("top_edges"), progress)
	if edges_now.x < 4:
		if edges_now.y == 4:
			progress = "[b]Just turn the top (U) until all four match.[/b]"
		else:
			progress = "Top edges matching right now: %d of 4." % edges_now.x
		return _describe(steps.find("top_edges"), progress)
	k = _top_corners_placed()
	if k < 4:
		var hint := "None is in place yet: do it once from any side." if k == 0 \
			else "One is in place: put it at the front-right of the top."
		return _describe(steps.find("top_corners"), "Top corners in place: %d of 4. %s" % [k, hint])
	return _describe(steps.find("twist"), "Every top corner is in its place: now they only need a twist.")


func _corners_up_2x2() -> int:
	var top := _bottom_color() ^ 1
	var k := 0
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			if _col(Vector3i(x, 1, z), UP) == top:
				k += 1
	return k


## The color of the bottom: its center's (on the 2x2: the bottom face's, once it is done).
## Yellow until it is known.
func _bottom_color() -> int:
	var color := _middle_color(DOWN)
	return color if color >= 0 else 3


func _alg(moves: String) -> String:
	return "[color=%s][b]%s[/b][/color]" % [ALG_COLOR, moves]


## The step at `index` (of steps_for(n)): {"index", "count", "title", "text"}. progress:
## what Benji sees on the cube (written first), or "".
func _describe(index: int, progress: String) -> Dictionary:
	var steps := steps_for(n)
	index = clampi(index, 0, steps.size() - 1)
	var bottom := _bottom_color()
	var names := {"bottom": color_name(bottom), "top": color_name(bottom ^ 1)}
	var title := ""
	var text := ""
	match steps[index]:
		"layer":
			title = "The bottom layer"
			text = ("Make the bottom face one color ({bottom} is a good pick), with the bottom row of every side one color too.\n"
				+ "- Find a corner with {bottom} in the top layer. Turn the top (U) until it sits above the place where it belongs: next to the corners it matches (the first one can go anywhere).\n"
				+ "- Circle around so that this corner is at the front-right, on top.\n"
				+ "- Repeat " + _alg("R U R' U'") + " until it drops in the right way round (1, 3 or 5 times).\n"
				+ "- A {bottom} corner stuck in the bottom, in the wrong place or twisted: put it at the front-right, at the bottom, and do " + _alg("R U R' U'") + " once. It comes up to the top layer.")
		"top_face":
			title = "The top face"
			text = ("Make the top all {top} with " + _alg("R U R' U R U2 R'") + ".\n"
				+ "- One corner already shows {top} on top: circle around so that it is at the front-left, on top.\n"
				+ "- None does: turn the top (U) until the front-left top corner shows {top} on its left side.\n"
				+ "- Two do: turn the top (U) until the front-left top corner shows {top} facing you.\n"
				+ "Do the sequence, look again, and do it again if needed (3 times at most).")
		"top_corners_2x2":
			title = "The top corners"
			text = ("Now put the top corners in their places.\n"
				+ "- Look for \"headlights\": two top corners side by side with the same color on one side. Circle around so that they are at the back.\n"
				+ "- Do " + _alg("R' F R' B2 R F' R' B2 R2") + ".\n"
				+ "- No headlights at all: do it once from any side, then look again.\n"
				+ "- At the end, turn the top (U) until every side matches.")
		"centers":
			title = "The centers"
			text = ("First, make the center of every face one color (on a %s, the %s block in the middle).\n" % ["4x4" if n == 4 else "5x5", "2x2" if n == 4 else "3x3"]
				+ ("- On a 4x4, the centers have no fixed place, so keep a solved cube's order: white opposite yellow, green opposite blue, red opposite orange, and with white on top and green facing you, red on the right.\n" if n == 4
					else "- On a 5x5, the piece in the very middle of each face tells its color: build each center around it (and leave the middle layers alone).\n")
				+ "- Start with one center, then the opposite one, then the four around.\n"
				+ "- To bring a piece into a center without breaking a finished one: turn an inner layer (" + _alg("r") + ", " + _alg("l") + ", " + _alg("u") + "...), turn the face to put the piece in line, then turn the inner layer back, like " + _alg("r U r'") + ".")
		"edges":
			title = "Pair the edges"
			text = ("Every edge is made of %d pieces: join the ones with the same two colors. From now on, only turn the outer faces (R L U D F B), except in the sequences below, which put the centers back.\n" % (2 if n == 4 else 3)
				+ "- Put an unfinished edge at the front-left. Its guide: %s.\n" % ("its bottom piece" if n == 4 else "its middle piece")
				+ "- Find a piece with the same two colors and bring it into the front-right edge, with R, U, D and B only: they never touch the front-left edge.\n"
				+ "- It must show the same color facing you as the guide. If not, do " + _alg("R U R' F R' F' R") + ": it flips the front-right edge.\n"
				+ "- At the bottom of the front-right edge: " + _alg("Uw' R U R' F R' F' R Uw") + ". It goes to the top of the front-left edge.\n"
				+ "- At the top of the front-right edge: " + _alg("Dw R U R' F R' F' R Dw'") + ". It goes to the bottom of the front-left edge.\n"
				+ ("- Both side pieces already in the front-left edge, but each at the other's height: bring an unfinished edge to the front-right (R, U, D, B), do " + _alg("Uw' R U R' F R' F' R Uw") + " to send one away, and go on.\n" if n == 5 else "")
				+ "- These sequences only mix up the front-right edge (never a finished one this way) and the front-left one. When the front-left edge is done, put another unfinished one there.")
		"cross":
			title = "The {bottom} cross (bottom)"
			text = ((("Now it's a 3x3: only turn the outer faces.\n") if n >= 4 else "")
				+ "We build it from the bottom up. First a {bottom} cross on the bottom, each arm matching the center beside it.\n"
				+ "- Find an edge with {bottom} on it and get it into the top layer. (In the middle layer? Circle around so that it is at the front-right: " + _alg("R U R'") + " lifts it.)\n"
				+ "- Turn the top (U) until its other color is above the center of that color, and circle around so that this center faces you.\n"
				+ "- If {bottom} is on top: " + _alg("F2") + ". It drops into place.\n"
				+ "- If {bottom} faces you instead: " + _alg("U' R' F R") + ".\n"
				+ "- A {bottom} edge on the bottom but in the wrong place or flipped: put it in front and do " + _alg("F2") + " to bring it up, then start again.")
		"corners":
			title = "The {bottom} corners (bottom)"
			text = ("Now the corners of the bottom.\n"
				+ "- Find a corner with {bottom} in the top layer. Turn the top (U) until it sits right above its place: between the two centers of its other two colors.\n"
				+ "- Circle around so that it is at the front-right, on top.\n"
				+ "- Repeat " + _alg("R U R' U'") + " until it drops in the right way round (1, 3 or 5 times).\n"
				+ "- A {bottom} corner stuck in the bottom, in the wrong place or twisted: put it at the front-right, at the bottom, and do " + _alg("R U R' U'") + " once. It comes up to the top.")
		"middle":
			title = "The middle layer"
			text = ("Now the four edges of the middle layer.\n"
				+ "- Find an edge in the top layer with no {top} on it.\n"
				+ "- Turn the top (U) and circle around until its front color matches the center below it (it makes an upside-down T).\n"
				+ "- Its top color matches the center on the right: " + _alg("U R U' R' U' F' U F") + ".\n"
				+ "- It matches the center on the left: " + _alg("U' L' U L U F U' F'") + ".\n"
				+ "- An edge stuck in the middle layer, or there the wrong way round: circle around so that it is at the front-right and do " + _alg("U R U' R' U' F' U F") + ". It pops out to the top.")
		"top_cross":
			title = "The {top} cross (top)"
			text = ("Look at the top. Only the edges count, not the corners. The sequence is " + _alg("F R U R' U' F'") + ".\n"
				+ "- A dot (no {top} edge up): do it once, and look again.\n"
				+ "- An L: circle around so that its two edges are at the back and on the left, then do it.\n"
				+ "- A line: circle around so that it goes from left to right, then do it.")
		"top_edges":
			title = "The top edges"
			text = ("Now the top edges' side colors must match the centers below them.\n"
				+ "- Turn the top (U) until two of them match.\n"
				+ "- Two side by side: circle around so that they are at the back and on the right, then " + _alg("R U R' U R U2 R' U") + ".\n"
				+ "- Two opposite: do it once from any side, then look again.")
		"top_corners":
			title = "The top corners' places"
			text = ("A top corner is in its place when it has the colors of the three centers around it, even if it is twisted.\n"
				+ "- One in place: circle around so that it is at the front-right, on top, then " + _alg("U R U' L' U R' U' L") + " (once or twice).\n"
				+ "- None: do it once from any side, then look again.")
		"twist":
			title = "Twist the top corners"
			text = ("Last step!\n"
				+ "- Circle around so that a twisted corner is at the front-right, on top. [b]Then don't move the camera any more.[/b]\n"
				+ "- Repeat " + _alg("R' D' R D") + " until its {top} faces up (2 or 4 times). The bottom gets messed up: that's normal, keep going.\n"
				+ "- Turn only the top (U) to bring the next twisted corner to the front-right, and do it again.\n"
				+ "- When they all show {top} on top, turn the top (U) to finish. Everything falls back into place.")
	if not progress.is_empty():
		text = progress + "\n\n" + text
	return {"index": index, "count": steps.size(), "title": title.format(names), "text": text.format(names)}
