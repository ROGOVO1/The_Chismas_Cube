class_name ArcadeUI
extends Control
## ELF EXPRESS '96, the arcade game of the break corner (party_corner.gd): an endless
## runner, drawn in code. An elf on roller skates races down three candy-striped tracks
## through the snowy night. Change track to dodge the runaway toy trains, jump over the
## stacks of presents, slide under the candy-cane gates, and pick up the coins.
##
## The longer you last, the faster it goes... and the more coins appear: longer lines of
## them, more often, arcs over the presents, and every 30 seconds a COIN RUSH (rows of
## coins on every track). When you crash, the coins become gold for Santa
## (COINS_PER_GOLD coins = 1 gold), which counts toward the day's quota: paid(gold).
##
## Controls: Left / Right (A / D) change track, Up / W / Space jump, Down / S slide
## (or drop fast from a jump), Space / Enter start. Esc leaves (main.gd), and pays what was
## picked up so far.

signal paid(gold: int, coins: int)

enum State { TITLE, RUN, OVER }
enum Kind { COIN, GIFTS, GATE, TRAIN }

const COINS_PER_GOLD := 10
const Z_FAR := 60.0         ## things appear this far away
const Z_CAM := 3.0          ## the camera's distance behind the elf
const SPEED_START := 14.0
const SPEED_MAX := 34.0
const SPEED_GAIN := 0.3     ## per second
const LANE_SPEED := 11.0    ## how fast the elf slides from one track to the next
const JUMP := 9.5
const GRAVITY := 28.0
const SLIDE_TIME := 0.6
const TRAIN_LENGTH := 5.0
const RUSH_EVERY := 30.0    ## seconds between two coin rushes
const DECOR_EVERY := 6.0    ## m between two pines along the tracks (on each side)

const SKY_TOP := Color(0.08, 0.02, 0.2)
const SKY_LOW := Color(0.95, 0.3, 0.55)
const GROUND := Color(0.1, 0.05, 0.18)
const PINK := Color(1.0, 0.2, 0.7)
const TEAL := Color(0.1, 0.95, 0.85)
const YELLOW := Color(1.0, 0.9, 0.15)
const GOLD := Color(1.0, 0.8, 0.2)

var paused := false  ## the game's pause menu is open (main.gd)
var best := 0        ## the best distance, in m (GameState keeps it)

var _state := State.TITLE
var _things: Array[Dictionary] = []  ## {"kind", "lane", "z", "h" (coins: height), "taken"}
var _time := 0.0       ## the run's time
var _clock := 0.0      ## always runs (animations)
var _speed := SPEED_START
var _distance := 0.0
var _coins := 0
var _x := 0.0          ## the elf's place across (-1, 0, 1: the tracks)
var _lane := 0
var _y := 0.0          ## its height (jumping)
var _vy := 0.0
var _slide := 0.0      ## time left sliding
var _gap := 0.0        ## distance until the next row of things
var _next_rush := RUSH_EVERY
var _rush_rows := 0
var _free := 0         ## the track left free in the last row (there is always a way through)
var _coins_until: Array[float] = [0.0, 0.0, 0.0]  ## each track's line of coins ends there (m along the run)
var _banner := ""      ## a big message for a moment ("COIN RUSH!")
var _banner_time := 0.0
var _last_gold := 0
var _rng := RandomNumberGenerator.new()
var _font: Font
var _snow: Array[Vector2] = []
var _screen: Control  ## the cabinet's screen: the game is drawn on it, cut at its edges
var _c: CanvasItem    ## what is being drawn on (this control, or the screen)


func _ready() -> void:
	# The anchors AND the offsets: set_anchors_preset() alone keeps the size the control
	# has when it is called, and here (already in the tree) that is 0 x 0: nothing shows.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = ThemeDB.fallback_font
	_c = self
	_screen = Control.new()
	_screen.clip_contents = true
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.draw.connect(_draw_screen)
	add_child(_screen)
	resized.connect(_place_screen)
	_rng.randomize()
	for i in 70:
		_snow.append(Vector2(_rng.randf(), _rng.randf()))
	_place_screen()


## The cabinet is used: the title screen.
func open() -> void:
	best = GameState.arcade_best
	_state = State.TITLE
	_place_screen()


func is_running() -> bool:
	return _state == State.RUN


## Leaving in the middle of a run: it ends there (the coins are paid).
func stop() -> void:
	if _state == State.RUN:
		_end_run(false)


func _start() -> void:
	_state = State.RUN
	_things.clear()
	_time = 0.0
	_speed = SPEED_START
	_distance = 0.0
	_coins = 0
	_x = 0.0
	_lane = 0
	_y = 0.0
	_vy = 0.0
	_slide = 0.0
	_gap = 12.0
	_next_rush = RUSH_EVERY
	_rush_rows = 0
	_free = 0
	_coins_until.fill(0.0)
	_banner = "GO!"
	_banner_time = 1.0
	Sound.play("beep", -6.0)


func _end_run(crashed: bool) -> void:
	_state = State.OVER
	if crashed:
		Sound.play("crash", -3.0)
	_last_gold = _coins / COINS_PER_GOLD
	best = maxi(best, int(_distance))
	paid.emit(_last_gold, _coins)
	queue_redraw()


# --- Input ------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not visible or paused or not (event is InputEventKey) or not event.is_pressed() or event.is_echo():
		return
	var key := (event as InputEventKey).keycode
	var used := true
	if _state != State.RUN:
		if key == KEY_SPACE or key == KEY_ENTER or key == KEY_KP_ENTER:
			_start()
		else:
			used = false
	elif key == KEY_LEFT or key == KEY_A or key == KEY_Q:
		_lane = maxi(_lane - 1, -1)
		Sound.play("click", -14.0)
	elif key == KEY_RIGHT or key == KEY_D:
		_lane = mini(_lane + 1, 1)
		Sound.play("click", -14.0)
	elif key == KEY_UP or key == KEY_W or key == KEY_Z or key == KEY_SPACE:
		if _y <= 0.0 and _slide <= 0.0:
			_vy = JUMP
			Sound.play("jump", -8.0)
	elif key == KEY_DOWN or key == KEY_S:
		if _y > 0.0:
			_vy = -JUMP * 1.5  # dive back down
		_slide = SLIDE_TIME
	else:
		used = false
	if used:
		get_viewport().set_input_as_handled()


# --- The run ------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not visible or paused:
		return
	_clock += delta
	_banner_time = maxf(_banner_time - delta, 0.0)
	if _state == State.RUN:
		_step(minf(delta, 0.05))
	queue_redraw()
	_screen.queue_redraw()


func _step(delta: float) -> void:
	_time += delta
	_speed = minf(SPEED_START + _time * SPEED_GAIN, SPEED_MAX)
	var moved := _speed * delta
	_distance += moved
	# The elf: across, up and down, sliding
	_x = move_toward(_x, float(_lane), LANE_SPEED * delta)
	if _y > 0.0 or _vy > 0.0:
		_vy -= GRAVITY * delta
		_y = maxf(_y + _vy * delta, 0.0)
		if _y <= 0.0:
			_vy = 0.0
	_slide = maxf(_slide - delta, 0.0)
	# Everything comes closer; new rows appear far away
	for t in _things:
		t["z"] = float(t["z"]) - moved
	var still: Array[Dictionary] = []
	for t in _things:
		if float(t["z"]) + _length(t) > -1.0:
			still.append(t)
	_things = still
	_gap -= moved
	if _time >= _next_rush:
		_next_rush += RUSH_EVERY
		_rush_rows = 6
		_banner = "COIN RUSH!"
		_banner_time = 1.6
		Sound.play("twinkle", -6.0)
	while _gap <= 0.0:
		_gap += _spawn_row(Z_FAR + _gap)
	_collide()


## The length of a thing along the tracks.
func _length(t: Dictionary) -> float:
	match int(t["kind"]):
		Kind.TRAIN:
			return TRAIN_LENGTH
		Kind.GIFTS:
			return 0.8
		Kind.GATE:
			return 0.4
	return 0.4


## Puts a row of things at z. Returns the distance to the next row.
func _spawn_row(z: float) -> float:
	var minutes := _time / 60.0
	var gap := lerpf(11.0, 7.5, clampf(_time / 120.0, 0.0, 1.0))
	var at := _distance + z  # (where the row is along the whole run: it stays the same)
	if _rush_rows > 0:  # A coin rush: coins on every track, nothing else
		_rush_rows -= 1
		for lane: int in [-1, 0, 1]:
			for k in 3:
				_add(Kind.COIN, lane, z + k * 1.4, 0.4)
			_coins_until[lane + 1] = maxf(_coins_until[lane + 1], at + 2.8)
		return 4.5
	# One track is always free: the one free in the last row, or one next to it, so there is
	# always a way through. The others may hold something (more and more often), but never
	# a train on the track that was free just before (the elf may still be on it), and
	# nothing where a line of coins runs.
	var last := _free
	_free = clampi(last + _rng.randi_range(-1, 1), -1, 1)
	var danger := clampf(0.35 + minutes * 0.25, 0.35, 0.8)
	for lane: int in [-1, 0, 1]:
		if lane == _free or at < _coins_until[lane + 1] + 2.5 or _rng.randf() > danger:
			continue
		var roll := _rng.randf()
		if roll < 0.35 and lane != last:
			_add(Kind.TRAIN, lane, z)
		elif roll < 0.7:
			_add(Kind.GIFTS, lane, z)
			if _rng.randf() < _coin_chance() * 0.6:  # an arc of coins over the presents
				for k in 5:
					var u := (k - 2) / 2.0
					_add(Kind.COIN, lane, z - 2.0 + k * 1.0 + 0.4, 1.3 * (1.0 - u * u) + 0.4)
				_coins_until[lane + 1] = at + 2.4
		else:
			_add(Kind.GATE, lane, z)
	# Coins: the longer the run, the more often and the longer the lines
	if _rng.randf() < _coin_chance():
		_coin_line(_free, z, mini(3 + int(_time / 12.0), 12))
	if _time > 45.0 and _rng.randf() < _coin_chance() * 0.5:  # later on, a second line
		var other := wrapi(_free + 1, -1, 2)
		var blocked := false
		for t in _things:  # (something of this row, or of the last ones, still there)
			if int(t["lane"]) == other and int(t["kind"]) != Kind.COIN and float(t["z"]) + _length(t) > z - 1.0:
				blocked = true
		if not blocked:
			_coin_line(other, z, mini(3 + int(_time / 20.0), 8))
	return gap


## A line of coins on a track, from z (or after the coins already there).
func _coin_line(lane: int, z: float, count: int) -> void:
	var start := maxf(z, _coins_until[lane + 1] - _distance + 1.3)
	for k in count:
		_add(Kind.COIN, lane, start + k * 1.3, 0.4)
	_coins_until[lane + 1] = _distance + start + (count - 1) * 1.3


func _coin_chance() -> float:
	return clampf(0.35 + _time / 90.0, 0.35, 1.0)


func _add(kind: Kind, lane: int, z: float, h := 0.0) -> void:
	_things.append({"kind": kind, "lane": lane, "z": z, "h": h, "taken": false})


func _collide() -> void:
	var near_lane := roundi(_x)
	var close_enough := absf(_x - near_lane) < 0.35
	for t in _things:
		var z: float = t["z"]
		if z > 0.45 or z + _length(t) < -0.45 or int(t["lane"]) != near_lane:
			continue
		match int(t["kind"]):
			Kind.COIN:
				if not t["taken"] and absf(_y + 0.4 - float(t["h"])) < 0.8:
					t["taken"] = true
					_coins += 1
					Sound.play("coin", -10.0, 1.0 + (_coins % 5) * 0.03)
			Kind.TRAIN:
				_end_run(true)
				return
			Kind.GIFTS:
				if _y < 0.7 and close_enough:
					_end_run(true)
					return
			Kind.GATE:
				if _slide <= 0.0 and close_enough:
					_end_run(true)
					return


# --- Drawing ------------------------------------------------------------------------------

## The game fills the whole view (fullscreen), whatever its shape.
func _screen_rect() -> Rect2:
	return Rect2(Vector2.ZERO, size)


## The screen (a child, which cuts the game at its edges) follows the view's size.
func _place_screen() -> void:
	var r := _screen_rect()
	_screen.position = r.position
	_screen.size = r.size
	queue_redraw()
	_screen.queue_redraw()


## Where a point of the tracks is on the screen. x: across (a track is 1), y: up (m), z:
## ahead of the elf. Returns [position, scale]. Sizes follow the screen's height: on a
## wide screen, more of the snowy fields shows on the sides.
func _project(r: Rect2, x: float, y: float, z: float) -> Array:
	var s := Z_CAM / (maxf(z, -1.2) + Z_CAM)
	var horizon := r.position.y + r.size.y * 0.4
	var feet := r.position.y + r.size.y * 0.9
	var lane_w := r.size.y * 0.32
	var p := Vector2(r.position.x + r.size.x / 2.0 + x * lane_w * s, horizon + (feet - horizon) * s - y * lane_w * 0.85 * s)
	return [p, s * lane_w]


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)  # (the game itself is drawn by _draw_screen())


## The game's picture, on the screen (in the screen's own space: (0, 0) is its corner).
func _draw_screen() -> void:
	var r := Rect2(Vector2.ZERO, _screen.size)
	if r.size.x < 2.0 or r.size.y < 2.0:
		return  # (no room to draw yet)
	_c = _screen
	_c.draw_rect(r, SKY_TOP)
	_draw_world(r)
	_draw_hud(r)
	# Scanlines, like an old screen
	var y := 0.0
	while y < r.end.y:
		_c.draw_line(Vector2(0.0, y), Vector2(r.end.x, y), Color(0, 0, 0, 0.13), 1.0)
		y += 3.0
	_c = self


func _draw_world(r: Rect2) -> void:
	var horizon := r.position.y + r.size.y * 0.4
	# The sky: a sunset in bands, a striped sun, snowy pines against it
	var bands := 14
	for i in bands:
		var a := float(i) / bands
		_c.draw_rect(Rect2(r.position.x, r.position.y + a * (horizon - r.position.y), r.size.x,
			(horizon - r.position.y) / bands + 1.0), SKY_TOP.lerp(SKY_LOW, a))
	var sun := Vector2(r.get_center().x, horizon)
	var sun_r := r.size.y * 0.17
	_c.draw_circle(sun, sun_r, Color(1.0, 0.75, 0.25))
	for k in 5:  # gaps across its lower half (only inside the circle)
		var dy := sun_r * (0.08 + k * 0.1)
		var half := sqrt(maxf(sun_r * sun_r - dy * dy, 0.0))
		_c.draw_rect(Rect2(sun.x - half, sun.y - dy, half * 2.0, 2.0 + (4 - k) * 1.2), SKY_LOW)
	_c.draw_rect(Rect2(r.position.x, horizon - 2.0, r.size.x, r.end.y - horizon + 2.0), GROUND)
	var pines := maxi(14, int(r.size.x / r.size.y * 10.5))
	for i in pines:
		var px := r.position.x + (i + 0.5) / pines * r.size.x
		var ph := r.size.y * (0.05 + 0.04 * sin(i * 2.3))
		var pine := PackedVector2Array([Vector2(px - ph * 0.4, horizon), Vector2(px, horizon - ph), Vector2(px + ph * 0.4, horizon)])
		_c.draw_colored_polygon(pine, Color(0.05, 0.02, 0.1))
		_c.draw_line(Vector2(px - ph * 0.12, horizon - ph * 0.7), Vector2(px + ph * 0.12, horizon - ph * 0.7), Color(0.9, 0.9, 1.0, 0.5), 2.0)
	# Falling snow
	for flake in _snow:
		var fx := r.position.x + fmod(flake.x + sin(_clock * 0.7 + flake.y * 9.0) * 0.02, 1.0) * r.size.x
		var fy := r.position.y + fmod(flake.y + _clock * 0.08, 1.0) * r.size.y
		_c.draw_circle(Vector2(fx, fy), 1.5, Color(1, 1, 1, 0.6))
	# The tracks: their ties scroll, candy-striped rails
	var offset := fmod(_distance, 2.0)
	var z := Z_FAR - offset
	while z > -1.5:
		var a: Vector2 = _project(r, -1.6, 0.0, z)[0]
		var b: Vector2 = _project(r, 1.6, 0.0, z)[0]
		_c.draw_line(a, b, Color(0.3, 0.15, 0.35), maxf(1.0, 6.0 * Z_CAM / (z + Z_CAM)))
		z -= 2.0
	for lane in [-1, 0, 1]:
		for side in [-1, 1]:
			var x: float = lane + side * 0.32
			var zz := Z_FAR - fmod(_distance, 1.5)  # (the stripes stay in place on the ground)
			var prev: Vector2 = _project(r, x, 0.0, zz)[0]
			var seg := 0
			while zz > -1.5:
				var next_z := maxf(zz - 1.5, -1.5)
				var p: Vector2 = _project(r, x, 0.0, next_z)[0]
				# (its color from the middle of the piece: from its end, the rounding could
				# make it flicker)
				var stripe := (int(floor((_distance + (zz + next_z) * 0.5) / 1.5)) % 2) == 0
				_c.draw_line(prev, p, Color(0.95, 0.95, 0.95) if stripe else Color(0.9, 0.1, 0.2), maxf(1.0, 4.0 * Z_CAM / (next_z + Z_CAM)))
				prev = p
				zz = next_z
				seg += 1
				if seg > 60:
					break
	# The things and the pines along the tracks, far ones first; the elf between them
	var order := _things.duplicate()
	order.append_array(_roadside())
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["z"]) > float(b["z"]))
	var drawn_elf := false
	for t in order:
		if not drawn_elf and float(t["z"]) < -0.3:
			_draw_elf(r)
			drawn_elf = true
		if t.has("pine"):
			_draw_pine(r, t)
		else:
			_draw_thing(r, t)
	if not drawn_elf:
		_draw_elf(r)


## The snowy pines along the tracks, on both sides, where they are now: [{"pine", "x",
## "z", "h"}]. They stay in place on the ground (each one keeps its spot and its size).
func _roadside() -> Array[Dictionary]:
	var pines: Array[Dictionary] = []
	var z := Z_FAR - fmod(_distance, DECOR_EVERY)
	while z > -1.5:
		var n := roundi((_distance + z) / DECOR_EVERY)  # (which pine: the same one as it comes closer)
		for side: int in [-1, 1]:
			var k := absf(sin(n * 12.9898 + side * 78.233))  # (a number of its own, 0 to 1)
			pines.append({"pine": true, "x": side * (2.3 + k * 1.6), "z": z + k * 2.0, "h": 1.7 + k * 1.1})
		z -= DECOR_EVERY
	return pines


## A snowy pine: two tiers, snow on their edges, a trunk.
func _draw_pine(r: Rect2, t: Dictionary) -> void:
	var x: float = t["x"]
	var z: float = t["z"]
	var h: float = t["h"]
	if z > Z_FAR or z < -1.0:
		return
	var base: Vector2 = _project(r, x, 0.0, z)[0]
	var unit: float = _project(r, x, 0.0, z)[1]
	var up := unit * 0.85  # (a meter up, on the screen)
	var dark := Color(0.06, 0.2, 0.16).lerp(GROUND, clampf(z / Z_FAR, 0.0, 1.0) * 0.6)  # (far ones fade)
	_c.draw_rect(Rect2(base.x - unit * 0.06, base.y - up * 0.35, unit * 0.12, up * 0.35), Color(0.25, 0.13, 0.1))
	for tier in 2:
		var low := base.y - up * (0.3 + tier * h * 0.35)
		var half := unit * h * (0.32 - tier * 0.1)
		var tip := Vector2(base.x, low - up * h * (0.6 - tier * 0.05))
		_c.draw_colored_polygon(PackedVector2Array([Vector2(base.x - half, low), tip, Vector2(base.x + half, low)]), dark)
		var snow := Color(0.9, 0.92, 1.0, 0.85)
		_c.draw_line(tip, tip.lerp(Vector2(base.x - half, low), 0.35), snow, maxf(1.0, unit * 0.05))
		_c.draw_line(tip, tip.lerp(Vector2(base.x + half, low), 0.35), snow, maxf(1.0, unit * 0.05))


func _draw_thing(r: Rect2, t: Dictionary) -> void:
	var lane: float = float(t["lane"])
	var z: float = t["z"]
	if z > Z_FAR or z + _length(t) < -0.9:
		return
	match int(t["kind"]):
		Kind.COIN:
			if t["taken"]:
				return
			var pr := _project(r, lane, float(t["h"]), z)
			var p: Vector2 = pr[0]
			var unit: float = pr[1]
			var spin := absf(cos(_clock * 5.0 + z * 0.3))
			var rad := unit * 0.16
			_c.draw_set_transform(p, 0.0, Vector2(maxf(spin, 0.15), 1.0))
			_c.draw_circle(Vector2.ZERO, rad, GOLD)
			_c.draw_circle(Vector2.ZERO, rad * 0.7, Color(1.0, 0.92, 0.45))
			_c.draw_set_transform(Vector2.ZERO)
		Kind.GIFTS:
			_draw_box(r, lane, z, 0.8, 0.75, 0.65, Color(0.2, 0.75, 0.35), YELLOW)
			_draw_box(r, lane + 0.08, z + 0.1, 0.5, 0.4, 0.75, Color(0.85, 0.15, 0.3), TEAL, 0.65)
		Kind.GATE:
			var l: Vector2 = _project(r, lane - 0.45, 0.0, z)[0]
			var top_l: Vector2 = _project(r, lane - 0.45, 1.7, z)[0]
			var rr: Vector2 = _project(r, lane + 0.45, 0.0, z)[0]
			var top_r: Vector2 = _project(r, lane + 0.45, 1.7, z)[0]
			var w := maxf(2.0, (rr.x - l.x) * 0.08)
			_c.draw_line(l, top_l, Color(0.95, 0.95, 0.95), w)
			_c.draw_line(rr, top_r, Color(0.95, 0.95, 0.95), w)
			var bar_low: Vector2 = _project(r, lane - 0.5, 0.75, z)[0]
			var bar_high: Vector2 = _project(r, lane + 0.5, 1.7, z)[0]
			var bar := Rect2(bar_low.x, bar_high.y, bar_high.x - bar_low.x, bar_low.y - bar_high.y)
			_c.draw_rect(bar, Color(0.95, 0.95, 0.95))
			var stripes := 6
			for k in stripes:
				if k % 2 == 0:
					_c.draw_rect(Rect2(bar.position.x + bar.size.x * k / stripes, bar.position.y, bar.size.x / stripes, bar.size.y),
						Color(0.9, 0.1, 0.2))
			if z < 25.0:
				_text("SLIDE", bar.get_center() + Vector2(0, bar.size.y * 0.15),
					int(clampf(minf(bar.size.y * 0.5, bar.size.x * 0.26), 8, 40)), Color(0.1, 0.05, 0.15), true)
		Kind.TRAIN:
			_draw_box(r, lane, z, 0.9, 1.6, TRAIN_LENGTH, Color(0.3, 0.1, 0.55), PINK)
			# Its face: two lamps and a grille
			var lamp_l: Vector2 = _project(r, lane - 0.25, 0.45, z)[0]
			var lamp_r: Vector2 = _project(r, lane + 0.25, 0.45, z)[0]
			var unit: float = _project(r, lane, 0.0, z)[1]
			_c.draw_circle(lamp_l, unit * 0.08, YELLOW)
			_c.draw_circle(lamp_r, unit * 0.08, YELLOW)
			var win_a: Vector2 = _project(r, lane - 0.3, 1.35, z)[0]
			var win_b: Vector2 = _project(r, lane + 0.3, 0.95, z)[0]
			_c.draw_rect(Rect2(win_a, win_b - win_a), TEAL.darkened(0.3))


## A box on a track, seen from the front: its top, then its front.
func _draw_box(r: Rect2, lane: float, z: float, width: float, height: float, length: float, color: Color,
		trim: Color, lift := 0.0) -> void:
	var hw := width / 2.0
	var near_z := maxf(z, -0.9)  # (closer, it would fill the screen)
	var far_z := z + length
	var top := PackedVector2Array([
		_project(r, lane - hw, lift + height, far_z)[0], _project(r, lane + hw, lift + height, far_z)[0],
		_project(r, lane + hw, lift + height, near_z)[0], _project(r, lane - hw, lift + height, near_z)[0]])
	_c.draw_colored_polygon(top, color.lightened(0.25))
	# The side facing the middle of the screen
	var side_x := lane + (hw if lane < 0.0 else -hw)
	if absf(lane) > 0.1:
		var side := PackedVector2Array([
			_project(r, side_x, lift, near_z)[0], _project(r, side_x, lift, far_z)[0],
			_project(r, side_x, lift + height, far_z)[0], _project(r, side_x, lift + height, near_z)[0]])
		_c.draw_colored_polygon(side, color.darkened(0.3))
	var a: Vector2 = _project(r, lane - hw, lift + height, near_z)[0]
	var b: Vector2 = _project(r, lane + hw, lift, near_z)[0]
	var front := Rect2(a, b - a)
	_c.draw_rect(front, color)
	_c.draw_rect(front, trim, false, maxf(1.0, front.size.x * 0.04))
	_c.draw_line(Vector2(front.get_center().x, front.position.y), Vector2(front.get_center().x, front.end.y), trim,
		maxf(1.0, front.size.x * 0.08))


## The elf on roller skates: a green tunic, a red hat with a white pompom, its scarf
## flying. Its shadow stays on the ground when it jumps.
func _draw_elf(r: Rect2) -> void:
	var ground: Array = _project(r, _x, 0.0, 0.0)
	var g: Vector2 = ground[0]
	var unit: float = ground[1]
	_c.draw_set_transform(g, 0.0, Vector2(1.0, 0.3))
	_c.draw_circle(Vector2.ZERO, unit * 0.22, Color(0, 0, 0, 0.45))
	_c.draw_set_transform(Vector2.ZERO)
	var base: Vector2 = _project(r, _x, _y, 0.0)[0]
	var u := unit * 0.5
	var lean := (float(_lane) - _x) * -0.25
	var sliding := _slide > 0.0 and _y <= 0.0
	var squash := 0.55 if sliding else 1.0
	_c.draw_set_transform(base, lean, Vector2(1.0, squash))
	var run := sin(_clock * 18.0) if _y <= 0.0 and not sliding else 0.6
	# The skates and the legs
	for side in [-1, 1]:
		var foot := Vector2(side * u * 0.2, -u * 0.05 - (run * side if _y <= 0.0 else 0.3) * u * 0.08)
		_c.draw_line(foot + Vector2(0, -u * 0.05), foot + Vector2(side * u * 0.05, -u * 0.55), Color(0.85, 0.15, 0.2), u * 0.14)
		_c.draw_rect(Rect2(foot + Vector2(-u * 0.14, -u * 0.08), Vector2(u * 0.28, u * 0.1)), Color(0.95, 0.95, 0.95))
		_c.draw_circle(foot + Vector2(-u * 0.08, u * 0.02), u * 0.04, PINK)
		_c.draw_circle(foot + Vector2(u * 0.08, u * 0.02), u * 0.04, PINK)
	# The tunic, the belt, the arms
	var body := PackedVector2Array([Vector2(-u * 0.3, -u * 0.5), Vector2(u * 0.3, -u * 0.5), Vector2(u * 0.2, -u * 1.15),
		Vector2(-u * 0.2, -u * 1.15)])
	_c.draw_colored_polygon(body, Color(0.15, 0.6, 0.25))
	_c.draw_rect(Rect2(-u * 0.28, -u * 0.68, u * 0.56, u * 0.08), Color(0.1, 0.07, 0.05))
	_c.draw_rect(Rect2(-u * 0.05, -u * 0.69, u * 0.1, u * 0.1), GOLD)
	for side in [-1, 1]:
		var hand := Vector2(side * u * 0.45, -u * (0.75 + run * side * 0.15))
		_c.draw_line(Vector2(side * u * 0.2, -u * 1.08), hand, Color(0.15, 0.6, 0.25), u * 0.12)
		_c.draw_circle(hand, u * 0.07, Color(0.95, 0.8, 0.68))
	# The scarf, flying behind
	_c.draw_line(Vector2(-u * 0.05, -u * 1.15), Vector2(u * 0.35, -u * (1.25 + sin(_clock * 12.0) * 0.05)), TEAL, u * 0.1)
	# The head, the pointy ears, the hat
	var head := Vector2(0, -u * 1.35)
	_c.draw_circle(head, u * 0.22, Color(0.95, 0.8, 0.68))
	for side in [-1, 1]:
		_c.draw_colored_polygon(PackedVector2Array([head + Vector2(side * u * 0.18, -u * 0.05), head + Vector2(side * u * 0.4, -u * 0.18),
			head + Vector2(side * u * 0.2, u * 0.08)]), Color(0.95, 0.78, 0.66))
	_c.draw_colored_polygon(PackedVector2Array([head + Vector2(-u * 0.24, -u * 0.08), head + Vector2(u * 0.24, -u * 0.08),
		head + Vector2(u * 0.3, -u * 0.6)]), Color(0.85, 0.12, 0.15))
	_c.draw_rect(Rect2(head + Vector2(-u * 0.26, -u * 0.14), Vector2(u * 0.52, u * 0.08)), Color(0.97, 0.97, 0.97))
	_c.draw_circle(head + Vector2(u * 0.3, -u * 0.6), u * 0.08, Color(0.97, 0.97, 0.97))
	_c.draw_set_transform(Vector2.ZERO)


func _draw_hud(r: Rect2) -> void:
	var pad := r.size.y * 0.04
	var big := int(r.size.y * 0.055)
	if _state == State.RUN or _state == State.OVER:
		_text("COINS %d" % _coins, r.position + Vector2(pad, pad + big), big, GOLD, false)
		_text("= %d G" % (_coins / COINS_PER_GOLD), r.position + Vector2(pad, pad + big * 2.1), int(big * 0.7), GOLD, false)
		_text("%d m" % int(_distance), Vector2(r.end.x - pad - big * 4.0, r.position.y + pad + big), big, TEAL, false)
	_text("BEST %d m" % best, Vector2(r.end.x - pad - big * 4.0, r.position.y + pad + big * 2.1), int(big * 0.7), TEAL, false)
	var mid := r.get_center()
	if _banner_time > 0.0 and _state == State.RUN:
		_text(_banner, mid - Vector2(0, r.size.y * 0.18), int(big * 1.6), YELLOW, true)
	if _state == State.RUN:
		return
	# The title and the end of a run: a panel over the sky, above the elf's hat (the elf's
	# hat reaches 0.58 of the screen's height)
	var top := r.position.y + r.size.y * 0.17
	var panel := Rect2(r.position.x, top, r.size.x, r.size.y * 0.39)
	_c.draw_rect(panel, Color(0.02, 0.0, 0.05, 0.78))
	_c.draw_line(panel.position, Vector2(panel.end.x, panel.position.y), PINK, 2.0)
	_c.draw_line(Vector2(panel.position.x, panel.end.y), panel.end, PINK, 2.0)
	var line := r.size.y
	var small := int(big * 0.6)
	var blink := fmod(_clock, 1.0) < 0.6
	if _state == State.TITLE:
		_text("ELF EXPRESS '96", Vector2(mid.x, top + line * 0.09), int(big * 1.7), PINK, true)
		_text("Dodge the toy trains, jump the presents, slide under the gates.", Vector2(mid.x, top + line * 0.15),
			small, Color.WHITE, true)
		_text("The longer you last, the more coins appear!   %d coins = 1 gold for Santa." % COINS_PER_GOLD,
			Vector2(mid.x, top + line * 0.2), small, GOLD, true)
		_text("LEFT/RIGHT (A/D): change track    UP/W/SPACE: jump    DOWN/S: slide    ESC: leave",
			Vector2(mid.x, top + line * 0.255), int(small * 0.85), Color(0.8, 0.8, 0.9), true)
		if blink:
			_text("PRESS SPACE", Vector2(mid.x, top + line * 0.345), big, YELLOW, true)
	else:
		_text("CRASH!", Vector2(mid.x, top + line * 0.09), int(big * 1.7), PINK, true)
		_text("%d coins  ->  +%d gold for Santa" % [_coins, _last_gold], Vector2(mid.x, top + line * 0.165),
			int(big * 0.75), GOLD, true)
		_text("%d m   (best: %d m)" % [int(_distance), best], Vector2(mid.x, top + line * 0.225), small, TEAL, true)
		if blink:
			_text("SPACE: run again    ESC: leave", Vector2(mid.x, top + line * 0.33), int(big * 0.75), YELLOW, true)


## Text with a dark outline. centered: around `at` (across); else from `at`. `at` is the
## baseline.
func _text(value: String, at: Vector2, font_size: int, color: Color, centered: bool) -> void:
	font_size = maxi(font_size, 8)
	var pos := at
	if centered:
		var w := _font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		pos.x -= w / 2.0
	_c.draw_string_outline(_font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(2, font_size / 8),
		Color(0.03, 0.01, 0.06))
	_c.draw_string(_font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
