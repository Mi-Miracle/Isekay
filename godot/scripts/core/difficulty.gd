## Складність: зберігається в сейві (Game.state.difficulty), обирається при створенні героя й у налаштуваннях.
class_name Difficulty
extends RefCounted

const LEVELS := {
	"story": {"name": "Казка", "icon": "🌸", "hp": 0.85, "atk": 0.8, "reward": 0.9, "scale": 0.35, "desc": "Для сюжету й стріму з чатом: вороги м'якші, але не іграшкові."},
	"normal": {"name": "Звичайна", "icon": "⚔️", "hp": 1.3, "atk": 1.3, "reward": 1.0, "scale": 0.6, "desc": "Як задумано: без перекатів, зілля й друзів легко не буде. Слиз уже не жартує."},
	"hard": {"name": "Важка", "icon": "🔥", "hp": 1.9, "atk": 1.75, "reward": 1.3, "scale": 0.8, "desc": "Вороги злі й підтягуються до твого рівня. Нагороди +30%."},
	"nightmare": {"name": "Жах", "icon": "💀", "hp": 2.8, "atk": 2.4, "reward": 1.7, "scale": 1.0, "desc": "Кожен слиз — бос. Для героїв аніме 3-го сезону. +70% нагород."},
}
const ORDER := ["story", "normal", "hard", "nightmare"]


static func key() -> String:
	var k := str(Game.state.get("difficulty", Game.settings.get("difficulty", "normal"))) if not Game.state.is_empty() else str(Game.settings.get("difficulty", "normal"))
	return k if LEVELS.has(k) else "normal"


static func cur() -> Dictionary:
	return LEVELS[key()]


static func set_key(k: String) -> void:
	if not LEVELS.has(k):
		return
	Game.settings.difficulty = k
	if not Game.state.is_empty():
		Game.state.difficulty = k


## v0.40: бої загалом утричі… ну, у 2,5 раза важчі — вороги живучіші й боляче б'ють уже з першого рівня.
const HARDER := {"hp": 1.6, "atk": 1.55}


static func mul(what: String) -> float:
	return float(cur().get(what, 1.0)) * float(HARDER.get(what, 1.0))
