## Сім Великих підземель: по 100 рівнів Глибин, про них постійно пліткують у тавернах,
## а на дні кожного — міфічний артефакт. Розміщення детерміноване від зерна світу (Great.apply у world).
class_name Great
extends RefCounted

const LIST := [
	{"name": "Безодня Тисячі Сходів", "icon": "🌀", "dtype": "crypt", "art": "myth_sword",
		"rumor": "Сходи там ведуть униз і тільки вниз. Хтось рахував — збився на тисячному й повернувся сивим."},
	{"name": "Крижане Серце Півночі", "icon": "❄️", "dtype": "ice", "art": "myth_crown",
		"rumor": "Там навіть вогонь замерзає. А на дні сидить корона, що пам'ятає першу зиму."},
	{"name": "Вогняна Утроба Світу", "icon": "🌋", "dtype": "volcano", "art": "myth_heart",
		"rumor": "Кажуть, на сотому рівні б'ється серце самого вулкана. Тук. Тук. Тук."},
	{"name": "Затонулий Храм Глибин", "icon": "🌊", "dtype": "sunken", "art": "myth_trident",
		"rumor": "Храм пішов під воду разом з морським богом. Його тризуб досі там — і досі злий."},
	{"name": "Лабіринт Фей-Сновидиць", "icon": "🍄", "dtype": "fey", "art": "myth_flower",
		"rumor": "Хто заходить у Лабіринт, спить і бачить сни. Хто доходить до кінця — прокидається з квіткою."},
	{"name": "Кістяна Вежа Некроманта", "icon": "💀", "dtype": "crypt", "art": "myth_phylactery",
		"rumor": "Вежа росте вниз, у землю, рівень за рівнем. Некромант на дні досі пише мемуари."},
	{"name": "Драконячий Некрополь", "icon": "🐉", "dtype": "dragon", "art": "myth_eye",
		"rumor": "Там поховані всі дракони світу. Окрім Праматері. Її око досі дивиться з глибини."},
]

## Міфічні артефакти — лише з дна Великих підземель.
const ARTS := [
	{"id": "myth_sword", "name": "Меч Першого Світанку", "icon": "🗡️", "fx": {"atk": 0.35, "crit": 0.08}, "desc": "+35% атаки, +8% криту. Світанок починається з нього.", "mythic": true},
	{"id": "myth_crown", "name": "Корона Вічної Зими", "icon": "👑", "fx": {"def": 0.35, "hp": 0.2}, "desc": "+35% захисту, +20% ❤. Холодна голова — гарячі перемоги.", "mythic": true},
	{"id": "myth_heart", "name": "Серце Вулкана", "icon": "❤️‍🔥", "fx": {"atk": 0.2, "regen": 0.015}, "desc": "+20% атаки, у бою +1,5% ❤ щосекунди. Тепло. Дуже тепло.", "mythic": true},
	{"id": "myth_trident", "name": "Тризуб Морського Бога", "icon": "🔱", "fx": {"crit": 0.15, "dodge": 0.1, "travel": 0.2}, "desc": "+15% криту, +10% ухилення, подорожі на 20% швидші.", "mythic": true},
	{"id": "myth_flower", "name": "Вічна Квітка Сну", "icon": "🌸", "fx": {"cdr": 0.3, "mp": 0.3}, "desc": "Навички на 30% швидші, +30% мани. Пахне спокоєм.", "mythic": true},
	{"id": "myth_phylactery", "name": "Філактерія Безсмертя", "icon": "⚱️", "fx": {"revive": 0.7, "hp": 0.15}, "desc": "Раз за похід воскрешає з 70% ❤, +15% ❤. Некромант не проти.", "mythic": true},
	{"id": "myth_eye", "name": "Око Праматері Драконів", "icon": "🐲", "fx": {"atk": 0.25, "def": 0.25, "xp": 0.3, "gold": 0.3}, "desc": "+25% атаки й захисту, +30% досвіду й золота.", "mythic": true},
]

static var _seed := -1
static var _map := {}   # dungeon id → індекс у LIST


## Позначити сім підземель у даних світу (ім'я, значок). Викликати після генерації.
static func apply(wd) -> void:
	_map = {}
	_seed = int(wd.world_seed)
	var cand: Array = wd.dungeons.filter(func(d): return not d.get("final", false) and str(d.type) != "hellgate")
	cand.sort_custom(func(a, b): return int(a.level) > int(b.level) or (int(a.level) == int(b.level) and int(a.id) < int(b.id)))
	var used_land := {}
	var picked: Array = []
	# спершу — по одному на материк, потім — решта найглибших, але не впритул одне до одного
	for pass_i in 2:
		for d in cand:
			if picked.size() >= LIST.size():
				break
			if picked.has(d):
				continue
			var land := int(wd.comp[int(d.cell)])
			if pass_i == 0 and used_land.has(land):
				continue
			var far := true
			for q in picked:
				if Vector2(d.x - q.x, d.y - q.y).length() < 30:
					far = false
			if not far:
				continue
			picked.append(d)
			used_land[land] = true
	for i in picked.size():
		var d: Dictionary = picked[i]
		_map[int(d.id)] = i
		d.great = i
		d.name = LIST[i].name
		d.level = maxi(int(d.level), 8 + i * 3)


static func idx(did: int) -> int:
	return int(_map.get(did, -1))


static func is_great(did: int) -> bool:
	return _map.has(did)


static func of(did: int) -> Dictionary:
	var i := idx(did)
	return LIST[i] if i >= 0 else {}


static func art(did: int) -> Dictionary:
	var i := idx(did)
	return ARTS[i] if i >= 0 else {}


static func ids() -> Array:
	return _map.keys()


## Плітка про одне з Великих підземель — напрямок від поселення, рекорд героїв, артефакт.
static func rumor(wd, pol, b: Dictionary, p: Dictionary) -> String:
	if _map.is_empty():
		return ""
	var bv := Vector2(b.x, b.y)
	var all: Array = ids()
	all.sort_custom(func(a, c): return Vector2(wd.dungeons[a].x, wd.dungeons[a].y).distance_to(bv) < Vector2(wd.dungeons[c].x, wd.dungeons[c].y).distance_to(bv))
	var did: int = all[0] if randf() < 0.6 else all.pick_random()
	var D: Dictionary = wd.dungeons[did]
	var G: Dictionary = of(did)
	var A: Dictionary = art(did)
	var dir := Vector2(D.x, D.y) - bv
	var side := "на північ" if absf(dir.y) > absf(dir.x) and dir.y < 0 else ("на південь" if absf(dir.y) > absf(dir.x) else ("на схід" if dir.x > 0 else "на захід"))
	var dist := int(dir.length())
	var dp: Dictionary = p.get("depths", {}).get(str(did), {"max": 0})
	var heroes: Array = pol.P.heroes.filter(func(h): return h.alive)
	var who: String = heroes.pick_random().name if not heroes.is_empty() else "якийсь лицар"
	var rec := 9 + absi(hash(str(did) + who)) % 60
	var lines := [
		"«%s %s — %s, днів %d ходу. %s»" % [G.icon, G.name, side, maxi(1, dist / 18), G.rumor],
		"«Кажуть, на сотому рівні «%s» лежить %s %s. Хто дійде — стане легендою. Ніхто не дійшов.»" % [G.name, A.icon, A.name],
		"«%s спускався в «%s» до %d рівня. Вийшов без брів, але з чудовими історіями.»" % [who, G.name, rec],
		"«Усього Великих підземель сім. Кожне — на сто рівнів. Мій дід знав усі сім. Ну, назви.»",
	]
	if int(dp.get("max", 0)) > 0:
		lines.append("«Чули? Ти дійшов(ла) до %d рівня «%s»! Барди вже пишуть пісню. Поки що — сумну.»" % [int(dp.max), G.name])
	return lines.pick_random()
