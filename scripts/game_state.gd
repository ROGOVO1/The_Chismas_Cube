extends Node
## État global du jeu : argent, tailles de cubes débloquées, nombre de livraisons.
## Sauvegardé automatiquement dans user://save.cfg

signal money_changed(amount: int)
signal sizes_changed

const SAVE_PATH := "user://save.cfg"

## Taille du cube -> [récompense, prix pour débloquer]
const CUBES := {
	2: {"reward": 10, "price": 0},
	3: {"reward": 50, "price": 30},
	4: {"reward": 200, "price": 150},
	5: {"reward": 1000, "price": 600},
}

## Les lettres du Père Noël deviennent de plus en plus inquiétantes...
const LETTERS := [
	"Merci petit lutin ! Ho ho ho !",
	"Excellent travail. Les enfants seront ravis.",
	"Merci. Continue.",
	"Encore. Il m'en faut encore.",
	"Les autres lutins ne travaillent plus aussi bien que toi.",
	"Pourquoi t'arrêtes-tu ? Je te regarde.",
	"PLUS GRAND. LES CUBES DOIVENT ÊTRE PLUS GRANDS.",
	"Tu as entendu les clochettes sur le toit ? Moi aussi.",
	"Ne te retourne pas. Résous.",
	"Merci... merci... merci... merci... merci...",
]

var money: int = 0
var unlocked_sizes: Array = [2]
var deliveries: int = 0
## La première arrivée en voiture a eu lieu
var arrived := false
## Le portail de l'usine a été ouvert avec le code
var gate_open := false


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


## Appelé quand un cube résolu est envoyé. Renvoie la lettre du Père Noël.
func deliver(size: int) -> String:
	add_money(reward_for(size))
	var letter: String = LETTERS[mini(deliveries, LETTERS.size() - 1)]
	deliveries += 1
	save_game()
	return letter


func mark_arrived() -> void:
	arrived = true
	save_game()


func mark_gate_open() -> void:
	arrived = true
	gate_open = true
	save_game()


## De 0 (tout va bien) à 1 (cauchemar). Monte avec les livraisons.
func dread() -> float:
	return clampf(float(deliveries) / float(LETTERS.size()), 0.0, 1.0)


func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "money", money)
	cfg.set_value("game", "unlocked_sizes", unlocked_sizes)
	cfg.set_value("game", "deliveries", deliveries)
	cfg.set_value("game", "arrived", arrived)
	cfg.set_value("game", "gate_open", gate_open)
	cfg.save(SAVE_PATH)


func load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	# On vérifie ce qu'on lit : une sauvegarde abîmée ne doit pas planter le jeu.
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
	arrived = gate_open or cfg.get_value("game", "arrived", false) == true


func _read_int(cfg: ConfigFile, key: String) -> int:
	var v: Variant = cfg.get_value("game", key, 0)
	return maxi(int(v), 0) if (v is int or v is float) else 0


func reset_save() -> void:
	money = 0
	unlocked_sizes = [2]
	deliveries = 0
	arrived = false
	gate_open = false
	save_game()
	money_changed.emit(money)
	sizes_changed.emit()
