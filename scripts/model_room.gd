class_name ModelRoom
extends Node3D
## The model room: a bright, quiet room far away from the game, where the characters
## stand side by side, each on its own plinth, with its name, where it comes from, and a
## ruler to see its height. Shift + ` goes there, and back to where the elf was
## (main.gd). It is only built the first time, and hidden while nobody is in it.
##
## The story's people (Santa, Mrs. Claus, Krampus, the guard in his suit, the
## investigators...) and Santa's cursed Naughty List come from characters.gd; the people
## of the last night and the Christmas Note from last_night_cast.gd (Benji Pell twice: calm,
## as he waits at the warehouse's door, and armed, as he was that night).
##
## To show a new model: add a line to _models() (its name, where it comes from, and a
## function of this file that builds it). The room grows by itself to make room for it.

const CENTER := Vector3(0, 0, -1000)  ## far away from the world (which ends 70 m around 0)
const REACH := 300.0                  ## m around CENTER: "in the model room"
const SPACING := 3.2                  ## m from one plinth to the next
const PER_ROW := 8                    ## models in a row (then a new row, behind)
const PLINTH_RADIUS := 0.9
const PLINTH_TOP := 0.1               ## the models stand this high
const HEIGHT := 4.5                   ## the ceiling
const RULER := 2.6                    ## m: the height of the rulers
const TEXT := Color(0.95, 0.93, 0.88)
const NOTE := Color(0.62, 0.64, 0.68)

var _width := 10.0
var _depth := 10.0
var _plinth: StandardMaterial3D
var _ink: StandardMaterial3D


## Is this point in the model room (far away from everything else)?
static func contains(p: Vector3) -> bool:
	return Vector2(p.x - CENTER.x, p.z - CENTER.z).length() < REACH


## Where the elf arrives: by the front wall, facing the models.
func entrance() -> Transform3D:
	return Transform3D(Basis(), CENTER + Vector3(0, 0.05, _depth / 2.0 - 1.6))


func _ready() -> void:
	position = CENTER
	_plinth = Props.mat(Color(0.86, 0.86, 0.84), 0.6)
	_ink = Props.mat(Color(0.12, 0.12, 0.13), 0.6)
	var models := _models()
	var rows := maxi(ceili(models.size() / float(PER_ROW)), 1)
	_width = maxf(mini(models.size(), PER_ROW) * SPACING + 2.0, 10.0)
	_depth = (rows - 1) * SPACING + 8.0
	_build_shell()
	_build_lights()
	# The first row 5 m from the front wall, the next ones behind it. A row that is not
	# full stays in the middle.
	for i in models.size():
		var row := floori(float(i) / PER_ROW)
		var in_row := mini(PER_ROW, models.size() - row * PER_ROW)
		var x := (i % PER_ROW - (in_row - 1) / 2.0) * SPACING
		var z := _depth / 2.0 - 5.0 - row * SPACING
		_build_plinth(Vector3(x, 0, z), models[i])
	Optimize.world(self)  # (nothing in it moves)


# --- The models -------------------------------------------------------------------

## The models shown, in this order: [name, where it comes from, the function that
## builds it on its plinth (its feet at the origin, facing +Z: toward the visitors)].
## Add a line here to show a new one.
func _models() -> Array:
	var models := [
		["Elf", "Props.elf()  -  elf.gd", _elf],
		["Elf carrying a present", "Props.elf()  -  present shown", _elf_carrying],
		["Elf staring at night", "Props.elf()  -  eyes glowing", _elf_staring],
		["Reindeer driver", "Props.reindeer_driver()  -  arrival.gd", _reindeer],
		["Reindeer", "Characters.reindeer()  -  out of its car", _reindeer_standing],
		["Snowman", "Props.snowman()  -  outside.gd", _snowman],
		["Guard (at the gate)", "Props.guard_silhouette()  -  gate.gd", _guard],
		["Guard", "Characters.guard()  -  in his fancy suit", _guard_suit],
		# The next rows: the story's people (and its cursed book), not in the game yet
		["Santa Claus", "Characters.santa()", _santa],
		["Mrs. Claus", "Characters.mrs_claus()", _mrs_claus],
		["Krampus", "Characters.krampus()", _krampus],
		["The Naughty List", "Characters.naughty_list()  -  Santa's cursed book", _naughty_list],
		["Chimney sweep", "Characters.chimney_sweep()", _chimney_sweep],
		["Courier", "Characters.courier()", _courier],
		["Reporter", "Characters.reporter()", _reporter],
		["Lead investigator", "Characters.lead_investigator()", _lead_investigator],
	]
	for entry: Array in Characters.INVESTIGATORS:
		models.append([entry[0], "Characters.investigator()", _investigator.bind(entry[1])])
	# The people of the last night, as they stand in the warehouse (last_night.gd), and the note
	models.append_array([
		["Noel Ashgrove", "LastNightCast.noel()  -  the Snow Judge", _noel],
		["Ambrose Vane", "LastNightCast.ambrose()  -  writing in the note", _ambrose],
		["The Yule Shade", "LastNightCast.yule_shade()  -  on its crate", _yule_shade],
		["The Christmas Note", "LastNightCast.note_table()  -  open", _christmas_note],
		["Wren", "LastNightCast.wren()  -  sitting", _wren],
		["Ivo Halvard", "LastNightCast.halvard()", _halvard],
		["Solveig Rask", "LastNightCast.rask()", _rask],
		["Corwin Hale", "LastNightCast.hale()  -  the second note", _hale],
		["Benji Pell", "LastNightCast.benji(calm)  -  at the door, helps with cubes", _benji],
		["Benji Pell, that night", "LastNightCast.benji()  -  armed (the jumpscare)", _benji_armed],
		["Dorian Krell", "LastNightCast.krell()", _krell],
		["Ida Moss", "LastNightCast.ida()", _ida],
		["Tobias Mogg", "LastNightCast.mogg()", _mogg],
	])
	return models


func _elf(g: Node3D) -> void:
	Props.elf(g, Vector3.ZERO, ElfCrew.TUNICS[0], ElfCrew.HATS[0], Props.GIFT_COLORS[0])


func _elf_carrying(g: Node3D) -> void:
	var parts := Props.elf(g, Vector3.ZERO, ElfCrew.TUNICS[1], ElfCrew.HATS[1], Props.GIFT_COLORS[3])
	var present: Node3D = parts["present"]
	var arm_l: Node3D = parts["arm_l"]
	var arm_r: Node3D = parts["arm_r"]
	present.visible = true
	arm_l.rotation.x = -1.25  # (as elf.gd holds them)
	arm_r.rotation.x = -1.25


func _elf_staring(g: Node3D) -> void:
	var parts := Props.elf(g, Vector3.ZERO, ElfCrew.TUNICS[2], ElfCrew.HATS[0], Props.GIFT_COLORS[1])
	var head: Node3D = parts["head"]
	var eyes: StandardMaterial3D = parts["eyes"]
	head.rotation.z = 0.3  # the head tilted, as it stares
	eyes.emission_energy_multiplier = 2.5


## On its seat, hooves on the wheel, as in the car (the same seat, the same wheel, at
## the same places; the wheel's column goes down to the floor).
func _reindeer(g: Node3D) -> void:
	var seat := Props.group(g, Vector3(0, 0, -0.15), 180.0)  # (it looks toward -Z: turned around)
	var leather := Props.mat(Color(0.36, 0.2, 0.12), 0.7)
	var chrome := Props.mat(Color(0.82, 0.82, 0.86), 0.2, 0.9)
	Props.box(seat, Vector3(0.5, 0.12, 0.55), Vector3(0, 0.06, 0.03), leather)
	Props.box(seat, Vector3(0.5, 0.65, 0.12), Vector3(0, 0.43, 0.35), leather, Vector3(10, 0, 0))
	Props.box(seat, Vector3(0.3, 0.16, 0.1), Vector3(0, 0.82, 0.43), leather)
	Props.limb(seat, Vector3(0, 0.0, -0.87), Vector3(0, 0.18, -0.87), 0.025, chrome)
	Props.limb(seat, Vector3(0, 0.18, -0.87), Vector3(0, 0.36, -0.57), 0.025, chrome)
	Props.torus(seat, 0.13, 0.16, Vector3(0, 0.37, -0.55), Props.mat(Color(0.13, 0.11, 0.1), 0.8),
		Vector3(59, 0, 0))
	# (its origin is the top of the seat; hands: the wheel's center, from there)
	Props.reindeer_driver(seat, Vector3(0, 0.12, 0), Vector3(0, 0.25, -0.55))


## Against the front of its hut, as it is only ever seen: a shape on the lit window.
func _guard(g: Node3D) -> void:
	Props.box(g, Vector3(1.6, 2.2, 0.1), Vector3(0, 1.1, -0.087), Props.mat(Color(0.42, 0.14, 0.1), 0.85))
	Props.box(g, Vector3(1.02, 0.72, 0.02), Vector3(0, 1.4, -0.032), Props.mat(Color(0.95, 0.93, 0.88), 0.6))
	Props.box(g, Vector3(0.9, 0.6, 0.02), Vector3(0, 1.4, -0.017), Props.glow(Color(1.0, 0.8, 0.45), 1.6))
	Props.guard_silhouette(g, Vector3(0.1, 0, 0))


func _guard_suit(g: Node3D) -> void:
	Characters.guard(g, Vector3.ZERO)


func _santa(g: Node3D) -> void:
	Characters.santa(g, Vector3.ZERO)


func _lead_investigator(g: Node3D) -> void:
	Characters.lead_investigator(g, Vector3.ZERO)


func _mrs_claus(g: Node3D) -> void:
	Characters.mrs_claus(g, Vector3.ZERO)


func _krampus(g: Node3D) -> void:
	Characters.krampus(g, Vector3.ZERO)


func _naughty_list(g: Node3D) -> void:
	Characters.naughty_list(g, Vector3.ZERO)


func _chimney_sweep(g: Node3D) -> void:
	Characters.chimney_sweep(g, Vector3.ZERO)


func _courier(g: Node3D) -> void:
	Characters.courier(g, Vector3.ZERO)


func _reporter(g: Node3D) -> void:
	Characters.reporter(g, Vector3.ZERO)


## On its four legs, turned a little to show its side (and moved back so it fits).
func _reindeer_standing(g: Node3D) -> void:
	var turn := 60.0
	Characters.reindeer(g, Basis(Vector3.UP, deg_to_rad(turn)) * Vector3(0, 0, -0.18), turn)


func _investigator(g: Node3D, look: Dictionary) -> void:
	Characters.investigator(g, Vector3.ZERO, look)


func _noel(g: Node3D) -> void:
	LastNightCast.noel(g, Vector3.ZERO)


func _ambrose(g: Node3D) -> void:
	LastNightCast.ambrose(g, Vector3.ZERO)


func _yule_shade(g: Node3D) -> void:
	LastNightCast.yule_shade(g, Vector3.ZERO)


func _christmas_note(g: Node3D) -> void:
	LastNightCast.note_table(g, Vector3.ZERO)


func _wren(g: Node3D) -> void:
	LastNightCast.wren(g, Vector3.ZERO)


func _halvard(g: Node3D) -> void:
	LastNightCast.halvard(g, Vector3.ZERO)


func _rask(g: Node3D) -> void:
	LastNightCast.rask(g, Vector3.ZERO)


func _hale(g: Node3D) -> void:
	LastNightCast.hale(g, Vector3.ZERO)


func _benji(g: Node3D) -> void:
	LastNightCast.benji(g, Vector3.ZERO, false)


func _benji_armed(g: Node3D) -> void:
	LastNightCast.benji(g, Vector3.ZERO, true)


func _krell(g: Node3D) -> void:
	LastNightCast.krell(g, Vector3.ZERO)


func _ida(g: Node3D) -> void:
	LastNightCast.ida(g, Vector3.ZERO)


func _mogg(g: Node3D) -> void:
	LastNightCast.mogg(g, Vector3.ZERO)


func _snowman(g: Node3D) -> void:
	Props.snowman(g, Vector3.ZERO)


# --- The room ---------------------------------------------------------------------

## A plinth with its model, its name on the floor in front of it, and a ruler beside it.
func _build_plinth(pos: Vector3, entry: Array) -> void:
	var base := Props.group(self, pos)
	Props.cylinder(base, PLINTH_RADIUS, PLINTH_RADIUS, PLINTH_TOP, Vector3(0, PLINTH_TOP / 2.0, 0),
		_plinth, Vector3.ZERO, 48)
	Props.solid_cylinder(base, PLINTH_RADIUS * 0.85, 2.0, Vector3(0, 1.0, 0))
	var build: Callable = entry[2]
	build.call(Props.group(base, Vector3(0, PLINTH_TOP, 0)))
	# Lying on the floor, read from the front
	var down := Vector3(-90, 0, 0)
	Props.text(base, entry[0], 36, TEXT, Vector3(0, 0.01, PLINTH_RADIUS + 0.35), 0.005, false, down)
	Props.text(base, entry[1], 22, NOTE, Vector3(0, 0.01, PLINTH_RADIUS + 0.62), 0.004, false, down)
	_ruler(base, Vector3(-PLINTH_RADIUS - 0.25, 0, 0))


## A height ruler: its zero is the top of the plinth (the models' feet). A tick every
## 10 cm, a longer one and its height every 50 cm.
func _ruler(parent: Node3D, pos: Vector3) -> void:
	var g := Props.group(parent, pos)
	Props.box(g, Vector3(0.12, PLINTH_TOP, 0.12), Vector3(0, PLINTH_TOP / 2.0, 0), _plinth)
	Props.box(g, Vector3(0.025, RULER, 0.025), Vector3(0, PLINTH_TOP + RULER / 2.0, 0), _ink)
	for i in range(1, roundi(RULER / 0.1) + 1):
		var y := PLINTH_TOP + i * 0.1
		var big := i % 5 == 0
		var length := 0.12 if big else 0.06
		Props.box(g, Vector3(length, 0.008, 0.012), Vector3(length / 2.0, y, 0), _ink)
		if big:
			var label := Props.text(g, "%.1f m" % (i * 0.1), 22, Color(0.15, 0.15, 0.17), Vector3(-0.04, y, 0))
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## Floor, walls and ceiling. A line on the floor every meter, to see sizes. None of them
## casts a shadow: the room's lights shine through them as if they were not there.
func _build_shell() -> void:
	var w := _width
	var d := _depth
	var wall := Props.mat(Color(0.6, 0.61, 0.63), 0.95)
	var line := Props.mat(Color(0.33, 0.34, 0.36), 0.85)
	Props.no_shadow(Props.box(self, Vector3(w, 0.2, d), Vector3(0, -0.1, 0), Props.mat(Color(0.43, 0.44, 0.46), 0.85)))
	Props.solid_box(self, Vector3(w, 0.2, d), Vector3(0, -0.1, 0))
	Props.occluder(self, Vector3(w, 0.1, d), Vector3(0, -0.1, 0))
	for x in range(-floori(w / 2.0) + 1, floori(w / 2.0)):
		Props.no_shadow(Props.box(self, Vector3(0.02, 0.002, d), Vector3(x, 0.001, 0), line))
	for z in range(-floori(d / 2.0) + 1, floori(d / 2.0)):
		Props.no_shadow(Props.box(self, Vector3(w, 0.002, 0.02), Vector3(0, 0.001, z), line))
	Props.no_shadow(Props.box(self, Vector3(w, 0.2, d), Vector3(0, HEIGHT + 0.1, 0), wall))
	Props.occluder(self, Vector3(w, 0.1, d), Vector3(0, HEIGHT + 0.1, 0))
	var panel := Props.glow(Color(1.0, 0.98, 0.94), 1.2)
	for x in range(-floori(w / 6.0), floori(w / 6.0) + 1):
		for z in range(-floori(d / 6.0), floori(d / 6.0) + 1):
			Props.no_shadow(Props.box(self, Vector3(1.2, 0.03, 0.6), Vector3(x * 3.0, HEIGHT - 0.015, z * 3.0), panel))
	# The walls (the world, far away behind them, is not drawn: occluders)
	var skirting := Props.mat(Color(0.2, 0.2, 0.22), 0.7)
	for side in [-1.0, 1.0]:
		var across := [Vector3(w + 0.4, HEIGHT, 0.2), Vector3(0, HEIGHT / 2.0, side * (d / 2.0 + 0.1))]
		var along := [Vector3(0.2, HEIGHT, d), Vector3(side * (w / 2.0 + 0.1), HEIGHT / 2.0, 0)]
		for piece: Array in [across, along]:
			var size: Vector3 = piece[0]
			var at: Vector3 = piece[1]
			Props.no_shadow(Props.box(self, size, at, wall))
			Props.solid_box(self, size, at)
			Props.occluder(self, size - Vector3(0.1, 0.1, 0.1), at)
			# A dark skirting board along its foot (a little thicker than the wall)
			Props.no_shadow(Props.box(self, Vector3(size.x + 0.04, 0.12, size.z + 0.04),
				Vector3(at.x, 0.06, at.z), skirting))
	# The name of the room, on the back wall
	var back := -d / 2.0 + 0.02
	Props.text(self, "MODEL ROOM", 120, Color(0.2, 0.2, 0.22), Vector3(0, HEIGHT - 0.9, back), 0.005, true)
	Props.text(self, "Every character of the game, on its plinth.     Shift + `   back to the game",
		32, Color(0.25, 0.25, 0.28), Vector3(0, HEIGHT - 1.45, back), 0.005, true)


## A soft studio light from the front and above (with shadows), and a cooler one from
## behind. They are hidden with the room, when nobody is in it.
func _build_lights() -> void:
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.97, 0.92)
	key.light_energy = 1.0
	key.rotation_degrees = Vector3(-50, 30, 0)
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.directional_shadow_max_distance = 30.0
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.85, 0.9, 1.0)
	rim.light_energy = 0.35
	rim.rotation_degrees = Vector3(-25, 200, 0)
	add_child(rim)
