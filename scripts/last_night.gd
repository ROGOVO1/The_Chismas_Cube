class_name LastNight
extends Node3D
## The last night, in the front right corner of the warehouse (between the forklift and
## the elves' pallets): the night Noel Ashgrove was cornered here, at one minute to
## midnight. The clock on the front wall stopped then, and so did they. The elves work
## around them and never look.
##
##   - Noel, by the wall, a pen raised, grinning; Ambrose beside him, writing names in
##     the Christmas Note; the Yule Shade crouched on a crate behind them.
##   - Facing them: Wren on the floor with her cube, her agents and the task force
##     around her; Rask's flashlight lights Noel up.
##   - One place is empty: two clean shoe prints in the dust, where the rookie, Benji Pell,
##     stood aiming at Noel. Ambrose never finished writing his name, so he walked out. He
##     waits at the warehouse's door now (benji.gd).
##
## Looking at one of them tells who they are (they do not answer). The Christmas Note, open
## in Ambrose's hands, can be read (E: note_read). The Shade's head turns toward the
## player, but only while the player is not looking at it.
## The people are built in last_night_cast.gd. Built by warehouse.gd, in its space.

signal note_read

const ORIGIN := Vector3(14.8, 0.0, 8.8)  ## the middle of the scene, on the floor
const NOEL := Vector3(-3.0, 0, -0.4)     ## (from ORIGIN) where everyone looks
## Who stands where: [the builder in LastNightCast, where (from ORIGIN), the point they
## face (from ORIGIN), what the player sees when looking at them].
const CAST := [
	["noel", NOEL, Vector3(1.0, 0, -0.3),
		"Noel Ashgrove. He solved the cubes here before you. They called him the Snow Judge. He is still smiling."],
	["ambrose", Vector3(-2.4, 0, 1.3), Vector3(0.5, 0, 0.6),
		"Ambrose Vane, the choirmaster. He was writing their names. He never finished the last one."],
	["wren", Vector3(0.4, 0, -0.1), NOEL,
		"Wren, nine years old. She is the one who caught him. She is still solving the same cube."],
	["krell", Vector3(0.6, 0, -1.6), NOEL,
		"Inspector Dorian Krell. He came here to put the cuffs on someone."],
	["halvard", Vector3(1.8, 0, -0.7), NOEL,
		"Commander Ivo Halvard. He told everyone to wait. They are still waiting."],
	["rask", Vector3(1.6, 0, 0.75), NOEL,
		"Agent Solveig Rask. Her flashlight has not gone out in all this time."],
	["hale", Vector3(1.0, 0, 1.55), Vector3(-2.4, 0, 1.3),
		"Agent Corwin Hale. He holds a second Christmas Note, exactly the same. He is watching Ambrose's."],
	["ida", Vector3(2.9, 0, -1.4), NOEL,
		"Detective Ida Moss. Her radio still hisses: \"...one minute... one minute...\""],
	["mogg", Vector3(3.3, 0, 0.5), NOEL,
		"Tobias Mogg. He stands between them and the door. He always will."],
	["yule_shade", Vector3(-4.2, 0, 0.6), Vector3(0, 0, -0.3), ""],  # (its text changes: see interaction())
]
## Where Benji Pell stood (from ORIGIN): his shoe prints are left.
const BENJI_PRINTS := Vector3(-1.0, 0, -1.3)
const SHADE_TURN := 1.2       ## rad/s: how fast the Shade's head turns (while unseen)
const SHADE_REACH := 16.0     ## m: it only cares about the player this close
const SHADE_MAX_YAW := 1.4    ## rad: how far its head can turn, each way
const LOOKED_AT := 0.8        ## the Shade counts as seen within this cone (cosine)

## The player's eyes (main.gd sets it), for the Shade.
var watch_target: Node3D

var _people: Array[Dictionary] = []  ## {"head": Vector3 (global), "text": String}
var _note_point := Vector3.ZERO      ## the middle of the open note (global)
var _shade_head: Node3D
var _shade_moved := false            ## has its head turned since the player last saw it?


func _ready() -> void:
	position = ORIGIN + Vector3(0, Warehouse.FLOOR, 0)
	for entry: Array in CAST:
		var at: Vector3 = entry[1]
		var face: Vector3 = entry[2]
		var p := _build(entry[0], at)
		var node: Node3D = p["node"]
		node.rotation.y = atan2(face.x - at.x, face.z - at.z)
		var head: Node3D = p["head"]
		_people.append({"head": head.global_position, "text": entry[3]})
		if p.has("note"):
			var note: Node3D = p["note"]
			_note_point = note.global_position
		if entry[0] == "yule_shade":
			_shade_head = head
		elif entry[0] == "wren":
			Props.solid_cylinder(self, 0.45, 0.6, at + Vector3(0, 0.3, 0))
		else:
			Props.solid_cylinder(self, 0.28, 1.8, at + Vector3(0, 0.9, 0))
	_build_prints()
	Optimize.world(self)  # (only the Shade's head moves)


func _build(who: String, at: Vector3) -> Dictionary:
	match who:
		"noel":
			return LastNightCast.noel(self, at)
		"ambrose":
			return LastNightCast.ambrose(self, at)
		"wren":
			return LastNightCast.wren(self, at)
		"krell":
			return LastNightCast.krell(self, at)
		"halvard":
			return LastNightCast.halvard(self, at)
		"rask":
			return LastNightCast.rask(self, at)
		"hale":
			return LastNightCast.hale(self, at)
		"ida":
			return LastNightCast.ida(self, at)
		"mogg":
			return LastNightCast.mogg(self, at)
	return LastNightCast.yule_shade(self, at)


## Two shoe prints, clean, in the dust: where Benji stood, facing Noel.
func _build_prints() -> void:
	var g := Props.group(self, BENJI_PRINTS)
	g.rotation.y = atan2(NOEL.x - BENJI_PRINTS.x, NOEL.z - BENJI_PRINTS.z)
	var clean := Props.mat(Color(0.36, 0.36, 0.35), 0.9)
	for side in [-1, 1]:
		Props.no_shadow(Props.box(g, Vector3(0.11, 0.002, 0.27), Vector3(side * 0.1, 0.001, 0.04 if side < 0 else 0.0),
			clean, Vector3(0, side * 4, 0)))
	_people.append({"head": g.global_position + Vector3(0, 0.05, 0),
		"text": "Two clean shoe prints in the dust. Someone stood here, aiming at Noel... and walked out."})


## What the player can do here, looking at something (see main.gd's _find_interaction()).
func interaction(player: Player) -> Dictionary:
	if player.aims_at_point(_note_point, 0.18, 2.6):
		return {"text": "read the Christmas Note", "do": note_read.emit}
	var eye := player.camera.global_position
	var best := {}
	var best_d2 := 3.2 * 3.2
	for person in _people:
		var head: Vector3 = person["head"]
		var d2 := eye.distance_squared_to(head)
		if d2 < best_d2 and player.aims_at_point(head, 0.3, 3.2):
			best = person
			best_d2 = d2
	if best.is_empty():
		return {}
	var text: String = best["text"]
	if text.is_empty():  # the Shade
		text = "The Yule Shade. It was not looking at you a moment ago." if _shade_moved \
			else "The Yule Shade. It owns the note. It is waiting for the last name."
	return {"text": text}


func _process(delta: float) -> void:
	if watch_target == null or _shade_head == null or not visible:
		return
	var eye := watch_target.global_position
	var head := _shade_head.global_position
	if not Warehouse.contains(eye) or eye.distance_to(head) > SHADE_REACH:
		return
	# Seen: it does not move.
	var forward := -watch_target.global_transform.basis.z
	if forward.dot((head - eye).normalized()) > LOOKED_AT:
		return
	# Unseen: its head turns toward the player (in its body's space), and tilts a little.
	var body := _shade_head.get_parent_node_3d()
	var to := body.to_local(eye) - _shade_head.position
	var yaw := clampf(atan2(to.x, to.z), -SHADE_MAX_YAW, SHADE_MAX_YAW)
	var pitch := -atan2(to.y, Vector2(to.x, to.z).length())
	var target := Vector3(clampf(pitch, -0.6, 0.6), yaw, 0.35)
	var now := _shade_head.rotation
	var step := SHADE_TURN * delta
	var next := Vector3(move_toward(now.x, target.x, step), move_toward(now.y, target.y, step),
		move_toward(now.z, target.z, step * 0.5))
	if not next.is_equal_approx(now):
		_shade_head.rotation = next
		_shade_moved = true
