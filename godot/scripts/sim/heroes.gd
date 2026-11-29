## Мандрівні НПС-герої Дивосвіту: ходять дорогами, чистять підземелля, б'ють орди,
## допомагають своїм арміям, гинуть і прославляються. Порт src/js/heroes.js.
class_name Heroes
extends RefCounted

const NAMES := {
	"human": [["Олександр", "Ґюнтер", "Мирослав", "Едвін", "Ростислав", "Ганс", "Лукас", "Богдан", "Арнольд", "Тимофій", "Оскар", "Северин", "Ярема"], ["Ірина", "Ельза", "Марта", "Беатріс", "Злата", "Роксана", "Соломія", "Хельга", "Мілана", "Ліза", "Ядвіга"]],
	"elf": [["Леголін", "Аеріон", "Фаендир", "Елронд-молодший"], ["Галадріна", "Арвелія", "Сільвана", "Німіель"]],
	"darkelf": [["Дріззен", "Зак'нафар", "Вельтар"], ["Віерна", "Шал'ра", "Ілівара"]],
	"dwarf": [["Ґімлін", "Торбрант", "Бруенор", "Дуррін"], ["Гельда", "Брунгільда", "Дагна"]],
	"orc": [["Гром'аш", "Тралл-не-той", "Урзог", "Брокк"], ["Гарга", "Шарка", "Урса"]],
	"goblin": [["Шмаркля", "Гниль", "Зубастик", "Хапко"], ["Шмарка", "Липучка", "Гризля"]],
	"beast": [["Рекс", "Вовкобій", "Тигран", "Ліс"], ["Мяу-Мі", "Ліса", "Пума", "Рінко"]],
	"halfling": [["Більбо-не-той", "Пипин", "Тоддо", "Сем"], ["Розі", "Маргаритка", "Пиріжечка"]],
	"dragonkin": [["Ігнар", "Вірмаксіон", "Драгомир"], ["Ігніра", "Скайла", "Драгомила"]],
}
const EPITHETS := [["Безстрашний", "Безстрашна"], ["Невдаха", "Невдаха"], ["Сяйливий", "Сяйлива"], ["Вічно голодний", "Вічно голодна"], ["Майже легендарний", "Майже легендарна"], ["Залізний", "Залізна"], ["Тихий", "Тиха"], ["Гучний", "Гучна"], ["Щасливчик", "Щасливиця"], ["Похмурий", "Похмура"], ["Драконоборець", "Драконоборка"], ["Чарівний", "Чарівна"], ["Ледачий", "Ледача"], ["Сліпий (але влучний)", "Сліпа (але влучна)"], ["Рудий", "Руда"], ["Ввічливий", "Ввічлива"], ["Шостипалий", "Шостипала"], ["Без штанів", "Без шкарпеток"]]
const RIVALS := [
	["Кірилл «Чорний Мечник»", "m", "swordsman", "Двоє мечів, нуль друзів, багато пафосу."],
	["Кадзуо Безталанний", "m", "rogue", "Переродився з богинею, яка постійно плаче."],
	["Аяно Слизова Королева", "f", "mage", "Переродилась слизом. Потім стала людиною. Не питайте."],
	["Сатоші з Гачею", "m", "archer", "Витратив усі гроші на гачу ще в минулому житті."],
	["Пані Ольга з Бухгалтерії", "f", "priest", "Прийшла з того ж офісу, що й ти. Вимагає звіт."],
]
const LINES := [
	"Я очистив шість підземель цього тижня. А ти?",
	"Не заважай, я рятую королівство. Знову.",
	"Хочеш автограф? Ні? Я все одно розпишусь.",
	"Бачив орду біля лісу. Я перелякав її пафосною промовою.",
	"Мій меч має ім'я. А твій?",
	"Колись і ти станеш героєм. Мабуть. Ну, може.",
	"Шукаю пригод. І шкарпетку. Не бачив синю шкарпетку?",
	"Мене двічі вбивали. Богиня вже дає знижку.",
]


const RANKS := ["F", "E", "D", "C", "B", "A", "S"]
const RANK_GP := [0, 30, 80, 160, 280, 450, 700]
const PARTY_A := ["Сяйво", "Клинки", "Крила", "Шепіт", "Ікла", "Зорі", "Вітри", "Серця", "Тіні", "Пелюстки", "Сльози", "Кулаки"]
const PARTY_B := ["Світанку", "Сакури", "Безодні", "Місяця", "Дракона", "Останнього Шансу", "Вічного Обіду", "Північного Вітру", "Люмі", "Без Карти", "Срібної Ложки", "Тисячі Слизів"]
const QUESTS := [
	["hunt", "🐺 Полювання на чудовисько"], ["escort", "🐪 Охорона каравану"], ["herbs", "🌿 Збір місячних трав"],
	["rescue", "🧝 Порятунок полоненої принцеси"], ["subjugate", "💀 Придушення орди"], ["delivery", "📦 Доставка таємного листа"],
	["slime", "🟢 Нашестя слизів у підвалі"], ["cat", "🐈 Пошук кота бургомістра"],
]
const DOING := {
	"dungeon": "штурмує підземелля «%s»", "army": "мчить на «%s»", "support": "веде загін «%s»", "town": "мандрує до %s",
	"quest": "виконує квест: %s", "train": "тренується в %s", "rift": "закриває розлом біля %s", "home": "повертається до гільдії",
}
const LIFE_LINES := [
	"%s пропив(ла) у таверні %s усю нагороду. Знову.", "%s допоміг(ла) бабусі в %s перенести гарбуз. Гарбуз був розміром з карету.",
	"%s купив(ла) в %s «легендарний» меч. Продавець уже втік.", "%s співав(ла) караоке в таверні %s. Барда побито.",
	"%s отримав(ла) лист від фанатки в %s. Сто сторінок і віршики.", "%s проспав(ла) у %s три дні після походу. Заслужено.",
	"%s вчив(ла) дітей у %s махати дерев'яним мечем. Дітям сподобалось більше, ніж батькам.",
]


static func make_hero(pol: Politics, rng: Rng, opts: Dictionary = {}) -> Dictionary:
	var wd := pol.wd
	var P := pol.P
	var realms := wd.realms.filter(func(r): return not r.is_demon and not P.realms[r.id].dead)
	var R: Dictionary = wd.realms[opts.realm] if opts.has("realm") else rng.pick(realms)
	var race: String = R.get("race_key", "human")
	var female: bool = opts.get("female", rng.chance(0.45))
	var pool: Array = NAMES.get(race, NAMES.human)
	var cls: String = opts.get("cls", rng.pick(Defs.HERO_CLASSES.keys()))
	var used := {}
	for x in P.heroes:
		if x.alive:
			used[str(x.name).split(" ")[0]] = true
	var first: String = rng.pick(pool[1 if female else 0])
	for t in 8:
		if not used.has(first):
			break
		first = rng.pick(pool[1 if female else 0])
	var ep: String = rng.pick(EPITHETS)[1 if female else 0]
	var own := wd.baronies.filter(func(b): return int(b.owner) == R.id and int(b.occ) < 0)
	var at: Dictionary = rng.pick(own) if not own.is_empty() else wd.baronies[R.capital]
	var lvl: int = opts.get("lvl", rng.rangei(3, 16))
	var h := {
		"id": P.next_id, "name": opts.get("name", "%s %s" % [first, ep]), "female": female, "race": race, "cls": cls,
		"lvl": lvl, "xp": 0, "realm": R.id, "node": at.id, "path": [], "prog": 0.0,
		"goal": {}, "fame": rng.rangei(5, 60), "alive": true, "rest": 0, "rival": opts.get("rival", false),
		"bio": opts.get("bio", ""), "kills": 0, "cleared": 0, "died_day": -1,
		"age": rng.rangei(16, 34), "gold": rng.rangei(20, 200), "gear": 0, "guild": -1, "gp": 0, "rank": clampi(lvl / 6 - 1, 0, 3),
		"lead": -1, "pname": "", "quests": 0, "spouse": -1, "retired": false, "doing": "відпочиває",
	}
	P.next_id += 1
	return h


## Міграція старих героїв (до v0.38).
static func _fix(h: Dictionary) -> void:
	for k in {"age": 24, "gold": 50, "gear": 0, "guild": -1, "gp": 0, "rank": 0, "lead": -1, "pname": "", "quests": 0, "spouse": -1, "retired": false, "doing": "відпочиває"}:
		if not h.has(k):
			h[k] = {"age": 24, "gold": 50, "gear": 0, "guild": -1, "gp": 0, "rank": 0, "lead": -1, "pname": "", "quests": 0, "spouse": -1, "retired": false, "doing": "відпочиває"}[k]


static func cap_alive(pol: Politics) -> int:
	return clampi(30 + pol.wd.realms.size() * 2, 36, 56)


static func init_heroes(pol: Politics, rng: Rng) -> void:
	var P := pol.P
	P.heroes = []
	var n := clampi(22 + pol.wd.realms.size() * 2, 26, 40)
	for i in n:
		P.heroes.append(make_hero(pol, rng))
	var rv: Array = RIVALS[rng.rangei(0, RIVALS.size() - 1)]
	P.heroes.append(make_hero(pol, rng, {"name": rv[0], "female": rv[1] == "f", "cls": rv[2], "bio": rv[3], "rival": true, "lvl": 6}))
	P.next_hero = 30


static func power(h: Dictionary) -> float:
	return float(h.lvl) + float(h.get("gear", 0)) * 0.6 + float(h.get("rank", 0)) * 0.8


static func rank_name(h: Dictionary) -> String:
	return RANKS[clampi(int(h.get("rank", 0)), 0, 6)]


static func guild_name(pol: Politics, h: Dictionary) -> String:
	var g := int(h.get("guild", -1))
	if g < 0 or g >= pol.wd.baronies.size():
		return "без гільдії"
	return "Гільдія %s" % pol.wd.baronies[g].name


static func members(pol: Politics, h: Dictionary) -> Array:
	return pol.P.heroes.filter(func(x): return x.alive and int(x.get("lead", -1)) == int(h.id) and int(x.id) != int(h.id))


static func _by_id(pol: Politics, id: int):
	for x in pol.P.heroes:
		if int(x.id) == id:
			return x
	return null


static func _go_to(pol: Politics, h: Dictionary, target: int) -> bool:
	if target < 0 or target == int(h.node):
		return false
	var p := pol.path_between(int(h.node), target)
	if p.size() < 2:
		return false
	h.path = p.slice(1)
	h.prog = 0.0
	return true


static func _set_doing(pol: Politics, h: Dictionary) -> void:
	var g: Dictionary = h.goal
	if g.is_empty():
		h.doing = "відпочиває в %s" % pol.wd.baronies[h.node].name if int(h.rest) > 0 else "думає, куди піти"
		return
	var t: String = g.type
	var arg := ""
	match t:
		"dungeon":
			arg = pol.wd.dungeons[int(g.id)].name
		"army", "support":
			for a in pol.P.armies:
				if int(a.id) == int(g.id):
					arg = a.name
		"quest":
			arg = str(g.get("title", "квест"))
		"town", "train", "rift":
			arg = pol.wd.baronies[int(g.get("to", h.node))].name if g.has("to") else (pol.wd.baronies[h.path[h.path.size() - 1]].name if not h.path.is_empty() else pol.wd.baronies[h.node].name)
	h.doing = DOING.get(t, "мандрує") % arg if DOING.get(t, "мандрує").contains("%s") else DOING.get(t, "мандрує")


static func _choose_goal(pol: Politics, h: Dictionary, rng: Rng, day: int) -> void:
	_pick_goal(pol, h, rng, day)
	_set_doing(pol, h)


static func _pick_goal(pol: Politics, h: Dictionary, rng: Rng, day: int) -> void:
	var wd := pol.wd
	var P := pol.P
	var here: Dictionary = wd.baronies[h.node]
	var hv := Vector2(here.x, here.y)
	var pw := power(h) + members(pol, h).size() * 2.5
	# розломи Темряви кличуть сильних
	for rf in P.get("rifts", []):
		var Rb: Dictionary = wd.baronies[int(rf.node)]
		if pw >= 10 and Rb.land == here.land and hv.distance_to(Vector2(Rb.x, Rb.y)) < 60 and rng.chance(0.5):
			h.goal = {"type": "rift", "id": int(rf.id), "to": int(rf.node)}
			if int(rf.node) == int(h.node) or _go_to(pol, h, int(rf.node)):
				return
	if pw >= 8:
		var best = null
		var bd := 45.0
		for a in P.armies:
			if not pol.is_demon(int(a.realm)):
				continue
			var A: Dictionary = wd.baronies[a.node]
			var d := hv.distance_to(Vector2(A.x, A.y))
			if d < bd and A.land == here.land:
				bd = d
				best = a
		if best != null and rng.chance(0.6):
			h.goal = {"type": "army", "id": best.id}
			if int(best.node) == int(h.node) or _go_to(pol, h, int(best.node)):
				return
	if int(h.realm) >= 0 and not pol.wars_of(int(h.realm)).is_empty() and rng.chance(0.3):
		var mine = P.armies.filter(func(a): return int(a.realm) == int(h.realm) and not a.patrol and wd.baronies[a.node].land == here.land)
		if not mine.is_empty():
			var a: Dictionary = rng.pick(mine)
			h.goal = {"type": "support", "id": a.id}
			if int(a.node) == int(h.node) or _go_to(pol, h, int(a.node)):
				return
	# без гільдії — шукаємо, де записатися
	if int(h.guild) < 0:
		var gt := wd.baronies.filter(func(b): return b.type in ["city", "capital", "port"] and b.land == here.land and hv.distance_to(Vector2(b.x, b.y)) < 70)
		if not gt.is_empty():
			var to: Dictionary = gt[0]
			for b in gt:
				if hv.distance_to(Vector2(b.x, b.y)) < hv.distance_to(Vector2(to.x, to.y)):
					to = b
			h.goal = {"type": "join", "to": to.id}
			if int(to.id) == int(h.node):
				_arrive(pol, h, day, rng)
				return
			if _go_to(pol, h, int(to.id)):
				h.doing = "іде записатися до гільдії %s" % to.name
				return
	# квест гільдії
	if int(h.guild) >= 0 and rng.chance(0.55):
		var q: Array = rng.pick(QUESTS)
		var lvl := int(h.lvl)
		var to := -1
		if q[0] in ["hunt", "rescue", "slime"]:
			var dgs := wd.dungeons.filter(func(d): return int(d.get("link", -1)) >= 0 and not d.final and d.level <= lvl + 4 and wd.baronies[d.link].land == here.land and hv.distance_to(Vector2(d.x, d.y)) < 60)
			if not dgs.is_empty():
				to = int(rng.pick(dgs).link)
		else:
			var tw := wd.baronies.filter(func(b): return b.land == here.land and hv.distance_to(Vector2(b.x, b.y)) < 55 and int(b.id) != int(h.node))
			if not tw.is_empty():
				to = int(rng.pick(tw).id)
		if to >= 0:
			var diff := rng.rangei(maxi(1, lvl - 6), lvl + 6)
			h.goal = {"type": "quest", "q": q[0], "title": q[1], "to": to, "diff": diff, "back": int(h.guild)}
			if _go_to(pol, h, to):
				return
	var lvl2 := int(h.lvl)
	var dgs2 := wd.dungeons.filter(func(d): return int(d.get("link", -1)) >= 0 and not d.final and d.level <= lvl2 + 4 and d.level >= lvl2 - 8 and hv.distance_to(Vector2(d.x, d.y)) < 70 and wd.baronies[d.link].land == here.land)
	if not dgs2.is_empty() and rng.chance(0.6):
		var Dg: Dictionary = rng.pick(dgs2)
		h.goal = {"type": "dungeon", "id": Dg.id}
		if int(Dg.link) == int(h.node) or _go_to(pol, h, int(Dg.link)):
			return
	# тренування в столиці, коли є гроші
	if int(h.gold) >= 150 and rng.chance(0.25):
		var cap: Dictionary = wd.baronies[wd.realms[int(h.realm)].capital] if int(h.realm) >= 0 else here
		if cap.land == here.land:
			h.goal = {"type": "train", "to": cap.id}
			if int(cap.id) == int(h.node) or _go_to(pol, h, int(cap.id)):
				return
	var enemies := pol.enemies_of(int(h.realm) if int(h.realm) >= 0 else -99)
	var towns := wd.baronies.filter(func(b): return b.type in ["city", "capital", "town", "port"] and not enemies.has(pol.controller(b)) and hv.distance_to(Vector2(b.x, b.y)) < 60 and b.land == here.land)
	if not towns.is_empty():
		var tb: Dictionary = rng.pick(towns)
		h.goal = {"type": "town", "to": tb.id}
		_go_to(pol, h, tb.id)


static func _need(l: int) -> int:
	return 120 + l * l * 12


static func _gain_xp(h: Dictionary, n: float) -> void:
	h.xp = int(h.xp) + int(n)
	while int(h.lvl) < 60 and int(h.xp) >= _need(int(h.lvl)):
		h.xp = int(h.xp) - _need(int(h.lvl))
		h.lvl = int(h.lvl) + 1


static func _gp(pol: Politics, h: Dictionary, n: int, day: int) -> void:
	if int(h.guild) < 0:
		return
	h.gp = int(h.gp) + n
	var r := int(h.rank)
	while r < 6 and int(h.gp) >= RANK_GP[r + 1]:
		r += 1
	if r > int(h.rank):
		h.rank = r
		if r >= 3:
			pol.log_event(day, "📈 %s тепер авантюрист(ка) рангу %s (%s)! %s" % [h.name, RANKS[r], guild_name(pol, h),
				"S-ранг! Гільдмайстер плаче від щастя, конкуренти — від заздрощів." if r == 6 else "Нова бляшка блищить яскравіше за обладунок."], "hero", [h.realm] if int(h.realm) >= 0 else [])


## Нагорода всьому загону: лідер + учасники.
static func _reward(pol: Politics, h: Dictionary, xp: float, gold: int, gp: int, fame: int, day: int) -> void:
	var team := [h] + members(pol, h)
	for x in team:
		_gain_xp(x, xp)
		x.gold = int(x.gold) + gold / team.size()
		x.fame = int(x.fame) + fame
		_gp(pol, x, gp, day)


static func _arrive(pol: Politics, h: Dictionary, day: int, rng: Rng) -> void:
	var g: Dictionary = h.goal
	h.goal = {}
	if g.is_empty():
		return
	var P := pol.P
	var B: Dictionary = pol.wd.baronies[h.node]
	var rl: Array = [h.realm] if int(h.realm) >= 0 else []
	var team := members(pol, h)
	var pw := power(h) + team.size() * 2.5
	var who: String = "Загін «%s»" % h.pname if not team.is_empty() and str(h.pname) != "" else "Герой %s" % h.name
	match g.type:
		"dungeon":
			if int(g.id) >= pol.wd.dungeons.size():
				return
			var Dg: Dictionary = pol.wd.dungeons[int(g.id)]
			var p := clampf(0.55 + (pw - Dg.level) * 0.08, 0.08, 0.97)
			if rng.chance(p):
				_reward(pol, h, 80 + Dg.level * 25, 40 + Dg.level * 15, 12, Dg.level * 2, day)
				h.cleared = int(h.cleared) + 1
				h.rest = 3
				Dg.hero_clear = day
				if Dg.level >= 14 or rng.chance(0.25):
					var tail: String = rng.pick(["Барди вже пишуть пісню.", "Скарби — у мішку, пил — на обличчі.", "Бос плакав.", "Гільдія в захваті, страховики — ні."])
					pol.log_event(day, "🗡️ %s (рів. %d) очистив «%s». %s" % [who, h.lvl, Dg.name, tail], "hero", rl)
			elif Dg.level > pw + 3 and rng.chance(0.35):
				_die(pol, h, day, "загинув у підземеллі «%s»" % Dg.name)
			else:
				h.rest = 10
				_gain_xp(h, 20)
		"army":
			var a = null
			for x in P.armies:
				if int(x.id) == int(g.id) and int(x.node) == int(h.node):
					a = x
			if a == null:
				return
			var slain := roundf(pw * pw * 2.5 + rng.rangei(20, 120))
			a.size = float(a.size) - slain
			h.kills = int(h.kills) + int(slain)
			_reward(pol, h, 60 + slain / 4.0, int(slain / 5.0), 15, 15, day)
			h.rest = 4
			var tail: String = rng.pick(["Пафосна промова додавалась.", "Плащ майорів ефектно.", "Вижив. Навіть сам здивувався.", "Хтось кричав назву прийому. Голосно."])
			pol.log_event(day, "⚔️ %s врізався в «%s» біля %s і поклав %d ворогів! %s" % [who, a.name, B.name, slain, tail], "hero", rl)
			if float(a.size) < 150:
				P.armies.erase(a)
			if rng.chance(maxf(0.02, 0.25 - pw * 0.01)):
				_die(pol, h, day, "поліг у бою з «%s»" % a.name)
		"support":
			for x in P.armies:
				if int(x.id) == int(g.id) and int(x.node) == int(h.node):
					x.hero_bonus = minf(1.5, float(x.hero_bonus) + pw * 0.012)
					x.hero_name = h.name
					h.rest = 12
					_gain_xp(h, 40)
					if rng.chance(0.3):
						pol.log_event(day, "🛡️ %s приєднався до «%s». Бойовий дух зріс, кухар нервує." % [who, x.name], "hero", rl)
		"join":
			if int(h.guild) < 0 and B.type in ["city", "capital", "port", "town"]:
				h.guild = int(B.id)
				h.rest = 1
				if rng.chance(0.35):
					pol.log_event(day, "📋 %s записався(лась) до гільдії %s. Кристал показав «%s»… і тріснув." % [h.name, B.name, rng.pick(["ранг F", "дивні числа", "котика", "помилку 404"])], "hero", rl)
		"quest":
			var diff := int(g.get("diff", h.lvl))
			var ok := rng.chance(clampf(0.6 + (pw - diff) * 0.07, 0.1, 0.97))
			if ok:
				_reward(pol, h, 50 + diff * 15, 30 + diff * 12, 10 + diff / 2, 4 + diff / 3, day)
				h.quests = int(h.quests) + 1
				for x in team:
					x.quests = int(x.quests) + 1
				if rng.chance(0.18) or diff >= 25:
					var tail: String = rng.pick(["Замовник платив цукерками.", "Кіт вдячно подряпав.", "Принцеса виявилась драконом. Подружились.", "Нагороду віддали в гільдії з усмішкою.", "Ніхто не постраждав. Крім самолюбства слизів."])
					pol.log_event(day, "📜 %s виконав квест «%s» біля %s. %s" % [who, str(g.title), B.name, tail], "hero", rl)
			else:
				h.rest = 5
				_gp(pol, h, -3, day)
			# назад у гільдію
			var back := int(g.get("back", -1))
			if back >= 0 and back != int(h.node) and _go_to(pol, h, back):
				h.goal = {"type": "home"}
				h.doing = "повертається до гільдії"
		"train":
			if int(h.gold) >= 100:
				h.gold = int(h.gold) - 100
				_gain_xp(h, 120 + int(h.lvl) * 20)
				h.rest = 4
				if rng.chance(0.12):
					pol.log_event(day, "🏋️ %s місяць тренувався(лась) у %s. Тепер кричить назви прийомів ще гучніше." % [h.name, B.name], "hero", rl)
		"rift":
			var rf = null
			for x in P.get("rifts", []):
				if int(x.id) == int(g.id):
					rf = x
			if rf == null:
				return
			rf.hp = float(rf.hp) - pw * (3.0 + rng.next() * 3.0)
			_reward(pol, h, 90 + int(rf.lvl) * 10, 60, 20, 10, day)
			h.rest = 3
			if float(rf.hp) <= 0:
				P.rifts.erase(rf)
				_reward(pol, h, 300, 400, 60, 60, day)
				pol.log_event(day, "✨ %s запечатав(ла) Розлом Темряви біля %s! Небо знову блакитне, Люмі аплодує." % [who, B.name], "hero", rl)
			elif rng.chance(0.06):
				_die(pol, h, day, "зник(ла) в Розломі Темряви біля %s" % B.name)
		_:
			h.rest = rng.rangei(3, 7)
	_spend(pol, h, day, rng)
	_set_doing(pol, h)


## Повсякденне життя: витрати, спорядження, балачки в тавернах.
static func _spend(pol: Politics, h: Dictionary, day: int, rng: Rng) -> void:
	var B: Dictionary = pol.wd.baronies[h.node]
	if not (B.type in ["city", "capital", "town", "port"]):
		return
	var price := 120 + int(h.gear) * 90
	if int(h.gold) >= price and int(h.gear) < 20 and rng.chance(0.6):
		h.gold = int(h.gold) - price
		h.gear = int(h.gear) + 1
	if rng.chance(0.03):
		pol.log_event(day, rng.pick(LIFE_LINES) % [h.name, B.name], "hero", [h.realm] if int(h.realm) >= 0 else [])
		h.gold = maxi(0, int(h.gold) - rng.rangei(0, 60))


static func _die(pol: Politics, h: Dictionary, day: int, how: String) -> void:
	h.alive = false
	h.died_day = day
	for m in members(pol, h):
		m.lead = -1
		m.path = []
		m.goal = {}
	if int(h.lead) >= 0:
		h.lead = -1
	pol.log_event(day, "🕯️ Герой %s (рів. %d) %s. Таверни Дивосвіту піднімають кухлі." % [h.name, h.lvl, how], "hero", [h.realm] if int(h.realm) >= 0 else [])


## Загони, шлюби, дуелі, старість і пенсія — раз на кілька днів.
static func _social(pol: Politics, day: int, rng: Rng) -> void:
	var P := pol.P
	var idle: Array = P.heroes.filter(func(x): return x.alive and x.path.is_empty() and int(x.lead) < 0)
	var by_node := {}
	for x in idle:
		var k := int(x.node)
		if not by_node.has(k):
			by_node[k] = []
		by_node[k].append(x)
	for k in by_node:
		var arr: Array = by_node[k]
		for pi in range(0, arr.size() - 1, 2):
			_pair(pol, arr[pi], arr[pi + 1], pol.wd.baronies[k], day, rng)
	# знайомі неподалік збираються в загін (зустрілись у гільдії чи на дорозі)
	var free: Array = idle.filter(func(x): return members(pol, x).size() < 3)
	for tries in 3:
		if free.size() < 2 or not rng.chance(0.3):
			break
		var a: Dictionary = free[rng.rangei(0, free.size() - 1)]
		var b: Dictionary = free[rng.rangei(0, free.size() - 1)]
		if is_same(a, b) or int(a.lead) >= 0 or int(b.lead) >= 0 or not members(pol, b).is_empty() and not members(pol, a).is_empty():
			continue
		var A: Dictionary = pol.wd.baronies[a.node]
		var Bb: Dictionary = pol.wd.baronies[b.node]
		if A.land != Bb.land or Vector2(A.x - Bb.x, A.y - Bb.y).length() > 30:
			continue
		var lead: Dictionary = a if members(pol, b).is_empty() and (power(a) >= power(b) or not members(pol, a).is_empty()) else b
		var fol: Dictionary = b if is_same(lead, a) else a
		if not members(pol, fol).is_empty():
			continue
		if str(lead.pname) == "":
			lead.pname = "%s %s" % [rng.pick(PARTY_A), rng.pick(PARTY_B)]
		fol.lead = int(lead.id)
		fol.goal = {}
		free.erase(fol)
		if rng.chance(0.5):
			pol.log_event(day, "🤝 %s і %s зібрали загін «%s». Гільдмайстер видав їм спільний казанок." % [lead.name, fol.name, lead.pname], "hero", [lead.realm] if int(lead.realm) >= 0 else [])
	_social_rest(pol, day, rng)


static func _pair(pol: Politics, a: Dictionary, b: Dictionary, B: Dictionary, day: int, rng: Rng) -> void:
	if rng.chance(0.25) and members(pol, a).size() < 3 and members(pol, b).is_empty():
		var lead: Dictionary = a if power(a) >= power(b) else b
		var fol: Dictionary = b if is_same(lead, a) else a
		if str(lead.pname) == "":
			lead.pname = "%s %s" % [rng.pick(PARTY_A), rng.pick(PARTY_B)]
		fol.lead = int(lead.id)
		fol.goal = {}
		pol.log_event(day, "🤝 У таверні %s %s приєднався(лась) до загону «%s» (лідер — %s)." % [B.name, fol.name, lead.pname, lead.name], "hero", [lead.realm] if int(lead.realm) >= 0 else [])
	elif rng.chance(0.02) and a.female != b.female and int(a.spouse) < 0 and int(b.spouse) < 0 and not a.rival and not b.rival:
		a.spouse = int(b.id)
		b.spouse = int(a.id)
		pol.log_event(day, "💍 Герої %s і %s побралися в %s! Весілля зірвала зграя гоблінів, але торт урятували." % [a.name, b.name, B.name], "hero", [a.realm] if int(a.realm) >= 0 else [])
	elif rng.chance(0.03):
		var win: Dictionary = a if rng.next() * (power(a) + power(b)) < power(a) else b
		var lose: Dictionary = b if is_same(win, a) else a
		var f := mini(10, int(lose.fame) / 5)
		win.fame = int(win.fame) + f
		lose.fame = int(lose.fame) - f
		pol.log_event(day, "🤺 Дуель у %s: %s проти %s. Переміг(ла) %s, %s пішов(ла) лікувати гордість." % [B.name, a.name, b.name, win.name, lose.name], "hero", [win.realm] if int(win.realm) >= 0 else [])


static func _social_rest(pol: Politics, day: int, rng: Rng) -> void:
	var P := pol.P
	# загони розпадаються
	for x in P.heroes:
		if x.alive and int(x.lead) >= 0:
			var L = _by_id(pol, int(x.lead))
			if L == null or not L.alive or rng.chance(0.004):
				x.lead = -1
				x.path = []
				x.goal = {}
	# старість і пенсія
	if day % 360 == 0:
		for x in P.heroes:
			if x.alive:
				x.age = int(x.age) + 1
	for x in P.heroes:
		if x.alive and int(x.age) >= 50 and rng.chance(0.0015):
			x.alive = false
			x.retired = true
			x.died_day = day
			for m in members(pol, x):
				m.lead = -1
			var what: String = rng.pick(["відкрив(ла) таверну «%s»" % rng.pick(["Втомлений меч", "Останній босс", "Сита сакура"]), "став(ла) гільдмайстром", "пішов(ла) вирощувати редиску", "написав(ла) мемуари на 900 сторінок"])
			pol.log_event(day, "🌅 %s (рів. %d, ранг %s) пішов(ла) на заслужений відпочинок і %s." % [x.name, x.lvl, rank_name(x), what], "hero", [x.realm] if int(x.realm) >= 0 else [])


static func tick_heroes(pol: Politics, day: int, rng: Rng) -> void:
	var P := pol.P
	var adj := pol.road_adj()
	var idx := {}
	for h in P.heroes:
		_fix(h)
		idx[int(h.id)] = h
	for h in P.heroes:
		if not h.alive:
			continue
		if int(h.lead) >= 0:
			# учасник загону йде за лідером
			var L = idx.get(int(h.lead))
			if L != null and L.alive:
				h.node = L.node
				h.path = L.path.duplicate()
				h.prog = L.prog
				h.step = L.get("step", 0.0)
				h.doing = "у загоні «%s»: %s" % [L.pname, L.doing]
				continue
			h.lead = -1
		if not h.path.is_empty():
			var nxt := int(h.path[0])
			var cost := 8.0
			for e in adj[int(h.node)]:
				if e.to == nxt:
					cost = e.cost
			h.step = 1.0 / maxf(1.0, roundf(cost / 8.0))
			h.prog = float(h.prog) + float(h.step)
			if h.prog >= 1.0:
				h.node = nxt
				h.path.pop_front()
				h.prog = 0.0
				if h.path.is_empty():
					_arrive(pol, h, day, rng)
			continue
		if int(h.rest) > 0:
			h.rest = int(h.rest) - 1
			if int(h.rest) == 0:
				_set_doing(pol, h)
			continue
		_choose_goal(pol, h, rng, day)
	_social(pol, day, rng)
	if day >= int(P.next_hero):
		P.next_hero = day + 18 + rng.rangei(0, 22)
		P.heroes = P.heroes.filter(func(h): return h.alive or day - int(h.died_day) < 120)
		var alive_n: int = P.heroes.filter(func(h): return h.alive).size()
		for k in (2 if alive_n < cap_alive(pol) - 6 else 1):
			if alive_n >= cap_alive(pol):
				break
			alive_n += 1
			var h: Dictionary
			var rv: Array = RIVALS[rng.rangei(0, RIVALS.size() - 1)] if rng.chance(0.2) else []
			if not rv.is_empty() and not P.heroes.any(func(x): return x.name == rv[0] and x.alive):
				h = make_hero(pol, rng, {"name": rv[0], "female": rv[1] == "f", "cls": rv[2], "bio": rv[3], "rival": true, "lvl": 8 + day / 60})
				pol.log_event(day, "🌟 Ще один ісекайник! %s з'явився у %s. %s" % [h.name, pol.wd.baronies[h.node].name, h.bio], "hero", [h.realm])
			else:
				h = make_hero(pol, rng, {"lvl": rng.rangei(2, 8) + day / 90})
				pol.log_event(day, "✨ Новий герой: %s (%s) вирушає в дорогу з %s." % [h.name, Defs.HERO_CLASSES[h.cls], pol.wd.baronies[h.node].name], "hero", [h.realm])
			P.heroes.append(h)


static func line(h: Dictionary) -> String:
	if str(h.get("bio", "")) != "" and randf() < 0.4:
		return h.bio
	return LINES.pick_random()
