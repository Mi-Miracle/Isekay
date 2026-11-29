## v0.36 — жива економіка Дивосвіту. 12 товарів, ринок у кожному поселенні: виробництво від місцевості й типу міста,
## споживання від розвитку, запаси, ціни з попиту й пропозиції. Війни, облоги й зима зсувають ціни, сусідні міста
## торгують між собою (запаси вирівнюються), іноді трапляються неврожаї й буми. Герой торгує сам (вантаж) і тримає
## власні каравани, що самі шукають вигідні маршрути. Стан — Game.state.econ = {m: {id: {g: запас}}, cargo, cvs[], next, log[]}.
class_name Economy
extends RefCounted

const GOODS := {
	"grain": {"name": "Зерно", "icon": "🌾", "base": 6},
	"fish": {"name": "Риба", "icon": "🐟", "base": 8},
	"wood": {"name": "Деревина", "icon": "🪵", "base": 7},
	"iron": {"name": "Залізо", "icon": "⛓️", "base": 18},
	"salt": {"name": "Сіль", "icon": "🧂", "base": 14},
	"cloth": {"name": "Тканини", "icon": "🧵", "base": 22},
	"beer": {"name": "Пиво", "icon": "🍺", "base": 12},
	"wine": {"name": "Вино", "icon": "🍷", "base": 26},
	"spice": {"name": "Прянощі", "icon": "🌶️", "base": 40},
	"weapons": {"name": "Зброя", "icon": "⚔️", "base": 45},
	"potions": {"name": "Зілля", "icon": "⚗️", "base": 34},
	"furs": {"name": "Хутро", "icon": "🦊", "base": 30},
}

const CARAVAN_COST := 2000
const GUARD_COST := [600, 1300, 2500]
const CV_NAMES := ["Золотий Верблюд", "Сонний Віслюк", "Пряний Вітер", "Сім Мішків", "Лисяча Стежка", "Удача Люмі", "Повільний, але Чесний", "Срібна Підкова", "Шовкова Нитка", "Капібара-Експрес"]
const CV_LEADERS := ["Ахмед Солоний", "Марта Хитра", "Борис Ваги", "Ліна Шовкова", "Дід Панас", "Юко Рахівниця", "Тарас Тридцять Мішків", "Зейнаб Прянощі"]

static var _prof := {}   # кеш виробництва й споживання: id → {p: {g}, c: {g}}
static var _wd: WorldData = null


static func st() -> Dictionary:
	if not (Game.state.get("econ") is Dictionary):
		Game.state.econ = {}
	var s: Dictionary = Game.state.econ
	for k in ["m", "cargo"]:
		if not (s.get(k) is Dictionary):
			s[k] = {}
	for k in ["cvs", "log"]:
		if not (s.get(k) is Array):
			s[k] = []
	s.next = int(s.get("next", 1))
	return s


static func is_market(b: Dictionary) -> bool:
	return b.type != "hellfort" and not b.is_empty()


static func markets(wd: WorldData) -> Array:
	return wd.baronies.filter(func(b): return is_market(b) and not bool(wd.realms[int(b.owner)].get("is_demon", false)))


## Виробництво й споживання поселення — від місцевості довкола (радіус 3), типу й розвитку.
static func profile(wd: WorldData, b: Dictionary) -> Dictionary:
	if _wd != wd:
		_wd = wd
		_prof = {}
	var id := int(b.id)
	if _prof.has(id):
		return _prof[id]
	var n := {"plains": 0, "forest": 0, "hills": 0, "water": 0, "desert": 0, "cold": 0, "jungle": 0}
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var c := Vector2i(int(b.x) + dx, int(b.y) + dy)
			if not wd.in_bounds(c):
				continue
			match wd.terrain_at(c):
				Defs.T.PLAINS:
					n.plains += 1
				Defs.T.FOREST:
					n.forest += 1
				Defs.T.HILLS, Defs.T.MOUNTAIN, Defs.T.PEAK:
					n.hills += 1
				Defs.T.SEA, Defs.T.DEEP, Defs.T.BEACH:
					n.water += 1
				Defs.T.DESERT, Defs.T.ASH:
					n.desert += 1
				Defs.T.TUNDRA:
					n.cold += 1
				Defs.T.JUNGLE, Defs.T.SWAMP:
					n.jungle += 1
	var dev := float(b.get("dev", 1))
	var big: bool = b.type in ["city", "capital", "port"]
	var south := float(b.y) / Defs.H
	var p := {
		"grain": n.plains * 0.9, "fish": n.water * 0.35 + (4.0 if bool(b.get("is_port", false)) else 0.0), "wood": n.forest * 0.6,
		"iron": n.hills * 0.35 + (6.0 if b.type == "mine" else 0.0), "salt": (n.water + n.desert) * 0.15,
		"cloth": (3.0 if big else 0.6) + n.plains * 0.1, "beer": n.plains * 0.2 + (2.0 if b.type in ["village", "town"] else 0.0),
		"wine": n.plains * 0.25 * south * 1.6, "spice": (n.jungle + n.desert) * 0.3, "weapons": (3.0 if b.type in ["fortress", "capital"] else 0.3) + n.hills * 0.05,
		"potions": (2.0 if big else 0.2) + n.forest * 0.08 + n.jungle * 0.1, "furs": (n.forest * 0.15 + n.cold * 0.5) * (1.6 - south),
	}
	var c := {
		"grain": 1.6 * dev, "fish": 0.5 * dev, "wood": 0.8 * dev, "iron": 0.35 * dev, "salt": 0.35 * dev, "cloth": 0.4 * dev * (1.5 if big else 1.0),
		"beer": 0.5 * dev, "wine": 0.25 * dev * (1.6 if big else 0.6), "spice": 0.15 * dev * (2.0 if big else 0.4), "weapons": 0.15 * dev,
		"potions": 0.15 * dev, "furs": 0.15 * dev * (1.6 - south),
	}
	_prof[id] = {"p": p, "c": c}
	return _prof[id]


static func market(wd: WorldData, b: Dictionary) -> Dictionary:
	var s := st()
	var k := str(int(b.id))
	if not s.m.has(k):
		var pr := profile(wd, b)
		var m := {}
		for g in GOODS:
			m[g] = int(_target(pr, g) * (0.7 + 0.6 * TownArt.h1(float(b.id), GOODS.keys().find(g))))
		s.m[k] = m
	return s.m[k]


static func _target(pr: Dictionary, g: String) -> float:
	return float(pr.c[g]) * 15.0 + 10.0


## Ціна товару в поселенні: база × (норма / запас)^0.6, від 0.35 до 3.5 бази.
static func price(wd: WorldData, b: Dictionary, g: String) -> int:
	var pr := profile(wd, b)
	var stock := maxf(1.0, float(market(wd, b)[g]))
	var r := clampf(pow(_target(pr, g) / stock, 0.6), 0.35, 3.5)
	return maxi(1, int(round(float(GOODS[g].base) * r)))


static func buy_price(wd: WorldData, b: Dictionary, g: String) -> int:
	return int(ceil(price(wd, b, g) * 1.08))


static func sell_price(wd: WorldData, b: Dictionary, g: String) -> int:
	return maxi(1, int(price(wd, b, g) * 0.92))


# ---------------------------------------------------------------- щоденна симуляція

static func daily(pol: Politics) -> Array:
	var wd := pol.wd
	var out: Array = []
	var day := int(pol.P.day)
	var winter := Game.season_of_day(day) == 3
	var ms := markets(wd)
	for b in ms:
		var pr := profile(wd, b)
		var m := market(wd, b)
		var owner := int(b.owner)
		var war := not pol.wars_of(owner).is_empty()
		var occ := int(b.occ) >= 0
		for g in GOODS:
			var prod := float(pr.p[g]) * (0.4 if occ else 1.0) * (0.85 if war else 1.0)
			if winter and g in ["grain", "beer", "wine"]:
				prod *= 0.5
			var cons := float(pr.c[g])
			if war and g == "weapons":
				cons *= 3.0
			if war and g == "grain":
				cons *= 1.3
			if winter and g == "furs":
				cons *= 2.0
			var v := float(m[g]) + prod - cons + randf_range(-0.5, 0.5)
			m[g] = clampi(int(round(v)), 0, int(_target(pr, g) * 4.0 + 40))
	# торгівля між сусідами: запаси вирівнюються потроху (мандрівні купці)
	for b in ms:
		var m := market(wd, b)
		for a in b.adj:
			var nb: Dictionary = wd.baronies[int(a)]
			if not is_market(nb) or int(a) < int(b.id):
				continue
			var m2 := market(wd, nb)
			for g in GOODS:
				var diff := int(m[g]) - int(m2[g])
				var flow := int(diff * 0.04)
				m[g] = int(m[g]) - flow
				m2[g] = int(m2[g]) + flow
	# події ринку
	if randf() < 0.08 and not ms.is_empty():
		var b2: Dictionary = ms[randi() % ms.size()]
		var gk: Array = GOODS.keys()
		var g2: String = gk[randi() % gk.size()]
		var m3 := market(wd, b2)
		if randf() < 0.5:
			m3[g2] = int(m3[g2] / 4)
			out.append(_news("📈 У %s бракує товару «%s» — ціни злетіли!" % [b2.name, GOODS[g2].name]))
		else:
			m3[g2] = int(m3[g2]) * 3 + 30
			out.append(_news("📉 У %s надлишок товару «%s» — продають за безцінь." % [b2.name, GOODS[g2].name]))
	out.append_array(caravans_day(pol))
	return out


static func _news(t: String) -> String:
	var s := st()
	s.log.push_front({"d": int(Game.state.get("day_ticked", 0)), "t": t})
	if s.log.size() > 30:
		s.log.resize(30)
	return t


# ---------------------------------------------------------------- торгівля героя

static func cargo_cap() -> int:
	var n := 30
	if not Travel.mount().is_empty():
		n += 40
	if Travel.has_ship():
		n += 120
	return n


static func cargo_count() -> int:
	var n := 0
	for g in st().cargo:
		n += int(st().cargo[g])
	return n


static func buy(wd: WorldData, b: Dictionary, g: String, qty: int) -> String:
	var p := Player.ensure(Game.state)
	var m := market(wd, b)
	qty = mini(qty, int(m[g]))
	if qty <= 0:
		return "Товару «%s» тут немає." % GOODS[g].name
	if cargo_count() + qty > cargo_cap():
		return "Вантаж повний (%d/%d). Кінь чи корабель повезуть більше." % [cargo_count(), cargo_cap()]
	var total := 0
	for i in qty:
		total += buy_price(wd, b, g)
		m[g] = int(m[g]) - 1
	if int(p.gold) < total:
		m[g] = int(m[g]) + qty
		return "Потрібно %d 💰." % total
	p.gold = int(p.gold) - total
	st().cargo[g] = int(st().cargo.get(g, 0)) + qty
	_cost_basis(g, qty, total)
	return ""


static func sell(wd: WorldData, b: Dictionary, g: String, qty: int) -> int:
	var p := Player.ensure(Game.state)
	qty = mini(qty, int(st().cargo.get(g, 0)))
	if qty <= 0:
		return 0
	var m := market(wd, b)
	var total := 0
	for i in qty:
		total += sell_price(wd, b, g)
		m[g] = int(m[g]) + 1
	p.gold = int(p.gold) + total
	st().cargo[g] = int(st().cargo[g]) - qty
	var basis := int(st().get("basis", {}).get(g, 0))
	var profit := total - basis * qty
	if profit > 0:
		Paths.add_stat("trade_earned", profit)
		Paths.gain("trade", 3 + profit / 20)
	if int(st().cargo[g]) <= 0:
		st().cargo.erase(g)
		st().get("basis", {}).erase(g)
	return total


static func _cost_basis(g: String, qty: int, total: int) -> void:
	var s := st()
	if not (s.get("basis") is Dictionary):
		s.basis = {}
	var have := int(s.cargo.get(g, 0)) - qty
	var old := int(s.basis.get(g, 0))
	s.basis[g] = int((old * have + total) / maxf(1, have + qty))


# ---------------------------------------------------------------- каравани героя

static func buy_caravan(wd: WorldData, home: Dictionary) -> String:
	var p := Player.ensure(Game.state)
	var s := st()
	var cap := 1 + Paths.level("trade") / 2 + int(Paths.bonus("pact_slots"))
	if s.cvs.size() >= cap:
		return "Більше караванів не потягнеш (%d). Розвивай шлях «Торговий дім»." % cap
	if int(p.gold) < CARAVAN_COST:
		return "Караван (верблюди, вози, 1000 💰 обігових) — %d 💰." % CARAVAN_COST
	p.gold = int(p.gold) - CARAVAN_COST
	var i := int(s.next)
	s.next = i + 1
	s.cvs.append({"id": i, "name": CV_NAMES[i % CV_NAMES.size()], "leader": CV_LEADERS[(i * 3) % CV_LEADERS.size()], "home": int(home.id),
		"at": int(home.id), "to": -1, "from": int(home.id), "cargo": {}, "gold": 1000, "guards": 0, "eta": 0, "dep": 0, "profit": 0, "trips": 0, "last": ""})
	Paths.gain("trade", 50)
	return ""


static func guard_up(cv: Dictionary) -> String:
	var lv := int(cv.guards)
	if lv >= GUARD_COST.size():
		return "Охорона вже найкраща."
	var p := Player.ensure(Game.state)
	if int(p.gold) < GUARD_COST[lv]:
		return "Потрібно %d 💰." % GUARD_COST[lv]
	p.gold = int(p.gold) - GUARD_COST[lv]
	cv.guards = lv + 1
	return ""


static func cv_cap(cv: Dictionary) -> int:
	return 60 + 30 * int(cv.guards)


## Найвигідніший рейс із поточного міста: товар × місто в радіусі 50 клітинок, з урахуванням дороги.
static func best_route(wd: WorldData, cv: Dictionary) -> Dictionary:
	var here: Dictionary = wd.baronies[int(cv.at)]
	var best := {}
	var bv := 40.0
	var near := markets(wd).filter(func(b): return int(b.id) != int(here.id) and Vector2(int(b.x) - int(here.x), int(b.y) - int(here.y)).length() < 50.0 and int(wd.comp[int(b.y) * Defs.W + int(b.x)]) == int(wd.comp[int(here.y) * Defs.W + int(here.x)]))
	for b in near:
		var dist := Vector2(int(b.x) - int(here.x), int(b.y) - int(here.y)).length()
		for g in GOODS:
			var bp := buy_price(wd, here, g)
			var sp := sell_price(wd, b, g)
			var qty := mini(cv_cap(cv), mini(int(market(wd, here)[g]) / 2, int(int(cv.gold) / maxi(1, bp))))
			if qty < 5:
				continue
			var gain := float(sp - bp) * qty * 0.8 - dist * 2.0
			if gain > bv:
				bv = gain
				best = {"to": int(b.id), "g": g, "qty": qty, "gain": int(gain), "dist": dist}
	return best


static func cv_pos(wd: WorldData, cv: Dictionary, day_f: float) -> Vector2:
	var a: Dictionary = wd.baronies[int(cv.from)]
	var pa := Vector2(int(a.x), int(a.y)) + Vector2(0.5, 0.5)
	if int(cv.to) < 0:
		return pa + Vector2(0.6, 0.6)
	var b: Dictionary = wd.baronies[int(cv.to)]
	var pb := Vector2(int(b.x), int(b.y)) + Vector2(0.5, 0.5)
	var t := clampf((day_f - float(cv.dep)) / maxf(0.5, float(cv.eta) - float(cv.dep)), 0.0, 1.0)
	return pa.lerp(pb, t)


static func caravans_day(pol: Politics) -> Array:
	var wd := pol.wd
	var out: Array = []
	var day := int(pol.P.day)
	var p := Player.ensure(Game.state)
	for cv in st().cvs.duplicate():
		if int(cv.to) >= 0:
			# у дорозі: ризик розбійників (війна й демони — небезпечніше), охорона береже
			var a: Dictionary = wd.baronies[int(cv.from)]
			var b: Dictionary = wd.baronies[int(cv.to)]
			var risk := 0.012
			if Domain.side() >= 0 and (pol.at_war(int(b.owner), Domain.side()) or pol.at_war(int(a.owner), Domain.side())):
				risk += 0.04
			if int(b.occ) >= 0 or int(a.occ) >= 0:
				risk += 0.03
			risk *= 1.0 - 0.25 * int(cv.guards)
			if randf() < risk:
				cv.cargo = {}
				cv.to = -1
				cv.at = int(cv.from)
				cv.last = "пограбовано"
				if randf() < 0.25 * (1.0 - 0.3 * int(cv.guards)):
					st().cvs.erase(cv)
					out.append(_news("🏴 Караван «%s» знищили розбійники між %s і %s. Наймай охорону!" % [cv.name, a.name, b.name]))
				else:
					out.append(_news("🏴 Караван «%s» пограбували дорогою на %s — товар втрачено, люди цілі." % [cv.name, b.name]))
				continue
			if day >= int(cv.eta):
				var total := 0
				for g in cv.cargo:
					var m := market(wd, b)
					for i in int(cv.cargo[g]):
						total += sell_price(wd, b, g)
						m[g] = int(m[g]) + 1
				var spent := int(cv.get("spent", 0))
				cv.gold = int(cv.gold) + total
				cv.profit = int(cv.profit) + total - spent
				cv.trips = int(cv.trips) + 1
				cv.last = "%s → %s: %+d 💰" % [a.name, b.name, total - spent]
				if total - spent > 0:
					Paths.add_stat("trade_earned", total - spent)
					Paths.gain("trade", 8 + (total - spent) / 40)
				cv.cargo = {}
				cv.at = int(cv.to)
				cv.from = int(cv.to)
				cv.to = -1
				# надлишок понад 1500 обігових — власнику
				if int(cv.gold) > 1500:
					var take := int(cv.gold) - 1500
					cv.gold = 1500
					p.gold = int(p.gold) + take
			continue
		# у місті: обрати новий рейс
		var r := best_route(wd, cv)
		if r.is_empty():
			# нічого вигідного — повернутись додому або чекати
			if int(cv.at) != int(cv.home) and randf() < 0.3:
				r = {"to": int(cv.home), "g": "", "qty": 0, "dist": Vector2(int(wd.baronies[int(cv.home)].x) - int(wd.baronies[int(cv.at)].x), int(wd.baronies[int(cv.home)].y) - int(wd.baronies[int(cv.at)].y)).length()}
			else:
				continue
		var here: Dictionary = wd.baronies[int(cv.at)]
		var spent2 := 0
		if str(r.g) != "":
			var m2 := market(wd, here)
			for i in int(r.qty):
				spent2 += buy_price(wd, here, r.g)
				m2[r.g] = int(m2[r.g]) - 1
			cv.cargo = {r.g: int(r.qty)}
		cv.gold = int(cv.gold) - spent2
		cv.spent = spent2
		cv.from = int(cv.at)
		cv.to = int(r.to)
		cv.dep = day
		cv.eta = day + maxi(1, int(ceil(float(r.dist) / 7.0)))
	return out
