## v0.32 — власні володіння.
## Поселення героя — справжні точки на мапі світу (не «двері» в чужому місті): поля, рудні, рибальні, податки, економіка.
## Титули за заслуги: Землевласник → Барон (баронство з кількох поселень, загальне керування в маєтку)
## → Герцог (баронства з управителями) → Король (герцогства, власне королівство).
## Загони: героя дружину або гарнізон можна відправити воювати за державу — вони діють самі;
## підійди до загону на мапі — і забери командування або залиш воювати далі.
## Стан: Game.state.domain = {towns, cur, title, merit, liege, ally, baronies, duchies, bands, treasury, next, granted}
class_name Domain
extends RefCounted

const TITLES := [
	{"name": "Землевласник", "icon": "🏡", "merit": 0, "towns": 1, "baronies": 0, "gold": 0, "rank": 0,
		"desc": "Власний хутір і велика мрія. Кури вже кличуть тебе «пане»."},
	{"name": "Барон", "icon": "🛡️", "merit": 60, "towns": 4, "baronies": 1, "gold": 3000, "rank": 3, "tier": 1,
		"desc": "Баронство з кількох поселень. У маєтку відкривається загальне керування."},
	{"name": "Герцог", "icon": "👑", "merit": 200, "towns": 10, "baronies": 3, "gold": 12000, "rank": 4, "need_towns": 3,
		"desc": "Під тобою баронства з власними управителями. Барони кланяються, кури — теж."},
	{"name": "Король", "icon": "🌟", "merit": 500, "towns": 20, "baronies": 6, "gold": 40000, "rank": 5, "need_baronies": 2,
		"desc": "Власне королівство й герцогства! Сюзерена більше немає — лише Люмі над тобою."},
]

## Скільки поселень може бути в одному баронстві.
const BARONY_SIZE := 4
const FOUND_COST := [0, 2500, 4000, 6000]
const TAXES := [
	{"name": "Низькі", "gold": 0.6, "happy": 12, "grow": 1.4},
	{"name": "Звичайні", "gold": 1.0, "happy": 0, "grow": 1.0},
	{"name": "Високі", "gold": 1.5, "happy": -18, "grow": 0.6},
]
const FOCUS := {"none": "Без наказу", "food": "🌾 Хліб", "trade": "💰 Торгівля", "war": "🛡️ Оборона"}

const TOWN_NAMES := ["Сонячний", "Пиріжковий", "Затишний", "Люмин", "Вітряний", "Ісекайський", "Медовий", "Котячий", "Зоряний",
	"Вишневий", "Тихий", "Дракончин", "Кавовий", "Вербовий", "Грибний", "Ранковий", "Липовий", "Ясний", "Бузковий", "Совиний"]
const BAND_NAMES := ["Рожеві Пиріжки", "Сонячні Списи", "Вовки Люмі", "Залізні Гуси", "Хутірська Гвардія", "Сірі Плащі", "Брати Ковадла", "Загін Капусти"]


# ---------------------------------------------------------------- стан

static func st() -> Dictionary:
	var d = Game.state.get("domain")
	if not (d is Dictionary):
		d = {"towns": [], "cur": -1, "title": 0, "merit": 0, "liege": -1, "ally": -1, "baronies": [], "duchies": [],
			"bands": [], "treasury": 0, "next": 1, "granted": []}
		Game.state.domain = d
	for k in ["towns", "baronies", "duchies", "bands", "granted"]:
		if not (d.get(k) is Array):
			d[k] = []
	for k in ["cur", "liege", "ally"]:
		if not d.has(k):
			d[k] = -1
	for k in ["title", "merit", "treasury"]:
		d[k] = int(d.get(k, 0))
	d.next = int(d.get("next", 1))
	return d


static func towns() -> Array:
	return st().towns


static func town(id: int) -> Dictionary:
	for t in st().towns:
		if int(t.id) == id:
			return t
	return {}


## Поточне поселення (у якому герой або яке обрано в керуванні). Estate.land() повертає саме його.
static func cur() -> Dictionary:
	var d := st()
	if d.towns.is_empty():
		return {}
	var t := town(int(d.cur))
	if t.is_empty():
		t = d.towns[0]
		d.cur = int(t.id)
	return t


static func set_cur(id: int) -> void:
	if not town(id).is_empty():
		st().cur = id


static func title() -> Dictionary:
	return TITLES[clampi(int(st().title), 0, TITLES.size() - 1)]


static func title_name() -> String:
	var f := Origin.female(Player.ensure(Game.state))
	var n: String = title().name
	if f:
		n = {"Барон": "Баронеса", "Герцог": "Герцогиня", "Король": "Королева", "Землевласник": "Землевласниця"}.get(n, n)
	return n


## Сюзерен або союзник (для короля): за кого воює герой і його загони.
static func side() -> int:
	var d := st()
	if int(d.title) >= 3:
		return int(d.ally)
	return int(d.liege)


# ---------------------------------------------------------------- старі сейви

## Старі землі (прив'язані до чужого міста) стають справжнім поселенням поруч із тим містом.
static func migrate(wd: WorldData) -> void:
	var d := st()
	var old = Game.state.get("land")
	if old is Dictionary and not old.is_empty():
		var B: Dictionary = wd.baronies[int(old.get("barony", wd.start_barony))]
		var c := realm_spot(wd, int(B.owner), Vector2i(int(B.x), int(B.y)))
		old.id = int(d.next)
		d.next = int(d.next) + 1
		old.x = c.x
		old.y = c.y
		_fill(old)
		d.towns.append(old)
		if int(d.liege) < 0:
			d.liege = int(B.owner)
		Game.state.erase("land")
	for t in d.towns:
		_fill(t)
		# v0.33: землі — на вільній ділянці королівства, а не впритул до міста
		if int(t.get("x", -1)) < 0 or (int(t.get("spot_v", 0)) < 2 and near_city(wd, Vector2i(int(t.x), int(t.y)))):
			var B2: Dictionary = wd.baronies[clampi(int(t.get("barony", wd.start_barony)), 0, wd.baronies.size() - 1)]
			t.x = -999
			t.y = -999
			var c2 := realm_spot(wd, int(B2.owner), Vector2i(int(B2.x), int(B2.y)))
			t.x = c2.x
			t.y = c2.y
			t.erase("_mix")
		t.spot_v = 2
	home()


static func _fill(t: Dictionary) -> void:
	for k in ["tier", "pop", "food", "wood", "stone", "ore", "gold", "incoming", "garrison", "tax", "happy", "fields"]:
		t[k] = int(t.get(k, 0 if k != "tax" else 1))
	if int(t.happy) == 0:
		t.happy = 60
	t.tax = clampi(int(t.tax), 0, 2)
	t.cool = int(t.get("cool", -1))
	if not (t.get("bld") is Array):
		t.bld = []
	# v0.34: будівлі з рівнями замість дублікатів — ["farm", "farm"] → {"farm": 2}
	if not (t.get("lv") is Dictionary):
		var lv := {}
		for k in t.bld:
			lv[str(k)] = int(lv.get(str(k), 0)) + 1
		t.lv = lv
	for k in t.lv.keys():
		t.lv[k] = clampi(int(t.lv[k]), 0, Estate.MAX_LVL)
		if int(t.lv[k]) <= 0 or not Estate.LAND_BUILD.has(k):
			t.lv.erase(k)
	t.bld = t.lv.keys()
	if not t.lv.has("houses"):
		t.lv.houses = 1  # перші хати є завжди
		t.bld = t.lv.keys()
	if not t.has("focus"):
		t.focus = "none"
	t.barony = int(t.get("barony", 0))
	for k in ["acc_b", "acc_d"]:
		t[k] = float(t.get(k, 0.0))
	if not (t.get("m") is Dictionary):
		t.m = {}
	if not (t.get("mp") is Dictionary):
		t.mp = {}
	if not (t.get("st") is Dictionary):
		t.st = {}


## Рівень будівлі key у поселенні t (0 — немає).
static func lvl(t: Dictionary, key: String) -> int:
	if t.is_empty():
		return 0
	var lv = t.get("lv")
	if lv is Dictionary:
		return int(lv.get(key, 0))
	return t.get("bld", []).count(key)


static func set_lvl(t: Dictionary, key: String, n: int) -> void:
	if not (t.get("lv") is Dictionary):
		_fill(t)
	t.lv[key] = n
	t.bld = t.lv.keys()


## Скільки ділянок ремісничого кварталу зайнято (житло, поля, ліс, копальні й мури — окремо).
static func lots_used(t: Dictionary) -> int:
	var n := 0
	for k in t.get("lv", {}):
		if Estate.LAND_BUILD.has(k) and str(Estate.LAND_BUILD[k].zone) == "craft":
			n += 1
	return n


## Скільки людей може жити в поселенні: база рівня + житловий квартал.
static func cap_of(t: Dictionary) -> int:
	var T: Dictionary = Estate.LAND_TIERS[clampi(int(t.get("tier", 0)), 0, Estate.LAND_TIERS.size() - 1)]
	return int(int(T.cap) * 0.6) + lvl(t, "houses") * (12 + 8 * int(t.get("tier", 0)))


## Робочі місця всіх будівель.
static func jobs_of(t: Dictionary) -> int:
	var n := 0
	for k in t.get("lv", {}):
		if Estate.LAND_BUILD.has(k):
			n += int(Estate.LAND_BUILD[k].get("jobs", 0)) * int(t.lv[k])
	return n


## Працездатні: ~60% жителів (решта — діти й старі), мінус гарнізон.
static func labour_of(t: Dictionary) -> int:
	return maxi(0, int(int(t.pop) * 0.6) - int(t.garrison))


## Частка заповнених робочих місць (0.25..1): мало людей — будівлі простоюють.
static func staff_eff(t: Dictionary) -> float:
	var j := jobs_of(t)
	if j <= 0:
		return 1.0
	return clampf(float(labour_of(t)) / float(j), 0.25, 1.0)


## Скільки воїнів може дати поселення: частка населення (казарма, маршал), мури.
static func levy_cap(t: Dictionary) -> int:
	var share := 0.06 + 0.02 * lvl(t, "barracks")
	share *= 1.0 + Orgs.office_bonus("marshal") + Paths.bonus("levy") + (0.15 if str(Paths.st().doctrine) == "shield" else 0.0)
	return int(int(t.pop) * share) + 3 * lvl(t, "walls") + (4 if str(t.get("focus", "")) == "war" else 0)


const STORE_INF := 1000000000


## v0.39: склади безкінечні.
static func store_cap(_t: Dictionary, _what: String) -> int:
	return STORE_INF


## Склад поселення для речей (спорядження, знахідки авантюристів) — без ліміту.
static func warehouse(t: Dictionary) -> Array:
	if not (t.get("warehouse") is Array):
		t.warehouse = []
	return t.warehouse


## Найближче твоє поселення до клітинки (або {}).
static func nearest_town(c: Vector2i) -> Dictionary:
	var best: Dictionary = {}
	var bd := 1e9
	for t in towns():
		var d := Vector2(int(t.x) - c.x, int(t.y) - c.y).length()
		if d < bd:
			bd = d
			best = t
	return best


static func _old_store_cap(t: Dictionary, what: String) -> int:
	var g := lvl(t, "granary")
	match what:
		"food":
			return 200 + 300 * g + 60 * int(t.tier)
		"ore":
			return 300 + 200 * g
	return 150 + 300 * g + 50 * int(t.tier)


## Клітинки на мапі світу біля поселення, де стоять його угіддя (поля, ліс, копальні, берег) — для мапи володінь.
static func site_cells(wd: WorldData, t: Dictionary) -> Dictionary:
	var out := {}
	if wd == null:
		return out
	var want := {"field": [Defs.T.PLAINS, Defs.T.TUNDRA], "forest": [Defs.T.FOREST, Defs.T.JUNGLE], "mine": [Defs.T.HILLS, Defs.T.MOUNTAIN], "water": [Defs.T.SEA, Defs.T.BEACH]}
	var c0 := Vector2i(int(t.x), int(t.y))
	for z in want:
		var best := Vector2i(-1, -1)
		var bd := 1e9
		for dy in range(-5, 6):
			for dx in range(-5, 6):
				if dx == 0 and dy == 0:
					continue
				var c := c0 + Vector2i(dx, dy)
				if not wd.in_bounds(c):
					continue
				var ok: bool = wd.terrain_at(c) in want[z]
				if z == "water" and not ok and wd.river.size() > c.y * Defs.W + c.x and wd.river[c.y * Defs.W + c.x] > 0:
					ok = true
				if not ok:
					continue
				var dd := Vector2(dx, dy).length() + float((c.x * 3 + c.y * 5) % 7) * 0.05
				# поля — ближче, копальні — куди вийде
				if dd < bd:
					bd = dd
					best = c
		if best.x >= 0:
			out[z] = best
	return out


# ---------------------------------------------------------------- мапа

## Скільки клітинок мінімум від міст і замків до власних земель і дому (щоб стояли окремо, а не впритул).
const CITY_GAP := 6


## Найближча вільна суходільна клітинка біля near: не ближче CITY_GAP до міст і 3 до підземель і своїх земель.
static func find_spot(wd: WorldData, near: Vector2i, min_r := 3, max_r := 16) -> Vector2i:
	for r in range(min_r, max_r + 1):
		var best := Vector2i(-1, -1)
		var bd := 1e9
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := near + Vector2i(dx, dy)
				if spot_ok(wd, c) and _same_land(wd, near, c):
					var dd := Vector2(dx, dy).length()
					if dd < bd:
						bd = dd
						best = c
		if best.x >= 0:
			return best
	return near


## Вільна ділянка в королівстві realm: подалі від міст (≥ CITY_GAP), на тому ж острові, що й near,
## переважно рівнини чи ліс. Шукає кільцями від 7 до 40 клітинок і бере найкращу з першого кільця, де щось знайшлося.
static func realm_spot(wd: WorldData, realm: int, near: Vector2i, exclude := Vector2i(-99, -99)) -> Vector2i:
	for r in range(7, 41, 3):
		var best := Vector2i(-1, -1)
		var bs := -1e9
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var m := maxi(absi(dx), absi(dy))
				if m < r - 2 or m > r:
					continue
				var c := near + Vector2i(dx, dy)
				if not spot_ok(wd, c) or not _same_land(wd, near, c):
					continue
				var hb := wd.barony_at(c)
				if realm >= 0 and (hb.is_empty() or int(hb.owner) != realm):
					continue
				if exclude.x >= 0 and Vector2(c - exclude).length() < 5.0:
					continue
				var t := wd.terrain_at(c)
				var sc := 0.0
				if t == Defs.T.PLAINS:
					sc += 3.0
				elif t == Defs.T.FOREST or t == Defs.T.HILLS:
					sc += 2.0
				sc -= Vector2(dx, dy).length() * 0.05
				sc += float((c.x * 7 + c.y * 13) % 5) * 0.1  # трохи різноманіття
				if sc > bs:
					bs = sc
					best = c
		if best.x >= 0:
			return best
	return find_spot(wd, near)


static func _same_land(wd: WorldData, a: Vector2i, b: Vector2i) -> bool:
	if wd.comp.size() == 0 or not wd.in_bounds(a) or not wd.in_bounds(b):
		return true
	var ca: int = wd.comp[a.y * Defs.W + a.x]
	return ca < 0 or ca == wd.comp[b.y * Defs.W + b.x]


static func spot_ok(wd: WorldData, c: Vector2i) -> bool:
	if not wd.in_bounds(c) or not wd.walkable(c):
		return false
	var t := wd.terrain_at(c)
	if t in [Defs.T.PEAK, Defs.T.ASH, Defs.T.BEACH, Defs.T.SWAMP]:
		return false
	for b in wd.baronies:
		if absi(int(b.x) - c.x) < CITY_GAP and absi(int(b.y) - c.y) < CITY_GAP:
			return false
	for dg in wd.dungeons:
		if absi(int(dg.x) - c.x) < 3 and absi(int(dg.y) - c.y) < 3:
			return false
	for o in st().towns:
		if absi(int(o.x) - c.x) < 4 and absi(int(o.y) - c.y) < 4:
			return false
	var h = Game.state.get("house")
	if h is Dictionary and h.has("x") and absi(int(h.x) - c.x) < 4 and absi(int(h.y) - c.y) < 4:
		return false
	return true


static func near_city(wd: WorldData, c: Vector2i) -> bool:
	for b in wd.baronies:
		if absi(int(b.x) - c.x) < CITY_GAP and absi(int(b.y) - c.y) < CITY_GAP:
			return true
	return false


# ---------------------------------------------------------------- дім на мапі (v0.33)

## Дім героя стоїть окремо на мапі (раніше був будинком у місті). Старі сейви переїжджають самі.
static func home() -> Dictionary:
	var h = Game.state.get("house")
	if not (h is Dictionary) or h.is_empty():
		return {}
	if (not h.has("x") or int(h.get("spot_v", 0)) < 2) and Game.world != null:
		var wd: WorldData = Game.world
		var B: Dictionary = wd.baronies[clampi(int(h.get("barony", wd.start_barony)), 0, wd.baronies.size() - 1)]
		h.erase("x")
		var c := realm_spot(wd, int(B.owner), Vector2i(int(B.x), int(B.y)))
		h.x = c.x
		h.y = c.y
		h.spot_v = 2
	return h


static func home_cell() -> Vector2i:
	var h := home()
	if h.is_empty() or not h.has("x"):
		return Vector2i(-1, -1)
	return Vector2i(int(h.x), int(h.y))


static func home_pseudo(wd: WorldData) -> Dictionary:
	var h := home()
	var host: Dictionary = wd.baronies[clampi(int(h.get("barony", 0)), 0, wd.baronies.size() - 1)]
	return {"id": 800000 + int(host.id), "own_home": true, "name": "Мій дім", "owner": int(host.owner), "realm": int(host.get("realm", host.owner)),
		"type": "village", "x": int(h.x), "y": int(h.y), "cell": int(h.y) * Defs.W + int(h.x), "dev": 1, "fort": 1, "danger": 1, "adj": []}


static func home_near(c: Vector2, r := 1.6) -> bool:
	var hc := home_cell()
	return hc.x >= 0 and Vector2(float(hc.x) + 0.5, float(hc.y) + 0.5).distance_to(c) < r


## «Псевдо-баронство» для сцени поселення (Town очікує словник баронства).
static func pseudo(wd: WorldData, t: Dictionary) -> Dictionary:
	var host: Dictionary = wd.baronies[clampi(int(t.barony), 0, wd.baronies.size() - 1)]
	return {"id": 900000 + int(t.id), "own": int(t.id), "name": str(t.name), "owner": int(host.owner), "realm": int(host.get("realm", host.owner)),
		"type": "village", "x": int(t.x), "y": int(t.y), "cell": int(t.y) * Defs.W + int(t.x), "dev": 1 + int(t.tier), "fort": 1, "danger": 1, "adj": []}


## Що росте й копається навколо поселення (радіус 5): впливає на видобуток.
static func terrain_mix(wd: WorldData, t: Dictionary) -> Dictionary:
	if t.has("_mix") and t._mix is Dictionary:
		return t._mix
	var m := {"plains": 0, "forest": 0, "hills": 0, "mount": 0, "water": 0}
	if wd == null:
		return m
	for dy in range(-5, 6):
		for dx in range(-5, 6):
			var c := Vector2i(int(t.x) + dx, int(t.y) + dy)
			match wd.terrain_at(c):
				Defs.T.PLAINS, Defs.T.TUNDRA:
					m.plains += 1
				Defs.T.FOREST, Defs.T.JUNGLE:
					m.forest += 1
				Defs.T.HILLS:
					m.hills += 1
				Defs.T.MOUNTAIN, Defs.T.PEAK:
					m.mount += 1
				Defs.T.SEA, Defs.T.BEACH:
					m.water += 1
			if wd.in_bounds(c) and wd.river.size() > c.y * Defs.W + c.x and wd.river[c.y * Defs.W + c.x] > 0:
				m.water += 1
	t._mix = m
	return m


static func mix_text(m: Dictionary) -> String:
	var parts: Array = []
	if int(m.plains) > 20: parts.append("родючі рівнини")
	if int(m.forest) > 12: parts.append("густий ліс")
	if int(m.hills) + int(m.mount) > 10: parts.append("пагорби з рудою")
	if int(m.water) > 6: parts.append("риба поруч")
	return ", ".join(PackedStringArray(parts)) if not parts.is_empty() else "звичайна місцевість"


# ---------------------------------------------------------------- поселення

static func cap_towns() -> int:
	return int(title().towns)


## Заснувати поселення біля клітинки near. host — баронство, на землях якого воно стоїть (сюзерен).
## from_city = true — землі від корони біля міста near: шукаємо вільну ділянку в його королівстві.
static func found(wd: WorldData, near: Vector2i, free := false, from_city := false) -> String:
	var d := st()
	var p := Player.ensure(Game.state)
	var isle := Island.owned() and Island.on_island(wd, near) and Island.towns(wd).size() < Island.EXTRA_TOWNS
	if d.towns.size() >= cap_towns() and not isle and not (free and Island.on_island(wd, near)):
		return "Титул «%s» дозволяє лише %d поселень. Здобудь вищий титул заслугами!" % [title_name(), cap_towns()]
	var cost: int = FOUND_COST[mini(d.towns.size(), FOUND_COST.size() - 1)] if not d.towns.is_empty() else int(Estate.LAND_TIERS[0].cost)
	if not free and int(p.gold) < cost:
		return "Для нового поселення треба %d 💰 (закладини, колодязь і перша корова)." % cost
	var c: Vector2i
	if from_city:
		var cb := wd.barony_at(near)
		c = realm_spot(wd, int(cb.owner) if not cb.is_empty() else -1, near)
	else:
		c = find_spot(wd, near)
	if not spot_ok(wd, c):
		return "Поруч немає вільної землі — відійди від міст (≥%d клітинок) і підземель." % CITY_GAP
	var host := wd.barony_at(c)
	if host.is_empty():
		host = _nearest_barony(wd, c)
	if pol_demon(int(host.get("owner", -1))) and not Island.on_island(wd, c):
		return "На землях демонів хуторів не будують — кури бояться."
	if not free:
		p.gold = int(p.gold) - cost
	var used: Array = d.towns.map(func(x): return str(x.name))
	var nm := ""
	for i in TOWN_NAMES.size():
		var cand: String = TOWN_NAMES[(int(host.id) * 7 + d.towns.size() * 3 + i) % TOWN_NAMES.size()]
		if not used.has(cand):
			nm = cand
			break
	if nm == "":
		nm = "Хутір №%d" % (d.towns.size() + 1)
	var t := {"id": int(d.next), "name": nm, "x": c.x, "y": c.y, "barony": int(host.id), "tier": 0, "pop": 6, "food": 40,
		"wood": 12, "stone": 0, "ore": 0, "gold": 0, "incoming": 0, "cool": -1, "bld": [], "lv": {"houses": 1}, "tax": 1, "happy": 60, "focus": "none",
		"garrison": 0, "founded": int(Game.state.get("day_ticked", 0)), "spot_v": 2}
	_fill(t)
	d.next = int(d.next) + 1
	d.towns.append(t)
	d.cur = int(t.id)
	if int(d.liege) < 0:
		d.liege = int(host.owner)
	_attach_to_barony(t)
	add_merit(3)
	return ""


static func pol_demon(realm: int) -> bool:
	return Game.world != null and realm >= 0 and realm < Game.world.realms.size() and bool(Game.world.realms[realm].get("is_demon", false))


static func _nearest_barony(wd: WorldData, c: Vector2i) -> Dictionary:
	var best: Dictionary = wd.baronies[0]
	var bd := 1e9
	for b in wd.baronies:
		var dd := Vector2(int(b.x) - c.x, int(b.y) - c.y).length()
		if dd < bd:
			bd = dd
			best = b
	return best


static func total_pop() -> int:
	var n := 0
	for t in towns():
		n += int(t.pop)
	return n


static func max_tier() -> int:
	var m := -1
	for t in towns():
		m = maxi(m, int(t.tier))
	return m


# ---------------------------------------------------------------- баронства й герцогства

static func barony_of(t: Dictionary) -> Dictionary:
	for B in st().baronies:
		if B.towns.has(int(t.id)):
			return B
	return {}


static func _attach_to_barony(t: Dictionary) -> void:
	var d := st()
	if int(d.title) < 1:
		return
	if not barony_of(t).is_empty():
		return
	# у найближче баронство з вільним місцем
	var best: Dictionary = {}
	var bd := 1e9
	for B in d.baronies:
		if B.towns.size() >= BARONY_SIZE:
			continue
		var seat := town(int(B.seat))
		var dd := Vector2(int(seat.x) - int(t.x), int(seat.y) - int(t.y)).length() if not seat.is_empty() else 0.0
		if dd < bd:
			bd = dd
			best = B
	if not best.is_empty():
		best.towns.append(int(t.id))
		return
	if d.baronies.size() < int(title().baronies):
		new_barony(t)


static func new_barony(seat: Dictionary) -> Dictionary:
	var d := st()
	var B := {"id": int(d.next), "name": "Баронство %s" % str(seat.name), "seat": int(seat.id), "towns": [int(seat.id)], "steward": "", "focus": "none"}
	d.next = int(d.next) + 1
	var old := barony_of(seat)
	if not old.is_empty():
		old.towns.erase(int(seat.id))
	d.baronies.append(B)
	_rebuild_duchies()
	return B


## Перенести поселення в інше баронство (для герцога й вище).
static func move_town(t: Dictionary, B: Dictionary) -> String:
	if B.towns.size() >= BARONY_SIZE:
		return "У баронстві «%s» вже %d поселень." % [B.name, BARONY_SIZE]
	var old := barony_of(t)
	if not old.is_empty():
		if int(old.seat) == int(t.id) and old.towns.size() > 1:
			return "Це столиця баронства — спершу признач іншу."
		old.towns.erase(int(t.id))
		if old.towns.is_empty():
			st().baronies.erase(old)
	B.towns.append(int(t.id))
	_rebuild_duchies()
	return ""


static func appoint_steward(B: Dictionary) -> String:
	var p := Player.ensure(Game.state)
	if str(B.get("steward", "")) != "":
		return "Управитель уже є: %s." % B.steward
	if int(st().title) < 2:
		return "Управителів баронств призначає лише герцог."
	if int(p.gold) < 800:
		return "Управитель хоче 800 💰 авансу й окремий кабінет."
	p.gold = int(p.gold) - 800
	B.steward = ["пані Ружена", "пан Остап", "сер Тарас", "леді Мирослава", "пан Кузьма", "пані Злата"][int(B.id) % 6]
	return ""


## Герцогства короля: по три баронства, перше — під рукою короля.
static func _rebuild_duchies() -> void:
	var d := st()
	if int(d.title) < 3:
		d.duchies = []
		return
	var ids: Array = d.baronies.map(func(B): return int(B.id))
	var old: Array = d.duchies
	d.duchies = []
	var i := 0
	while i < ids.size():
		var part: Array = ids.slice(i, i + 3)
		var nm := "Герцогство %s" % str(town(int(_barony(part[0]).get("seat", -1))).get("name", "№%d" % (d.duchies.size() + 1)))
		var gov := ""
		if d.duchies.size() < old.size():
			gov = str(old[d.duchies.size()].get("gov", ""))
		d.duchies.append({"id": d.duchies.size(), "name": nm, "baronies": part, "gov": gov})
		i += 3


static func _barony(id: int) -> Dictionary:
	for B in st().baronies:
		if int(B.id) == id:
			return B
	return {}


static func appoint_governor(D: Dictionary) -> String:
	var p := Player.ensure(Game.state)
	if str(D.get("gov", "")) != "":
		return "Намісник уже є."
	if int(p.gold) < 3000:
		return "Намісник герцогства хоче 3000 💰 і титул «ваша світлість»."
	p.gold = int(p.gold) - 3000
	D.gov = ["герцогиня Віра", "герцог Ярема", "герцогиня Ліля", "герцог Богдан"][int(D.id) % 4]
	return ""


# ---------------------------------------------------------------- заслуги й титули

static func add_merit(n: int) -> void:
	if n <= 0:
		return
	var d := st()
	d.merit = int(d.merit) + n


## Що бракує до наступного титулу. Порожній масив — можна просити.
static func next_needs() -> Array:
	var d := st()
	var i := int(d.title) + 1
	if i >= TITLES.size():
		return ["Вище короля — лише богиня. А Люмі посаду не віддає."]
	var T: Dictionary = TITLES[i]
	var p := Player.ensure(Game.state)
	var out: Array = []
	if d.towns.is_empty():
		out.append("Спершу отримай власні землі (канцелярія при дворі).")
	if int(d.merit) < int(T.merit):
		out.append("Заслуги %d/%d" % [int(d.merit), int(T.merit)])
	if Guild.rank_i(Guild.state()) < int(T.rank):
		out.append("Ранг гільдії %s" % Guild.RANKS[int(T.rank)])
	if int(p.gold) < int(T.gold):
		out.append("%d 💰 на церемонію" % int(T.gold))
	if T.has("tier") and max_tier() < int(T.tier):
		out.append("Поселення рівня «%s»" % Estate.LAND_TIERS[int(T.tier)].name)
	if T.has("need_towns") and d.towns.size() < int(T.need_towns):
		out.append("Поселень %d/%d" % [d.towns.size(), int(T.need_towns)])
	if T.has("need_baronies") and d.baronies.size() < int(T.need_baronies):
		out.append("Баронств %d/%d" % [d.baronies.size(), int(T.need_baronies)])
	return out


static func grant_next(free := false) -> String:
	var d := st()
	if int(d.title) >= TITLES.size() - 1:
		return "Вище вже нікуди."
	if not free:
		var need := next_needs()
		if not need.is_empty():
			return "Ще бракує: " + ", ".join(PackedStringArray(need))
		Player.ensure(Game.state).gold = int(Player.ensure(Game.state).gold) - int(TITLES[int(d.title) + 1].gold)
	d.title = int(d.title) + 1
	d.granted.append({"title": int(d.title), "day": int(Game.state.get("day_ticked", 0))})
	if int(d.title) == 1 and d.baronies.is_empty() and not d.towns.is_empty():
		var B := new_barony(d.towns[0])
		for t in d.towns.slice(1):
			if B.towns.size() < BARONY_SIZE:
				B.towns.append(int(t.id))
	for t in d.towns:
		_attach_to_barony(t)
	if int(d.title) >= 3:
		d.ally = int(d.liege)
		_rebuild_duchies()
	return ""


# ---------------------------------------------------------------- економіка

## Щоденний хід усіх поселень і загонів. Повертає новини.
static func daily(pol: Politics) -> Array:
	var d := st()
	var news: Array = []
	for t in d.towns:
		news.append_array(_town_day(pol, t))
	# управителі збирають казну в скарбницю володінь
	for B in d.baronies:
		if str(B.get("steward", "")) == "":
			continue
		for id in B.towns:
			var t := town(int(id))
			if t.is_empty():
				continue
			var g := int(int(t.gold) * 0.9)
			t.gold = int(t.gold) - g
			d.treasury = mini(200000, int(d.treasury) + g)
	news.append_array(bands_day(pol))
	news.append_array(Orgs.domain_day(pol))
	news.append_array(Orgs.ai_day(pol))
	return news


static func _town_day(pol: Politics, t: Dictionary) -> Array:
	var news: Array = []
	_fill(t)
	var day := int(pol.P.day)
	var before := {"food": int(t.food), "wood": int(t.wood), "stone": int(t.stone), "ore": int(t.ore), "gold": int(t.gold), "pop": int(t.pop)}
	var m := terrain_mix(pol.wd, t)
	var B := barony_of(t)
	var focus: String = str(B.get("focus", "none")) if not B.is_empty() and str(t.focus) == "none" else str(t.focus)
	var tx: Dictionary = TAXES[int(t.tax)]
	var pop := int(t.pop)
	var cap := cap_of(t)
	# робочі руки: будівлі без людей працюють гірше; сенешаль підганяє
	var pm := staff_eff(t) * (1.0 + Orgs.office_bonus("steward"))
	var food := 20.0 + _c(t, "farm") * (28 + int(m.plains) * 0.4) * pm + _c(t, "fishery") * (12 + int(m.water) * 1.2) * pm + _c(t, "hunter") * (8 + int(m.forest) * 0.3) * pm
	food -= pop + int(t.garrison) * 0.5
	if focus == "food":
		food = food * 1.25 if food > 0 else food + 10
	t.food = clampi(int(t.food) + int(food), -999, store_cap(t, "food"))
	t.wood = mini(store_cap(t, "wood"), int(t.wood) + int(_c(t, "sawmill") * (2 + int(m.forest) * 0.2) * pm))
	t.stone = mini(store_cap(t, "stone"), int(t.stone) + int(_c(t, "quarry") * (1 + (int(m.hills) + int(m.mount)) * 0.15) * pm))
	t.ore = mini(store_cap(t, "ore"), int(t.ore) + int(_c(t, "mine") * (1 + int(m.mount) * 0.2 + int(m.hills) * 0.1) * pm))
	var gold := pop * 0.4 * float(tx.gold) + (6 * _c(t, "tavern") + 10 * _c(t, "market") + 2 * _c(t, "hunter")) * pm
	if _c(t, "smithy") > 0 and int(t.ore) >= 2:
		var used := mini(int(t.ore), 2 * _c(t, "smithy"))
		t.ore = int(t.ore) - used
		gold += used * 6
	gold += 8 * _c(t, "guild_thief")
	gold *= 1.0 + Orgs.office_bonus("treasurer") + Orgs.trade_bonus() + Paths.bonus("tax")
	if focus == "trade":
		gold *= 1.25
	t.gold = mini(20000, int(t.gold) + int(gold))
	# настрій
	var happy := 55 + int(tx.happy) + 12 * _c(t, "chapel") + 4 * _c(t, "tavern") + (10 if str(B.get("steward", "")) != "" else 0)
	happy += int(Orgs.office_bonus("chaplain") * 40) - 4 * _c(t, "guild_thief")
	if int(t.food) <= 0:
		happy -= 25
	if pop > cap:
		happy -= 15
	if jobs_of(t) > 0 and labour_of(t) > jobs_of(t) * 1.6:
		happy -= 6  # безробіття
	t.happy = clampi(int(lerpf(float(t.happy), float(happy), 0.2)), 0, 100)
	# населення: прибуття, народження, смерті
	var mood := 0.5 + float(t.happy) / 100.0
	var births := 0
	var deaths := 0
	var arrived := 0
	var left := 0
	if int(t.incoming) > 0 and pop < cap:
		arrived = mini(int(t.incoming), randi_range(1, 3 + _c(t, "chapel")))
		arrived = mini(arrived, cap - pop)
		t.incoming = int(t.incoming) - arrived
		t.pop = pop + arrived
	elif int(t.incoming) > 0 and randf() < 0.1:
		t.incoming = int(t.incoming) - 1  # нема де жити — пішли далі
	if int(t.food) > 30 and int(t.pop) < cap:
		t.acc_b = float(t.acc_b) + int(t.pop) * 0.004 * float(tx.grow) * mood * (1.0 + 0.25 * _c(t, "chapel")) * (1.0 + Orgs.office_bonus("chaplain"))
	t.acc_d = float(t.acc_d) + int(t.pop) * 0.0008 * (4.0 if int(t.food) <= 0 else 1.0)
	while float(t.acc_b) >= 1.0:
		t.acc_b = float(t.acc_b) - 1.0
		if int(t.pop) < cap:
			t.pop = int(t.pop) + 1
			births += 1
	while float(t.acc_d) >= 1.0:
		t.acc_d = float(t.acc_d) - 1.0
		if int(t.pop) > 2:
			t.pop = int(t.pop) - 1
			deaths += 1
	if int(t.food) < 0:
		t.food = 0
		t.pop = maxi(1, int(t.pop) - 1)
		left += 1
		if randf() < 0.3:
			news.append("🍞 Голод у «%s»! Поселенці тікають. Будуй ферми, рибальні й мисливців." % t.name)
	if int(t.happy) < 25 and int(t.pop) > 3 and randf() < 0.25:
		t.pop = int(t.pop) - 1
		left += 1
		if randf() < 0.3:
			news.append("😠 У «%s» невдоволення: податки й нудьга. Хтось поїхав до тещі назавжди." % t.name)
	# гарнізон: набір із жителів, скільки дозволяє населення
	var gmax := levy_cap(t)
	if int(t.garrison) < gmax and labour_of(t) > 2 and randf() < 0.5 + 0.1 * _c(t, "barracks"):
		t.garrison = int(t.garrison) + 1
	elif int(t.garrison) > gmax:
		t.garrison = int(t.garrison) - 1
	# набіги
	var host: Dictionary = pol.wd.baronies[clampi(int(t.barony), 0, pol.wd.baronies.size() - 1)]
	var danger := pol.is_demon(int(host.get("occ", -1))) or (int(host.get("occ", -1)) >= 0 and randf() < 0.3) or randf() < 0.004
	if danger:
		var def := int(t.garrison) + 8 * _c(t, "walls") + _guards_at(t) + Orgs.defense_bonus(t)
		if def >= 8 and randf() < 0.85:
			t.garrison = maxi(0, int(t.garrison) - randi_range(0, 2))
			if randf() < 0.25:
				news.append("🛡️ Гарнізон «%s» відбив набіг!" % t.name)
		else:
			t.pop = maxi(1, int(int(t.pop) * 0.9))
			t.gold = int(int(t.gold) * 0.7)
			news.append("🔥 Ворог грабує «%s»! Населення й казна страждають. Мури й казарма допоможуть." % t.name)
	# статистика: за сьогодні й за місяць
	var dl := {"food": int(t.food) - int(before.food), "wood": int(t.wood) - int(before.wood), "stone": int(t.stone) - int(before.stone),
		"ore": int(t.ore) - int(before.ore), "gold": int(t.gold) - int(before.gold), "births": births, "deaths": deaths, "arrived": arrived, "left": left}
	t.st = dl
	if day % 30 == 0 and not t.m.is_empty():
		t.mp = t.m
		t.m = {}
	for k in dl:
		t.m[k] = int(t.m.get(k, 0)) + int(dl[k])
	t.m.days = int(t.m.get("days", 0)) + 1
	return news


static func _c(t: Dictionary, k: String) -> int:
	return lvl(t, k)


static func _guards_at(t: Dictionary) -> int:
	var s := 0
	for b in st().bands:
		if str(b.mode) == "guard" and int(b.get("home", -1)) == int(t.id):
			s += band_count(b)
	return s


## Зібрати казну всіх поселень (загальне керування барона) або одного.
static func collect(ids: Array) -> int:
	var g := 0
	for id in ids:
		var t := town(int(id))
		if t.is_empty():
			continue
		g += int(t.gold)
		t.gold = 0
	var p := Player.ensure(Game.state)
	p.gold = int(p.gold) + g
	return g


static func collect_treasury() -> int:
	var d := st()
	var g := int(d.treasury)
	d.treasury = 0
	var p := Player.ensure(Game.state)
	p.gold = int(p.gold) + g
	return g


## Руда з рудень — у торбу героя (залізо, а з гір — ще й срібло).
static func take_ore(t: Dictionary) -> String:
	var n := int(t.ore)
	if n <= 0:
		return "Руди поки немає. Збудуй рудню біля пагорбів."
	var p := Player.ensure(Game.state)
	t.ore = 0
	var m := terrain_mix(Game.world, t)
	var silver := n / 4 if int(m.mount) > 6 else 0
	Player.add_ore(p, "iron", n - silver)
	if silver > 0:
		Player.add_ore(p, "silver", silver)
	return "⛏️ Забрано руди: залізо ×%d%s." % [n - silver, (", срібло ×%d" % silver) if silver > 0 else ""]


# ---------------------------------------------------------------- загони

static func band_count(b: Dictionary) -> int:
	var n := 0
	for k in b.troops:
		n += int(b.troops[k])
	return n


static func band_power(b: Dictionary) -> float:
	var s := 0.0
	for k in b.troops:
		if Army.TROOPS.has(k):
			s += float(Army.TROOPS[k].power) * int(b.troops[k])
	return s * (1.0 + minf(0.5, 0.05 * int(b.get("wins", 0)))) * (1.0 + Orgs.captain_bonus(b) + Orgs.office_bonus("marshal") * 0.5 + Paths.bonus("band_power") + Ventures.doctrine_power() + Court.general_bonus(b))


static func band_text(b: Dictionary) -> String:
	var parts: Array = []
	for k in b.troops:
		if int(b.troops[k]) > 0 and Army.TROOPS.has(k):
			parts.append("%s×%d" % [Army.TROOPS[k].icon, int(b.troops[k])])
	return " ".join(PackedStringArray(parts))


## Відправити дружину героя загоном. mode: "aid" — воювати за державу realm, "guard" — стерегти поселення.
static func send_retinue(cell: Vector2i, mode: String, realm: int, home := -1) -> String:
	if Army.count() <= 0:
		return "Дружини немає — спершу найми воїнів у казармі."
	var d := st()
	var b := {"id": int(d.next), "name": BAND_NAMES[int(d.next) % BAND_NAMES.size()], "troops": Army.st().troops.duplicate(),
		"x": float(cell.x) + 0.5, "y": float(cell.y) + 0.5, "tx": float(cell.x) + 0.5, "ty": float(cell.y) + 0.5,
		"mode": mode, "realm": realm, "home": home, "wins": 0, "losses": 0, "last": ""}
	d.next = int(d.next) + 1
	Army.st().troops = {}
	if mode == "guard" and home >= 0:
		var t := town(home)
		if not t.is_empty():
			b.x = float(t.x) + 0.5
			b.y = float(t.y) + 0.5
	Orgs.attach_captain(b)
	d.bands.append(b)
	return ""


## Загін з гарнізону поселення (ополченці).
static func raise_garrison(t: Dictionary, realm: int) -> String:
	if int(t.garrison) < 5:
		return "У гарнізоні замало людей (%d/5). Будуй казарму." % int(t.garrison)
	var d := st()
	var b := {"id": int(d.next), "name": "Ополчення %s" % str(t.name), "troops": {"militia": int(t.garrison)},
		"x": float(t.x) + 0.5, "y": float(t.y) + 0.5, "tx": float(t.x) + 0.5, "ty": float(t.y) + 0.5,
		"mode": "aid", "realm": realm, "home": int(t.id), "wins": 0, "losses": 0, "last": ""}
	d.next = int(d.next) + 1
	t.pop = maxi(1, int(t.pop) - int(t.garrison))  # ополченці йдуть із дому
	t.garrison = 0
	Orgs.attach_captain(b)
	d.bands.append(b)
	return ""


## Забрати командування: воїни повертаються в дружину героя (скільки вміщує ліміт), решта лишається загоном.
static func take_command(b: Dictionary) -> String:
	var p := Player.ensure(Game.state)
	var room := Army.cap(p) - Army.count()
	if room <= 0:
		return "Твоя дружина вже повна (%d/%d)." % [Army.count(), Army.cap(p)]
	var moved := 0
	for k in b.troops.keys():
		var n := mini(int(b.troops[k]), room)
		if n <= 0:
			continue
		Army.st().troops[k] = int(Army.st().troops.get(k, 0)) + n
		b.troops[k] = int(b.troops[k]) - n
		room -= n
		moved += n
		if int(b.troops[k]) <= 0:
			b.troops.erase(k)
	if band_count(b) <= 0:
		st().bands.erase(b)
	return "🎖️ Під твоє командування повернулося %d воїнів%s." % [moved, "" if band_count(b) <= 0 else " (решта — %d — лишається загоном)" % band_count(b)]


static func disband(b: Dictionary) -> void:
	var t := town(int(b.get("home", -1)))
	if not t.is_empty():
		var n := band_count(b)
		t.garrison = int(t.garrison) + mini(levy_cap(t), n)
		t.pop = int(t.pop) + n
	Orgs.release_captain(b)
	st().bands.erase(b)


## Ворожа для загону армія: демони/орди або ті, з ким воює держава загону.
static func band_hostile(pol: Politics, b: Dictionary, a: Dictionary) -> bool:
	if pol.is_demon(int(a.realm)) or bool(a.get("horde", false)):
		return true
	var r := int(b.get("realm", -1))
	return r >= 0 and r != int(a.realm) and pol.at_war(r, int(a.realm))


const BAND_SPEED := 6.0


static func bands_day(pol: Politics) -> Array:
	var news: Array = []
	var d := st()
	var day := int(pol.P.day)
	for b in d.bands.duplicate():
		var pos := Vector2(float(b.x), float(b.y))
		if str(b.mode) == "guard":
			var t := town(int(b.get("home", -1)))
			if not t.is_empty():
				b.tx = float(t.x) + 0.5
				b.ty = float(t.y) + 0.5
		elif str(b.mode) == "aid":
			var best: Dictionary = {}
			var bd := 60.0
			for a in pol.P.armies:
				if not band_hostile(pol, b, a):
					continue
				var ap := pol.moving_pos(int(a.node), a.path, float(a.prog))
				var dd := pos.distance_to(ap)
				if dd < bd:
					bd = dd
					best = a
			if not best.is_empty():
				var ap2 := pol.moving_pos(int(best.node), best.path, float(best.prog))
				b.tx = ap2.x
				b.ty = ap2.y
				if bd < 1.8:
					news.append(_band_battle(pol, b, best, day))
					continue
			elif int(b.get("realm", -1)) >= 0:
				# ворогів поблизу нема — стоїмо біля столиці держави
				var cap := _capital(pol.wd, int(b.realm))
				if not cap.is_empty():
					b.tx = float(cap.x) + 1.5
					b.ty = float(cap.y) + 0.5
				b.last = "чекає наказу біля столиці"
		var tgt := Vector2(float(b.tx), float(b.ty))
		var dv := tgt - pos
		if dv.length() > 0.3:
			var stp := dv.normalized() * minf(BAND_SPEED, dv.length())
			var np := pos + stp
			if pol.wd.walkable(Vector2i(np)) or not pol.wd.walkable(Vector2i(pos)):
				pos = np
			b.x = pos.x
			b.y = pos.y
	return news.filter(func(s): return s != "")


static func _capital(wd: WorldData, realm: int) -> Dictionary:
	if realm < 0 or realm >= wd.realms.size():
		return {}
	var cid := int(wd.realms[realm].get("capital", -1))
	if cid >= 0 and cid < wd.baronies.size():
		return wd.baronies[cid]
	for b in wd.baronies:
		if int(b.owner) == realm and b.type == "capital":
			return b
	return {}


static func _band_battle(pol: Politics, b: Dictionary, a: Dictionary, day: int) -> String:
	var bp := band_power(b)
	var ep := Army.enemy_power(pol, a)
	var r := bp / maxf(1.0, ep) * randf_range(0.75, 1.25)
	var win := r > 1.0
	var before := float(a.size)
	var frac := clampf(0.3 + 0.15 * minf(r, 2.0), 0.3, 0.65) if win else clampf(0.08 * r, 0.02, 0.1)
	var killed := int(before * frac)
	a.size = roundf(before - killed)
	var loss_frac := clampf(0.25 / maxf(r, 0.5), 0.05, 0.3) if win else randf_range(0.35, 0.6)
	for k in b.troops.keys():
		b.troops[k] = int(b.troops[k]) - int(round(int(b.troops[k]) * loss_frac))
		if int(b.troops[k]) <= 0:
			b.troops.erase(k)
	var destroyed := float(a.size) < 150.0
	if destroyed:
		if not pol.is_demon(int(a.realm)):
			pol.st(int(a.realm)).manpower += float(a.size)
		pol.P.armies.erase(a)
	var txt := ""
	if win:
		b.wins = int(b.wins) + 1
		Paths.on_victory()
		if str(Paths.st().doctrine) == "archers":
			add_merit(1)
		add_merit(4 + (4 if destroyed else 0))
		txt = "⚑ Загін «%s» розбив «%s»: %s ворогів полягло%s. +заслуги!" % [b.name, a.name, Politics.fmt(killed), " — армію знищено" if destroyed else ""]
		pol.log_event(day, "⚑ Загін героя «%s» розбив «%s»%s." % [b.name, a.name, ", армію знищено" if destroyed else ""], "battle", [int(a.realm)])
		b.last = "переміг «%s»" % a.name
	else:
		b.losses = int(b.losses) + 1
		txt = "⚑ Загін «%s» відступив від «%s» з втратами." % [b.name, a.name]
		b.last = "відступив від «%s»" % a.name
		# відступ назад
		b.x = float(b.x) + randf_range(-2, 2)
		b.y = float(b.y) + randf_range(-2, 2)
	if band_count(b) <= 0:
		st().bands.erase(b)
		txt = "💀 Загін «%s» поліг у бою з «%s». Барди складуть пісню." % [b.name, a.name]
	return txt


static func band_near(c: Vector2, r := 1.8) -> Dictionary:
	for b in st().bands:
		if Vector2(float(b.x), float(b.y)).distance_to(c) < r:
			return b
	return {}


static func town_near(c: Vector2, r := 1.6) -> Dictionary:
	var best: Dictionary = {}
	var bd := r
	for t in st().towns:
		var dd := Vector2(float(t.x) + 0.5, float(t.y) + 0.5).distance_to(c)
		if dd < bd:
			bd = dd
			best = t
	return best
