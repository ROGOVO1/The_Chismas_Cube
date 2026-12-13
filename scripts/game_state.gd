extends Node
## Global game state: money, unlocked cube sizes, number of deliveries, the day.
## Saved automatically to user://save.cfg

signal money_changed(amount: int)
signal sizes_changed
signal day_changed  ## the day's earnings changed (or a new day began)

const SAVE_PATH := "user://save.cfg"

## Cube size -> [reward, price to unlock]
const CUBES := {
	2: {"reward": 10, "price": 0},
	3: {"reward": 50, "price": 30},
	4: {"reward": 200, "price": 150},
	5: {"reward": 1000, "price": 600},
}

## Each day, Santa wants this much gold of solved cubes. Once it is earned, the elf
## calls the reindeer at the terminal and goes home. After the last one, +400 a day.
## The quota of each day; after the last one, it stays the same every day.
const QUOTAS := [50, 100, 150]

## Santa's letters get more and more unsettling...
const LETTERS := [
	"Thank you, little elf! Ho ho ho!",
	"Excellent work. The children will be delighted.",
	"Thank you. Keep going.",
	"More. I need more.",
	"The other elves don't work as well as you anymore.",
	"Why are you stopping? I'm watching you.",
	"BIGGER. THE CUBES MUST BE BIGGER.",
	"Did you hear the bells on the roof? So did I.",
	"Don't turn around. Solve.",
	"Thank you... thank you... thank you... thank you... thank you...",
]

var money: int = 0
var unlocked_sizes: Array = [2]
var deliveries: int = 0
## Today's arrival by car has happened (false: the day starts at home, in bed)
var arrived := false
## The day (1, 2, 3...) and the gold earned with deliveries since it began
var day := 1
var day_earned := 0
## The warehouse gate has been opened with the code
var gate_open := false
## Easy mode, for people who don't know how to solve a cube: short scrambles, and a
## hint that turns the cube back one move at a time. Chosen each time the game starts.
var easy := false
## Benji Pell, at the warehouse's door, has already jumped out at the elf (on the first
## day: benji.gd). He never does it again.
var met_benji := false
## The arcade game of the break corner (arcade_ui.gd): its best distance, in m.
var arcade_best := 0
## The first evening, on the way to the reindeer's car, someone came running at the elf
## out of the dark... and there was nobody (runner.gd). Only once.
var heard_runner := false
## The second morning, an elf collapsed by the fire, and Santa sent a detective
## (collapse.gd). Only once.
var saw_collapse := false
## The second day, a frightened elf came to the station (witness.gd): 0 not yet, 1 the elf
## brushed it off (it walked away crying), 2 the elf told it it would be all right.
var witness_answer := 0
## At the end of the second day, Detective Hollis asked the elf to come behind the
## warehouse that night (main.gd's summons). Only once.
var hollis_asked := false
## The night before day 3: the elf goes back to the warehouse, in the dark, to meet Hollis
## behind it (main.gd). No work, no games: only that. It ends with day 3's morning.
var night := false


func _ready() -> void:
	load_game()


func reward_for(size: int) -> int:
	return CUBES[size]["reward"]


func price_for(size: int) -> int:
	return CUBES[size]["price"]


func is_unlocked(size: int) -> bool:
	return size in unlocked_sizes


func try_unlock(size: int) -> bool:
	if is_unlocked(size) or money < price_for(size):
		return false
	add_money(-price_for(size))
	unlocked_sizes.append(size)
	sizes_changed.emit()
	save_game()
	return true


func add_money(amount: int) -> void:
	money += amount
	money_changed.emit(money)


## Called when a solved cube is sent. Returns Santa's letter.
func deliver(size: int) -> String:
	day_earned += reward_for(size)  # (before the money: the HUD reads both)
	day_changed.emit()
	add_money(reward_for(size))
	var letter: String = LETTERS[mini(deliveries, LETTERS.size() - 1)]
	deliveries += 1
	save_game()
	return letter


## Today's quota, in gold.
func quota() -> int:
	return QUOTAS[mini(day, QUOTAS.size()) - 1]


func quota_met() -> bool:
	return day_earned >= quota()


## Debug (Shift + \ in the game): today's quota counts as met, as if enough cubes had been
## sent to Santa. The gold itself does not change.
func debug_meet_quota() -> void:
	if quota_met():
		return
	day_earned = quota()
	save_game()
	day_changed.emit()


## The elf went home: tomorrow starts in bed again.
func next_day() -> void:
	day += 1
	day_earned = 0
	arrived = false
	night = day == 3  # (before day 3: the night behind the warehouse)
	save_game()
	day_changed.emit()


func set_easy(value: bool) -> void:
	easy = value
	save_game()


func mark_arrived() -> void:
	arrived = true
	save_game()


## The arcade's coins, turned into gold: it counts for the day's quota, like a cube.
## best: the best distance run so far.
func earn_from_arcade(gold: int, best: int) -> void:
	arcade_best = maxi(arcade_best, best)
	if gold > 0:
		day_earned += gold  # (before the money: the HUD reads both)
		day_changed.emit()
		add_money(gold)
	save_game()


func mark_met_benji() -> void:
	met_benji = true
	save_game()


func mark_heard_runner() -> void:
	heard_runner = true
	save_game()


func mark_saw_collapse() -> void:
	saw_collapse = true
	save_game()


func mark_witness(answer: int) -> void:
	witness_answer = answer
	save_game()


func mark_hollis_asked() -> void:
	hollis_asked = true
	save_game()


## The night is over: the next time, it is day 3's morning (waking up at home).
func end_night() -> void:
	night = false
	save_game()


func mark_gate_open() -> void:
	arrived = true
	gate_open = true
	save_game()


## From 0 (all is well) to 1 (nightmare). Rises with the deliveries.
func dread() -> float:
	return clampf(float(deliveries) / float(LETTERS.size()), 0.0, 1.0)


func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "money", money)
	cfg.set_value("game", "unlocked_sizes", unlocked_sizes)
	cfg.set_value("game", "deliveries", deliveries)
	cfg.set_value("game", "arrived", arrived)
	cfg.set_value("game", "gate_open", gate_open)
	cfg.set_value("game", "easy", easy)
	cfg.set_value("game", "day", day)
	cfg.set_value("game", "day_earned", day_earned)
	cfg.set_value("game", "met_benji", met_benji)
	cfg.set_value("game", "arcade_best", arcade_best)
	cfg.set_value("game", "heard_runner", heard_runner)
	cfg.set_value("game", "saw_collapse", saw_collapse)
	cfg.set_value("game", "witness_answer", witness_answer)
	cfg.set_value("game", "hollis_asked", hollis_asked)
	cfg.set_value("game", "night", night)
	cfg.save(SAVE_PATH)


func load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	# Check what is read: a damaged save must not crash the game.
	money = _read_int(cfg, "money")
	deliveries = _read_int(cfg, "deliveries")
	var sizes: Array = [2]
	var saved: Variant = cfg.get_value("game", "unlocked_sizes", [2])
	if saved is Array:
		for v in saved:
			if (v is int or v is float) and int(v) in CUBES and int(v) not in sizes:
				sizes.append(int(v))
	unlocked_sizes = sizes
	gate_open = cfg.get_value("game", "gate_open", false) == true
	arrived = cfg.get_value("game", "arrived", false) == true
	day = maxi(_read_int(cfg, "day"), 1)
	day_earned = _read_int(cfg, "day_earned")
	easy = cfg.get_value("game", "easy", false) == true
	met_benji = cfg.get_value("game", "met_benji", false) == true
	arcade_best = _read_int(cfg, "arcade_best")
	heard_runner = cfg.get_value("game", "heard_runner", false) == true
	saw_collapse = cfg.get_value("game", "saw_collapse", false) == true
	witness_answer = clampi(_read_int(cfg, "witness_answer"), 0, 2)
	hollis_asked = cfg.get_value("game", "hollis_asked", false) == true
	night = cfg.get_value("game", "night", false) == true


func _read_int(cfg: ConfigFile, key: String) -> int:
	var v: Variant = cfg.get_value("game", key, 0)
	return maxi(int(v), 0) if (v is int or v is float) else 0


func reset_save() -> void:
	money = 0
	unlocked_sizes = [2]
	deliveries = 0
	arrived = false
	gate_open = false
	day = 1
	day_earned = 0
	met_benji = false
	arcade_best = 0
	heard_runner = false
	saw_collapse = false
	witness_answer = 0
	hollis_asked = false
	night = false
	save_game()
	money_changed.emit(money)
	day_changed.emit()
	sizes_changed.emit()
