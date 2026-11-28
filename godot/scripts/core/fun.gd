## Стрімерські й святкові штуки:
## • Люмі відповідає глядачам (!люмі <питання>);
## • глядач-супутник на день (!загін) — бʼється в підземеллях і балакає в дорозі;
## • стосунки в загоні: пари легенд дружать або сваряться (Bonds.st().pairs) — це впливає на атаку;
## • сезонні фестивалі з мінігрою й призами;
## • Нова гра+ — переродження з бонусами (Game.state.ng).
class_name Fun
extends RefCounted

# ---------------------------------------------------------------- Люмі відповідає чату

const LUMI_ANSWERS := {
	"love": ["Кохання? О, я в цьому експерт. Теоретично. Дуже теоретично.", "Так! Тобто… можливо. Напиши їй вірш. Ні, краще не пиши. Пошли квіти.", "Серце каже «так», а мій божественний календар каже «у четвер»."],
	"money": ["Гроші? Іди в гільдію, там платять. Мало, але чесно.", "Моя порада: купуй низько, продавай гоблінам. Вони не вміють рахувати.", "Багатство прийде! Можливо, не до тебе. Але десь прийде."],
	"fight": ["Перемогти? Звісно! Якщо випити зілля. І ще одне. І бігти, якщо що.", "Бий першим, кричи голосно, назву прийому — обов'язково!", "У бою головне — впевненість. І меч. Меч теж важливий."],
	"food": ["Їжа — це святе. Особливо пиріжки. Особливо мої. Не чіпай мої пиріжки.", "Суп у таверні той самий, що й тиждень тому. Не бери суп."],
	"lumi": ["Чи я гарна? Я БОГИНЯ. Це риторичне питання.", "Що я роблю ввечері? Пишу звіти й шукаю шкарпетку. Глямурне життя.", "Мій улюблений колір — рожевий. І золотий. І колір перемоги."],
	"when": ["Коли? Скоро. Божественне «скоро» — від п'яти хвилин до трьохсот років.", "Точно в четвер. Не питай, в який."],
	"generic": ["Так. Безумовно. Мабуть. Ні, точно так!", "Ні. Але якщо дуже хочеш — то так.", "Зірки кажуть «так». Зірки часто брешуть.", "Я подумаю. Я вже подумала. Відповідь — пиріжок.", "Запитай пізніше, я зараз рятую слиза з дерева.", "Мій божественний прогноз: сімдесят відсотків успіху і тридцять відсотків хаосу.", "Хороше питання! Відповідь знає лише вантажівка-кун."],
}
const LUMI_KEYS := {
	"love": ["кохан", "любов", "любиш", "серце", "дівчин", "хлопц", "побачен", "шлюб", "одруж", "пара"],
	"money": ["гроші", "грош", "золот", "багат", "бідн", "заробит", "ціна"],
	"fight": ["бій", "битв", "перемож", "бос", "дракон", "вбит", "сильн", "здолат"],
	"food": ["їж", "пиріж", "суп", "голод", "смачн", "борщ"],
	"lumi": ["ти ", "тебе", "твій", "твоя", "богин", "люмі"],
	"when": ["коли", "скільки чекат", "скоро"],
}


static func lumi_answer(question: String) -> String:
	var q := " " + question.to_lower() + " "
	for k in LUMI_KEYS:
		for w in LUMI_KEYS[k]:
			if q.contains(w):
				return str(LUMI_ANSWERS[k].pick_random())
	return str(LUMI_ANSWERS.generic.pick_random())


# ---------------------------------------------------------------- глядач-супутник

const VIEWER_ROLES := {
	"warrior": {"icon": "🗡️", "sig": {"name": "Удар з чату", "icon": "💥", "power": 1.8, "target": "one"}},
	"mage": {"icon": "🪄", "sig": {"name": "Емоут-вибух", "icon": "✨", "power": 1.2, "target": "all", "elem": "fire"}},
	"healer": {"icon": "💚", "sig": {"name": "Донат здоров'я", "icon": "💖", "heal": 1.4, "target": "party"}},
	"rogue": {"icon": "🗝️", "sig": {"name": "Спойлер у спину", "icon": "🔪", "power": 0.6, "hits": 4, "target": "one"}},
}
const VIEWER_LINES := [
	"Пишу в чат: герой — топ! О, я ж тепер у грі. Привіт, мамо!",
	"Я тут лише на день, тому б'ю за двох!",
	"Чат, ви це бачите? Я в загоні! Скріньте!",
	"Можна я понесу меч? Ні? Добре, понесу зілля.",
	"Модератори, не баньте мене, я тут у важливій місії!",
	"Я думав(ла), це буде легше. У чаті все виглядало простіше.",
	"Кидайте мені бали каналу, я рятую Дивосвіт!",
	"Ого, у грі навіть трава є. І вона колеться!",
]


static func viewer() -> Dictionary:
	var v = Game.state.get("viewer_ally")
	if not (v is Dictionary) or v.is_empty():
		return {}
	if Game.day_of(float(Game.state.get("minutes", 0.0))) > int(v.until):
		Game.state.viewer_ally = {}
		return {}
	return v


## Глядач приєднується до загону на добу. Повертає текст для тосту.
static func viewer_join(user: String) -> String:
	var cur := viewer()
	if not cur.is_empty() and str(cur.name).to_lower() != user.to_lower():
		return "📡 %s хоче в загін, але місце глядача зайняв(ла) %s до завтра!" % [user, cur.name]
	var roles := VIEWER_ROLES.keys()
	var role: String = roles[absi(hash(user.to_lower())) % roles.size()]
	Game.state.viewer_ally = {"name": user, "role": role, "until": Game.day_of(float(Game.state.get("minutes", 0.0))) + 1}
	return "📡 %s %s приєднується до загону на добу як %s!" % [VIEWER_ROLES[role].icon, user, {"warrior": "воїн", "mage": "маг", "healer": "цілитель", "rogue": "розбійник"}[role]]


## Союзник для підземелля (формат як у Bonds.ally_stats).
static func viewer_ally(hero_atk: float) -> Dictionary:
	var v := viewer()
	if v.is_empty():
		return {}
	var R: Dictionary = VIEWER_ROLES[v.role]
	return {"id": "viewer", "name": str(v.name), "icon": R.icon, "role": str(v.role), "atk": hero_atk * 0.45, "sig": R.sig, "sig_mult": 1.0, "gender": "m"}


# ---------------------------------------------------------------- стосунки в загоні

static func _pkey(a: String, b: String) -> String:
	return (a + "|" + b) if a < b else (b + "|" + a)


static func pairs() -> Dictionary:
	var s := Bonds.st()
	if not (s.get("pairs") is Dictionary):
		s.pairs = {}
	return s.pairs


static func pair(a: String, b: String) -> float:
	return float(pairs().get(_pkey(a, b), 0.0))


static func add_pair(a: String, b: String, n: float) -> float:
	var k := _pkey(a, b)
	pairs()[k] = clampf(float(pairs().get(k, 0.0)) + n, -50.0, 100.0)
	return float(pairs()[k])


static func pair_name(v: float) -> String:
	if v >= 60:
		return "нерозлийвода 💞"
	if v >= 30:
		return "друзі 🤝"
	if v <= -20:
		return "сваряться 😤"
	if v < 0:
		return "дуються 😒"
	return "знайомі"


## Після перемоги всі в загоні трохи зближуються.
static func on_win() -> void:
	var P: Array = Bonds.party()
	for i in P.size():
		for j in range(i + 1, P.size()):
			add_pair(str(P[i]), str(P[j]), 0.6)


## Атака від злагоди: друзі +4%, нерозлийвода +7%, сварка −3% за кожну пару в загоні.
static func synergy() -> float:
	var P: Array = Bonds.party()
	var t := 0.0
	for i in P.size():
		for j in range(i + 1, P.size()):
			var v := pair(str(P[i]), str(P[j]))
			t += 0.07 if v >= 60 else (0.04 if v >= 30 else (-0.03 if v <= -20 else 0.0))
	return t


# ---------------------------------------------------------------- фестивалі

## month — індекс у Defs.MONTHS (0 — Квітень), days — дні місяця (з 1).
const FESTS := [
	{"id": "truck", "name": "День вантажівки-куна", "icon": "🚚", "month": 0, "days": [10, 11, 12], "game": "timing", "hint": "Перестрибни через іграшкову вантажівку! Тисни в зеленій зоні.", "prize": "Кепка водія", "lumi": "Свято на честь вантажівки, що привезла тебе до мене! Я спекла торт у формі колеса."},
	{"id": "kupala", "name": "Ніч на Івана Купала", "icon": "🔥", "month": 3, "days": [6, 7, 8], "game": "timing", "hint": "Стрибай через вогнище! Тисни, коли полум'я в зеленій зоні.", "prize": "Вінок Купала", "lumi": "Купала! Шукай цвіт папороті. Якщо знайдеш — він мій, я давно хотіла."},
	{"id": "harvest", "name": "Обжинки", "icon": "🌾", "month": 5, "days": [20, 21, 22], "game": "keys", "hint": "В'яжи снопи: тисни стрілки вчасно!", "prize": "Солом'яний капелюх женця", "lumi": "Свято врожаю! Їж усе, що бачиш. Крім Злого гриба."},
	{"id": "pumpkin", "name": "Ніч гарбузів", "icon": "🎃", "month": 6, "days": [28, 29, 30], "game": "keys", "hint": "Вирізай гарбуз! Тисни стрілки вчасно, не поріж пальці.", "prize": "Гарбузовий шолом", "lumi": "Ніч гарбузів! Привиди сьогодні у відпустці. Ну, частина привидів."},
	{"id": "kolyada", "name": "Коляда і зимовий ярмарок", "icon": "⭐", "month": 8, "days": [24, 25, 26], "game": "keys", "hint": "Колядуй у такт: тисни стрілки вчасно!", "prize": "Шапка колядника", "lumi": "Коляда! Ходи по хатах, співай, збирай пиріжки. Половина — мені."},
	{"id": "maslyana", "name": "Масляна", "icon": "🥞", "month": 11, "days": [5, 6, 7], "game": "timing", "hint": "Підкинь млинець! Лови в зеленій зоні.", "prize": "Сковорідка-щит", "lumi": "Масляна! Млинці, сонце, весна. Я з'їла тридцять. Не суди мене."},
]


static func festival(minutes: float = -1.0) -> Dictionary:
	if minutes < 0:
		minutes = float(Game.state.get("minutes", 0.0))
	var day := Game.day_of(minutes)
	var month := (day / 30) % 12
	var dom := day % 30 + 1
	for F in FESTS:
		if int(F.month) == month and dom in F.days:
			return F
	return {}


static func fest_played_today() -> bool:
	return int(Game.state.get("fest_day", -1)) == Game.day_of(float(Game.state.get("minutes", 0.0)))


## Нагорода за мінігру фестивалю (score 0..1). Повертає рядки результату.
static func fest_reward(F: Dictionary, score: float) -> Array:
	var p := Player.ensure(Game.state)
	Game.state.fest_day = Game.day_of(float(Game.state.get("minutes", 0.0)))
	var out: Array = []
	var gold := int((40 + int(p.lvl) * 12) * (0.5 + score))
	p.gold = int(p.gold) + gold
	out.append("+%d 💰" % gold)
	if score >= 0.5:
		p.potions = int(p.potions) + 1
		out.append("+1 🧪")
	if score >= 0.7:
		var got: Array = p.get("fest_prizes", []) if p.get("fest_prizes") is Array else []
		if not (str(F.id) in got):
			var it := Items.make(str(p.cls), int(p.lvl), 3, "helmet")
			it.name = "%s %s" % [F.icon, F.prize]
			it.price = 1
			if Player.give_item(p, it):
				got.append(str(F.id))
				p.fest_prizes = got
				out.append("приз: %s!" % it.name)
	var ups := Player.add_xp(p, 30 + int(p.lvl) * 4)
	out.append("+досвід" + (" · новий рівень!" if ups > 0 else ""))
	return out


# ---------------------------------------------------------------- Нова гра+

const NG_MIN_LVL := 30


static func ng() -> int:
	return int(Game.state.get("ng", 0))


## Переродження: новий світ, рівень 1, але лишаються ім'я, походження, клас, легенди, бестіарій,
## прийоми наставника й чверть золота. Кожне переродження — +10% досвіду, +5% атаки й золота.
static func rebirth() -> void:
	var old := Game.state
	var op: Dictionary = old.player
	Game.new_game(str(old.hero_name), -1, str(op.cls), {"race": op.get("race", "human"), "gender": op.get("gender", "m"), "bless": op.get("bless", "")})
	var p: Dictionary = Game.state.player
	p.gold = int(p.gold) + int(op.gold) / 4
	for k in ["bestiary", "learned", "fest_prizes", "jack_skills", "god_goblin"]:
		if op.has(k):
			p[k] = op[k]
	if old.get("bonds") is Dictionary:
		var b: Dictionary = old.bonds.duplicate(true)
		b.cool = -999
		Game.state.bonds = b
	if old.has("difficulty"):
		Game.state.difficulty = old.difficulty
	Game.state.ng = int(old.get("ng", 0)) + 1
	Game.state.intro_done = true
	Game.state.rebirth_hello = true


static func bonus(p: Dictionary, key: String) -> float:
	var n := ng()
	var b := 0.0
	match key:
		"xp":
			b += n * 0.1
		"atk":
			b += n * 0.05 + synergy()
		"gold":
			b += n * 0.05
	return b
