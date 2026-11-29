## v0.34 — двір і організації: посади з кандидатами, лицарські ордени, гільдії (авантюристи, злодії, купці)
## і герої, що з'являються в загонах та гільдіях. Усе це є і в героя (Game.state.domain), і в держав ШІ (pol.P.orgs).
## Стан героя: domain.offices {посада: кандидат}, domain.cands {посада: [кандидати]}, domain.cand_day,
## domain.order {name, motto, knights, lvl, day}, domain.guilds {kind: {members, rep, name}}, domain.heroes [..], domain.hnext.
class_name Orgs
extends RefCounted

const OFFICES := {
	"steward": {"name": "Сенешаль", "icon": "📒", "title": 0, "desc": "+видобуток і робота всіх будівель"},
	"treasurer": {"name": "Скарбник", "icon": "💰", "title": 1, "desc": "+золото з податків і торгівлі"},
	"marshal": {"name": "Маршал", "icon": "🎖️", "title": 1, "desc": "+набір у гарнізони, сильніші загони"},
	"chaplain": {"name": "Капелан", "icon": "⛪", "title": 1, "desc": "+настрій і народжуваність"},
	"chancellor": {"name": "Канцлер", "icon": "📜", "title": 2, "desc": "+заслуги щотижня"},
	"spymaster": {"name": "Шпигунмайстер", "icon": "🕵️", "title": 2, "desc": "+оборона від набігів, ловить злодіїв у скарбниці"},
}

const TRAITS := {
	"diligent": {"name": "Старанний", "mul": 1.3, "wage": 1.15},
	"honest": {"name": "Чесний", "mul": 1.0, "wage": 1.0},
	"greedy": {"name": "Жадібний", "mul": 1.0, "wage": 0.7, "steal": true},
	"lazy": {"name": "Ледачий", "mul": 0.55, "wage": 0.75},
	"genius": {"name": "Геній", "mul": 1.6, "wage": 1.7},
	"charming": {"name": "Чарівний", "mul": 1.1, "wage": 1.0},
}

const GUILDS := {
	"adv": {"name": "Гільдія авантюристів", "icon": "⚔️", "bld": "guild_adv", "names": ["Сталеві Совенята", "Дракони з Пекарні", "Вільні Клинки", "Срібна Підкова", "Зорі Півночі"]},
	"thief": {"name": "Гільдія злодіїв", "icon": "🗝️", "bld": "guild_thief", "names": ["Нічні Коти", "Тихі Шкарпетки", "Тінь під Мостом", "Пальці Люмі", "Чорна Сорока"]},
	"trade": {"name": "Торгова гільдія", "icon": "⚖️", "bld": "guild_trade", "names": ["Золотий Глечик", "Ліга Солі", "Купці Семи Доріг", "Срібний Ваг", "Пряний Шлях"]},
}
const ORDER_NAMES := ["Орден Рожевого Пиріжка", "Орден Сонячного Списа", "Орден Срібного Лева", "Орден Люмі Світлої", "Орден Залізної Гуски", "Орден Ранкової Зорі", "Орден Вартових Мосту", "Орден Ясного Меча"]
const MOTTOS := ["Честь, сталь і пиріжки!", "Світло не спить.", "Стоїмо, поки стоїть міст.", "За Люмі — і за обід!", "Вперед, а там побачимо.", "Сталь тупиться, віра — ніколи."]

const HERO_CAP := 3


# ---------------------------------------------------------------- стан героя

static func _d() -> Dictionary:
	var d = Game.state.get("domain")
	return d if d is Dictionary else {}


static func ensure() -> Dictionary:
	var d := Domain.st()
	for k in ["offices", "cands", "guilds"]:
		if not (d.get(k) is Dictionary):
			d[k] = {}
	if not (d.get("order") is Dictionary):
		d.order = {}
	if not (d.get("heroes") is Array):
		d.heroes = []
	d.hnext = int(d.get("hnext", 1))
	d.cand_day = int(d.get("cand_day", -999))
	return d


## Бонус посади (0 — нема людини): майстерність × риса. 0.03 за очко, до 0.45.
static func office_bonus(key: String) -> float:
	var d := _d()
	var o = d.get("offices", {})
	if not (o is Dictionary) or not o.has(key):
		return 0.0
	var c: Dictionary = o[key]
	return minf(0.45, 0.03 * int(c.get("skill", 0)) * float(TRAITS.get(str(c.get("trait", "honest")), TRAITS.honest).mul))


static func wage(c: Dictionary) -> int:
	return maxi(2, int((3 + int(c.skill) * 2.2) * float(TRAITS.get(str(c.trait), TRAITS.honest).wage)))


static func open_offices() -> Array:
	var t := int(Domain.st().title)
	return OFFICES.keys().filter(func(k): return int(OFFICES[k].title) <= t)


static func _make_cand(rng: RandomNumberGenerator, key: String) -> Dictionary:
	var female := rng.randf() < 0.45
	var pool: Array = Politics.PERSON_F if female else Politics.PERSON_M
	var nm: String = pool[rng.randi() % pool.size()]
	var tk: Array = TRAITS.keys()
	var tr: String = tk[rng.randi() % tk.size()]
	var place: String = Domain.TOWN_NAMES[rng.randi() % Domain.TOWN_NAMES.size()]
	var skill := clampi(int(round(rng.randfn(5.0, 2.2))), 1, 10)
	if tr == "genius":
		skill = maxi(skill, 7)
	return {"name": "%s %s з %sого" % ["пані" if female else "пан", nm, place.trim_suffix("ий")], "female": female, "skill": skill, "trait": tr, "age": rng.randi_range(22, 64), "post": key, "unpaid": 0}


## Кандидати на посади оновлюються раз на 14 днів (або коли список порожній).
static func candidates(key: String) -> Array:
	var d := ensure()
	var today := int(Game.state.get("day_ticked", 0))
	if today - int(d.cand_day) >= 14 or not d.cands.has(key):
		d.cand_day = today
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d:%d" % [today, int(Game.state.get("seed", 1))])
		for k in OFFICES:
			var arr: Array = []
			for i in 3:
				arr.append(_make_cand(rng, k))
			d.cands[k] = arr
	return d.cands.get(key, [])


static func hire(key: String, idx: int) -> String:
	var d := ensure()
	if not open_offices().has(key):
		return "Посада «%s» відкривається з вищим титулом." % OFFICES[key].name
	var arr := candidates(key)
	if idx < 0 or idx >= arr.size():
		return "Кандидата вже немає."
	var c: Dictionary = arr[idx]
	var p := Player.ensure(Game.state)
	var fee := wage(c) * 5
	if int(p.gold) < fee:
		return "Підйомні — %d 💰 (п'ять днів платні наперед)." % fee
	p.gold = int(p.gold) - fee
	if d.offices.has(key):
		fire(key)
	c.since = int(Game.state.get("day_ticked", 0))
	d.offices[key] = c
	arr.remove_at(idx)
	return ""


static func fire(key: String) -> void:
	var d := ensure()
	d.offices.erase(key)


static func wages_total() -> int:
	var n := 0
	for k in ensure().offices:
		n += wage(ensure().offices[k])
	return n


# ---------------------------------------------------------------- орден

static func found_order() -> String:
	var d := ensure()
	if not d.order.is_empty():
		return "Орден уже є: %s." % d.order.name
	if int(d.title) < 1:
		return "Лицарський орден засновує барон і вище."
	var p := Player.ensure(Game.state)
	if int(p.gold) < 2000:
		return "Хартія, прапор і перші обладунки — 2000 💰."
	p.gold = int(p.gold) - 2000
	var i := absi(hash(str(Game.state.get("hero_name", "")))) % ORDER_NAMES.size()
	d.order = {"name": ORDER_NAMES[i], "motto": MOTTOS[i % MOTTOS.size()], "knights": 5, "day": int(Game.state.get("day_ticked", 0)), "wins": 0}
	Domain.add_merit(10)
	return ""


static func order_cap() -> int:
	var d := _d()
	if d.is_empty() or not (d.get("order") is Dictionary) or d.order.is_empty():
		return 0
	var halls := 0
	for t in d.get("towns", []):
		halls += Domain.lvl(t, "order_hall")
	return 10 + 15 * halls + 5 * int(d.get("title", 0))


static func order_knights() -> int:
	var d := _d()
	if d.is_empty() or not (d.get("order") is Dictionary) or d.order.is_empty():
		return 0
	return int(d.order.get("knights", 0))


## Покликати лицарів ордену в дружину героя (безкоштовно, вони служать за честь — і за обід).
static func call_knights() -> String:
	var d := ensure()
	if d.order.is_empty():
		return "Ордену ще немає."
	var p := Player.ensure(Game.state)
	var room := Army.cap(p) - Army.count()
	var n := mini(room, int(d.order.knights))
	if n <= 0:
		return "Дружина повна або лицарів у командорстві немає."
	d.order.knights = int(d.order.knights) - n
	Army.st().troops["knights"] = int(Army.st().troops.get("knights", 0)) + n
	return "🗡️ %d лицарів «%s» стали під твій прапор. «%s»" % [n, d.order.name, d.order.motto]


# ---------------------------------------------------------------- гільдії

## Рівень гільдії — сума рівнів її будівель у всіх поселеннях (0 — гільдії нема).
static func guild_lvl(kind: String) -> int:
	var d := _d()
	if d.is_empty():
		return 0
	var n := 0
	for t in d.get("towns", []):
		n += Domain.lvl(t, str(GUILDS[kind].bld))
	return n


static func guild(kind: String) -> Dictionary:
	var d := ensure()
	if guild_lvl(kind) <= 0:
		return {}
	if not d.guilds.has(kind):
		var G: Dictionary = GUILDS[kind]
		d.guilds[kind] = {"name": "%s «%s»" % [G.name, G.names[absi(hash(str(Game.state.get("hero_name", "")) + kind)) % G.names.size()]], "members": 3, "rep": 0, "gold": 0}
	return d.guilds[kind]


static func trade_bonus() -> float:
	return minf(0.3, 0.04 * guild_lvl("trade"))


static func defense_bonus(t: Dictionary) -> int:
	var n := int(office_bonus("spymaster") * 30)
	var d := _d()
	if not d.is_empty() and d.get("guilds", {}) is Dictionary and d.guilds.has("adv"):
		n += int(d.guilds.adv.get("members", 0)) / 4
	return n


# ---------------------------------------------------------------- герої

static func _new_hero(org: String, rng_seed: int) -> Dictionary:
	var d := ensure()
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var female := rng.randf() < 0.45
	var pool: Array = Heroes.NAMES.human[1 if female else 0]
	var ep: Array = Heroes.EPITHETS[rng.randi() % Heroes.EPITHETS.size()]
	var ck: Array = Defs.HERO_CLASSES.keys()
	var h := {"id": int(d.hnext), "name": "%s %s" % [pool[rng.randi() % pool.size()], ep[1 if female else 0]], "female": female,
		"cls": ck[rng.randi() % ck.size()], "lvl": rng.randi_range(6, 14), "fame": rng.randi_range(5, 25), "org": org, "band": -1, "away": -1, "deeds": 0}
	d.hnext = int(d.hnext) + 1
	d.heroes.append(h)
	return h


static func hero_of(id: int) -> Dictionary:
	for h in ensure().heroes:
		if int(h.id) == id:
			return h
	return {}


static func org_name(org: String) -> String:
	var d := ensure()
	match org:
		"order":
			return str(d.order.get("name", "Орден"))
		"band":
			return "загону"
	return str(d.guilds.get(org, {}).get("name", GUILDS.get(org, {}).get("name", org)))


## Найкращий вільний герой стає капітаном нового загону.
static func attach_captain(b: Dictionary) -> void:
	var best: Dictionary = {}
	for h in ensure().heroes:
		if int(h.band) < 0 and int(h.away) < 0 and (best.is_empty() or int(h.lvl) > int(best.lvl)):
			best = h
	if not best.is_empty():
		best.band = int(b.id)
		b.captain = int(best.id)


static func release_captain(b: Dictionary) -> void:
	var h := hero_of(int(b.get("captain", -1)))
	if not h.is_empty():
		h.band = -1
	b.erase("captain")


static func captain_bonus(b: Dictionary) -> float:
	var h := hero_of(int(b.get("captain", -1)))
	return 0.0 if h.is_empty() else minf(0.4, 0.015 * int(h.lvl))


## Відправити героя на подвиг: за кілька днів повернеться із золотом і славою (або не повернеться — ризик малий).
static func send_quest(id: int) -> String:
	var h := hero_of(id)
	if h.is_empty():
		return "Героя немає."
	if int(h.band) >= 0:
		return "%s веде загін." % h.name
	if int(h.away) >= 0:
		return "%s ще в поході." % h.name
	h.away = int(Game.state.get("day_ticked", 0)) + randi_range(3, 6)
	return ""


# ---------------------------------------------------------------- щоденний хід героя

static func domain_day(pol: Politics) -> Array:
	var news: Array = []
	var d := ensure()
	if d.towns.is_empty():
		return news
	var day := int(pol.P.day)
	var p := Player.ensure(Game.state)
	# платня урядовцям: скарбниця → казни поселень → гаманець героя
	for k in d.offices.keys():
		var c: Dictionary = d.offices[k]
		var w := wage(c)
		if int(d.treasury) >= w:
			d.treasury = int(d.treasury) - w
		else:
			var paid := false
			for t in d.towns:
				if int(t.gold) >= w:
					t.gold = int(t.gold) - w
					paid = true
					break
			if not paid and int(p.gold) >= w:
				p.gold = int(p.gold) - w
				paid = true
			if paid:
				c.unpaid = 0
			else:
				c.unpaid = int(c.get("unpaid", 0)) + 1
				if int(c.unpaid) >= 7:
					d.offices.erase(k)
					news.append("📜 %s %s пішов(ла) з посади: «Сім днів без платні — це вже не служба, а волонтерство»." % [OFFICES[k].name, c.name])
					continue
		if bool(TRAITS.get(str(c.trait), {}).get("steal", false)) and randf() < 0.03 * (1.0 - office_bonus("spymaster") * 2.0):
			var g := int(int(d.treasury) * 0.06)
			if g > 20:
				d.treasury = int(d.treasury) - g
				news.append("🕵️ Чутки: %s %s купив(ла) новий маєток. Зі скарбниці зникло %d 💰…" % [OFFICES[k].name, c.name, g])
	if d.offices.has("chancellor") and day % 7 == 0:
		Domain.add_merit(1 + int(office_bonus("chancellor") * 10))
	# орден: лицарі прибувають, утримання зі скарбниці
	if not d.order.is_empty():
		var cap := order_cap()
		if int(d.order.knights) < cap and randf() < 0.35:
			d.order.knights = int(d.order.knights) + 1
		var up := int(d.order.knights) / 4
		if int(d.treasury) >= up:
			d.treasury = int(d.treasury) - up
		elif int(p.gold) >= up:
			p.gold = int(p.gold) - up
		elif randf() < 0.2:
			d.order.knights = maxi(0, int(d.order.knights) - 1)
	# гільдії: члени, дохід, подвиги
	for kind in GUILDS:
		var L := guild_lvl(kind)
		if L <= 0:
			continue
		var G := guild(kind)
		var mcap := 6 + 10 * L
		if int(G.members) < mcap and randf() < 0.3:
			G.members = int(G.members) + 1
		var inc := 0
		match kind:
			"adv":
				inc = int(int(G.members) * 0.6)
				G.rep = int(G.rep) + (1 if randf() < 0.2 else 0)
				if randf() < 0.04:
					news.append("⚔️ %s зачистила лігво біля твоїх земель. Жителі пригощають героїв пиріжками." % G.name)
					for t in d.towns:
						t.happy = mini(100, int(t.happy) + 2)
			"thief":
				inc = int(int(G.members) * 0.9 * (1.0 + Paths.bonus("thief")))
				if randf() < 0.02 * (1.0 - office_bonus("spymaster") * 2.0):
					var t2: Dictionary = d.towns[randi() % d.towns.size()]
					t2.happy = maxi(0, int(t2.happy) - 8)
					news.append("🗝️ У «%s» скандал: %s «позичила» дзвін із каплиці. Жителі обурені." % [t2.name, G.name])
			"trade":
				inc = int(int(G.members) * 0.5)
		G.gold = int(G.get("gold", 0)) + inc
		d.treasury = mini(200000, int(d.treasury) + inc)
	# герої: з'являються в ордені й гільдії авантюристів, ростуть, повертаються з подвигів
	var hcap := HERO_CAP + 2 * int(d.title)
	if d.heroes.size() < hcap:
		var src: Array = []
		if not d.order.is_empty():
			src.append(["order", 0.012 + 0.004 * order_cap() / 15.0])
		if guild_lvl("adv") > 0:
			src.append(["adv", 0.01 * guild_lvl("adv")])
		for b in d.bands:
			if int(b.get("wins", 0)) >= 2 and not b.has("captain"):
				src.append(["band", 0.02])
		for s in src:
			if randf() < float(s[1]) * (1.0 + Paths.bonus("hero_chance")):
				var h := _new_hero(str(s[0]), hash("%d:%s:%d" % [day, s[0], d.heroes.size()]))
				news.append("🌟 У лавах «%s» прославився(лась) новий герой — %s (%s, рів. %d)!" % [org_name(str(s[0])), h.name, Defs.HERO_CLASSES.get(h.cls, h.cls), int(h.lvl)])
				break
	for h in d.heroes.duplicate():
		if int(h.away) >= 0 and day >= int(h.away):
			h.away = -1
			if randf() < 0.06:
				d.heroes.erase(h)
				news.append("💀 %s не повернувся(лась) з походу. Барди вже пишуть баладу." % h.name)
				continue
			var g := 40 + int(h.lvl) * 12
			d.treasury = int(d.treasury) + g
			h.fame = int(h.fame) + randi_range(3, 8)
			h.deeds = int(h.deeds) + 1
			h.lvl = mini(60, int(h.lvl) + (1 if randf() < 0.5 else 0))
			Domain.add_merit(2)
			news.append("🏆 %s повернувся(лась) з подвигу: +%d 💰 у скарбницю, +слава." % [h.name, g])
		elif randf() < 0.01:
			h.lvl = mini(60, int(h.lvl) + 1)
	# капітани загонів, що загинули разом із загоном
	var alive_bands: Array = d.bands.map(func(b): return int(b.id))
	for h in d.heroes:
		if int(h.band) >= 0 and not alive_bands.has(int(h.band)):
			h.band = -1
	return news


# ---------------------------------------------------------------- держави ШІ

## Двір, гільдії й ордени кожної держави (лениво створюються). P.orgs[str(id)] = {offices, guilds, order}.
static func realm(pol: Politics, id: int) -> Dictionary:
	if not (pol.P.get("orgs") is Dictionary):
		pol.P.orgs = {}
	var key := str(id)
	if pol.P.orgs.has(key):
		return pol.P.orgs[key]
	var rng := Rng.new(absi(hash("orgs:%d:%d" % [pol.wd.world_seed, id])) & Rng.M32)
	var R: Dictionary = pol.wd.realms[id]
	var o := {"offices": {}, "guilds": [], "order": {}}
	for k in OFFICES:
		var f := rng.chance(0.4)
		o.offices[k] = {"name": "%s %s" % ["леді" if f else "лорд", rng.pick(Politics.PERSON_F if f else Politics.PERSON_M)], "skill": rng.rangei(2, 9), "female": f}
	var cities := pol.wd.baronies.filter(func(b): return int(b.owner) == id and b.type in ["capital", "city", "town", "port"])
	if cities.is_empty():
		cities = pol.wd.baronies.filter(func(b): return int(b.owner) == id)
	for kind in GUILDS:
		if cities.is_empty() or (bool(R.get("is_demon", false)) and kind != "thief"):
			continue
		var G: Dictionary = GUILDS[kind]
		var city: Dictionary = rng.pick(cities)
		o.guilds.append({"kind": kind, "name": "%s «%s»" % [G.name, rng.pick(G.names)], "city": int(city.id), "str": rng.rangei(10, 40)})
	if not bool(R.get("is_demon", false)):
		var f2 := rng.chance(0.35)
		o.order = {"name": rng.pick(ORDER_NAMES), "master": "%s %s" % ["магістр" if not f2 else "магістриня", rng.pick(Politics.PERSON_F if f2 else Politics.PERSON_M)], "knights": rng.rangei(40, 160)}
	pol.P.orgs[key] = o
	return o


## Раз на 10 днів кожна держава оновлює двір: призначає людей, гільдії багатіють чи крадуть, ордени ростуть,
## а з гільдій авантюристів і орденів виходять нові мандрівні герої.
static func ai_day(pol: Politics) -> Array:
	var news: Array = []
	var day := int(pol.P.day)
	var rng := Rng.new(absi(hash("orgday:%d:%d" % [pol.wd.world_seed, day])) & Rng.M32)
	for s in pol.P.realms:
		var id := int(s.id)
		if bool(s.get("dead", false)) or (day + id) % 10 != 0:
			continue
		var o := realm(pol, id)
		# посади: старі йдуть, нові приходять
		for k in o.offices:
			if rng.chance(0.03):
				var f := rng.chance(0.4)
				var nm := "%s %s" % ["леді" if f else "лорд", rng.pick(Politics.PERSON_F if f else Politics.PERSON_M)]
				o.offices[k] = {"name": nm, "skill": rng.rangei(1, 10), "female": f}
		var off: Dictionary = o.offices
		s.gold = float(s.gold) + 2.0 * int(off.get("treasurer", {}).get("skill", 0)) + int(off.get("steward", {}).get("skill", 0))
		if s.has("max_manpower"):
			s.manpower = minf(float(s.max_manpower), float(s.manpower) + 6.0 * int(off.get("marshal", {}).get("skill", 0)))
		s.stability = clampf(float(s.get("stability", 50)) + 0.25 * (int(off.get("chaplain", {}).get("skill", 0)) - 5), 0, 100)
		# гільдії
		for G in o.guilds:
			var drift := rng.rangei(-2, 3)
			match str(G.kind):
				"thief":
					if float(s.get("stability", 50)) < 45:
						drift += 3
					drift -= int(off.get("spymaster", {}).get("skill", 0)) / 4
					var take := minf(float(s.gold) * 0.03, float(G.str) * 1.5)
					if take > 20 and rng.chance(0.25):
						s.gold = float(s.gold) - take
						if rng.chance(0.3):
							pol.log_event(day, "🗝️ %s обчистила скарбницю %s на %s 💰." % [G.name, pol.wd.realms[id].full_name, Politics.fmt(int(take))], "info", [id])
				"trade":
					s.gold = float(s.gold) + float(G.str) * 0.8
					if float(s.gold) > 3000:
						drift += 1
				"adv":
					if rng.chance(float(G.str) / 900.0) and pol.P.heroes.filter(func(x): return x.alive).size() < 40:
						var h: Dictionary = Heroes.make_hero(pol, rng, {"realm": id})
						h.org = G.name
						pol.P.heroes.append(h)
						pol.log_event(day, "🌟 %s з міста %s прославила нового героя: %s!" % [G.name, pol.wd.baronies[int(G.city)].name, h.name], "info", [id])
			G.str = clampi(int(G.str) + drift, 3, 100)
		# орден
		if not o.order.is_empty():
			var oo: Dictionary = o.order
			if float(s.gold) > 800:
				oo.knights = mini(400, int(oo.knights) + rng.rangei(0, 4))
			if s.has("max_manpower"):
				s.manpower = minf(float(s.max_manpower), float(s.manpower) + int(oo.knights) * 0.3)
			if rng.chance(0.02) and pol.P.heroes.filter(func(x): return x.alive).size() < 40:
				var h2: Dictionary = Heroes.make_hero(pol, rng, {"realm": id, "cls": "paladin"})
				h2.org = oo.name
				pol.P.heroes.append(h2)
				pol.log_event(day, "🗡️ %s посвятив нового лицаря-героя: %s." % [oo.name, h2.name], "info", [id])
	return news
