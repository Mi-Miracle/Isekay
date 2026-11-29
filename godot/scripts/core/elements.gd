## Стихії: слабкості й опір монстрів, стихія навички (з поля "elem" або з назви/id).
## Множник: слабкість ×1.6, опір ×0.6, інакше ×1.
class_name Elements
extends RefCounted

const NAMES := {
	"fire": ["🔥", "вогонь"], "ice": ["❄️", "лід"], "water": ["💧", "вода"], "lightning": ["⚡", "блискавка"],
	"holy": ["✨", "святе"], "dark": ["🌑", "темрява"], "nature": ["🌿", "природа"], "earth": ["🪨", "земля"],
}

## Природа монстра: стихія, слабкості, опір.
const MON := {
	"slime": {"elem": "water", "weak": ["lightning", "ice"], "resist": ["water"]},
	"skeleton": {"elem": "dark", "weak": ["holy", "earth"], "resist": ["dark", "ice"]},
	"goblin": {"elem": "earth", "weak": ["fire"], "resist": []},
	"bat": {"elem": "dark", "weak": ["holy", "lightning"], "resist": []},
	"spider": {"elem": "nature", "weak": ["fire"], "resist": ["nature"]},
	"wolf": {"elem": "nature", "weak": ["fire"], "resist": ["ice"]},
	"ghost": {"elem": "dark", "weak": ["holy"], "resist": ["dark", "ice", "nature"]},
	"golem": {"elem": "earth", "weak": ["water", "lightning"], "resist": ["earth", "fire"]},
	"orc": {"elem": "earth", "weak": ["lightning"], "resist": []},
	"mimic": {"elem": "earth", "weak": ["fire", "lightning"], "resist": []},
	"imp": {"elem": "fire", "weak": ["water", "ice", "holy"], "resist": ["fire"]},
	"harpy": {"elem": "lightning", "weak": ["ice", "earth"], "resist": ["lightning"]},
	"mushroom": {"elem": "nature", "weak": ["fire"], "resist": ["water", "nature"]},
	"frost_wisp": {"elem": "ice", "weak": ["fire"], "resist": ["ice", "water"]},
	"salamander": {"elem": "fire", "weak": ["water", "ice"], "resist": ["fire"]},
	"wyvern": {"elem": "lightning", "weak": ["ice"], "resist": ["fire"]},
	"demon": {"elem": "dark", "weak": ["holy"], "resist": ["fire", "dark"]},
}

## Ключові слова для визначення стихії навички (id англійською або назва українською).
const KEYS := [
	["fire", ["fire", "flame", "inferno", "meteor", "volcan", "napalm", "phoenix", "burn", "hellfire", "flambe", "grill", "solar", "sun_", "corona", "вогн", "полум", "метеор", "пекельн", "жар", "сонц", "фенікс"]],
	["ice", ["ice", "frost", "blizzard", "zero", "snow", "freeze", "лід", "льод", "мороз", "криж", "заметіль", "сніг"]],
	["water", ["water", "wave", "tide", "kraken", "sea", "rain", "sake", "flood", "вод", "хвил", "приплив", "кракен", "злив"]],
	["lightning", ["lightning", "thunder", "storm", "spark", "volt", "chord", "sonic", "блискав", "грім", "гроз", "шторм", "іскр"]],
	["holy", ["holy", "saint", "smite", "angel", "heaven", "light", "consecrate", "divine", "miracle", "goddess", "excalibur", "свят", "світл", "небес", "янгол", "божеств"]],
	["dark", ["dark", "shadow", "doom", "curse", "blood", "abyss", "void", "night", "eclipse", "necro", "bone", "lich", "reaper", "hex", "тін", "темр", "прокл", "кров", "безодн", "ніч"]],
	["nature", ["poison", "acid", "nature", "wild", "beast", "bear", "griffin", "fairy", "lotus", "plague", "toxic", "отрут", "кисл", "звір", "природ", "лотос"]],
	["earth", ["earth", "stone", "quake", "golem", "rock", "hammer", "slam", "земл", "камін", "камен", "молот"]],
]


static func of_monster(kind: String) -> Dictionary:
	return MON.get(kind, {"elem": "", "weak": [], "resist": []})


static func of_skill(S: Dictionary) -> String:
	if S.has("elem"):
		return str(S.elem)
	var s := (str(S.get("id", "")) + " " + str(S.get("name", ""))).to_lower()
	for kv in KEYS:
		for w in kv[1]:
			if s.contains(w):
				return kv[0]
	return ""


## Множник шкоди й мітка ("weak"/"resist"/"").
static func mul(elem: String, kind: String) -> Array:
	if elem == "":
		return [1.0, ""]
	var M := of_monster(kind)
	if (M.weak as Array).has(elem):
		return [1.6, "weak"]
	if (M.resist as Array).has(elem):
		return [0.6, "resist"]
	return [1.0, ""]


static func icon(elem: String) -> String:
	return NAMES[elem][0] if NAMES.has(elem) else ""


static func label(elem: String) -> String:
	return "%s %s" % NAMES[elem] if NAMES.has(elem) else ""


## Рядок для бестіарію/підказок: «Слабкість: 🔥 вогонь · Опір: 🌿 природа».
static func describe(kind: String) -> String:
	var M := of_monster(kind)
	var parts: Array = []
	if not (M.weak as Array).is_empty():
		parts.append("Слабкість: " + ", ".join((M.weak as Array).map(func(e): return label(e))))
	if not (M.resist as Array).is_empty():
		parts.append("Опір: " + ", ".join((M.resist as Array).map(func(e): return label(e))))
	return " · ".join(parts)
