## v0.36 — власний острів. У кожному світі є Туманний острів: або вже наявний безлюдний клаптик суші, або
## острів, що «піднімається з моря» (детерміновано від зерна світу, тож однаковий після кожного завантаження).
## Його дарує подія (старий капітан програє його в карти). На острові — одне село героя, далі можна засновувати
## нові поселення (окремий ліміт) і проголосити Острівне королівство. Пливти — з будь-якої гавані або з власного острова.
## Стан — Game.state.island = {owned, name, cx, cy, comp, king}.
class_name Island
extends RefCounted

const NAMES := ["Туманний острів", "Острів Сакури", "Капібарячий острів", "Острів Останнього Пиріжка", "Зоряний острів", "Острів Сонної Русалки"]
const EXTRA_TOWNS := 8
const KINGDOM_GOLD := 8000
const PRICE := 100000

static var cx := -1
static var cy := -1
static var comp_id := -1


static func st() -> Dictionary:
	if not (Game.state.get("island") is Dictionary):
		Game.state.island = {"owned": false}
	return Game.state.island


static func owned() -> bool:
	return bool(st().get("owned", false))


static func offered() -> bool:
	return bool(st().get("offer", false)) and not owned()


## v0.39: острів продається за 100 000 💰. Є гроші — купуєш одразу; немає — угода чекає в журналі квестів.
static func accept_offer(wd: WorldData) -> String:
	if owned():
		return "Острів уже твій."
	st().offer = true
	if int(Player.ensure(Game.state).gold) >= PRICE:
		var e := buy(wd)
		return e if e != "" else "🏝️ острів «%s» тепер твій! Сідай на свій корабель і пливи" % name_of()
	return "📜 угода з капітаном Борщем у журналі квестів: принеси %s 💰 у будь-яку гавань" % Politics.fmt(PRICE)


static func buy(wd: WorldData) -> String:
	if owned():
		return "Острів уже твій."
	var p := Player.ensure(Game.state)
	if int(p.gold) < PRICE:
		return "Капітан Борщ рахує монети: бракує %s 💰." % Politics.fmt(PRICE - int(p.gold))
	p.gold = int(p.gold) - PRICE
	var e := grant(wd)
	if e != "":
		p.gold = int(p.gold) + PRICE
		return e
	st().offer = false
	Paths.give_award("island_lord")
	return ""


static func name_of() -> String:
	return str(st().get("name", NAMES[0]))


## Знайти або підняти острів (викликати після генерації світу, до побудови сцени).
static func apply(wd: WorldData) -> void:
	cx = -1
	comp_id = -1
	# острів уже куплено: піднімаємо там само (сейви до v0.39 мали менший острів — він стане більшим)
	var S = Game.state.get("island") if Game.state is Dictionary else null
	if S is Dictionary and bool(S.get("owned", false)) and S.has("cx"):
		var sc := Vector2i(int(S.cx), int(S.cy))
		if wd.in_bounds(sc) and Defs.is_land(wd.terrain_at(sc)) and int(wd.comp[sc.y * Defs.W + sc.x]) != wd.main_land:
			var ci0 := int(wd.comp[sc.y * Defs.W + sc.x])
			if int(wd.comp_sizes[ci0]) >= 400:
				cx = sc.x
				cy = sc.y
				comp_id = ci0
				return
		_raise(wd, sc, Rng.new(absi(hash("island:%d" % wd.world_seed)) & Rng.M32))
		return
	var counts := {}
	for b in wd.baronies:
		var c := int(wd.comp[int(b.y) * Defs.W + int(b.x)])
		counts[c] = int(counts.get(c, 0)) + 1
	for dg in wd.dungeons:
		var c2 := int(wd.comp[int(dg.y) * Defs.W + int(dg.x)])
		counts[c2] = int(counts.get(c2, 0)) + 1
	# 1) безлюдна суша середнього розміру
	for ci in wd.comp_sizes.size():
		var sz := int(wd.comp_sizes[ci])
		if sz >= 700 and sz <= 3000 and not counts.has(ci) and ci != wd.demon_land and ci != wd.main_land:
			var sum := Vector2.ZERO
			var n := 0
			for i in wd.comp.size():
				if wd.comp[i] == ci:
					sum += Vector2(i % Defs.W, i / Defs.W)
					n += 1
			var cc := Vector2i(sum / maxf(1, n))
			if wd.comp[cc.y * Defs.W + cc.x] != ci:
				for i in wd.comp.size():
					if wd.comp[i] == ci and wd.terrain[i] != Defs.T.BEACH:
						cc = Vector2i(i % Defs.W, i / Defs.W)
						break
			cx = cc.x
			cy = cc.y
			comp_id = ci
			return
	# 2) підняти з моря: шукаємо відкрите море (коло радіусом 12 без суші), ближче до центру мапи
	var rng := Rng.new(absi(hash("island:%d" % wd.world_seed)) & Rng.M32)
	var best := Vector2i(-1, -1)
	var bd := 1e9
	for rad in [20, 16, 12]:
		for y in range(rad + 4, Defs.H - rad - 4, 5):
			for x in range(rad + 4, Defs.W - rad - 4, 5):
				if not _open_sea(wd, Vector2i(x, y), rad):
					continue
				var d0 := Vector2(x - Defs.W / 2, (y - Defs.H / 2) * 1.4).length() + rng.next() * 30.0
				if d0 < bd:
					bd = d0
					best = Vector2i(x, y)
		if best.x >= 0:
			break
	if best.x < 0:
		return
	_raise(wd, best, rng)


static func _open_sea(wd: WorldData, c: Vector2i, r: int) -> bool:
	for dy in range(-r, r + 1, 2):
		for dx in range(-r, r + 1, 2):
			var q := c + Vector2i(dx, dy)
			if not wd.in_bounds(q) or Defs.is_land(wd.terrain_at(q)):
				return false
	return true


static func _clear_of_land(wd: WorldData, q: Vector2i, own: int) -> bool:
	for yy in range(-2, 3):
		for xx in range(-2, 3):
			var o := q + Vector2i(xx, yy)
			if wd.in_bounds(o) and Defs.is_land(wd.terrain_at(o)) and int(wd.comp[o.y * Defs.W + o.x]) != own:
				return false
	return true


static func _raise(wd: WorldData, c: Vector2i, rng: Rng) -> void:
	var new_comp := wd.comp_sizes.size()
	var sizes := wd.comp_sizes
	sizes.append(0)
	var ph := rng.next() * TAU
	var land := 0
	# v0.39: острів ще більший (радіус ~20), але не зливається з іншою сушею
	for dy in range(-22, 23):
		for dx in range(-27, 28):
			var q := c + Vector2i(dx, dy)
			if not wd.in_bounds(q):
				continue
			var a := atan2(float(dy), float(dx))
			var rr := 20.0 + 3.0 * sin(a * 3.0 + ph) + 1.8 * cos(a * 5.0 + ph * 2.0)
			var d := Vector2(dx, dy * 1.25).length()
			if d > rr:
				continue
			var i := q.y * Defs.W + q.x
			if d > 12.0 and not _clear_of_land(wd, q, new_comp):
				continue
			var t: int = Defs.T.BEACH
			if d < rr - 1.6:
				var nz := sin(q.x * 0.7 + ph) + cos(q.y * 0.6 - ph)
				t = Defs.T.PLAINS
				if nz > 0.9:
					t = Defs.T.FOREST
				elif nz < -1.0 and d < rr * 0.6:
					t = Defs.T.HILLS
			wd.terrain[i] = t
			wd.height[i] = wd.sea_level + 0.04 + (rr - d) * 0.02
			wd.comp[i] = new_comp
			wd.river[i] = 0
			wd.road[i] = 0
			wd.cell_barony[i] = -1
			wd.astar.set_point_solid(q, false)
			wd.astar.set_point_weight_scale(q, WorldGen.cell_cost(wd.terrain, wd.river, i))
			land += 1
	sizes[new_comp] = land
	wd.comp_sizes = sizes
	cx = c.x
	cy = c.y
	comp_id = new_comp


static func on_island(wd: WorldData, c: Vector2i) -> bool:
	return comp_id >= 0 and wd.in_bounds(c) and int(wd.comp[c.y * Defs.W + c.x]) == comp_id


static func towns(wd: WorldData) -> Array:
	return Domain.towns().filter(func(t): return on_island(wd, Vector2i(int(t.x), int(t.y))))


## Подарувати острів: село в центрі острова, яке одразу твоє.
static func grant(wd: WorldData, isle_name := "") -> String:
	if cx < 0:
		return "У цьому світі моря без островів. Люмі розводить руками."
	if owned():
		return "Острів уже твій."
	var s := st()
	var n0 := Domain.towns().size()
	var e := Domain.found(wd, Vector2i(cx, cy), true)
	if e != "" or Domain.towns().size() == n0:
		return e if e != "" else "Місця для села не знайшлося."
	s.owned = true
	s.name = isle_name if isle_name != "" else NAMES[absi(hash(str(Game.state.get("hero_name", "")))) % NAMES.size()]
	s.cx = cx
	s.cy = cy
	var t := Domain.cur()
	t.island = true
	t.name = "Перша Пристань"
	t.pop = 14
	t.food = 120
	t.wood = 60
	t.lv = {"houses": 1, "fishery": 1}
	t.bld = t.lv.keys()
	Paths.add_prestige(40)
	return ""


## Пристань острова — клітинка біля першого села (там висаджується корабель).
static func landing(wd: WorldData) -> Vector2i:
	var ts := towns(wd)
	if ts.is_empty():
		return Vector2i(cx, cy)
	return Vector2i(int(ts[0].x), int(ts[0].y))


static func fare_from(b: Dictionary) -> int:
	if Travel.has_ship():
		return 0
	return int(Travel.fare(Vector2(int(b.x) - cx, int(b.y) - cy).length(), true))


static func days_from(b: Dictionary) -> float:
	return Travel.voyage_days(Vector2(int(b.x) - cx, int(b.y) - cy).length())


## Острівне королівство: 3+ поселення на острові, 150+ жителів, 8000 💰 → титул короля і незалежність.
static func kingdom_needs(wd: WorldData) -> Array:
	var ts := towns(wd)
	var pop := 0
	for t in ts:
		pop += int(t.pop)
	return [[ts.size(), 3, "поселень на острові"], [pop, 150, "жителів острова"], [int(Player.ensure(Game.state).gold), KINGDOM_GOLD, "💰"]]


static func proclaim(wd: WorldData) -> String:
	if bool(st().get("king", false)):
		return "Королівство вже проголошено."
	for n in kingdom_needs(wd):
		if int(n[0]) < int(n[1]):
			return "Бракує: %s (%d/%d)." % [n[2], int(n[0]), int(n[1])]
	var p := Player.ensure(Game.state)
	p.gold = int(p.gold) - KINGDOM_GOLD
	st().king = true
	var d := Domain.st()
	d.title = maxi(int(d.title), 3)
	Paths.add_prestige(300)
	Paths.give_award("island_crown")
	return ""
