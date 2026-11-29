## Власний будинок (рівні, прибудови, город, скриня), професії й ремесло, власні землі з поселенцями.
## Стан: Game.state.house, Game.state.land, Game.state.prof, трави — у player.herbs.
class_name Estate
extends RefCounted

const HOUSE_LEVELS := [
	{"name": "Хатинка", "cost": 300, "plots": 2, "stash": 10, "annex": 1, "desc": "Дах є. Стіни теж. Мишей — троє, вони милі."},
	{"name": "Будиночок", "cost": 900, "plots": 3, "stash": 16, "annex": 2, "desc": "Вже можна запрошувати гостей. Небагатьох."},
	{"name": "Садиба", "cost": 2200, "plots": 4, "stash": 24, "annex": 3, "desc": "Сусіди заздрять. Кіт задоволений."},
	{"name": "Маєток", "cost": 5000, "plots": 6, "stash": 32, "annex": 4, "desc": "Є дворецький. Він трохи осуджує."},
	{"name": "Палац", "cost": 12000, "plots": 8, "stash": 48, "annex": 5, "desc": "Люмі питає, чи можна в гості. Можна."},
]

## v0.31: прибудови на подвір'ї — лише те, чого немає в самому домі (столи для ремесел, піч, скриня — усередині).
const ANNEXES := {
	"library": {"name": "Бібліотека", "icon": "📚", "cost": 400, "desc": "Раз на день — прочитати книгу: досвід, ремесло, знання про монстрів або мапи. Після сну вдома +20% досвіду."},
	"greenhouse": {"name": "Оранжерея", "icon": "🌿", "cost": 500, "desc": "Город росте вдвічі швидше, а тут ще й +2 тепличні грядки."},
	"cellar": {"name": "Погріб", "icon": "🛢️", "cost": 350, "desc": "+20 місць у скрині й бабусині соління: щодня банка (+1 зілля)."},
	"coop": {"name": "Курник", "icon": "🐔", "cost": 300, "desc": "Кури несуть яйця: щодня 3–6 яєць на продаж (золото) і трохи досвіду кулінара."},
	"apiary": {"name": "Пасіка", "icon": "🐝", "cost": 450, "desc": "Мед раз на два дні: +1 ефір (медовуха для мани) і золото за надлишок."},
	"training": {"name": "Тренувальний двір", "icon": "🎯", "cost": 600, "desc": "Раз на день — тренування з манекеном: досвід і стаміна."},
	"kennel": {"name": "Вольєр", "icon": "🐾", "cost": 400, "desc": "Пітомці живуть удома й щодня щось приносять: золото, трави чи навіть річ."},
}

## Книги бібліотеки (по одній на день).
const BOOKS := {
	"heroes": {"name": "«Сто подвигів, що закінчились добре»", "icon": "📕", "desc": "Досвід ×(рівень × 40)."},
	"smith": {"name": "«Ковальство для чайників»", "icon": "📘", "desc": "+досвід ковальства й ювелірства."},
	"herbs": {"name": "«Атлас трав і зілля»", "icon": "📗", "desc": "+досвід алхімії, травництва й фермерства."},
	"cook": {"name": "«Кухня Люмі (неофіційна)»", "icon": "📙", "desc": "+досвід кулінарії й рибальства."},
	"monsters": {"name": "«Монстри: хто кого їсть»", "icon": "📓", "desc": "+5 записів у бестіарій про випадкового монстра."},
	"maps": {"name": "«Мапи забутих шляхів»", "icon": "🗺️", "desc": "Відкриває туман навколо випадкового підземелля."},
}

const CROPS := {
	"healroot": {"name": "Цілюща трава", "icon": "🌿", "days": 3, "seed": 6, "yield": [2, 4], "lvl": 1, "price": 8},
	"starroot": {"name": "Зоряний корінь", "icon": "✨", "days": 5, "seed": 10, "yield": [1, 3], "lvl": 1, "price": 14},
	"pumpkin": {"name": "Гарбуз-велетень", "icon": "🎃", "days": 4, "seed": 8, "yield": [1, 2], "lvl": 2, "price": 35},
	"fireleaf": {"name": "Вогнелист", "icon": "🔥", "days": 6, "seed": 18, "yield": [1, 2], "lvl": 3, "price": 30},
	"moonflower": {"name": "Місячна квітка", "icon": "🌙", "days": 7, "seed": 30, "yield": [1, 2], "lvl": 4, "price": 45},
	# v0.30: городина для кухні — на грядках росте все, що треба алхімікам і кухарям
	"wheat": {"name": "Пшениця", "icon": "🌾", "days": 2, "seed": 4, "yield": [3, 5], "lvl": 1, "price": 5},
	"beet": {"name": "Буряк", "icon": "🟣", "days": 3, "seed": 5, "yield": [2, 4], "lvl": 1, "price": 6},
	"onion": {"name": "Цибуля", "icon": "🧅", "days": 2, "seed": 4, "yield": [2, 4], "lvl": 1, "price": 5},
	"garlic": {"name": "Часник", "icon": "🧄", "days": 3, "seed": 6, "yield": [2, 3], "lvl": 2, "price": 8},
	"berry": {"name": "Ягоди-веселки", "icon": "🍓", "days": 4, "seed": 9, "yield": [2, 4], "lvl": 2, "price": 12},
	"frostmint": {"name": "Морозна м'ята", "icon": "🌱", "days": 5, "seed": 14, "yield": [1, 3], "lvl": 3, "price": 22},
}

const RECIPES := {
	"potion": {"name": "Зілля здоров'я ×2", "need": {"healroot": 2}, "give": {"potions": 2}, "xp": 8, "lvl": 1},
	"ether": {"name": "Ефір", "need": {"starroot": 2}, "give": {"ethers": 1}, "xp": 10, "lvl": 1},
	"bigpotion": {"name": "Велике зілля ×3", "need": {"healroot": 3, "starroot": 1}, "give": {"potions": 3}, "xp": 14, "lvl": 3},
	"elixir": {"name": "Еліксир сили (+15% шкоди в наступному підземеллі)", "need": {"fireleaf": 1, "healroot": 1}, "give": {"elixir": 1}, "xp": 18, "lvl": 3},
	"bigether": {"name": "Ефір ×2 (м'ятний)", "need": {"frostmint": 1, "starroot": 1}, "give": {"ethers": 2}, "xp": 16, "lvl": 3},
	"moonpotion": {"name": "Місячне зілля ×4", "need": {"moonflower": 1, "healroot": 2, "berry": 1}, "give": {"potions": 4}, "xp": 22, "lvl": 4},
}

## Кування: руда → рівень предмета.
const FORGE := {
	"copper": {"lvl": 3, "need": 4}, "iron": {"lvl": 8, "need": 4}, "silver": {"lvl": 14, "need": 4},
	"gold": {"lvl": 20, "need": 3}, "mithril": {"lvl": 30, "need": 3}, "crystal": {"lvl": 16, "need": 3},
}

const PROFS := {"smith": "Ковальство", "alchemy": "Алхімія", "farming": "Фермерство", "mining": "Гірництво",
	"fishing": "Рибальство", "herbalism": "Травництво", "cooking": "Кулінарія", "jewel": "Ювелірство"}

const LAND_TIERS := [
	{"name": "Хутір", "lots": 4, "cap": 30, "cost": 1500, "rank": 2, "desc": "Кілька хат, курка й мрія."},
	{"name": "Маєток", "lots": 7, "cap": 70, "cost": 4000, "rank": 3, "desc": "Є паркан. Паркан — це вже статус."},
	{"name": "Фортеця", "lots": 10, "cap": 160, "cost": 10000, "rank": 4, "desc": "Мури, вежі й власний прапор."},
	{"name": "Замок", "lots": 13, "cap": 360, "cost": 25000, "rank": 5, "desc": "Королі починають надсилати листівки."},
]

## v0.34: кожна будівля одна — її не дублюють, а підіймають рівень (до MAX_LVL, і не вище за рівень поселення + 2).
## zone — де вона стоїть: house — житловий квартал, craft — ремісничий (займає ділянку), field — поля,
## forest — ліс, mine — копальні, water — берег, wall — мури по периметру. jobs — робочих місць на рівень.
const LAND_BUILD := {
	"houses": {"name": "Житловий квартал", "icon": "🏘️", "zone": "house", "gold": 120, "wood": 15, "stone": 0, "jobs": 0, "desc": "Хати для жителів: +місця для населення на кожен рівень"},
	"farm": {"name": "Ферма", "icon": "🌾", "zone": "field", "gold": 150, "wood": 0, "stone": 0, "jobs": 8, "desc": "Лани довкола: +їжа (більше на рівнинах)"},
	"fishery": {"name": "Рибальня", "icon": "🐟", "zone": "water", "gold": 180, "wood": 10, "stone": 0, "jobs": 5, "need": "water", "desc": "+їжа з річки чи моря (потрібна вода поруч)"},
	"sawmill": {"name": "Лісоповал", "icon": "🪵", "zone": "forest", "gold": 200, "wood": 0, "stone": 0, "jobs": 6, "desc": "Лісоруби й пилорама в лісі: +дерево (більше в густому лісі)"},
	"hunter": {"name": "Мисливська заимка", "icon": "🏹", "zone": "forest", "gold": 160, "wood": 8, "stone": 0, "jobs": 3, "need": "forest", "desc": "Дичина й шкури: +їжа і трохи золота (потрібен ліс поруч)"},
	"quarry": {"name": "Каменоломня", "icon": "🪨", "zone": "mine", "gold": 250, "wood": 10, "stone": 0, "jobs": 6, "desc": "+камінь (більше біля пагорбів)"},
	"mine": {"name": "Рудня", "icon": "⛏️", "zone": "mine", "gold": 450, "wood": 20, "stone": 10, "jobs": 8, "need": "hills", "desc": "Шахта: +руда щодня, туди можна спуститися (потрібні пагорби чи гори)"},
	"tavern": {"name": "Корчма", "icon": "🍺", "zone": "craft", "gold": 300, "wood": 20, "stone": 5, "jobs": 3, "desc": "+золото, поселенці приходять охочіше, жителі веселіші"},
	"market": {"name": "Торжок", "icon": "💰", "zone": "craft", "gold": 400, "wood": 25, "stone": 15, "jobs": 3, "desc": "+золото від торгівлі"},
	"chapel": {"name": "Каплиця Люмі", "icon": "⛪", "zone": "craft", "gold": 350, "wood": 15, "stone": 20, "jobs": 2, "desc": "Жителі щасливіші, народжується більше дітей"},
	"smithy": {"name": "Кузня", "icon": "⚒️", "zone": "craft", "gold": 380, "wood": 15, "stone": 15, "jobs": 4, "desc": "Перековує руду на золото й зброю для ополчення"},
	"granary": {"name": "Комора", "icon": "🏚️", "zone": "craft", "gold": 220, "wood": 20, "stone": 5, "jobs": 1, "desc": "+300 до запасу їжі, дерева й каменю на рівень"},
	"barracks": {"name": "Казарма", "icon": "🛡️", "zone": "craft", "gold": 500, "wood": 30, "stone": 30, "jobs": 2, "desc": "Більший набір у гарнізон (+2% населення на рівень), муштра"},
	"guild_adv": {"name": "Гільдія авантюристів", "icon": "⚔️", "zone": "craft", "gold": 900, "wood": 40, "stone": 30, "jobs": 2, "title": 1, "desc": "Власна гільдія: авантюристи б'ють монстрів довкола, приносять золото й героїв"},
	"guild_thief": {"name": "Гільдія злодіїв", "icon": "🗝️", "zone": "craft", "gold": 700, "wood": 20, "stone": 10, "jobs": 2, "title": 1, "desc": "Тіньовий дохід і шпигуни. Жителі трохи нервують"},
	"guild_trade": {"name": "Торгова гільдія", "icon": "⚖️", "zone": "craft", "gold": 1000, "wood": 30, "stone": 30, "jobs": 3, "title": 1, "desc": "Купці: +% до золота всіх твоїх поселень"},
	"order_hall": {"name": "Командорство ордену", "icon": "🗡️", "zone": "craft", "gold": 1500, "wood": 40, "stone": 60, "jobs": 2, "title": 1, "desc": "Дім лицарського ордену: більше лицарів і нові герої"},
	"walls": {"name": "Мури", "icon": "🧱", "zone": "wall", "gold": 600, "wood": 10, "stone": 50, "jobs": 0, "desc": "+оборона й гарнізон; на 2-му рівні — кам'яні з вежами"},
}
const MAX_LVL := 5
const ZONES := {"house": "🏘️ Житловий квартал", "craft": "🏛️ Ремесла й служби", "field": "🌾 Поля", "forest": "🌲 Ліс", "mine": "⛏️ Копальні", "water": "🐟 Берег", "wall": "🧱 Оборона"}


# ---------------------------------------------------------------- state

static func house() -> Dictionary:
	var h = Game.state.get("house")
	if not (h is Dictionary):
		return {}
	# міграція: старі майстерня й лабораторія стали столами в домі — замість них тренувальний двір і пасіка
	var an: Array = h.get("annex", [])
	for pair in [["workshop", "training"], ["lab", "apiary"]]:
		var i := an.find(pair[0])
		if i >= 0:
			an[i] = pair[1] if not an.has(pair[1]) else "coop"
	if not (h.get("daily") is Dictionary):
		h.daily = {}
	return h


## Чи вже робили сьогодні дію key (і позначити, якщо mark).
static func done_today(key: String, mark := false, every := 1) -> bool:
	var h := house()
	var last := int(h.daily.get(key, -999))
	if today() - last < every:
		return true
	if mark:
		h.daily[key] = today()
	return false


## Дія прибудови на подвір'ї. Повертає текст результату.
static func annex_action(key: String) -> String:
	var h := house()
	var p := Player.ensure(Game.state)
	if not h.get("annex", []).has(key):
		return "Ще не збудовано."
	match key:
		"cellar":
			if done_today("cellar", true):
				return "Сьогоднішню банку вже взято. Бабуся сказала — не жадібнічати."
			p.potions = int(p.potions) + 1
			return "🥒 Банка бабусиних солінь! +1 зілля (так, це теж ліки)."
		"coop":
			if done_today("coop", true):
				return "Кури вже знеслися сьогодні. Вони теж мають право на вихідний."
			var n := randi_range(3, 6)
			p.gold = int(p.gold) + n * 6
			var up := prof_xp("cooking", n)
			return "🥚 Зібрано %d яєць: продано за %d 💰.%s" % [n, n * 6, (" " + up) if up != "" else ""]
		"apiary":
			if done_today("apiary", true, 2):
				return "Бджоли ще працюють. Мед буде раз на два дні."
			p.ethers = int(p.ethers) + 1
			p.gold = int(p.gold) + 40
			return "🍯 Мед! +1 ефір (медовуха для мани) і 40 💰 за надлишок."
		"training":
			if done_today("training", true):
				return "Манекен просить пощади. Завтра."
			var xp := int(p.lvl) * 35 + 40
			Player.add_xp(p, xp)
			if p.has("stamina"):
				p.stamina = float(p.stamina) + 0.0
			return "🎯 Година з манекеном: +%d досвіду. Манекен втратив голову. Знову." % xp
		"kennel":
			if done_today("kennel", true):
				return "Пітомці вже приносили сьогодні подарунки. Тепер вони сплять."
			if Pets.owned(p).is_empty():
				return "Вольєр порожній. Пітомців купують у зоокрамниці при стайні."
			var r := randf()
			if r < 0.5:
				var g := randi_range(30, 80) + int(p.lvl) * 3
				p.gold = int(p.gold) + g
				return "🐾 Пітомці викопали скарб: +%d 💰." % g
			elif r < 0.85:
				var crop: String = CROPS.keys().pick_random()
				herbs(p)[crop] = int(herbs(p).get(crop, 0)) + 2
				return "🐾 Пітомці принесли %s %s ×2. Звідки — краще не питати." % [CROPS[crop].icon, CROPS[crop].name]
			var it := Items.make(str(p.cls), int(p.lvl), 2)
			if Player.give_item(p, it):
				return "🐾 Пітомці притягли річ: %s! Хтось у сусідньому селі шукає її." % it.name
			return "🐾 Пітомці принесли річ, але сумка повна."
		"greenhouse":
			return "🌿 Теплі ряди: тут город росте вдвічі швидше, а тепличних грядок на 2 більше."
	return ""


static func _ups(a: Array) -> String:
	var o := ""
	for x in a:
		if str(x) != "":
			o += str(x) + " "
	return o


## Прочитати книгу в бібліотеці (раз на день).
static func read_book(id: String, wd = null) -> String:
	var h := house()
	var p := Player.ensure(Game.state)
	if not h.get("annex", []).has("library"):
		return "Бібліотеки ще немає."
	if done_today("library", false):
		return "Сьогодні вже читав(ла). Очі злипаються, літери танцюють."
	done_today("library", true)
	match id:
		"heroes":
			var xp := int(p.lvl) * 40
			Player.add_xp(p, xp)
			return "📕 Надихає! +%d досвіду." % xp
		"smith":
			return "📘 +25 досвіду ковальства, +15 ювелірства. " + _ups([prof_xp("smith", 25), prof_xp("jewel", 15)]) + "Тепер ти знаєш, де в молота ручка."
		"herbs":
			return "📗 +20 досвіду алхімії, +15 травництва й фермерства. " + _ups([prof_xp("alchemy", 20), prof_xp("herbalism", 15), prof_xp("farming", 15)]) + "Трави тебе поважають."
		"cook":
			return "📙 +25 досвіду кулінарії, +15 рибальства. " + _ups([prof_xp("cooking", 25), prof_xp("fishing", 15)]) + "Рецепт борщу Люмі — на 40-й сторінці."
		"monsters":
			var k: String = DungeonGen.MONSTERS.keys().pick_random()
			for i in 5:
				Bestiary.kill(p, k)
			return "📓 Ти багато дізнався про %s: +5 записів у бестіарій." % DungeonGen.MONSTERS[k].name
		"maps":
			return "🗺️ maps"
	return ""


## v0.32: поточне власне поселення (див. Domain). Старі сейви мігрує Domain.migrate.
static func land() -> Dictionary:
	var l = Game.state.get("land")
	if l is Dictionary and not l.is_empty() and Game.world != null:
		Domain.migrate(Game.world)
	return Domain.cur()


static func profs() -> Dictionary:
	if not (Game.state.get("prof") is Dictionary):
		Game.state.prof = {}
	var pr: Dictionary = Game.state.prof
	for k in PROFS:
		if not pr.has(k):
			pr[k] = {"lvl": 1, "xp": 0}
	return pr


static func prof_lvl(key: String) -> int:
	return int(profs()[key].lvl)


static func prof_xp(key: String, n: int) -> String:
	var pr: Dictionary = profs()[key]
	pr.xp = int(pr.xp) + n
	var need := 20 + int(pr.lvl) * 25
	if int(pr.xp) >= need and int(pr.lvl) < 20:
		pr.xp = int(pr.xp) - need
		pr.lvl = int(pr.lvl) + 1
		return "🎓 %s: рівень %d!" % [PROFS[key], int(pr.lvl)]
	return ""


static func herbs(p: Dictionary) -> Dictionary:
	if not (p.get("herbs") is Dictionary):
		p.herbs = {}
	return p.herbs


static func today() -> int:
	return int(Game.state.get("day_ticked", 0))


# ---------------------------------------------------------------- house

static func buy_house(b: Dictionary) -> String:
	var p := Player.ensure(Game.state)
	var cost: int = HOUSE_LEVELS[0].cost
	if not house().is_empty():
		return "У тебе вже є дім."
	if int(p.gold) < cost:
		return "Потрібно %d 💰." % cost
	p.gold = int(p.gold) - cost
	Game.state.house = {"barony": int(b.id), "lvl": 0, "annex": [], "plots": [], "stash": [], "slept": -1}
	Domain.home()  # v0.33: дім ставиться окремо на вільній ділянці королівства
	return ""


static func upgrade_house() -> String:
	var h := house()
	var p := Player.ensure(Game.state)
	if int(h.lvl) >= HOUSE_LEVELS.size() - 1:
		return "Це вже палац. Далі — тільки небо."
	var cost: int = HOUSE_LEVELS[int(h.lvl) + 1].cost
	if int(p.gold) < cost:
		return "Потрібно %d 💰." % cost
	p.gold = int(p.gold) - cost
	h.lvl = int(h.lvl) + 1
	return ""


static func stash_cap() -> int:
	var h := house()
	return int(HOUSE_LEVELS[int(h.lvl)].stash) + (20 if h.annex.has("cellar") else 0)


static func plots_cap() -> int:
	var h := house()
	return int(HOUSE_LEVELS[int(h.lvl)].plots) + (2 if h.annex.has("greenhouse") else 0)


static func build_annex(key: String) -> String:
	var h := house()
	var p := Player.ensure(Game.state)
	if h.annex.has(key):
		return "Вже збудовано."
	if h.annex.size() >= int(HOUSE_LEVELS[int(h.lvl)].annex):
		return "Немає місця — розшир дім."
	var cost: int = ANNEXES[key].cost
	if int(p.gold) < cost:
		return "Потрібно %d 💰." % cost
	p.gold = int(p.gold) - cost
	h.annex.append(key)
	return ""


static func sleep_home() -> String:
	var h := house()
	var p := Player.ensure(Game.state)
	p.hp = Player.max_hp(p)
	p.mp = Player.max_mp(p)
	h.slept = today()
	if h.annex.has("library"):
		p.rested = true
		return "Ти виспався в рідному ліжку й почитав перед сном. +20% досвіду в наступному підземеллі!"
	return "Ти виспався в рідному ліжку. Немає нічого кращого за власну подушку."


# ---------------------------------------------------------------- garden

static func plant(crop: String) -> String:
	var h := house()
	var p := Player.ensure(Game.state)
	var C: Dictionary = CROPS[crop]
	if h.plots.size() >= plots_cap():
		return "Усі грядки зайняті."
	if prof_lvl("farming") < int(C.lvl):
		return "Потрібне фермерство %d рівня." % int(C.lvl)
	if int(p.gold) < int(C.seed):
		return "Насіння коштує %d 💰." % int(C.seed)
	p.gold = int(p.gold) - int(C.seed)
	h.plots.append({"crop": crop, "day": today()})
	return ""


static func grow_days(crop: String) -> float:
	var d: float = CROPS[crop].days
	return d / 2.0 if house().get("annex", []).has("greenhouse") else d


static func ripe(plot: Dictionary) -> bool:
	return today() - int(plot.day) >= grow_days(plot.crop)


static func harvest() -> String:
	var h := house()
	var p := Player.ensure(Game.state)
	var keep: Array = []
	var got := {}
	var xp := 0
	for pl in h.plots:
		if ripe(pl):
			var C: Dictionary = CROPS[pl.crop]
			var n := randi_range(int(C.yield[0]), int(C.yield[1])) + prof_lvl("farming") / 4
			herbs(p)[pl.crop] = int(herbs(p).get(pl.crop, 0)) + n
			got[C.name] = int(got.get(C.name, 0)) + n
			xp += 6
		else:
			keep.append(pl)
	h.plots = keep
	if got.is_empty():
		return "Ще нічого не достигло. Город дивиться на тебе з докором."
	var parts: Array = []
	for k in got:
		parts.append("%s ×%d" % [k, got[k]])
	var up := prof_xp("farming", xp)
	return "Зібрано: " + ", ".join(PackedStringArray(parts)) + ((" · " + up) if up != "" else "")


static func herb_value(p: Dictionary) -> int:
	var v := 0
	for k in herbs(p):
		v += int(herbs(p)[k]) * int(CROPS[k].price)
	return v


static func sell_herbs(p: Dictionary) -> int:
	var v := herb_value(p)
	p.herbs = {}
	p.gold = int(p.gold) + v
	return v


# ---------------------------------------------------------------- crafting

static func can_brew(key: String) -> bool:
	var p := Player.ensure(Game.state)
	var R: Dictionary = RECIPES[key]
	if prof_lvl("alchemy") < int(R.lvl):
		return false
	for k in R.need:
		if int(herbs(p).get(k, 0)) < int(R.need[k]):
			return false
	return true


static func brew(key: String) -> String:
	if not can_brew(key):
		return "Не вистачає трав або вміння."
	var p := Player.ensure(Game.state)
	var R: Dictionary = RECIPES[key]
	for k in R.need:
		herbs(p)[k] = int(herbs(p)[k]) - int(R.need[k])
	for k in R.give:
		if k == "elixir":
			p.elixir = true
		else:
			p[k] = int(p[k]) + int(R.give[k])
	var up := prof_xp("alchemy", int(R.xp))
	return "Зварено: %s%s" % [R.name, (" · " + up) if up != "" else ""]


static func forge(ore: String, slot: String) -> Dictionary:
	var p := Player.ensure(Game.state)
	var F: Dictionary = FORGE[ore]
	if int(p.ore.get(ore, 0)) < int(F.need):
		return {"err": "Потрібно %s ×%d." % [Player.ORES[ore].name, int(F.need)]}
	if p.bag.size() >= Player.bag_max(p):
		return {"err": "Торба повна."}
	p.ore[ore] = int(p.ore[ore]) - int(F.need)
	var sl := prof_lvl("smith")
	var lvl := maxi(int(F.lvl), int(p.lvl) - 2) + sl / 3
	var rar := mini(4, Items.roll_rarity(0.04 * sl))
	var it := Items.make(str(p.cls), lvl, rar, "trinket" if ore == "crystal" else slot)
	it.name = it.name + " (власної роботи)"
	Player.give_item(p, it)
	var up := prof_xp("smith", 12 + int(F.lvl))
	return {"item": it, "msg": up}


# ---------------------------------------------------------------- lands

static func buy_land(b: Dictionary) -> String:
	var g := Guild.state()
	var T: Dictionary = LAND_TIERS[0]
	if not Domain.towns().is_empty():
		return "У тебе вже є землі. Нові поселення засновують у маєтку (керування володіннями)."
	if Guild.rank_i(g) < int(T.rank):
		return "Корона дарує землі лише авантюристам рангу %s і вище." % Guild.RANKS[int(T.rank)]
	if Game.world == null:
		return "Світ ще не готовий."
	return Domain.found(Game.world, Vector2i(int(b.x), int(b.y)), false, true)


static func upgrade_land() -> String:
	var L := land()
	var p := Player.ensure(Game.state)
	if int(L.tier) >= LAND_TIERS.size() - 1:
		return "Вище замку — лише королівство. (Колись!)"
	var T: Dictionary = LAND_TIERS[int(L.tier) + 1]
	if Guild.rank_i(Guild.state()) < int(T.rank):
		return "Потрібен ранг гільдії %s." % Guild.RANKS[int(T.rank)]
	if int(p.gold) < int(T.cost) or int(L.stone) < 20 * (int(L.tier) + 1):
		return "Потрібно %d 💰 і %d каменю." % [int(T.cost), 20 * (int(L.tier) + 1)]
	p.gold = int(p.gold) - int(T.cost)
	L.stone = int(L.stone) - 20 * (int(L.tier) + 1)
	L.tier = int(L.tier) + 1
	Domain.add_merit(8 + 4 * int(L.tier))
	return ""


static func count_bld(key: String) -> int:
	return Domain.lvl(land(), key)


## Ціна наступного рівня будівлі: кожен рівень дорожчий за попередній.
static func build_cost(key: String, cur: int) -> Dictionary:
	var B: Dictionary = LAND_BUILD[key]
	var m := 1.0 + 0.8 * cur
	return {"gold": int(int(B.gold) * m), "wood": int(int(B.wood) * m), "stone": int(int(B.stone) * m + (10 * cur if key != "walls" else 0))}


static func max_lvl(L: Dictionary) -> int:
	return mini(MAX_LVL, int(L.get("tier", 0)) + 2)


## Збудувати (рівень 1) або підняти рівень. Ділянки займають лише будівлі ремісничого кварталу.
static func build_land(key: String) -> String:
	var L := land()
	if L.is_empty():
		return "Земель ще немає."
	var p := Player.ensure(Game.state)
	var B: Dictionary = LAND_BUILD[key]
	var cur := Domain.lvl(L, key)
	if B.has("title") and int(Domain.st().title) < int(B.title):
		return "%s дозволено засновувати лише барону й вище." % B.name
	if cur >= max_lvl(L):
		return "%s вже рівня %d — вище не дозволяє рівень поселення («%s»)." % [B.name, cur, LAND_TIERS[int(L.tier)].name] if cur < MAX_LVL else "%s — найвищого рівня!" % B.name
	if cur == 0 and B.has("need") and Game.world != null:
		var m := Domain.terrain_mix(Game.world, L)
		if B.need == "water" and int(m.water) < 3:
			return "Рибальні потрібна вода поруч — а тут хіба що калюжа."
		if B.need == "hills" and int(m.hills) + int(m.mount) < 4:
			return "Рудню будують біля пагорбів чи гір. Тут руда хіба в казках."
		if B.need == "forest" and int(m.forest) < 4:
			return "Мисливцям потрібен ліс поруч — а тут три кущі й ображений заєць."
	if cur == 0 and str(B.zone) == "craft" and Domain.lots_used(L) >= int(LAND_TIERS[int(L.tier)].lots):
		return "Усі ділянки ремісничого кварталу зайняті — підніми рівень наявних будівель або розшир поселення."
	var c := build_cost(key, cur)
	if int(p.gold) < int(c.gold) or int(L.wood) < int(c.wood) or int(L.stone) < int(c.stone):
		return "Потрібно %d 💰, %d дерева, %d каменю." % [int(c.gold), int(c.wood), int(c.stone)]
	p.gold = int(p.gold) - int(c.gold)
	L.wood = int(L.wood) - int(c.wood)
	L.stone = int(L.stone) - int(c.stone)
	Domain.set_lvl(L, key, cur + 1)
	if cur > 0:
		Domain.add_merit(1)
	return ""


## v0.34: набір поселенців — три способи. herald: глашатаї (дешево), recruit: вербувальники в містах (більше людей),
## refuge: притулок біженцям (безкоштовно, але настрій падає).
const SETTLER_WAYS := {
	"herald": {"name": "📣 Глашатаї", "gold": 60, "n": [5, 12], "cool": 7, "happy": 0, "desc": "Рознести звістку довкола"},
	"recruit": {"name": "📜 Вербувальники в містах", "gold": 260, "n": [14, 26], "cool": 12, "happy": 0, "title": 1, "desc": "Кличуть ремісників із сусідніх міст"},
	"refuge": {"name": "⛺ Притулок біженцям", "gold": 0, "n": [8, 18], "cool": 15, "happy": -12, "desc": "Безкоштовно, але голодні й налякані"},
}


static func invite_settlers(way := "herald") -> String:
	var L := land()
	var p := Player.ensure(Game.state)
	var W: Dictionary = SETTLER_WAYS.get(way, SETTLER_WAYS.herald)
	if int(L.cool) > today():
		return "Глашатаї ще відпочивають (%d дн.)." % (int(L.cool) - today())
	if W.has("title") and int(Domain.st().title) < int(W.title):
		return "Вербувальників наймає лише барон і вище."
	if int(p.gold) < int(W.gold):
		return "Потрібно %d 💰." % int(W.gold)
	if int(L.pop) + int(L.incoming) >= Domain.cap_of(L):
		return "Нема де жити! Підніми рівень житлового кварталу (%d/%d)." % [int(L.pop) + int(L.incoming), Domain.cap_of(L)]
	p.gold = int(p.gold) - int(W.gold)
	var n := randi_range(int(W.n[0]), int(W.n[1])) + Domain.lvl(L, "tavern") * 3
	L.incoming = int(L.incoming) + n
	L.cool = today() + int(W.cool)
	L.happy = clampi(int(L.happy) + int(W.happy), 0, 100)
	return "Глашатаї рознесли звістку! Скоро прийде ~%d поселенців." % n


## Щоденний хід усіх власних поселень і загонів (v0.32 — Domain). Повертає новини.
static func land_daily(pol: Politics) -> Array:
	return Domain.daily(pol)


static func collect_land() -> int:
	var L := land()
	var g := int(L.gold)
	L.gold = 0
	var p := Player.ensure(Game.state)
	p.gold = int(p.gold) + g
	return g
