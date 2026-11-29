## Гільдія авантюристів: дошка завдань, активні квести, ранги F→S.
## Стан у Game.state.guild = {points, active: [], boards: {"<barony>:<тиждень>": [...]}, done}.
class_name Guild
extends RefCounted

const RANKS := ["F", "E", "D", "C", "B", "A", "S"]
const RANK_POINTS := [0, 30, 80, 160, 300, 500, 800]
const MAX_ACTIVE := 3
const RANK_TITLES := ["Новачок", "Учень", "Мандрівник", "Ветеран", "Еліта", "Герой", "Легенда"]
const RANK_COLORS := ["#c8c8c8", "#9fe0a0", "#7fd0ff", "#b39bff", "#ffb36b", "#ff7aa8", "#ffe27a"]
## Ранг дає бонус до нагород гільдії: +8% за кожен щабель.
const RANK_REWARD := 0.08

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
	return g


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
	var dgs := wd.dungeons.filter(func(d): return not d.final and d.type != "hellgate" and wd.comp[d.cell] == b.land and Vector2(d.x, d.y).distance_to(bv) < 60)
	dgs.sort_custom(func(a, c): return absi(int(a.level) - lvl) < absi(int(c.level) - lvl))
	for d in dgs.slice(0, 2):
		var reward := 40 + int(d.level) * 22
		list.append({"type": "clear", "target": int(d.id), "name": "Зачистити «%s»" % d.name, "need": 1, "have": 0,
			"desc": _fmt(rng.pick(FLAVOR.clear), [d.name]),
			"gold": reward, "xp": 30 + int(d.level) * 15, "pts": 6 + int(d.level) / 2, "lvl": int(d.level), "from": int(b.id)})
	var kinds: Array = DungeonGen.MONSTERS.keys()
	for k in 2:
		var kind: String = rng.pick(kinds)
		var n := rng.rangei(4, 9)
		var M: Dictionary = DungeonGen.MONSTERS[kind]
		list.append({"type": "hunt", "target": kind, "name": "Полювання: %s ×%d" % [M.name, n], "need": n, "have": 0,
			"desc": String(rng.pick(FLAVOR.hunt)) % [M.name, n], "gold": 15 * n + lvl * 6, "xp": 8 * n + lvl * 5, "pts": 3 + n / 3, "lvl": lvl, "from": int(b.id)})
	var ores: Array = ["copper", "iron"] if lvl < 6 else (["iron", "silver"] if lvl < 12 else ["silver", "gold", "crystal"])
	var ore: String = rng.pick(ores)
	var on := rng.rangei(3, 7)
	list.append({"type": "ore", "target": ore, "name": "Доставка: %s ×%d" % [Player.ORES[ore].name, on], "need": on, "have": 0,
		"desc": String(rng.pick(FLAVOR.ore)) % [Player.ORES[ore].name, on], "gold": int(Player.ORES[ore].price) * on * 2, "xp": 10 * on, "pts": 4, "lvl": lvl, "from": int(b.id)})
	var towns := wd.baronies.filter(func(x): return x.id != b.id and x.land == b.land and x.type in ["town", "city", "capital", "port"] and Vector2(x.x, x.y).distance_to(bv) > 15 and Vector2(x.x, x.y).distance_to(bv) < 55)
	if not towns.is_empty():
		var t: Dictionary = rng.pick(towns)
		list.append({"type": "visit", "target": int(t.id), "name": "Розвідка: дійти до %s" % t.name, "need": 1, "have": 0,
			"desc": String(rng.pick(FLAVOR.visit)) % t.name, "gold": 30 + int(Vector2(t.x, t.y).distance_to(bv)) * 2, "xp": 25 + lvl * 4, "pts": 4, "lvl": lvl, "from": int(b.id)})
	# завдання для вищих рангів: видно на щабель вище за свій (під замком)
	var ri := rank_i(g)
	var top := mini(RANKS.size() - 1, ri + 1)
	var mul := func(r: int) -> float: return 1.0 + 0.35 * r
	if top >= 1:
		var kind1: String = rng.pick(kinds)
		var M1: Dictionary = DungeonGen.MONSTERS[kind1]
		var n1 := rng.rangei(6, 9)
		list.append({"type": "hunt", "target": kind1, "name": "[E] Супровід травниці: %s ×%d" % [M1.name, n1], "need": n1, "have": 0, "rank": 1,
			"desc": "Травниця збирає квіти, ти збираєш монстрів. Командна робота!", "gold": int((16 * n1 + lvl * 7) * mul.call(1)), "xp": int((9 * n1 + lvl * 5) * mul.call(1)), "pts": 6 + n1 / 3, "lvl": lvl + 1, "from": int(b.id)})
	if top >= 2:
		var kind: String = rng.pick(kinds)
		var M: Dictionary = DungeonGen.MONSTERS[kind]
		var n := rng.rangei(10, 16)
		list.append({"type": "hunt", "target": kind, "name": "[D] Елітне полювання: %s ×%d" % [M.name, n], "need": n, "have": 0, "rank": 2,
			"desc": "Барон обіцяє медаль. Медаль — дерев'яна, золото — справжнє.", "gold": int((18 * n + lvl * 8) * mul.call(2)), "xp": int((10 * n + lvl * 6) * mul.call(2)), "pts": 8 + n / 2, "lvl": lvl + 2, "from": int(b.id)})
	if top >= 3:
		var far := wd.dungeons.filter(func(d): return not d.final and d.type != "hellgate" and int(d.level) >= lvl + 1 and Vector2(d.x, d.y).distance_to(bv) < 130)
		far.sort_custom(func(a, c): return int(a.level) < int(c.level))
		if not far.is_empty():
			var d: Dictionary = far[mini(far.size() - 1, rng.rangei(0, 2))]
			list.append({"type": "clear", "target": int(d.id), "name": "[C] Небезпечна зачистка: «%s»" % d.name, "need": 1, "have": 0, "rank": 3,
				"desc": "Звідти не повернулися дві групи. Третя — це ти. Без тиску.", "gold": int((60 + int(d.level) * 30) * mul.call(3)), "xp": int((40 + int(d.level) * 20) * mul.call(3)), "pts": 14 + int(d.level) / 2, "lvl": int(d.level), "from": int(b.id)})
	if top >= 4:
		var ft := wd.baronies.filter(func(x): return x.id != b.id and x.type in ["city", "capital", "port", "fortress"] and Vector2(x.x, x.y).distance_to(bv) > 50 and Vector2(x.x, x.y).distance_to(bv) < 140)
		if not ft.is_empty():
			var t2: Dictionary = rng.pick(ft)
			list.append({"type": "visit", "target": int(t2.id), "name": "[B] Королівський кур'єр: %s" % t2.name, "need": 1, "have": 0, "rank": 4,
				"desc": "Запечатаний лист. Не відкривати. Навіть якщо дуже хочеться. Особливо тоді.", "gold": int((80 + int(Vector2(t2.x, t2.y).distance_to(bv)) * 3) * mul.call(4)), "xp": int((60 + lvl * 8) * mul.call(4)), "pts": 18, "lvl": lvl, "from": int(b.id)})
	if top >= 5:
		var hg := wd.dungeons.filter(func(d): return d.type == "hellgate")
		hg.sort_custom(func(a, c): return Vector2(a.x, a.y).distance_to(bv) < Vector2(c.x, c.y).distance_to(bv))
		if not hg.is_empty():
			var d: Dictionary = hg[0]
			list.append({"type": "clear", "target": int(d.id), "name": "[A] Зачинити Пекельну браму «%s»" % d.name, "need": 1, "have": 0, "rank": 5,
				"desc": "Демони знову лізуть. Королі тремтять. Гільдія вірить у тебе (і в страховку).", "gold": int((200 + int(d.level) * 45) * mul.call(5)), "xp": int((120 + int(d.level) * 30) * mul.call(5)), "pts": 30, "lvl": int(d.level), "from": int(b.id)})
	if top >= 6:
		var kind2: String = rng.pick(kinds)
		var M2: Dictionary = DungeonGen.MONSTERS[kind2]
		list.append({"type": "hunt", "target": kind2, "name": "[S] Легендарний контракт: %s ×30" % M2.name, "need": 30, "have": 0, "rank": 6,
			"desc": "Сама королева підписала. Барди вже пишуть пісню — бракує лише фіналу.", "gold": int((40 * 30 + lvl * 20) * mul.call(6)), "xp": int((20 * 30 + lvl * 12) * mul.call(6)), "pts": 45, "lvl": lvl + 5, "from": int(b.id)})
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
	g.active.append(c)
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
	if q.type == "ore":
		return int(Player.ensure(Game.state).ore.get(q.target, 0)) >= int(q.need)
	return int(q.have) >= int(q.need)


## Здати квест у будь-якій гільдії. Повертає текст нагороди або "".
static func turn_in(i: int) -> String:
	var g := state()
	var q: Dictionary = g.active[i]
	if not ready(q):
		return ""
	var p := Player.ensure(Game.state)
	if q.type == "ore":
		p.ore[q.target] = int(p.ore[q.target]) - int(q.need)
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
		var have := int(Player.ensure(Game.state).ore.get(q.target, 0)) if q.type == "ore" else int(q.have)
		lines.append("%s %s (%d/%d)" % ["✅" if ready(q) else "•", q.name, mini(have, int(q.need)), int(q.need)])
	if not lq.is_empty():
		lines.append("👑 Доручення лордів")
		lines.append_array(lq)
	return "\n".join(PackedStringArray(lines))
