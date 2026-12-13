class_name ElfCrew
extends Node3D
## The elves who work in the warehouse, and the little they need to know to get
## around: a few aisle crossings linked by straight, clear lines, and the places where
## they work, rest, warm up, pick up presents and put them away.
##
## Their mind is very simple. Each elf picks a free place for its next job, walks
## there along the aisles, does the job for a while, then picks again. Carrying a
## present, it always goes to put it away. And whatever it is doing, if the player
## comes close, it stops... and stares.
##
## The crew moves all of them in one go, on every frame: what they all need to know
## (where the player is, how late it is) is worked out once for all of them, and the
## shortest ways between the crossings are worked out once, at the start.

enum Task { WORK, REST, WARM, PICK, DROP }

const COUNT := 7
## The aisle crossings (y is ignored: the elves walk on the floor)
const NODES := [
	Vector3(-3.6, 0, 5.0),   # 0: by the fire
	Vector3(2.5, 0, 5.0),    # 1: behind the terminal
	Vector3(8.2, 0, 5.0),    # 2: between the forklift and the end of the racks
	Vector3(10.8, 0, 6.0),   # 3: the elves' side: front aisle...
	Vector3(16.0, 0, 6.0),   # 4
	Vector3(22.3, 0, 6.0),   # 5
	Vector3(10.8, 0, -0.6),  # 6: ...middle aisle...
	Vector3(16.0, 0, -0.6),  # 7
	Vector3(22.3, 0, -0.6),  # 8
	Vector3(10.8, 0, -7.0),  # 9: ...and back aisle
	Vector3(16.0, 0, -7.0),  # 10
	Vector3(22.3, 0, -7.0),  # 11
]
## Which crossings are linked by a clear, straight line
const LINKS := [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [3, 6], [4, 7], [5, 8], [6, 7], [7, 8],
	[6, 9], [7, 10], [8, 11], [9, 10], [10, 11]]
## What an elf says when spoken to... and, late at night, what it says instead
const LINES := [
	"Don't stop. He counts the cubes.",
	"We don't talk during work hours.",
	"Work hours never end.",
	"Have you seen Elf #41? ...Neither have we.",
	"The fans are louder at night. Something breathes in the ducts.",
	"Smile. He's watching.",
	"Solve faster. The last one was too slow.",
	"I used to have a name.",
	"The quota went up again.",
]
const DREAD_LINES := [
	"You shouldn't have come back.",
	"He sees you. He sees all of us.",
	"There is no night shift. There is only the shift.",
	"Your bunk is ready.",
]
const TUNICS := [Color(0.12, 0.32, 0.16), Color(0.45, 0.1, 0.1), Color(0.1, 0.26, 0.14), Color(0.3, 0.28, 0.12)]
const HATS := [Color(0.1, 0.42, 0.18), Color(0.6, 0.1, 0.1)]

## What the elves stare at (the player's eyes). Only while it is inside the warehouse.
var watch_target: Node3D
var elves: Array[Elf] = []

## The places: {"pos", "face" (the point the elf faces there), "task", "via" (its crossing)}
var _spots: Array[Dictionary] = []
var _taken: Array = []  ## the elf at (or going to) each place, or null
## The way between two crossings: _hop[a * NODES.size() + b] is the crossing to go to
## next, from a, to get to b.
var _hop := PackedInt32Array()
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 4141
	_make_ways()
	_make_spots()
	# The elves start at random places: most of them working, a few resting
	var tasks := [Task.WORK, Task.WORK, Task.WORK, Task.WORK, Task.REST, Task.WORK, Task.WARM]
	for i in COUNT:
		var spot := _free_spot(tasks[i % tasks.size()])
		if spot < 0:
			spot = _free_spot(Task.WORK)
		var elf := Elf.new()
		elf.crew = self
		elf.tunic = TUNICS[i % TUNICS.size()]
		elf.hat = HATS[i % HATS.size()]
		elf.height_scale = _rng.randf_range(0.92, 1.06)
		elf.seed_value = 100 + i
		elf.position = _spots[spot]["pos"]
		add_child(elf)
		elves.append(elf)
		_taken[spot] = elf
		elf.start(spot, _spots[spot]["face"])


func _process(delta: float) -> void:
	# What all the elves need to know, worked out once for all of them
	var dread := GameState.dread()
	var target := watcher()
	var seen := target != null
	var eye := to_local(target.global_position) if seen else Vector3.ZERO
	var frame := Engine.get_process_frames()
	for elf in elves:
		elf.tick(delta, dread, seen, eye, frame)


# --- What the elves ask -----------------------------------------------------------------

func spot_task(spot: int) -> Task:
	return _spots[spot]["task"]


## The point the player's eyes are at, if an elf can stare at it (the player is inside).
func watcher() -> Node3D:
	if watch_target and watch_target.is_inside_tree() and Warehouse.contains(watch_target.global_position):
		return watch_target
	return null


## The elf's job is done: what next? It gets a new place, and the way there.
func next_job(elf: Elf) -> void:
	var task := Task.DROP
	if not elf.carrying:
		var r := _rng.randf()
		task = Task.WORK if r < 0.45 else Task.PICK if r < 0.72 else Task.REST if r < 0.9 else Task.WARM
	var target := _free_spot(task)
	if target < 0 and not elf.carrying:
		target = _free_spot(Task.WORK)
	if target < 0:
		elf.stay(_rng.randf_range(2.0, 4.0))  # nowhere to go: it waits, then asks again
		return
	_taken[elf.spot] = null
	_taken[target] = elf
	elf.go(target, _route(elf.spot, target), _spots[target]["face"])


## Is another elf just in front of this one (walking in that direction)?
func elf_ahead(elf: Elf, dir: Vector3) -> bool:
	for other in elves:
		if other == elf:
			continue
		var v := other.position - elf.position
		v.y = 0.0
		var d2 := v.length_squared()
		if d2 < 0.72 and d2 > 0.000001 and dir.dot(v) > 0.6 * sqrt(d2):  # 0.85 m ahead
			return true
	return false


## The elf the player is looking at, close enough to talk to (or null).
func elf_in_sight(player: Player) -> Elf:
	var eye := player.camera.global_position
	var best: Elf = null
	var best_d2 := 2.4 * 2.4
	for elf in elves:
		var head := elf.head_point()
		var d2 := eye.distance_squared_to(head)
		if d2 < best_d2 and player.aims_at_point(head, 0.35, 2.6):
			best = elf
			best_d2 = d2
	return best


## The player speaks to an elf: it stops, stares, and answers.
func talk(elf: Elf) -> String:
	elf.listen()
	if GameState.dread() > 0.5 and _rng.randf() < 0.6:
		return DREAD_LINES[_rng.randi() % DREAD_LINES.size()]
	return LINES[_rng.randi() % LINES.size()]


# --- Places and paths ------------------------------------------------------------------

func _make_spots() -> void:
	# At the workbenches: one elf on each side, facing the bench
	for b: Vector3 in Warehouse.BENCHES:
		_add_spot(b + Vector3(-0.6, 0, 0.72), Vector3(b.x - 0.6, 0, b.z), Task.WORK)
		_add_spot(b + Vector3(0.6, 0, -0.72), Vector3(b.x + 0.6, 0, b.z), Task.WORK)
	# In front of the bunk beds, facing them (they don't lie down. They just stand there.)
	for b: Vector3 in Warehouse.BUNKS:
		_add_spot(Vector3(b.x, 0, b.z + 1.2), b, Task.REST)
	# Picking up a present from a pallet...
	for p: Vector3 in Warehouse.PICKUPS:
		_add_spot(Vector3(p.x, 0, p.z - 1.25), p, Task.PICK)
	# ...and putting it away on the rack by the right wall
	for z: float in Warehouse.SHELF_BAYS:
		_add_spot(Vector3(Warehouse.SHELF_X - 1.2, 0, z), Vector3(Warehouse.SHELF_X, 0, z), Task.DROP)
	# Around the fire in the drum, on the cube side (not on the second day: an elf died
	# there, and the detective works by the body; victim.gd, detective.gd)
	if GameState.day != 2:
		var fire := Warehouse.BURN_BARREL
		_add_spot(Vector3(fire.x + 0.95, 0, fire.z - 0.45), fire, Task.WARM)
		_add_spot(Vector3(fire.x + 0.2, 0, fire.z - 1.05), fire, Task.WARM)


## A place, reached from the nearest crossing (the layout keeps that line clear).
func _add_spot(pos: Vector3, face: Vector3, task: Task) -> void:
	var via := 0
	for i in NODES.size():
		var node: Vector3 = NODES[i]
		var best: Vector3 = NODES[via]
		if pos.distance_to(node) < pos.distance_to(best):
			via = i
	_spots.append({"pos": Vector3(pos.x, 0, pos.z), "face": Vector3(face.x, 0, face.z), "task": task, "via": via})
	_taken.append(null)


## A free place for this job, at random (-1 if there is none). Each free place has
## the same chance: the k-th one found replaces the pick with a chance of 1 in k.
func _free_spot(task: Task) -> int:
	var pick := -1
	var found := 0
	for i in _spots.size():
		if _spots[i]["task"] == task and _taken[i] == null:
			found += 1
			if _rng.randi() % found == 0:
				pick = i
	return pick


## The way from one place to another: to the first place's crossing, along the
## aisles (the shortest way), then from the last crossing to the place.
func _route(from_spot: int, to_spot: int) -> Array[Vector3]:
	var n: int = _spots[from_spot]["via"]
	var b: int = _spots[to_spot]["via"]
	var path: Array[Vector3] = []
	path.append(NODES[n])
	while n != b:
		n = _hop[n * NODES.size() + b]
		if n < 0:
			break  # no way (cannot happen: all the crossings are linked)
		path.append(NODES[n])
	path.append(_spots[to_spot]["pos"])
	return path


## The shortest ways between all the crossings, once and for all (Floyd-Warshall, on
## a dozen crossings).
func _make_ways() -> void:
	var count := NODES.size()
	var dist := PackedFloat32Array()
	dist.resize(count * count)
	dist.fill(INF)
	_hop.resize(count * count)
	_hop.fill(-1)
	for i in count:
		dist[i * count + i] = 0.0
		_hop[i * count + i] = i
	for l in LINKS:
		var a: int = l[0]
		var b: int = l[1]
		var pa: Vector3 = NODES[a]
		var pb: Vector3 = NODES[b]
		dist[a * count + b] = pa.distance_to(pb)
		dist[b * count + a] = pa.distance_to(pb)
		_hop[a * count + b] = b
		_hop[b * count + a] = a
	for k in count:
		for i in count:
			for j in count:
				var through := dist[i * count + k] + dist[k * count + j]
				if through < dist[i * count + j]:
					dist[i * count + j] = through
					_hop[i * count + j] = _hop[i * count + k]
