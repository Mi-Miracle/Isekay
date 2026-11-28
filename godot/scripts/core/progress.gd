## Прокачка героя: очки характеристик за рівні, стаміна на біг, наставник (тренування, скидання, нові навички).
## Стан у гравці: p.stats {str, vit, agi, wis} — вкладені очки, p.trained — куплені в наставника очки,
## p.learned — id навичок наставника, p.stamina — поточна стаміна.
## Бонуси йдуть через Origin.mul (ключі atk, hp, def, crit, speed, dodge, mp, cdr, regen).
class_name Progress
extends RefCounted

const PER_LVL := 3
const STATS := ["str", "vit", "agi", "wis"]
const STAT := {
	"str": {"name": "Сила", "icon": "💪", "desc": "+1.5% атаки за очко. Дракони поважають біцепси."},
	"vit": {"name": "Витривалість", "icon": "🫀", "desc": "+2% здоров'я, +0.8% захисту, +2 стаміни за очко."},
	"agi": {"name": "Спритність", "icon": "🌀", "desc": "+0.4% криту, +0.6% швидкості, +0.3% ухилення, +1 стаміна."},
	"wis": {"name": "Мудрість", "icon": "🔮", "desc": "+2.5% мани, +0.4% швидшого відновлення навичок (до 30%), трохи регенерації."},
}

## Скільки коштує тренування в наставника (+1 очко). Ліміт — рівень / 5.
static func train_cost(p: Dictionary) -> int:
	return 150 + int(p.get("trained", 0)) * 120 + int(p.lvl) * 15


static func train_cap(p: Dictionary) -> int:
	return int(p.lvl) / 5


static func respec_cost(p: Dictionary) -> int:
	return 100 + int(p.lvl) * 25


static func ensure(p: Dictionary) -> Dictionary:
	if not (p.get("stats") is Dictionary):
		p.stats = {}
	for k in STATS:
		p.stats[k] = int(p.stats.get(k, 0))
	if not (p.get("learned") is Array):
		p.learned = []
	p.trained = int(p.get("trained", 0))
	return p.stats


static func total(p: Dictionary) -> int:
	return (int(p.lvl) - 1) * PER_LVL + int(p.get("trained", 0))


static func spent(p: Dictionary) -> int:
	var s := 0
	for k in STATS:
		s += int(ensure(p)[k])
	return s


static func free_pts(p: Dictionary) -> int:
	return maxi(0, total(p) - spent(p))


static func val(p: Dictionary, k: String) -> int:
	if not (p.get("stats") is Dictionary):
		return 0
	return int(p.stats.get(k, 0))


static func add(p: Dictionary, k: String, n: int = 1) -> bool:
	n = mini(n, free_pts(p))
	if n <= 0 or not (k in STATS):
		return false
	ensure(p)[k] = val(p, k) + n
	_refresh(p)
	return true


static func respec(p: Dictionary) -> String:
	if spent(p) == 0:
		return "Нічого скидати — очки й так вільні."
	var c := respec_cost(p)
	if int(p.gold) < c:
		return "Потрібно %d 💰." % c
	p.gold = int(p.gold) - c
	for k in STATS:
		p.stats[k] = 0
	_refresh(p)
	return ""


static func train(p: Dictionary) -> String:
	if int(p.get("trained", 0)) >= train_cap(p):
		return "Наставник: «Тіло не встигає за амбіціями. Повертайся на %d рівні.»" % ((int(p.get("trained", 0)) + 1) * 5)
	var c := train_cost(p)
	if int(p.gold) < c:
		return "Потрібно %d 💰." % c
	p.gold = int(p.gold) - c
	p.trained = int(p.get("trained", 0)) + 1
	return ""


static func _refresh(p: Dictionary) -> void:
	p.hp = minf(float(p.hp), Player.max_hp(p))
	p.mp = minf(float(p.mp), Player.max_mp(p))


## Бонус для Origin.mul.
static func bonus(p: Dictionary, key: String) -> float:
	if not (p.get("stats") is Dictionary):
		return 0.0
	var s := val(p, "str")
	var v := val(p, "vit")
	var a := val(p, "agi")
	var w := val(p, "wis")
	match key:
		"atk":
			return s * 0.015
		"hp":
			return v * 0.02
		"def":
			return v * 0.008
		"crit":
			return a * 0.004
		"speed":
			return a * 0.006
		"dodge":
			return minf(0.25, a * 0.003)
		"mp":
			return w * 0.025
		"cdr":
			return minf(0.3, w * 0.004)
		"regen":
			return w * 0.002
	return 0.0


# ---------------------------------------------------------------- стаміна

static func stamina_max(p: Dictionary) -> float:
	return 100.0 + val(p, "vit") * 2.0 + val(p, "agi") * 1.0 + float(p.lvl) * 0.5


static func stamina(p: Dictionary) -> float:
	if not p.has("stamina"):
		p.stamina = stamina_max(p)
	return float(p.stamina)


## Витратити стаміну на біг (за секунду ~14). false — видихся, бігти не можна.
static func run_tick(p: Dictionary, delta: float, riding: bool) -> bool:
	var s := stamina(p)
	if s <= 0.5:
		p.stamina = 0.0
		p.tired = true
		return false
	if bool(p.get("tired", false)) and s < stamina_max(p) * 0.3:
		return false
	p.tired = false
	p.stamina = maxf(0.0, s - delta * (8.0 if riding else 14.0))
	return true


static func rest_tick(p: Dictionary, delta: float, moving: bool) -> void:
	var m := stamina_max(p)
	p.stamina = minf(m, stamina(p) + delta * (9.0 if moving else 20.0))
	if float(p.stamina) >= m * 0.3:
		p.tired = false


# ---------------------------------------------------------------- навички наставника

## Універсальні прийоми, яких наставник вчить будь-який клас (за золото, з рівня).
const SKILLS := [
	{"id": "m_second_wind", "name": "Друге дихання", "lvl": 3, "gold": 200, "mp": 10, "cd": 10.0, "type": "heal", "amount": 0.2, "col": "#b6ffcf", "desc": "Глибокий вдих — і 20% здоров'я назад. Наставник каже, що це духовна практика."},
	{"id": "m_shockwave", "name": "Ударна хвиля", "lvl": 5, "gold": 350, "mp": 14, "cd": 6.0, "type": "nova", "radius": 110, "power": 1.6, "col": "#ffe6a8", "desc": "Б'єш об землю — земля ображається на всіх довкола."},
	{"id": "m_spear_throw", "name": "Кидок списа", "lvl": 7, "gold": 500, "mp": 10, "cd": 4.0, "type": "projectile", "speed": 600, "power": 2.4, "pierce": 3, "r": 12, "col": "#e8d2a0", "desc": "Спис летить крізь трьох ворогів. Повертати його — не твоя проблема."},
	{"id": "m_shadow_step", "name": "Тіньовий крок", "lvl": 9, "gold": 650, "mp": 6, "cd": 3.0, "type": "blink", "range": 240, "power": 0.8, "col": "#9b8cff", "desc": "Був тут — і вже там. Вороги підозрюють ніндзя."},
	{"id": "m_battle_focus", "name": "Бойовий транс", "lvl": 12, "gold": 900, "mp": 18, "cd": 16.0, "type": "buff", "time": 7.0, "col": "#ffd36e", "desc": "Сім секунд світ уповільнюється, а твої удари — ні. Шкода значно зростає."},
	{"id": "m_star_fan", "name": "Зоряне віяло", "lvl": 15, "gold": 1200, "mp": 20, "cd": 7.0, "type": "fan", "count": 7, "spread": 1.6, "speed": 520, "power": 1.4, "col": "#bfe6ff", "desc": "Сім зірочок віялом. Люмі каже, що це її фірмовий прийом. Бреше."},
	{"id": "m_iron_skin", "name": "Залізна шкіра", "lvl": 18, "gold": 1500, "mp": 20, "cd": 14.0, "type": "shield", "time": 2.5, "amount": 0.1, "col": "#cfd8e6", "desc": "Дві з половиною секунди ти — ковадло. Ковадла не болить."},
	{"id": "m_thunder", "name": "Грім небесний", "lvl": 22, "gold": 2200, "mp": 28, "cd": 10.0, "type": "meteor", "radius": 120, "power": 3.8, "delay": 0.7, "col": "#9fd8ff", "desc": "Блискавка з ясного неба. Навіть під землею. Не питай як."},
	{"id": "m_poison_cloud", "name": "Отруйний туман", "lvl": 26, "gold": 2800, "mp": 24, "cd": 11.0, "type": "cloud", "radius": 120, "power": 0.8, "time": 4.0, "col": "#8dff6a", "desc": "Зелений туман. Пахне як суп у таверні — так само смертельно."},
	{"id": "m_blade_rain", "name": "Злива клинків", "lvl": 30, "gold": 3500, "mp": 26, "cd": 9.0, "type": "aoe_at", "radius": 95, "power": 0.9, "ticks": 6, "col": "#e8f0ff", "desc": "Прогноз погоди: місцями мечі, подекуди сокири."},
	{"id": "m_dragon_rush", "name": "Ривок дракона", "lvl": 35, "gold": 4500, "mp": 16, "cd": 5.0, "type": "charge", "range": 260, "power": 2.2, "col": "#ff8a5a", "desc": "Мчиш як дракон, якого покликали на обід."},
	{"id": "m_lumi_hug", "name": "Обійми Люмі", "lvl": 45, "gold": 8000, "mp": 30, "cd": 20.0, "type": "heal", "amount": 0.5, "col": "#ffd6ec", "desc": "Богиня обіймає тебе. Половина здоров'я назад і трохи ніяковості."},
]


static func skill(id: String) -> Dictionary:
	for S in SKILLS:
		if S.id == id:
			return S
	return {}


static func learned(p: Dictionary) -> Array:
	return p.get("learned", []) if p.get("learned") is Array else []


## Навички наставника, які вже вивчено (для Classes.full).
static func learned_skills(p: Dictionary) -> Array:
	var out: Array = []
	for id in learned(p):
		var S := skill(str(id))
		if not S.is_empty():
			var c := S.duplicate()
			c.lvl = 1
			out.append(c)
	return out


static func learn(p: Dictionary, id: String) -> String:
	var S := skill(id)
	if S.is_empty():
		return "Такого прийому не існує."
	ensure(p)
	if id in p.learned:
		return "Вже вивчено."
	if int(p.lvl) < int(S.lvl):
		return "Потрібен %d рівень." % int(S.lvl)
	if int(p.gold) < int(S.gold):
		return "Потрібно %d 💰." % int(S.gold)
	p.gold = int(p.gold) - int(S.gold)
	p.learned.append(id)
	Classes.clear_cache()
	return ""
