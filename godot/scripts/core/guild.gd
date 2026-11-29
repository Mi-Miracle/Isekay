## Гільдія авантюристів: дошка завдань, активні квести, ранги F→S.
## Стан у Game.state.guild = {points, active: [], boards: {"<barony>:<тиждень>": [...]}, done}.
class_name Guild
extends RefCounted

const RANKS := ["F", "E", "D", "C", "B", "A", "S", "SS", "SSS"]
## v0.40: рости в гільдії довго — це кар'єра, а не забіг на 20 хвилин.
const RANK_POINTS := [0, 120, 400, 1000, 2200, 4200, 7500, 12000, 20000]
const OLD_RANK_POINTS := [0, 30, 80, 160, 300, 500, 800]
const MAX_ACTIVE := 5
const RANK_TITLES := ["Новачок", "Учень", "Мандрівник", "Ветеран", "Еліта", "Герой", "Легенда", "Міф", "Живий епос"]
const RANK_COLORS := ["#c8c8c8", "#9fe0a0", "#7fd0ff", "#b39bff", "#ffb36b", "#ff7aa8", "#ffe27a", "#ff5ad8", "#7af6ff"]
## Ранг дає бонус до нагород гільдії: +8% за кожен щабель.
const RANK_REWARD := 0.08

## v0.40: реєстраторка коментує кожне здане завдання.
const QUIPS := [
	"Печатка, підпис, ще печатка. Ти справжній(я) авантюрист(ка) — паперів уже більше, ніж монстрів.",
	"Молодець! Ранг росте повільно, зате впевнено. Як гриби. Злі гриби.",
	"Нагорода — тут. Вибачення за запах із мішка — теж тут.",
	"Наступного разу без вибухів, будь ласка. Ні? Ну гаразд.",
	"Ще кілька десятків таких — і отримаєш значок. Значки в нас дерев'яні, але з душею.",
	"Ти знаєш, що ти — найпунктуальніший(а) з усіх? Решта ще шукає кота з минулого тижня.",
	"Здано! Додаю в реєстр. Реєстр уже важчий за мене.",
	"О, знову ти! Я навіть почала вчити твоє ім'я. Майже вивчила.",
	"Гільдмайстер передає привіт. І рахунок за зламану дошку оголошень.",
	"Бачу, ти не помер(ла). Це найкращий звіт за тиждень!",
]

const FLAVOR := {
	"clear": ["Місцеві скаржаться на виття з «%s». Розберися.", "Купець загубив там гаманець. І трохи хоробрості.", "Бард хоче пісню про зачистку. Дай йому сюжет."],
	"hunt": ["Ферма потерпає від тварюк: %s ×%d.", "Алхімік платить за трофеї: %s ×%d.", "Кухар таверни просить «свіжого м'яса». Не питай. %s ×%d."],
	"ore": ["Кузні бракує руди: %s ×%d.", "Придворний ювелір мріє про %s ×%d."],
	"visit": ["Віднеси лист старості в %s. Лист пахне пирогами.", "Розвідай дорогу до %s. Картограф захворів (лінощами)."],
}


static func state() -> Dictionary:
	if not Game.state.has("guild") or not (Game.state.guild is Dictionary):
		Game.state.guild = {"points": 0, "active": [], "boards": {}, "done": 0}
	var g: Dictionary = Game.state.guild
	g.points = int(g.points)
	g.done = int(g.done)
	# старі збереження: хто вже щось робив у гільдії — вважається зареєстрованим
	if not g.has("registered"):
		g.registered = int(g.points) > 0 or int(g.done) > 0 or not (g.active as Array).is_empty()
	# v0.40: нова шкала рангів — старі очки переводимо так, щоб ранг і прогрес лишились ті самі
	if int(g.get("pv", 1)) < 2:
		g.points = _migrate_points(int(g.points))
		g.pv = 2
	return g


static func _migrate_points(old: int) -> int:
	var r := 0
	for i in OLD_RANK_POINTS.size():
		if old >= OLD_RANK_POINTS[i]:
			r = i
	if r >= OLD_RANK_POINTS.size() - 1:
		return RANK_POINTS[r] + (old - OLD_RANK_POINTS[r]) * 8
	var f := float(old - OLD_RANK_POINTS[r]) / float(OLD_RANK_POINTS[r + 1] - OLD_RANK_POINTS[r])
	return RANK_POINTS[r] + int(f * (RANK_POINTS[r + 1] - RANK_POINTS[r]))


const REG_FEE := 20


static func registered() -> bool:
	return bool(state().get("registered", false))


## Реєстрація авантюриста: внесок, картка з номером. Повертає помилку або "".
static func register(card_name: String) -> String:
	var g := state()
	var p := Player.ensure(Game.state)
	if registered():
		return "Ти вже зареєстрований(а)."
	if int(p.gold) < REG_FEE:
		return "Реєстраційний внесок — %d 💰. Реєстраторка співчутливо киває." % REG_FEE
	p.gold = int(p.gold) - REG_FEE
	g.registered = true
	g.card = {"name": card_name, "no": 1000 + randi() % 9000, "day": Game.day_of(float(Game.state.get("minutes", 0.0)))}
	return ""


static func rank_i(g: Dictionary) -> int:
	var r := 0
	for i in RANK_POINTS.size():
		if int(g.points) >= RANK_POINTS[i]:
			r = i
	return r


static func rank_name(g: Dictionary) -> String:
	return RANKS[rank_i(g)]


static func rank_color(i: int) -> Color:
	return Color(RANK_COLORS[clampi(i, 0, RANK_COLORS.size() - 1)])


## Рядок для профілю героя: ранг, звання, очки й до наступного рангу.
static func rank_line(g: Dictionary) -> String:
	var i := rank_i(g)
	var nxt := "максимальний ранг!" if i >= RANKS.size() - 1 else "до %s: %d очок" % [RANKS[i + 1], RANK_POINTS[i + 1] - int(g.points)]
	return "🎖️ Гільдія: ранг %s — %s · %d очок (%s) · завдань: %d · бонус нагород +%d%%" % [RANKS[i], RANK_TITLES[i], int(g.points), nxt, int(g.done), int(round(i * RANK_REWARD * 100))]


static func need_rank(q: Dictionary) -> int:
	return int(q.get("rank", 0))


static func can_take(q: Dictionary) -> bool:
	return rank_i(state()) >= need_rank(q)


## Дошка оновлюється щотижня. Завдання залежать від рангу, рівня героя й околиць.
static func board(wd: WorldData, b: Dictionary) -> Array:
	var g := state()
	var week := int(Game.state.get("day_ticked", 0)) / 7
	var key := "%d:%d" % [int(b.id), week]
	if g.boards.has(key):
		return g.boards[key]
	var rng := Rng.new((wd.world_seed * 17 + int(b.id) * 7919 + week * 104729) & Rng.M32)
	var p := Player.ensure(Game.state)
	var lvl := int(p.lvl)
	var bv := Vector2(b.x, b.y)
	var list: Array = []
	var ri0 := rank_i(g)
	var kinds: Array = DungeonGen.MONSTERS.keys()
	_base_quests(wd, b, rng, ri0, lvl, list)
	# завдання для вищих рангів: видно на щабель вище за свій (під замком)
	var top := mini(RANKS.size() - 1, ri0 + 1)
	var mul := func(r: int) -> float: return 1.0 + 0.35 * r
	if top >= 1:
		var kind1: String = rng.pick(kinds)
		var M1: Dictionary = DungeonGen.MONSTERS[kind1]
		var n1 := rng.rangei(6, 9)
		list.append({"type": "hunt", "target": kind1, "name": "[E] Супровід травниці: %s ×%d" % [M1.name, n1], "need": n1, "have": 0, "rank": 1,
			"desc": "Травниця збирає квіти, ти збираєш монстрів. Командна робота!", "gold": int((16 * n1 + lvl * 7) * mul.call(1)), "xp": int((9 * n1 + lvl * 5) * mul.call(1)), "pts": 14 + n1 / 2, "lvl": lvl + 1, "from": int(b.id)})
	if top >= 2:
		var kind: String = rng.pick(kinds)
		var M: Dictionary = DungeonGen.MONSTERS[kind]
		var n := rng.rangei(10, 16)
		list.append({"type": "hunt", "target": kind, "name": "[D] Елітне полювання: %s ×%d" % [M.name, n], "need": n, "have": 0, "rank": 2,
			"desc": "Барон обіцяє медаль. Медаль — дерев'яна, золото — справжнє.", "gold": int((18 * n + lvl * 8) * mul.call(2)), "xp": int((10 * n + lvl * 6) * mul.call(2)), "pts": 22 + n / 2, "lvl": lvl + 2, "from": int(b.id)})
	if top >= 3:
		var far := wd.dungeons.filter(func(d): return not d.final and d.type != "hellgate" and int(d.level) >= lvl + 1 and Vector2(d.x, d.y).distance_to(bv) < 130)
		far.sort_custom(func(a, c): return int(a.level) < int(c.level))
		if not far.is_empty():
			var d: Dictionary = far[mini(far.size() - 1, rng.rangei(0, 2))]
			list.append({"type": "clear", "target": int(d.id), "name": "[C] Небезпечна зачистка: «%s»" % d.name, "need": 1, "have": 0, "rank": 3,
				"desc": "Звідти не повернулися дві групи. Третя — це ти. Без тиску.", "gold": int((60 + int(d.level) * 30) * mul.call(3)), "xp": int((40 + int(d.level) * 20) * mul.call(3)), "pts": 32 + int(d.level) / 2, "lvl": int(d.level), "from": int(b.id)})
	if top >= 4:
		var ft := wd.baronies.filter(func(x): return x.id != b.id and x.type in ["city", "capital", "port", "fortress"] and Vector2(x.x, x.y).distance_to(bv) > 50 and Vector2(x.x, x.y).distance_to(bv) < 140)
		if not ft.is_empty():
			var t2: Dictionary = rng.pick(ft)
			list.append({"type": "visit", "target": int(t2.id), "name": "[B] Королівський кур'єр: %s" % t2.name, "need": 1, "have": 0, "rank": 4,
				"desc": "Запечатаний лист. Не відкривати. Навіть якщо дуже хочеться. Особливо тоді.", "gold": int((80 + int(Vector2(t2.x, t2.y).distance_to(bv)) * 3) * mul.call(4)), "xp": int((60 + lvl * 8) * mul.call(4)), "pts": 45, "lvl": lvl, "from": int(b.id)})
	if top >= 5:
		var hg := wd.dungeons.filter(func(d): return d.type == "hellgate")
		hg.sort_custom(func(a, c): return Vector2(a.x, a.y).distance_to(bv) < Vector2(c.x, c.y).distance_to(bv))
		if not hg.is_empty():
			var d: Dictionary = hg[0]
			list.append({"type": "clear", "target": int(d.id), "name": "[A] Зачинити Пекельну браму «%s»" % d.name, "need": 1, "have": 0, "rank": 5,
				"desc": "Демони знову лізуть. Королі тремтять. Гільдія вірить у тебе (і в страховку).", "gold": int((200 + int(d.level) * 45) * mul.call(5)), "xp": int((120 + int(d.level) * 30) * mul.call(5)), "pts": 80, "lvl": int(d.level), "from": int(b.id)})
	if top >= 6:
		var kind2: String = rng.pick(kinds)
		var M2: Dictionary = DungeonGen.MONSTERS[kind2]
		list.append({"type": "hunt", "target": kind2, "name": "[S] Легендарний контракт: %s ×30" % M2.name, "need": 30, "have": 0, "rank": 6,
			"desc": "Сама королева підписала. Барди вже пишуть пісню — бракує лише фіналу.", "gold": int((40 * 30 + lvl * 20) * mul.call(6)), "xp": int((20 * 30 + lvl * 12) * mul.call(6)), "pts": 130, "lvl": lvl + 5, "from": int(b.id)})
	# v0.41: легендарні завдання SS і SSS
	if top >= 7:
		var dr := ["Ігнісфер Багряний", "Морґлавр Крижаний", "Вермітракс Старий", "Сапфіра Буреносна"]
		var dn: String = rng.pick(dr)
		list.append({"type": "hunt", "target": "wyvern", "name": "[SS] 🐉 Легенда: Древній дракон %s" % dn, "need": 6, "have": 0, "rank": 7,
			"bounty": "Древній дракон %s" % dn, "pack_n": 6, "pack_add": 8, "elite": true,
			"desc": "Дракон прокинувся і вимагає данину: всіх корів королівства й одну принцесу «про запас». Його виводок охороняє лігво. Гільдія вже замовила пам'ятник (тобі, у будь-якому разі).",
			"thanks": "Ти — легенда! Барди посварились, хто перший напише пісню. Двоє вже б'ються лютнями.",
			"gold": int((5000 + lvl * 60) * mul.call(7)), "xp": int((2500 + lvl * 40) * mul.call(7)), "pts": 260, "lvl": lvl + 8, "from": int(b.id)})
		var gr := wd.dungeons.filter(func(d): return d.get("great", false))
		gr.sort_custom(func(a, c): return Vector2(a.x, a.y).distance_to(bv) < Vector2(c.x, c.y).distance_to(bv))
		if not gr.is_empty():
			var d7: Dictionary = gr[0]
			list.append({"type": "clear", "target": int(d7.id), "name": "[SS] 🏛️ Легенда: підкорити Велике підземелля «%s»" % d7.name, "need": 1, "have": 0, "rank": 7,
				"desc": "Одне з Семи Великих. Звідти повертаються або героями, або привидами. Привидам гільдія теж платить — але менше.",
				"thanks": "Сім Великих тремтять. Ну, шість. Одне вже не тремтить — ти його підкорив(ла).",
				"gold": int((300 + int(d7.level) * 80) * mul.call(7)), "xp": int((200 + int(d7.level) * 50) * mul.call(7)), "pts": 300, "lvl": int(d7.level), "from": int(b.id)})
	if top >= 8:
		var kings := [["Ґрамош Залізнорогий", "orc"], ["Вельзевіра Мухокрила", "imp"], ["Аш'Зарот Попелястий", "salamander"], ["Ліліт Тисячі Масок", "ghost"]]
		var kg: Array = rng.pick(kings)
		list.append({"type": "hunt", "target": kg[1], "name": "[SSS] 👑 Міф: повалити Небесного Короля %s" % kg[0], "need": 10, "have": 0, "rank": 8,
			"bounty": "Небесний Король %s" % kg[0], "pack_n": 10, "pack_add": 14, "elite": true,
			"desc": "Генерал Малдраґора особисто прийшов «на чай». Чай він п'є з черепів, а печиво — з лицарів. Гільдія скликала всіх SSS-авантюристів. Тобто тебе.",
			"thanks": "«Я був найслабшим із чотирьох», — сказав король. Ти відповів(ла): «Я знаю». Реєстраторка знепритомніла від захвату.",
			"gold": int((12000 + lvl * 120) * mul.call(8)), "xp": int((6000 + lvl * 80) * mul.call(8)), "pts": 600, "lvl": lvl + 14, "from": int(b.id)})
		var fin := wd.dungeons.filter(func(d): return d.final)
		if not fin.is_empty():
			var d8: Dictionary = fin[0]
			list.append({"type": "clear", "target": int(d8.id), "name": "[SSS] 🌑 Міф: штурм «%s»" % d8.name, "need": 1, "have": 0, "rank": 8,
				"desc": "Остання сторінка епосу. Малдраґор чекає. Люмі тримає кулачки, гільдія — страховий поліс, ти — меч.",
				"thanks": "Епос завершено… Ну, до наступного сиквела. Гільдія карбує твоє ім'я золотом на стіні. І на чашках.",
				"gold": int((30000 + lvl * 200) * mul.call(8)), "xp": int((15000 + lvl * 120) * mul.call(8)), "pts": 1000, "lvl": int(d8.level), "from": int(b.id)})
	# чисти старі дошки, щоб сейв не ріс
	for k in g.boards.keys():
		if int(String(k).split(":")[1]) < week - 1:
			g.boards.erase(k)
	g.boards[key] = list
	return list


static func _fmt(t: String, args: Array) -> String:
	return t % args if t.contains("%") else t


static func is_active(q: Dictionary) -> bool:
	for a in state().active:
		if a.type == q.type and str(a.target) == str(q.target) and int(a.from) == int(q.from):
			return true
	return false


static func accept(q: Dictionary) -> bool:
	if not registered():
		return false
	var g := state()
	if g.active.size() >= MAX_ACTIVE or is_active(q) or not can_take(q):
		return false
	var c := q.duplicate(true)
	c.have = 0
	g.qid = int(g.get("qid", 0)) + 1
	c.qid = int(g.qid)
	g.active.append(c)
	# v0.41: під квест на полювання одразу з'являється зграя потрібних монстрів біля гільдії
	if c.type == "hunt" and Game.world != null:
		Roamers.sync_quests(Game.world)
	return true


## Подія гри: kill (вид монстра), clear (id підземелля), visit (id баронства). Повертає виконані квести.
static func event(kind: String, target) -> Array:
	var g := state()
	var done: Array = []
	for q in g.active + Lords.active():
		var match_it := false
		match kind:
			"kill":
				match_it = q.type == "hunt" and str(q.target) == str(target)
			"clear":
				match_it = q.type == "clear" and int(q.target) == int(target)
			"visit":
				match_it = q.type == "visit" and int(q.target) == int(target)
		if match_it and int(q.have) < int(q.need):
			q.have = int(q.have) + 1
			if int(q.have) >= int(q.need):
				done.append(q)
	return done


static func ready(q: Dictionary) -> bool:
	if q.type in ["ore", "gather"]:
		return have_of(q) >= int(q.need)
	return int(q.have) >= int(q.need)


## Скільки потрібного вже в сумці: ore → руда, gather → "herb:id" / "fish:id" / "ore:id".
static func have_of(q: Dictionary) -> int:
	var p := Player.ensure(Game.state)
	if q.type == "ore":
		return int(p.ore.get(q.target, 0))
	if q.type != "gather":
		return int(q.have)
	var parts := str(q.target).split(":")
	match parts[0]:
		"herb":
			return int(Estate.herbs(p).get(parts[1], 0))
		"fish":
			return int(p.get("fish", {}).get(parts[1], 0))
		"ore":
			return int(p.ore.get(parts[1], 0))
	return 0


static func _take(q: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	var n := int(q.need)
	if q.type == "ore":
		p.ore[q.target] = int(p.ore[q.target]) - n
		return
	var parts := str(q.target).split(":")
	match parts[0]:
		"herb":
			var hb := Estate.herbs(p)
			hb[parts[1]] = int(hb.get(parts[1], 0)) - n
		"fish":
			p.fish[parts[1]] = int(p.fish.get(parts[1], 0)) - n
		"ore":
			p.ore[parts[1]] = int(p.ore.get(parts[1], 0)) - n


## Здати квест у будь-якій гільдії. Повертає текст нагороди або "".
static func turn_in(i: int) -> String:
	var g := state()
	var q: Dictionary = g.active[i]
	if not ready(q):
		return ""
	var p := Player.ensure(Game.state)
	if q.type in ["ore", "gather"]:
		_take(q)
	var r0 := rank_i(g)
	var gold := int(round(int(q.gold) * (1.0 + r0 * RANK_REWARD)))
	p.gold = int(p.gold) + gold
	var ups := Player.add_xp(p, int(q.xp))
	var pts := int(round(int(q.pts) * Clan.fame_mul()))
	g.points = int(g.points) + pts
	g.done = int(g.done) + 1
	Domain.add_merit(1 + int(q.get("rank", 0)))
	g.active.remove_at(i)
	Saga.note("guild")
	var txt := "+%d 💰 · +%d досвіду · +%d очок гільдії" % [gold, int(q.xp), pts]
	if q.has("thanks"):
		txt = "«%s» · %s" % [q.thanks, txt]
	for t in Clan.add_xp(15 + int(q.pts)):
		txt += " · " + t
	if ups > 0:
		txt += " · новий рівень %d!" % int(p.lvl)
	if rank_i(g) > r0:
		txt += " · 🎖️ ранг %s — %s! Нові завдання на дошці." % [rank_name(g), RANK_TITLES[rank_i(g)]]
	return txt


static func tracker_text() -> String:
	var g := state()
	var lq := Lords.tracker_lines()
	if g.active.is_empty() and lq.is_empty():
		return ""
	var lines: Array = []
	if not g.active.is_empty():
		lines.append("📋 Гільдія · ранг %s" % rank_name(g))
	for q in g.active:
		var have := have_of(q)
		lines.append("%s %s (%d/%d)" % ["✅" if ready(q) else "•", q.name, mini(have, int(q.need)), int(q.need)])
	if not lq.is_empty():
		lines.append("👑 Доручення лордів")
		lines.append_array(lq)
	return "\n".join(PackedStringArray(lines))



# ---------------------------------------------------------------- v0.40: звичайні завдання за рангом

## Що збирати новачкам: трави з поля й лісу, риба, проста руда.
const GATHER_F := [["herb:healroot", 4, 8], ["herb:starroot", 3, 6], ["fish:crucian", 2, 5], ["fish:perch", 2, 4], ["ore:copper", 4, 8], ["fish:boot", 2, 3]]
const GATHER_E := [["herb:fireleaf", 2, 4], ["fish:pike", 2, 3], ["ore:iron", 4, 7], ["herb:healroot", 8, 12], ["herb:wheat", 4, 8], ["herb:beet", 3, 6]]
const GATHER_HI := [["herb:moonflower", 1, 3], ["fish:salmon", 2, 4], ["ore:silver", 3, 6], ["ore:gold", 2, 4], ["fish:goldfish", 1, 1], ["ore:crystal", 1, 3]]

## Хто просить і навіщо — %s = назва речі, %d = скільки. Гумор обов'язковий.
const GATHER_TALES := [
	["Бабуся Ганна", "Варю зілля від радикуліту. Потрібно %s ×%d. Плачу золотом і пиріжками. Здебільшого пиріжками.", "Ой, дитино, сідай, з'їж ще одного пиріжка!"],
	["Алхімік Пробірко", "Мій експеримент вибухнув. Знову. Потрібно %s ×%d. Брови вже не потрібні.", "Чудово! Тепер вибухне правильно!"],
	["Кухар таверни «Сита сакура»", "Гості просять «щось ісекайне». Принеси %s ×%d, а далі я імпровізую.", "Назву страву на твою честь. Якщо ніхто не отруїться."],
	["Маленька Марічка", "Мама захворіла, а травник каже — %s ×%d. Я віддам усі свої копійки! (Їх сім.)", "Дякую-дякую! Я намалювала тобі коника. Він трохи схожий на картоплю."],
	["Коваль Гнат", "Горно голодне, а я ще голодніший. Потрібно %s ×%d, бо підкови самі не скуються.", "О! Тепер скую тобі… ну, хоча б цвях. Пам'ятний."],
	["Гільдійна реєстраторка", "Звітність, звітність… Нам для інвентаризації треба %s ×%d. Не питай, навіщо. Я теж не знаю.", "Ставлю печатку. Ще одну. І ще одну, для краси."],
	["Бард Лютнистий", "Пишу баладу про %s. Для натхнення треба рівно стільки: %d. Мистецтво вимагає жертв (твоїх).", "Ось перший куплет: «Ти приніс… щось… і було це гарно». Працюю над римою."],
	["Кіт бургомістра (через перекладача)", "Мяу. Перекладач: «Пан кіт бажає %s ×%d. Причин не пояснює». Мяу.", "Мур. Перекладач: «Пан кіт задоволений. Це рідкість»."],
]
const CHORES := [
	["🎻 Бард без голосу", "Бард загубив голос (каже, «десь біля %s»). Без пісень таверна сумує, а бард — мовчки сумує ще дужче.", "Голос знайшовся! Він був у бардовій торбі. Бард тепер співає вдвічі гучніше. Дякуємо?.."],
	["🧹 Прибирання за героєм", "Знаменитий герой переночував у %s і залишив по собі розгром, автографи й одного розгубленого дракончика.", "Прибрано. Автографи продано. Дракончика віддано в добрі руки."],
	["🐸 Принц-жаба", "У ставку біля %s живе жаба, яка каже, що вона принц. Перевір. Без поцілунків, будь ласка, — це вимога гільдії.", "Жаба виявилась жабою. Але дуже переконливою. Тепер вона працює в гільдії консультантом."],
	["🐈 Знайти кота бургомістра", "Пан Мурчик утік «у пригоди». Останній раз його бачили біля %s. Кіт рудий, пихатий, на ім'я не відгукується.", "Кіт вдячно подряпав тебе й ліг на твій плащ. Бургомістр плаче від щастя."],
	["🥧 Доставка пиріжків", "Пекарня просить віднести кошик пиріжків у %s. Пиріжки теплі. Не їсти. Ну, один можна. Ні, не можна.", "Пиріжків дійшло дев'ять з десяти. Ніхто не помітив. Майже."],
	["💌 Любовний лист", "Сором'язливий конюх просить віднести лист коханій у %s. Лист пахне сіном і надією.", "Вона сказала «так»! Або «бр-р-р» — почерк конюха важко розібрати."],
	["🐔 Втеклі кури", "Курятник фермера розлетівся (кури навчились телепортуватись?). Одну бачили аж біля %s.", "Курку повернуто. Вона дивиться на тебе з повагою. І трохи з погордою."],
	["📜 Нудний документ", "Староста %s чекає підпис на сорокасторінковій заяві про ремонт криниці. Ти — кур'єр. Вітаємо в бюрократії.", "Підпис отримано. Криницю відремонтують років за п'ять."],
	["🧦 Загублена шкарпетка героя", "Мандрівний герой загубив свою щасливу шкарпетку десь біля %s. Без неї він «не може рятувати світ».", "Шкарпетку знайдено. Світ урятовано (опосередковано)."],
]
const HUNT_TALES := [
	"Пастух рахує овець і щоразу збивається. Винні %s ×%d — вони теж рахують овець, але по-своєму.",
	"Мер оголосив «тиждень без монстрів». %s ×%d про це не знали. Поясни їм.",
	"Весілля доньки старости під загрозою: %s ×%d хочуть торт. Торт хоче жити.",
	"Городи фермерів атакують %s ×%d. Капуста в паніці.",
	"Місцевий барон не може спати: %s ×%d виють під вікнами. Він уже пробував беруші й молитви.",
	"%s ×%d захопили міст і беруть мито. Мито — хліб. Хліб — наш!",
	"Школа магії просить зразки: %s ×%d. «Живими не обов'язково», — пише директор.",
	"Таверна в облозі: %s ×%d вкрали бочку пива. Це вже особисте.",
]
const HUNT_EASY := ["slime", "bat", "mushroom", "goblin"]
## v0.41: «Розшукується!» — іменні монстри з охороною, і гнізда (велика зграя одним боєм).
const BOUNTIES := [
	["slime", "Желейний Король Бульбах ІІІ", "Тричі коронований, двічі розтоплений. Вимагає визнати його монархом і відрізати йому шматочок торта."],
	["goblin", "Ґоб-Ґоб Податківець", "Збирає «податок на дорогу», «податок на повітря» і «податок на те, що ти на нього дивишся»."],
	["wolf", "Сірий Пан Хвостяра", "Вожак зграї, що краде пиріжки з вікон. Свідки кажуть, що він підморгує."],
	["skeleton", "Сер Кістлявий Безсмертний (майже)", "Колишній лицар, тепер — колишній лицар без м'яса. Викликає на дуель кожного, хто кашляє."],
	["spider", "Тітка Восьминіжка", "В'яже павутиння-светри і вимагає, щоб усі їх носили. Свідки в теплих, але наляканих светрах."],
	["mushroom", "Грибний Барон Поганкін", "Оголосив ліс своїм баронством. Податки — спорами. Спори — заразні."],
	["orc", "Орк Ґрум-Бах Тихий", "Назвався «тихим», бо всіх, хто сміявся з імені, вже нема."],
	["mimic", "Скриня-з-Сюрпризом", "Удає скриню зі скарбом у підвалі таверни. Корчмар заборгував уже трьох помічників."],
	["harpy", "Мадам Пір'я", "Співає о третій ночі. Фальшиво. Усе місто не спить і не платить податків від втоми."],
	["golem", "Камінчик", "Ніжний велетень, що просто хотів обійматися. На жаль, обіймає він кам'яно."],
	["imp", "Біс Канцелярист", "Підробляє гільдійні печатки й видає квести на «вбивство гільдійної реєстраторки». Вона ображена."],
	["bat", "Граф Кровопивський", "Кажан-аристократ. Вимагає, щоб його кликали «ваша нічність»."],
]
const NESTS := [
	["slime", "Слизове болітце"], ["goblin", "Гоблінський табір «Удача»"], ["spider", "Павуче кубло"], ["bat", "Кажанячий горище-клуб"],
	["wolf", "Вовче лігво"], ["skeleton", "Старий цвинтар"], ["mushroom", "Грибна галявина-барахолка"], ["imp", "Бісівське гніздечко"],
]


static func _item_name(target: String) -> String:
	var parts := target.split(":")
	match parts[0]:
		"herb":
			if parts[1] == "moonflower":
				return Crafts.MOONFLOWER.name
			return str(Estate.CROPS.get(parts[1], {}).get("name", parts[1]))
		"fish":
			return str(Crafts.FISH.get(parts[1], {}).get("name", parts[1]))
		"ore":
			return str(Player.ORES.get(parts[1], {}).get("name", parts[1]))
	return target


static func _item_price(target: String) -> int:
	var parts := target.split(":")
	match parts[0]:
		"herb":
			if parts[1] == "moonflower":
				return int(Crafts.MOONFLOWER.price)
			return int(Estate.CROPS.get(parts[1], {}).get("price", 8))
		"fish":
			return maxi(6, int(Crafts.FISH.get(parts[1], {}).get("price", 8)))
		"ore":
			return int(Player.ORES.get(parts[1], {}).get("price", 8))
	return 8


static func _gather(rng: Rng, pool: Array, b: Dictionary, lvl: int, rank: int) -> Dictionary:
	var g: Array = rng.pick(pool)
	var n := rng.rangei(int(g[1]), int(g[2]))
	var tale: Array = rng.pick(GATHER_TALES)
	var nm := _item_name(str(g[0]))
	var tag := "" if rank == 0 else "[%s] " % RANKS[rank]
	return {"type": "gather", "target": str(g[0]), "name": "%s🧺 %s: %s ×%d" % [tag, tale[0], nm, n], "need": n, "have": 0, "rank": rank,
		"desc": str(tale[1]) % [nm, n], "thanks": tale[2], "gold": 15 + _item_price(str(g[0])) * n * 2 + lvl * 3,
		"xp": 12 + n * 4 + lvl * 3, "pts": 4 + rank * 3 + n / 4, "lvl": lvl, "from": int(b.id)}


## Звичайна частина дошки: на F — переважно збір і доручення; вище — полювання, зачистки й кур'єрство.
static func _base_quests(wd: WorldData, b: Dictionary, rng: Rng, ri: int, lvl: int, list: Array) -> void:
	var bv := Vector2(b.x, b.y)
	var n_gather := 3 if ri == 0 else (2 if ri <= 2 else 1)
	for i in n_gather:
		var pool: Array = GATHER_F if ri == 0 else (GATHER_E if ri <= 2 else GATHER_HI)
		if ri >= 1 and rng.chance(0.3):
			pool = GATHER_F
		list.append(_gather(rng, pool, b, lvl, 0))
	# доручення в сусіднє поселення (F–E)
	var near := wd.baronies.filter(func(x): return x.id != b.id and x.land == b.land and Vector2(x.x, x.y).distance_to(bv) > 6 and Vector2(x.x, x.y).distance_to(bv) < 30)
	if ri <= 1 and not near.is_empty():
		var t: Dictionary = rng.pick(near)
		var ch: Array = rng.pick(CHORES)
		list.append({"type": "visit", "target": int(t.id), "name": "%s → %s" % [ch[0], t.name], "need": 1, "have": 0,
			"desc": str(ch[1]) % t.name, "thanks": ch[2], "gold": 20 + int(Vector2(t.x, t.y).distance_to(bv)) * 2, "xp": 20 + lvl * 4, "pts": 5, "lvl": lvl, "from": int(b.id)})
	# полювання: на F — дрібнота, вище — будь-хто
	var kinds: Array = DungeonGen.MONSTERS.keys()
	for k in (1 if ri == 0 else 2):
		var kind: String = rng.pick(HUNT_EASY if ri == 0 else kinds)
		var n := rng.rangei(3, 5) if ri == 0 else rng.rangei(5, 10 + ri * 2)
		var M: Dictionary = DungeonGen.MONSTERS[kind]
		list.append({"type": "hunt", "target": kind, "name": "⚔️ Полювання: %s ×%d" % [M.name, n], "need": n, "have": 0,
			"desc": str(rng.pick(HUNT_TALES)) % [M.name, n], "gold": 15 * n + lvl * 6, "xp": 8 * n + lvl * 5, "pts": 5 + n / 2 + ri * 2, "lvl": lvl, "from": int(b.id)})
	# v0.41: «Розшукується!» і гнізда — з рангу E
	if ri >= 1:
		var bt: Array = rng.pick(BOUNTIES)
		var BM: Dictionary = DungeonGen.MONSTERS[bt[0]]
		list.append({"type": "hunt", "target": bt[0], "name": "🎯 Розшукується: %s" % bt[1], "need": 3, "have": 0, "bounty": bt[1], "pack_n": 3, "pack_add": 2, "elite": true,
			"desc": "%s (%s з охороною). Плакат пожовк від страху." % [bt[2], BM.name], "thanks": "Плакат знято, а нагороду видано. Художник плакатів просить автограф.",
			"gold": 90 + lvl * 18 + ri * 30, "xp": 60 + lvl * 12, "pts": 14 + ri * 3, "lvl": lvl + 2, "from": int(b.id)})
		var ns: Array = rng.pick(NESTS)
		var NM: Dictionary = DungeonGen.MONSTERS[ns[0]]
		var nn := rng.rangei(7, 10)
		list.append({"type": "hunt", "target": ns[0], "name": "🪺 Розорити гніздо: %s (%s ×%d)" % [ns[1], NM.name, nn], "need": nn, "have": 0, "pack_n": nn,
			"desc": "%s розрослося так, що вже має власну таверну. Розгони всіх одним махом — вони сидять купою." % ns[1],
			"gold": 18 * nn + lvl * 8, "xp": 10 * nn + lvl * 6, "pts": 10 + nn / 2 + ri * 2, "lvl": lvl + 1, "from": int(b.id)})
	# зачистки й кур'єрство — з рангу E
	if ri >= 1:
		var dgs := wd.dungeons.filter(func(d): return not d.final and d.type != "hellgate" and wd.comp[d.cell] == b.land and Vector2(d.x, d.y).distance_to(bv) < 60)
		dgs.sort_custom(func(a, c): return absi(int(a.level) - lvl) < absi(int(c.level) - lvl))
		for d in dgs.slice(0, 1 if ri <= 2 else 2):
			list.append({"type": "clear", "target": int(d.id), "name": "🗡️ Зачистити «%s»" % d.name, "need": 1, "have": 0,
				"desc": _fmt(rng.pick(FLAVOR.clear), [d.name]), "gold": 40 + int(d.level) * 22, "xp": 30 + int(d.level) * 15, "pts": 10 + int(d.level) / 2 + ri * 3, "lvl": int(d.level), "from": int(b.id)})
		var towns := wd.baronies.filter(func(x): return x.id != b.id and x.land == b.land and x.type in ["town", "city", "capital", "port"] and Vector2(x.x, x.y).distance_to(bv) > 15 and Vector2(x.x, x.y).distance_to(bv) < 55)
		if not towns.is_empty():
			var t2: Dictionary = rng.pick(towns)
			list.append({"type": "visit", "target": int(t2.id), "name": "📦 Кур'єр: дійти до %s" % t2.name, "need": 1, "have": 0,
				"desc": str(rng.pick(FLAVOR.visit)) % t2.name, "gold": 30 + int(Vector2(t2.x, t2.y).distance_to(bv)) * 2, "xp": 25 + lvl * 4, "pts": 6 + ri * 2, "lvl": lvl, "from": int(b.id)})
	# рідкісні речі — від рангу C
	if ri >= 3:
		list.append(_gather(rng, GATHER_HI, b, lvl, 0))
