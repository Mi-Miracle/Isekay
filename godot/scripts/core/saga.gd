## Сюжет «Хронік Дивосвіту» і прохання містян.
## Основну лінію видає богиня Люмі розділами: розділ приходить, коли герой доріс до потрібного рівня
## і закрив попередній. Цілі рахуються подіями (note) або перевіряються наживо (рівень, загін, осколки).
## Володар Демонів Малдраґор реагує на кожен знайдений Осколок Печаті: шле Тінь, легіон, мисливців.
## Стан — Game.state.saga.
class_name Saga
extends RefCounted

static var pol_ref: Politics = null
static var hero_ref := Vector2.ZERO

const CHAPTERS := [
	{"id": "arrival", "lvl": 1, "title": "Розділ 1. Новенький у Дивосвіті",
		"lumi": ["Отже, ти тут! Ласкаво просимо в Дивосвіт! Я трохи переплутала координати, тож ти не в палаці, а… ну, десь.",
			"Перше завдання від богині: дійди до людей і навчися махати мечем. Без мене. Я дивитимусь. Дуже уважно."],
		"goals": [{"type": "town", "n": 2, "text": "Відвідай 2 поселення"}, {"type": "kills", "n": 8, "text": "Перемож 8 монстрів"}],
		"reward": {"gold": 150, "potions": 2, "xp": 80}, "done": "Ти вже не просто переродженець, а переродженець із досвідом! Я пишаюся. Майже не плачу."},
	{"id": "guild", "lvl": 3, "title": "Розділ 2. Папірці авантюриста",
		"lumi": ["Кожен поважний герой має реєстрацію в гільдії. Без неї тебе навіть до дракона не пустять. Бюрократія!",
			"Зайди в гільдію авантюристів у будь-якому місті й виконай пару доручень. Ранг сам себе не підніме."],
		"goals": [{"type": "guild", "n": 2, "text": "Здай 2 завдання гільдії"}],
		"reward": {"gold": 250, "xp": 150, "ethers": 1}, "done": "Ранговий значок тобі пасує! Чесно-чесно. Я б теж собі такий хотіла."},
	{"id": "dungeon", "lvl": 5, "title": "Розділ 3. Перше підземелля",
		"lumi": ["Час дорослішати! Під Дивосвітом повно підземель, а в кожному — бос, який дуже хоче з тобою познайомитися. Ногами.",
			"Зачисти одне підземелля до кінця. Я поклала туди скриню. Ну, не я… але звучить гарно."],
		"goals": [{"type": "dungeon", "n": 1, "text": "Зачисти підземелля (бос на останньому поверсі)"}],
		"reward": {"gold": 400, "xp": 250, "potions": 2}, "done": "Ти пройшов(ла) підземелля! А я в цей час пройшла рівно половину серіалу. Ми обоє молодці."},
	{"id": "seal", "lvl": 8, "title": "Розділ 4. Шепіт Печаті",
		"lumi": ["Слухай уважно, це вже серйозно. *кашляє божественно* Тисячу років тому Володаря Демонів Малдраґора запечатали Печаттю.",
			"Печать тріснула. Три її Осколки розлетілися по підземеллях Дивосвіту, і демони шукають їх, щоб звільнити свого пана повністю.",
			"Я позначила ці підземелля 🔱 на мапі. Знайди Осколки першим! І… будь обережний(а). Малдраґор помітить."],
		"goals": [{"type": "shard", "n": 3, "text": "Здобудь 3 Осколки Печаті 🔱"}],
		"reward": {"gold": 1500, "xp": 900}, "done": "Усі три Осколки в тебе! Тепер Печать можна відновити… але для цього треба вломитися до Малдраґора додому. Без запрошення."},
	{"id": "legion", "lvl": 12, "title": "Розділ 5. Лють Володаря",
		"lumi": ["О ні-ні-ні. Малдраґор дуже злий. Він відправив свій Чорний Легіон прямо до тебе. Особисто. З листівкою «помри».",
			"Розбий генерала Легіону — тоді демони втратять голову. Ну, генерала. Але це теж голова!"],
		"goals": [{"type": "legion", "n": 1, "text": "Розбий Чорний Легіон Малдраґора (підійди до армії й тисни E)"}],
		"reward": {"gold": 2500, "xp": 1500}, "done": "Легіон розбіг(ся)! Демони пишуть заяви на відпустку. Лишився тільки він. Сам Володар."},
	{"id": "citadel", "lvl": 16, "title": "Розділ 6. Цитадель Володаря Демонів",
		"lumi": ["Ось і все, герою. Цитадель Малдраґора стоїть на Демонічному континенті, за морем. Знадобиться корабель або капітан у гавані.",
			"Пройди всі поверхи й перемож його. З Осколками в руках ти зможеш знову запечатати Темряву. Я вірю в тебе. Сильно-сильно."],
		"goals": [{"type": "citadel", "n": 1, "text": "Перемож Малдраґора в Цитаделі 👿"}],
		"reward": {"gold": 10000, "xp": 6000}, "done": "ТИ ЗРОБИВ(ЛА) ЦЕ! Володаря Демонів запечатано! Легіони Темряви розбігаються! Я отримаю премію! Ой, тобто — ти отримаєш вічну славу!"},
]

## Що каже Малдраґор, коли герой знаходить Осколки.
const LORD_LINES := {
	1: "Хто посмів торкнутися МОЄЇ Печаті?! Ще один ісекайник?! Дев'ятий цього тижня! Тінь моя, принеси мені його голову!",
	2: "Два Осколки?! Досить! Легіоне, на сушу! Спаліть усе довкола цього героя! І принесіть мені чаю.",
	3: "Ти зібрав(ла) усі три… Цікаво. Тоді приходь до мене сам(а). Я зустріну тебе особисто. З усією гостинністю Пекла.",
}

## Прохання містян (побічні квести).
const SIDE_KINDS := ["hunt", "letter", "clear", "hunt", "letter"]
const SIDE_MAX := 3
const ASKERS := [["Бабця Ганя", "👵"], ["Коваль Остап", "🧔"], ["Корчмарка Мотря", "👩‍🍳"], ["Малий Тарасик", "👦"], ["Стражник Іван", "💂"], ["Знахарка Дарина", "🧙‍♀️"], ["Купець Абрахам", "🧑‍💼"], ["Бард Лесик", "🧑‍🎤"], ["Рибалка Степан", "🎣"], ["Монахиня Ірина", "🙏"]]
const HUNT_TEXT := ["Монстри «%s» знову поцупили мою курку! Прожени їх, будь ласка — штук %d.", "Біля села розплодилися «%s». Діти бояться ходити по гриби. Розберешся з %d?", "Мені для зілля треба трофеї: «%s», %d штук. Не питай, яке зілля."]
const LETTER_TEXT := ["Передай листа моїй сестрі в %s. Лише не читай! Там… рецепт пирога. Секретний.", "Віднеси цю посилку в %s. Що всередині? Сюрприз. Воно не кусається. Здебільшого.", "Мій син поїхав до %s і не пише. Передай йому листа й скажи, що мама хвилюється!"]
const CLEAR_TEXT := ["У підземеллі «%s» зник мій кіт. А може, і не кіт. Воно нявкало басом. Зачисти там усе, прошу!", "З «%s» щоночі виють. Сусід каже — привиди, я кажу — бос. Перевір і зачисти.", "У «%s» мій дід заховав скарб. А тепер там живуть монстри. Зачисти — і половина скарбу твоя!"]


static func st() -> Dictionary:
	if not (Game.state.get("saga") is Dictionary):
		Game.state.saga = {"ch": 0, "given": -1, "prog": {}, "shards": [], "got": [], "side": [], "side_done": 0,
			"towns": [], "legion": -1, "lord": "", "lord_n": 0, "hunters_day": 0, "done": false, "boards": {}}
	var s: Dictionary = Game.state.saga
	for k in ["side", "towns", "shards", "got"]:
		if not (s.get(k) is Array):
			s[k] = []
	if not (s.get("boards") is Dictionary):
		s.boards = {}
	return s


static func chapter() -> Dictionary:
	var s := st()
	if bool(s.done) or int(s.ch) >= CHAPTERS.size():
		return {}
	return CHAPTERS[int(s.ch)]


## Розділ, який Люмі ще не оголосила, але вже пора (герой доріс до рівня).
static func pending(p: Dictionary) -> Dictionary:
	var s := st()
	var C := chapter()
	if C.is_empty() or int(s.given) >= int(s.ch):
		return {}
	if int(p.lvl) < int(C.lvl):
		return {}
	return C


## Люмі оголосила розділ — цілі починають рахуватися.
static func accept(wd: WorldData) -> void:
	var s := st()
	s.given = int(s.ch)
	s.prog = {}
	var C := chapter()
	if C.id == "seal" and (s.shards as Array).is_empty():
		s.shards = pick_shards(wd)


## Три підземелля з Осколками: різні держави, рівні десь 10 / 16 / 22.
static func pick_shards(wd: WorldData) -> Array:
	var out: Array = []
	var used_realm := {}
	for want in [10, 16, 22]:
		var best := -1
		var bd := 999
		for d in wd.dungeons:
			if d.get("final", false) or str(d.type) == "hellgate" or out.has(int(d.id)):
				continue
			if int(d.get("barony", -1)) < 0:
				continue
			var rid := int(wd.baronies[int(d.barony)].owner)
			var cost := absi(int(d.level) - want) + (6 if used_realm.has(rid) else 0)
			if cost < bd:
				bd = cost
				best = int(d.id)
		if best >= 0:
			out.append(best)
			used_realm[int(wd.baronies[int(wd.dungeons[best].barony)].owner)] = true
	return out


static func is_shard(did: int) -> bool:
	return st().shards.any(func(x): return int(x) == did)


static func shards_got() -> int:
	return (st().got as Array).size()


## Поточне значення цілі.
static func value(g: Dictionary, p: Dictionary) -> int:
	var s := st()
	match str(g.type):
		"shard":
			return shards_got()
		"lvl":
			return int(p.lvl)
		"legend":
			return Bonds.party().size()
		"legion":
			var v := int(s.prog.get("legion", 0))
			if v == 0 and int(s.legion) >= 0 and pol_ref != null and not pol_ref.P.armies.any(func(a): return int(a.id) == int(s.legion)):
				v = 1
			return v
		_:
			return int(s.prog.get(str(g.type), 0))


static func goal_done(g: Dictionary, p: Dictionary) -> bool:
	return value(g, p) >= int(g.n)


## Подія для сюжету й прохань. kind: town / kills / kill / guild / dungeon / legion / citadel.
## Повертає рядки для тостів.
static func note(kind: String, data: Dictionary = {}) -> Array:
	var s := st()
	var out: Array = []
	if kind == "town":
		var bid := int(data.get("id", -1))
		if not s.towns.any(func(x): return int(x) == bid):
			s.towns.append(bid)
			_bump("town", 1)
	elif kind == "kill":
		_bump("kills", 1)
	elif kind != "":
		_bump(kind, int(data.get("n", 1)))
	out.append_array(_side_note(kind, data))
	return out


static func _bump(key: String, n: int) -> void:
	var s := st()
	if int(s.given) != int(s.ch):
		return
	s.prog[key] = int(s.prog.get(key, 0)) + n


## Чи можна закрити поточний розділ.
static func ready(p: Dictionary) -> bool:
	var C := chapter()
	if C.is_empty() or int(st().given) != int(st().ch):
		return false
	for g in C.goals:
		if not goal_done(g, p):
			return false
	return true


## Закрити розділ: нагорода й перехід до наступного. Повертає {title, text, reward}.
static func complete(p: Dictionary) -> Dictionary:
	var s := st()
	var C := chapter()
	var R: Dictionary = C.reward
	var parts: Array = []
	if R.has("gold"):
		p.gold = int(p.gold) + int(R.gold)
		parts.append("+%d 💰" % int(R.gold))
	if R.has("xp"):
		Player.add_xp(p, int(R.xp))
		parts.append("+%d досвіду" % int(R.xp))
	if R.has("potions"):
		p.potions = int(p.potions) + int(R.potions)
		parts.append("+%d 🧪" % int(R.potions))
	if R.has("ethers"):
		p.ethers = int(p.ethers) + int(R.ethers)
		parts.append("+%d 💧" % int(R.ethers))
	if C.id == "citadel":
		s.done = true
		parts.append("👑 титул «Печатник Темряви»")
		p.title = "Печатник Темряви"
	s.ch = int(s.ch) + 1
	s.prog = {}
	return {"title": C.title, "text": C.done, "reward": " · ".join(PackedStringArray(parts))}


## Після зачистки підземелля: Осколок / Цитадель. Повертає {shard: n, lord: репліка} або {}.
static func on_dungeon_cleared(did: int, final: bool) -> Dictionary:
	var s := st()
	var res := {}
	if final:
		_bump("citadel", 1)
		res.citadel = true
	if is_shard(did) and not s.got.any(func(x): return int(x) == did):
		s.got.append(did)
		var n := shards_got()
		res.shard = n
		res.lord = LORD_LINES.get(n, "")
		s.lord_n = n
		s.lord = "shadow" if n == 1 else ("legion" if n == 2 else "")
	return res


## Малдраґор відповідає: після 1-го Осколка — Тінь у засідці, після 2-го — легіон біля героя.
## Повертає "shadow"/"legion"/"" і скидає чергу.
static func take_lord_attack() -> String:
	var s := st()
	var a := str(s.get("lord", ""))
	s.lord = ""
	return a


static func shadow_fight(p: Dictionary) -> Dictionary:
	return {"arena": ["hellgate", "imp"], "name": "Тінь Малдраґора", "n": 6, "elite": true, "add": 2}


## Легіон для розділу 5: з'являється біля героя, генерал б'ється в справжньому бою.
static func spawn_legion(pol: Politics, wd: WorldData, hero_cell: Vector2, tag: String) -> Dictionary:
	if int(pol.P.demon_id) < 0:
		return {}
	var best: Dictionary = {}
	var bd := INF
	for b in wd.baronies:
		if pol.is_demon(int(b.owner)) or str(b.type) == "capital":
			continue
		var d := hero_cell.distance_to(Vector2(b.x, b.y))
		if d > 4.0 and d < bd:
			bd = d
			best = b
	if best.is_empty():
		return {}
	var p := Player.ensure(Game.state)
	var size := roundf(1800 + int(p.lvl) * 220)
	var a := pol._new_army(int(pol.P.demon_id), size, int(best.id), tag, {"morale": 1.2, "icon": "demon", "born": int(pol.P.day), "saga": true})
	pol.log_event(int(pol.P.day), "😈 %s висадився біля %s. Малдраґор шукає героя!" % [tag, best.name], "war", [best.owner])
	if tag.begins_with("Чорний"):
		st().legion = int(a.id)
	return a


static func legion_fight(p: Dictionary, a: Dictionary) -> Dictionary:
	return {"arena": ["hellgate", "golem"], "name": "Генерал легіону «%s»" % str(a.name), "n": 8, "elite": true, "add": 3}


## Армія з легіону розбита в бою з генералом.
static func legion_beaten(pol: Politics, aid: int) -> void:
	for a in pol.P.armies.duplicate():
		if int(a.id) == aid:
			pol.P.armies.erase(a)
	if int(st().legion) == aid:
		_bump("legion", 1)


## Після Цитаделі темрява слабне.
static func weaken_darkness(pol: Politics) -> void:
	for a in pol.P.armies:
		if pol.is_demon(int(a.realm)):
			a.size = floorf(float(a.size) * 0.3)


## Мисливці Темряви: після 3-го Осколка раз на ~25 днів Малдраґор шле зграю по слід героя.
static func hunters_due(day: int) -> bool:
	var s := st()
	if bool(s.done) or shards_got() < 1:
		return false
	if int(s.hunters_day) == 0:
		s.hunters_day = day + 12
	if day >= int(s.hunters_day):
		s.hunters_day = day + 22 + randi() % 10
		return true
	return false


# ---------------------------------------------------------------- цілі на мапі й підказки

## Цілі сюжету для трекера (Nav.goals): {name, cell, done, main}.
static func nav_goals(wd: WorldData, pol: Politics, hero: Vector2, p: Dictionary) -> Array:
	var out: Array = []
	var C := chapter()
	if not C.is_empty() and int(st().given) == int(st().ch):
		for g in C.goals:
			if goal_done(g, p):
				continue
			var c := target_cell(g, wd, pol, hero, p)
			out.append({"name": "📜 %s (%d/%d)" % [g.text, value(g, p), int(g.n)], "cell": c, "done": false, "main": true})
	for q in st().side:
		var c2 := Vector2i(int(q.cell[0]), int(q.cell[1])) if q.get("cell") is Array else Vector2i(-1, -1)
		out.append({"name": "%s %s" % [q.icon, side_line(q)], "cell": c2, "done": false})
	return out


static func target_cell(g: Dictionary, wd: WorldData, pol: Politics, hero: Vector2, p: Dictionary) -> Vector2i:
	match str(g.type):
		"town":
			var best := Vector2i(-1, -1)
			var bd := INF
			for b in wd.baronies:
				if st().towns.any(func(x): return int(x) == int(b.id)) or Defs.SETTLEMENT[b.type].services.is_empty():
					continue
				var d := hero.distance_to(Vector2(b.x, b.y))
				if d < bd:
					bd = d
					best = Vector2i(b.x, b.y)
			return best
		"dungeon", "kills":
			var best2 := Vector2i(-1, -1)
			var bd2 := INF
			for d in wd.dungeons:
				if d.get("final", false) or str(d.type) == "hellgate" or int(d.level) > int(p.lvl) + 2 or p.cleared.has(int(d.id)) or p.cleared.has(float(d.id)):
					continue
				var dd := hero.distance_to(Vector2(d.x, d.y))
				if dd < bd2:
					bd2 = dd
					best2 = Vector2i(d.x, d.y)
			return best2
		"guild":
			var best3 := Vector2i(-1, -1)
			var bd3 := INF
			for b in wd.baronies:
				if not Defs.SETTLEMENT[b.type].services.has("Гільдія"):
					continue
				var d3 := hero.distance_to(Vector2(b.x, b.y))
				if d3 < bd3:
					bd3 = d3
					best3 = Vector2i(b.x, b.y)
			return best3
		"shard":
			var best4 := Vector2i(-1, -1)
			var bd4 := INF
			for sid in st().shards:
				if st().got.any(func(x): return int(x) == int(sid)):
					continue
				var D: Dictionary = wd.dungeons[int(sid)]
				var d4 := hero.distance_to(Vector2(D.x, D.y))
				if d4 < bd4:
					bd4 = d4
					best4 = Vector2i(D.x, D.y)
			return best4
		"legion":
			if pol != null:
				for a in pol.P.armies:
					if int(a.id) == int(st().legion):
						var pc := pol.moving_pos(int(a.node), a.path, float(a.prog))
						return Vector2i(pc)
		"citadel":
			for d in wd.dungeons:
				if d.get("final", false):
					return Vector2i(d.x, d.y)
	return Vector2i(-1, -1)


## Підказка Люмі: куди йти, щоб просунутися.
static func hint(g: Dictionary, p: Dictionary) -> String:
	match str(g.type):
		"town":
			return "Іди дорогами — вони ведуть до міст. Біля поселення тисни E, щоб увійти."
		"kills":
			return "Монстри живуть у підземеллях і бродять зграями мапою. Підземелля — значки на мапі, E — увійти."
		"guild":
			return "Гільдія є в містах і столицях. Бери завдання на дошці, виконуй і повертайся здати."
		"dungeon":
			return "Обери підземелля свого рівня (рівень видно при наведенні). Бос — на останньому поверсі."
		"shard":
			return "Підземелля з Осколками позначені 🔱. Деякі — далеко, бери карету чи коня. Рівень там високий — прокачайся!"
		"legion":
			return "Чорний Легіон — червона рогата армія на мапі. Підійди ближче й тисни E — битимешся з генералом."
		"citadel":
			return "Цитадель — на Демонічному континенті. Плисти можна з гавані портового міста або власним кораблем."
	return ""


# ---------------------------------------------------------------- прохання містян

static func board(wd: WorldData, b: Dictionary, p: Dictionary) -> Array:
	var s := st()
	var day := Game.day_of(float(Game.state.get("minutes", 0.0)))
	var key := "%d:%d" % [int(b.id), day / 7]
	var taken: Array = s.boards.get(key, [])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(wd.world_seed) * 7919 + int(b.id) * 104729 + (day / 7) * 31
	var out: Array = []
	for i in 3:
		var kind: String = SIDE_KINDS[rng.randi() % SIDE_KINDS.size()]
		var who: Array = ASKERS[rng.randi() % ASKERS.size()]
		var q := {"uid": "%s:%d" % [key, i], "kind": kind, "who": who[0], "icon": who[1], "from": int(b.id), "have": 0,
			"gold": 60 + int(p.lvl) * 22 + rng.randi() % 40, "xp": 40 + int(p.lvl) * 18}
		match kind:
			"hunt":
				var pool: Array = DungeonGen.POOLS.get(_dtype_near(wd, b), DungeonGen.POOLS.goblin)
				var mk: String = pool[rng.randi() % pool.size()]
				q.target = mk
				q.need = 4 + rng.randi() % 5
				q.text = HUNT_TEXT[rng.randi() % HUNT_TEXT.size()] % [str(DungeonGen.MONSTERS[mk].name), int(q.need)]
				q.cell = []
			"letter":
				var cand: Array = wd.baronies.filter(func(o): return int(o.id) != int(b.id) and not Defs.SETTLEMENT[o.type].services.is_empty() and o.land == b.land and Vector2(o.x - b.x, o.y - b.y).length() > 12 and Vector2(o.x - b.x, o.y - b.y).length() < 70)
				if cand.is_empty():
					continue
				var T: Dictionary = cand[rng.randi() % cand.size()]
				q.target = int(T.id)
				q.need = 1
				q.text = LETTER_TEXT[rng.randi() % LETTER_TEXT.size()] % T.name
				q.cell = [int(T.x), int(T.y)]
				q.gold = int(q.gold) + int(Vector2(T.x - b.x, T.y - b.y).length() * 2)
			"clear":
				var dg: Array = wd.dungeons.filter(func(d): return not d.get("final", false) and str(d.type) != "hellgate" and int(d.level) <= int(p.lvl) + 3 and Vector2(d.x - b.x, d.y - b.y).length() < 50 and int(wd.comp[int(d.cell)]) == int(b.land))
				if dg.is_empty():
					continue
				var D: Dictionary = dg[rng.randi() % dg.size()]
				q.target = int(D.id)
				q.need = 1
				q.text = CLEAR_TEXT[rng.randi() % CLEAR_TEXT.size()] % D.name
				q.cell = [int(D.x), int(D.y)]
				q.gold = int(q.gold) * 2
				q.xp = int(q.xp) * 2
		q.taken = taken.has(q.uid) or s.side.any(func(x): return str(x.uid) == str(q.uid))
		out.append(q)
	return out


static func _dtype_near(wd: WorldData, b: Dictionary) -> String:
	var best := "goblin"
	var bd := INF
	for d in wd.dungeons:
		if str(d.type) == "hellgate":
			continue
		var dd := Vector2(d.x - b.x, d.y - b.y).length()
		if dd < bd:
			bd = dd
			best = str(d.type)
	return best


static func take_side(q: Dictionary) -> String:
	var s := st()
	if s.side.size() >= SIDE_MAX:
		return "Більше %d прохань одночасно не втримаєш — і так голова пухне." % SIDE_MAX
	var key: String = str(q.uid).rsplit(":", true, 1)[0]
	if not s.boards.has(key):
		s.boards[key] = []
	s.boards[key].append(q.uid)
	var c := q.duplicate(true)
	c.erase("taken")
	s.side.append(c)
	return ""


static func drop_side(i: int) -> void:
	st().side.remove_at(i)


static func side_line(q: Dictionary) -> String:
	match str(q.kind):
		"hunt":
			return "%s: %s — %d/%d" % [q.who, DungeonGen.MONSTERS[str(q.target)].name, int(q.have), int(q.need)]
		"letter":
			return "%s: лист до міста" % q.who
		"clear":
			return "%s: зачистити підземелля" % q.who
	return str(q.who)


static func _side_note(kind: String, data: Dictionary) -> Array:
	var s := st()
	var out: Array = []
	var keep: Array = []
	var p := Player.ensure(Game.state)
	for q in s.side:
		var hit := false
		match str(q.kind):
			"hunt":
				hit = kind == "kill" and str(data.get("kind", "")) == str(q.target)
			"letter":
				hit = kind == "town" and int(data.get("id", -1)) == int(q.target)
			"clear":
				hit = kind == "dungeon" and int(data.get("id", -1)) == int(q.target)
		if hit:
			q.have = int(q.have) + 1
		if int(q.have) >= int(q.need):
			p.gold = int(p.gold) + int(q.gold)
			Player.add_xp(p, int(q.xp))
			s.side_done = int(s.side_done) + 1
			out.append("%s Прохання виконано! %s дякує: +%d 💰 · +%d досвіду" % [q.icon, q.who, int(q.gold), int(q.xp)])
		else:
			keep.append(q)
	s.side = keep
	return out
