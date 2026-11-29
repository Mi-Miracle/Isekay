## Мандрівні зграї монстрів на мапі світу: видно здалеку, бродять між підземеллями,
## а підійдеш впритул — бій. Мисливці Темряви (від Малдраґора) самі женуться за героєм.
## Стан — Game.state.roam {list, next}. Позиції — у клітинках (float).
class_name Roamers
extends RefCounted

const TARGET := 16          # скільки зграй тримати поблизу героя
const SPEED := 0.32          # клітинок на секунду
const HUNT_SPEED := 0.85
const NEAR := 75.0           # радіус, де живуть зграї
const ICONS := {"goblin": "👺", "wolf": "🐺", "bat": "🦇", "orc": "👹", "skeleton": "💀", "ghost": "👻", "slime": "🟢", "spider": "🕷️",
	"mushroom": "🍄", "golem": "🗿", "wyvern": "🐉", "salamander": "🦎", "imp": "😈", "harpy": "🪶", "frost_wisp": "❄️", "mimic": "📦"}
const NAMES := ["Зграя", "Ватага", "Банда", "Орда", "Кодло"]


static func st() -> Dictionary:
	if not (Game.state.get("roam") is Dictionary):
		Game.state.roam = {"list": [], "next": 1}
	if not (Game.state.roam.get("list") is Array):
		Game.state.roam.list = []
	return Game.state.roam


static func list() -> Array:
	return st().list


static func icon(r: Dictionary) -> String:
	return "😈" if r.get("hunter", false) else ICONS.get(str(r.kind), "👾")


## Доспавнити зграї біля героя й прибрати надто далекі. Викликати раз на кілька секунд.
static func refill(wd: WorldData, hero: Vector2, rng: RandomNumberGenerator = null) -> void:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var s := st()
	var keep: Array = []
	for r in s.list:
		if r.get("hunter", false) or r.has("quest") or hero.distance_to(Vector2(float(r.x), float(r.y))) < NEAR * 1.6:
			keep.append(r)
	s.list = keep
	sync_quests(wd)
	var here := int(wd.comp[clampi(int(hero.y), 0, Defs.H - 1) * Defs.W + clampi(int(hero.x), 0, Defs.W - 1)])
	var tries := 0
	while s.list.filter(func(x): return not x.get("hunter", false) and not x.has("quest")).size() < TARGET and tries < 60:
		tries += 1
		var a := rng.randf() * TAU
		var d := rng.randf_range(14.0, NEAR)
		var c := Vector2i(hero + Vector2.from_angle(a) * d)
		if not wd.in_bounds(c) or not wd.walkable(c) or int(wd.comp[c.y * Defs.W + c.x]) != here:
			continue
		if _near_town(wd, c, 4.0):
			continue
		var D := _nearest_dungeon(wd, c)
		if D.is_empty():
			continue
		var pool: Array = DungeonGen.POOLS.get(str(D.type), DungeonGen.POOLS.goblin)
		var kind: String = pool[rng.randi() % pool.size()]
		var lvl := maxi(1, int(D.level) + rng.randi_range(-2, 1))
		s.list.append({"id": int(s.next), "kind": kind, "dtype": str(D.type), "n": 3 + rng.randi() % 4, "lvl": lvl,
			"x": c.x + 0.5, "y": c.y + 0.5, "tx": c.x + 0.5, "ty": c.y + 0.5, "hx": c.x + 0.5, "hy": c.y + 0.5,
			"name": "%s: %s" % [NAMES[rng.randi() % NAMES.size()], DungeonGen.MONSTERS[kind].name]})
		s.next = int(s.next) + 1


## Мисливці Темряви висаджуються неподалік і женуться за героєм.
static func send_hunters(wd: WorldData, hero: Vector2, lvl: int) -> Dictionary:
	var s := st()
	for k in 30:
		var c := Vector2i(hero + Vector2.from_angle(randf() * TAU) * randf_range(16.0, 24.0))
		if wd.in_bounds(c) and wd.walkable(c):
			var r := {"id": int(s.next), "kind": "imp", "dtype": "hellgate", "n": 5, "lvl": lvl + 1, "hunter": true,
				"x": c.x + 0.5, "y": c.y + 0.5, "tx": hero.x, "ty": hero.y, "hx": c.x + 0.5, "hy": c.y + 0.5, "name": "Мисливці Темряви"}
			s.next = int(s.next) + 1
			s.list.append(r)
			return r
	return {}


## Рух зграй. Повертає зграю, що наздогнала героя (бій), або {}.
static func step(wd: WorldData, hero: Vector2, delta: float, rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var hit: Dictionary = {}
	for r in st().list:
		var pos := Vector2(float(r.x), float(r.y))
		var hunter: bool = r.get("hunter", false)
		var dh := pos.distance_to(hero)
		var tgt := Vector2(float(r.tx), float(r.ty))
		var chase: bool = hunter and dh < 40.0 or (not hunter and dh < 5.0 and int(r.lvl) >= 1 and not r.get("calm", false))
		if chase:
			tgt = hero
		elif pos.distance_to(tgt) < 0.4:
			# нова точка для блукання біля «дому»
			var home := Vector2(float(r.hx), float(r.hy))
			for k in 8:
				var c := Vector2i(home + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(2.0, 9.0))
				if wd.in_bounds(c) and wd.walkable(c) and not _near_town(wd, c, 3.0):
					tgt = Vector2(c) + Vector2(0.5, 0.5)
					break
			r.tx = tgt.x
			r.ty = tgt.y
		var spd := (HUNT_SPEED if hunter else SPEED * (1.6 if chase else 1.0)) * delta
		var dir := (tgt - pos)
		if dir.length() > 0.01:
			var np := pos + dir.normalized() * minf(spd, dir.length())
			if wd.walkable(Vector2i(np)):
				pos = np
			else:
				r.tx = r.hx
				r.ty = r.hy
		r.x = pos.x
		r.y = pos.y
		if r.get("calm_t", 0.0) > 0.0:
			r.calm_t = float(r.calm_t) - delta
			if float(r.calm_t) <= 0.0:
				r.calm = false
		if hit.is_empty() and pos.distance_to(hero) < 0.9 and not r.get("calm", false):
			hit = r
	return hit


## Бій зі зграєю (засідка-арена). Зграя під квест — лише потрібні монстри.
static func fight(r: Dictionary) -> Dictionary:
	var p := Player.ensure(Game.state)
	var quest := r.has("quest")
	return {"arena": [str(r.dtype), str(r.kind)], "name": str(r.get("boss", r.name)), "n": int(r.n), "elite": r.get("hunter", false) or r.get("elite", false),
		"add": clampi(int(r.lvl) - int(p.lvl), -3, 16 if quest else 6), "pure": quest}


# ---------------------------------------------------------------- v0.41: зграї під квести гільдії

## Для кожного активного квесту на полювання тримаємо на мапі зграю саме цих монстрів біля гільдії, що видала квест.
## Готові/здані/скасовані квести — зграї зникають.
static func sync_quests(wd: WorldData) -> void:
	var s := st()
	var need := {}
	for q in Guild.state().active:
		if q.type == "hunt" and int(q.have) < int(q.need):
			if not q.has("qid"):
				var g := Guild.state()
				g.qid = int(g.get("qid", 0)) + 1
				q.qid = int(g.qid)
			need[int(q.qid)] = q
	s.list = s.list.filter(func(r): return not r.has("quest") or need.has(int(r.quest)))
	var have := {}
	for r in s.list:
		if r.has("quest"):
			have[int(r.quest)] = true
	for id in need:
		if not have.has(id):
			quest_pack(wd, need[id])


static func quest_pack(wd: WorldData, q: Dictionary) -> Dictionary:
	var s := st()
	var B: Dictionary = wd.baronies[clampi(int(q.get("from", 0)), 0, wd.baronies.size() - 1)]
	var home := Vector2(B.x, B.y)
	var kind := str(q.target)
	if not DungeonGen.MONSTERS.has(kind):
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = int(q.get("qid", 1)) * 7919 + int(B.id) * 31 + int(q.have)
	var land := int(wd.comp[int(B.y) * Defs.W + int(B.x)])
	var c := Vector2i(-1, -1)
	for k in 80:
		var t := Vector2i(home + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(7.0, 18.0))
		if wd.in_bounds(t) and wd.walkable(t) and int(wd.comp[t.y * Defs.W + t.x]) == land and not _near_town(wd, t, 3.0):
			c = t
			break
	if c.x < 0:
		c = Vector2i(B.x + 2, B.y + 2)
	var dt := "goblin"
	for d in wd.dungeons:
		var pool: Array = DungeonGen.POOLS.get(str(d.type), [])
		if pool.has(kind):
			dt = str(d.type)
			break
	var left := int(q.need) - int(q.have)
	var n := clampi(int(q.get("pack_n", left)), 1, 12)
	n = mini(n, maxi(left, 1)) if not q.has("bounty") else n
	var p := Player.ensure(Game.state)
	var M: Dictionary = DungeonGen.MONSTERS[kind]
	var nm: String = "📋 %s" % (q.bounty if q.has("bounty") else "%s ×%d (квест)" % [M.name, n])
	var r := {"id": int(s.next), "kind": kind, "dtype": dt, "n": n, "lvl": maxi(1, int(p.lvl) + int(q.get("pack_add", 0))), "quest": int(q.qid),
		"elite": bool(q.get("elite", false)), "x": c.x + 0.5, "y": c.y + 0.5, "tx": c.x + 0.5, "ty": c.y + 0.5, "hx": c.x + 0.5, "hy": c.y + 0.5, "name": nm}
	if q.has("bounty"):
		r.boss = str(q.bounty)
	s.next = int(s.next) + 1
	s.list.append(r)
	return r


static func pack_of(q: Dictionary) -> Dictionary:
	for r in st().list:
		if r.has("quest") and int(r.quest) == int(q.get("qid", -1)):
			return r
	return {}


static func remove(id: int) -> void:
	var s := st()
	s.list = s.list.filter(func(x): return int(x.id) != id)


## Після втечі/поразки зграя на хвилину заспокоюється й відходить.
static func calm(id: int) -> void:
	for r in st().list:
		if int(r.id) == id:
			r.calm = true
			r.calm_t = 25.0
			r.tx = r.hx
			r.ty = r.hy


static func _near_town(wd: WorldData, c: Vector2i, r: float) -> bool:
	for b in wd.baronies:
		if absf(b.x - c.x) < r and absf(b.y - c.y) < r:
			return true
	return false


static func _nearest_dungeon(wd: WorldData, c: Vector2i) -> Dictionary:
	var best: Dictionary = {}
	var bd := INF
	for d in wd.dungeons:
		if d.get("final", false):
			continue
		var dd := Vector2(c).distance_to(Vector2(d.x, d.y))
		if dd < bd:
			bd = dd
			best = d
	return best
