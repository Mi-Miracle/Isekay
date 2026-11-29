## v0.37 — захоплені шахти й підземелля, власна гільдія з контрактами, на острові героя — одне підземелля й шахта (v0.39).
## Підземелля, яке ти (або твоя гільдія) зачистив(ла), можна взяти під контроль: шахти дають руду й самоцвіти,
## інші підземелля — здобич, яку знаходять авантюристи (золото й спорядження, що продається в місті).
## Свою гільдію (будівля «Гільдія авантюристів») можна вести: видавати контракти — зачистка, полювання, охорона
## караванів, розвідка, видобуток; члени гільдії й герої беруть їх самі, а результат приходить через кілька днів.
## Стан — Game.state.holds = {list: [{id, lvl, guards, mined, earned, lost_day}], loot: [предмети], contracts: [..], next, auto_sell}.
class_name Holdings
extends RefCounted

const MINE_TYPES := ["mine", "crystal", "volcano"]
const ISLE_TYPES := ["ruins", "crystal"]
const ISLE_NAMES := ["Руїни Першого Короля", "Кришталева шахта Борща"]

const CONTRACTS := {
	"clear": {"name": "Зачистити підземелля", "icon": "⚔️", "days": 5, "cost": 300, "diff": 1.2, "desc": "Авантюристи зачищають найближче незачищене підземелля — потім його можна захопити"},
	"hunt": {"name": "Полювання на чудовисько", "icon": "🐉", "days": 3, "cost": 200, "diff": 1.0, "desc": "Трофеї, слава, менше зграй на дорогах"},
	"escort": {"name": "Охорона караванів", "icon": "🐪", "days": 6, "cost": 150, "diff": 0.6, "desc": "Твої каравани в безпеці, гільдія отримує мито"},
	"scout": {"name": "Розвідка земель", "icon": "🧭", "days": 4, "cost": 120, "diff": 0.5, "desc": "Відкривають мапу довкола твоїх земель"},
	"delve": {"name": "Похід у захоплене підземелля", "icon": "💎", "days": 4, "cost": 250, "diff": 1.1, "desc": "Більше здобичі з твоїх підземель і шахт"},
}


static func st() -> Dictionary:
	if not (Game.state.get("holds") is Dictionary):
		Game.state.holds = {}
	var s: Dictionary = Game.state.holds
	for k in ["list", "loot", "contracts"]:
		if not (s.get(k) is Array):
			s[k] = []
	s.next = int(s.get("next", 1))
	if not s.has("auto_sell"):
		s.auto_sell = false
	return s


# ---------------------------------------------------------------- острів: підземелля (Глибини на 100 рівнів) і шахта

static func isle_dungeons(wd: WorldData) -> Array:
	return wd.dungeons.filter(func(d): return bool(d.get("isle", false)))


## Розкласти підземелля й шахту по острову (детерміновано). Викликати після Island.apply.
static func place_isle(wd: WorldData) -> void:
	if Island.comp_id < 0 or not isle_dungeons(wd).is_empty():
		return
	var cells: Array = []
	for i in wd.comp.size():
		if int(wd.comp[i]) == Island.comp_id and wd.terrain[i] != Defs.T.BEACH:
			cells.append(i)
	if cells.is_empty():
		return
	var c0 := Vector2(Island.cx, Island.cy)
	# по колу навколо центру: 8 секторів, у кожному — найдальша підходяща клітинка (не ближче 5 до центру й 4 одне до одного)
	var picked: Array = []
	for k in ISLE_TYPES.size():
		var a0 := k * TAU / ISLE_TYPES.size() + 0.7
		var best := -1
		var bd := -1.0
		for i in cells:
			var v := Vector2(i % Defs.W, i / Defs.W) - c0
			if v.length() < 4.5:
				continue
			var ang := absf(wrapf(v.angle() - a0, -PI, PI))
			if ang > PI / 4.0:
				continue
			var ok := true
			for q in picked:
				if Vector2(q % Defs.W, q / Defs.W).distance_to(Vector2(i % Defs.W, i / Defs.W)) < 4.0:
					ok = false
			if ok and v.length() > bd:
				bd = v.length()
				best = i
		if best >= 0:
			picked.append(best)
	for k in picked.size():
		var cell: int = picked[k]
		var t: String = ISLE_TYPES[k % ISLE_TYPES.size()]
		var d := {"id": wd.dungeons.size(), "type": t, "base_name": Defs.DTYPES[t].name, "cell": cell, "x": cell % Defs.W, "y": cell / Defs.W,
			"barony": -1, "tier": 3, "level": 12, "final": false, "landmark": -1, "island": true, "isle": true,
			"name": ISLE_NAMES[k], "floors": 3}
		wd.dungeons.append(d)


# ---------------------------------------------------------------- захоплення

static func is_mine(d: Dictionary) -> bool:
	return str(d.type) in MINE_TYPES


static func held(id: int) -> Dictionary:
	for h in st().list:
		if int(h.id) == id:
			return h
	return {}


static func capture_cost(d: Dictionary) -> int:
	return 0 if bool(d.get("isle", false)) and Island.owned() else 300 * int(d.get("tier", 1))


## Взяти під контроль: треба, щоб підземелля було зачищене (тобою або твоєю гільдією).
static func capture(d: Dictionary) -> String:
	var p := Player.ensure(Game.state)
	if d.final or str(d.type) == "hellgate":
		return "Пекельні брами не захопиш — їх лише зачиняють."
	if not held(int(d.id)).is_empty():
		return "Вже твоє."
	if not p.cleared.has(int(d.id)):
		return "Спершу зачисти підземелля (сам(а) чи контрактом гільдії)."
	var c := capture_cost(d)
	if int(p.gold) < c:
		return "Табір, варта й печатки — %d 💰." % c
	p.gold = int(p.gold) - c
	st().list.append({"id": int(d.id), "lvl": 1, "guards": 2, "mined": 0, "earned": 0, "lost_day": -1})
	Paths.gain("guild", 40)
	Paths.add_prestige(10)
	return ""


static func upgrade(h: Dictionary) -> String:
	if int(h.lvl) >= 5:
		return "Найвищий рівень."
	var c := 600 * int(h.lvl)
	var p := Player.ensure(Game.state)
	if int(p.gold) < c:
		return "Потрібно %d 💰." % c
	p.gold = int(p.gold) - c
	h.lvl = int(h.lvl) + 1
	h.guards = int(h.guards) + 2
	return ""


static func _near_market(wd: WorldData, d: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var bd := 1e9
	for b in Economy.markets(wd):
		var dd := Vector2(int(b.x) - int(d.x), int(b.y) - int(d.y)).length()
		if dd < bd:
			bd = dd
			best = b
	return best


## Щоденний дохід володінь: шахти — руда/самоцвіти на ринок, підземелля — золото й спорядження; іноді монстри повертаються.
static func daily(pol: Politics) -> Array:
	var wd := pol.wd
	var out: Array = []
	var s := st()
	var day := int(pol.P.day)
	var adv := int(Orgs.ensure().guilds.get("adv", {}).get("members", 0))
	var p := Player.ensure(Game.state)
	for h in s.list:
		if int(h.id) >= wd.dungeons.size():
			continue
		var d: Dictionary = wd.dungeons[int(h.id)]
		if int(h.lost_day) >= 0:
			continue
		var lvl := int(h.lvl)
		var mk := _near_market(wd, d)
		if is_mine(d):
			var ore := 2 + lvl * 2 + int(d.tier)
			var g := 0
			if not mk.is_empty():
				var m := Economy.market(wd, mk)
				for i in ore:
					g += Economy.sell_price(wd, mk, "iron")
					m.iron = int(m.iron) + 1
			if randf() < 0.05 * lvl:
				g += 60 + 20 * int(d.tier)
			h.mined = int(h.mined) + ore
			h.earned = int(h.earned) + g
			Domain.st().treasury = int(Domain.st().treasury) + g
		else:
			# авантюристи (наймані + твоєї гільдії) нишпорять поверхами
			var crew := 2 + lvl + adv / 5
			var g2 := int(crew * (3 + int(d.tier) * 2) * randf_range(0.6, 1.3))
			h.earned = int(h.earned) + g2
			Domain.st().treasury = int(Domain.st().treasury) + g2
			if randf() < 0.04 + 0.02 * lvl:
				var it := Items.make(str(p.get("cls", "swordsman")), maxi(1, int(d.level)), Items.roll_rarity(0.1 * lvl))
				# v0.39: авантюристи несуть знахідку в найближче твоє поселення — на склад (місця безкінечно)
				var tw := Domain.nearest_town(Vector2i(int(d.x), int(d.y)))
				if bool(s.auto_sell):
					var v := int(int(it.get("price", 50)) * 0.6)
					Domain.st().treasury = int(Domain.st().treasury) + v
					h.earned = int(h.earned) + v
				elif not tw.is_empty():
					Domain.warehouse(tw).append(it)
					out.append("🎁 Авантюристи винесли з «%s» річ «%s» і віднесли на склад поселення «%s»." % [d.name, it.get("name", "спорядження"), tw.name])
				else:
					s.loot.append(it)
					out.append("🎁 Авантюристи винесли з «%s» річ: %s. Свого поселення нема — лежить у «🏴 Володіння» (Престол)." % [d.name, it.get("name", "спорядження")])
		# монстри повертаються: охорона тримає оборону
		if randf() < 0.012 * int(d.tier) / maxf(1.0, int(h.guards) * 0.5):
			h.lost_day = day
			p.cleared.erase(int(d.id))
			out.append("👹 Монстри відбили «%s»! Зачисти знову — і воно повернеться під твій прапор." % d.name)
	# старі знахідки — на склад найближчого поселення
	if not s.loot.is_empty() and not Domain.towns().is_empty():
		var tw0: Dictionary = Domain.towns()[0]
		Domain.warehouse(tw0).append_array(s.loot)
		s.loot.clear()
	# повернення після повторної зачистки
	for h in s.list:
		if int(h.lost_day) >= 0 and p.cleared.has(int(h.id)):
			h.lost_day = -1
	out.append_array(_contracts_day(pol))
	return out


static func sell_loot() -> int:
	var s := st()
	var g := 0
	for it in s.loot:
		g += int(int(it.get("price", 50)) * 0.6)
	s.loot.clear()
	Player.ensure(Game.state).gold = int(Player.ensure(Game.state).gold) + g
	return g


# ---------------------------------------------------------------- контракти власної гільдії

static func guild_power() -> float:
	var G := Orgs.guild("adv")
	if G.is_empty():
		return 0.0
	var n := float(G.members)
	for h in Orgs.ensure().heroes:
		if str(h.org) == "adv" and int(h.band) < 0 and int(h.away) < 0:
			n += int(h.lvl) * 0.5
	return n * (1.0 + Paths.bonus("guild_gold") / 100.0)


static func issue(kind: String) -> String:
	if Orgs.guild("adv").is_empty():
		return "Спершу збудуй «Гільдію авантюристів» у своєму поселенні."
	var s := st()
	if s.contracts.size() >= 2 + Orgs.guild_lvl("adv"):
		return "Дошка оголошень переповнена — дочекайся виконання."
	var C: Dictionary = CONTRACTS[kind]
	var cost := int(C.cost)
	var p := Player.ensure(Game.state)
	if int(p.gold) < cost:
		return "Нагорода для авантюристів — %d 💰." % cost
	p.gold = int(p.gold) - cost
	s.contracts.append({"kind": kind, "day": int(Game.state.get("day_ticked", 0)), "due": int(Game.state.get("day_ticked", 0)) + int(C.days), "id": int(s.next)})
	s.next = int(s.next) + 1
	return ""


static func _contracts_day(pol: Politics) -> Array:
	var wd := pol.wd
	var out: Array = []
	var s := st()
	var day := int(pol.P.day)
	var p := Player.ensure(Game.state)
	var G := Orgs.guild("adv")
	for c in s.contracts.duplicate():
		if day < int(c.due):
			continue
		s.contracts.erase(c)
		var C: Dictionary = CONTRACTS[c.kind]
		var ch := clampf(0.35 + guild_power() / (25.0 * float(C.diff)), 0.15, 0.95)
		var ok := randf() < ch
		if not ok:
			out.append("📋 Контракт «%s» провалено: авантюристи повернулися в бинтах і з дуже цікавими історіями." % C.name)
			if not G.is_empty() and randf() < 0.3:
				G.members = maxi(1, int(G.members) - 1)
			continue
		if not G.is_empty():
			G.rep = int(G.rep) + 3
		Paths.gain("guild", 30)
		match str(c.kind):
			"clear":
				var hc := Vector2(Island.cx, Island.cy)
				var towns := Domain.towns()
				if not towns.is_empty():
					hc = Vector2(int(towns[0].x), int(towns[0].y))
				var cand := wd.dungeons.filter(func(d): return not d.final and str(d.type) != "hellgate" and not p.cleared.has(int(d.id)) and int(d.level) <= int(p.lvl) + 10 + int(guild_power() / 4))
				cand.sort_custom(func(a, b): return Vector2(a.x, a.y).distance_to(hc) < Vector2(b.x, b.y).distance_to(hc))
				if cand.is_empty():
					out.append("📋 Гільдія не знайшла підземелля по силі. Ростіть!")
					continue
				var d: Dictionary = cand[0]
				p.cleared.append(int(d.id))
				var g := 80 + int(d.level) * 12
				p.gold = int(p.gold) + g
				out.append("⚔️ Твоя гільдія зачистила «%s»! +%d 💰. Тепер його можна захопити (вікно підземелля чи «🏴 Володіння»)." % [d.name, g])
			"hunt":
				var g2 := 150 + randi_range(0, 150)
				p.gold = int(p.gold) + g2
				Paths.add_renown(10)
				Roamers.st().list = Roamers.st().list.slice(0, maxi(0, Roamers.st().list.size() - 3))
				out.append("🐉 Авантюристи вполювали чудовисько: +%d 💰, слава, а зграй на дорогах поменшало." % g2)
			"escort":
				var g3: int = 60 + 40 * Economy.st().cvs.size()
				p.gold = int(p.gold) + g3
				for cv in Economy.st().cvs:
					cv.guards = mini(3, int(cv.guards) + (1 if randf() < 0.2 else 0))
				out.append("🐪 Каравани пройшли без пригод. Мито гільдії: +%d 💰." % g3)
			"scout":
				var cells: Array = []
				for t in Domain.towns():
					for dy in range(-12, 13):
						for dx in range(-12, 13):
							var cc := Vector2i(int(t.x) + dx, int(t.y) + dy)
							if wd.in_bounds(cc):
								cells.append(cc.y * Defs.W + cc.x)
				s.reveal = cells
				Paths.gain("diplo", 15)
				out.append("🧭 Розвідники намалювали мапу довкола твоїх земель.")
			"delve":
				var g4 := 0
				for h in s.list:
					g4 += 40 + int(h.lvl) * 30
				if s.list.is_empty():
					g4 = 100
				p.gold = int(p.gold) + g4
				var found := randf() < 0.5
				if found:
					var it4 := Items.make(str(p.get("cls", "swordsman")), maxi(1, int(p.lvl)), Items.roll_rarity(0.3))
					if Domain.towns().is_empty():
						s.loot.append(it4)
					else:
						Domain.warehouse(Domain.towns()[0]).append(it4)
				out.append("💎 Похід у твої підземелля: +%d 💰%s." % [g4, " і цінна знахідка (на складі)" if found else ""])
	return out
