## v0.37 — династія й двір (як у Crusader Kings III). Придворні з навичками й рисами: родина (подружжя, дорослі діти),
## гості, що прибувають до двору, герої. Їх призначають на посади двору (замість найманців), генералами загонів,
## наставниками дітей. Діти навчаються: фокус (одна з 5 навичок) + наставник → у 16 років освіта 1–4★ і риса.
## Стан — Game.state.court = {list: [людина], next, guests: [..], guest_day, edu: {ім'я дитини: {focus, tutor, xp}}}.
class_name Court
extends RefCounted

const SK := ["dip", "mar", "ste", "int", "lea"]
const TRAITS := {
	"brave": {"name": "Хоробрий", "fx": {"mar": 2}}, "craven": {"name": "Боягуз", "fx": {"mar": -2, "int": 1}},
	"honest": {"name": "Чесний", "fx": {"dip": 1, "int": -2}}, "deceitful": {"name": "Підступний", "fx": {"int": 3, "dip": -1}},
	"generous": {"name": "Щедрий", "fx": {"dip": 2, "ste": -1}}, "greedy": {"name": "Жадібний", "fx": {"ste": 2, "dip": -1}},
	"wise": {"name": "Мудрий", "fx": {"lea": 3}}, "ambitious": {"name": "Амбітний", "fx": {"mar": 1, "ste": 1, "int": 1}},
	"lazy": {"name": "Лінивий", "fx": {"ste": -2, "mar": -1}}, "charming": {"name": "Харизматичний", "fx": {"dip": 3}},
	"strategist": {"name": "Стратег", "fx": {"mar": 3}}, "scholar": {"name": "Книжник", "fx": {"lea": 2, "ste": 1}},
}
const EDU := {
	"dip": ["Ввічливий", "Дипломат-початківець", "Посол", "Голос королів"],
	"mar": ["Забіяка", "Сотник", "Полководець", "Великий стратег"],
	"ste": ["Рахівник", "Управитель", "Скарбник", "Архітектор держави"],
	"int": ["Пліткар", "Шпигун", "Інтриган", "Ляльковод"],
	"lea": ["Учень", "Знавець", "Мудрець", "Світоч науки"],
}
const OFFICE_SKILL := {"steward": "ste", "treasurer": "ste", "marshal": "mar", "chaplain": "lea", "chancellor": "dip", "spymaster": "int"}
const GUEST_M := ["збіднілий барон", "вчений з Імперії", "купецький син", "маг-вигнанець", "бард із добрим голосом", "ветеран-сотник", "молодший принц без спадку"]
const GUEST_F := ["мандрівна лицарка", "колишня шпигунка", "купецька донька", "магиня-вигнанка", "бардеса з лютнею", "вдова-баронеса", "травниця з гір"]


static func st() -> Dictionary:
	if not (Game.state.get("court") is Dictionary):
		Game.state.court = {}
	var s: Dictionary = Game.state.court
	for k in ["list", "guests"]:
		if not (s.get(k) is Array):
			s[k] = []
	if not (s.get("edu") is Dictionary):
		s.edu = {}
	s.next = int(s.get("next", 1))
	s.guest_day = int(s.get("guest_day", -99))
	return s


static func _day() -> int:
	return int(Game.state.get("day_ticked", 0))


static func _make(rng: RandomNumberGenerator, who := "") -> Dictionary:
	var f := rng.randf() < 0.45
	var pool: Array = Politics.PERSON_F if f else Politics.PERSON_M
	var used: Array = st().list.map(func(c): return str(c.name))
	var nm: String = pool[rng.randi() % pool.size()]
	for i in 8:
		if not used.has(nm):
			break
		nm = pool[rng.randi() % pool.size()]
	var kinds: Array = GUEST_F if f else GUEST_M
	var sk := {}
	for k in SK:
		sk[k] = rng.randi_range(2, 9)
	var tk: Array = TRAITS.keys()
	var tr: Array = [tk[rng.randi() % tk.size()]]
	if rng.randf() < 0.5:
		var t2: String = tk[rng.randi() % tk.size()]
		if not tr.has(t2):
			tr.append(t2)
	return {"name": nm, "female": f, "age": rng.randi_range(18, 55), "sk": sk, "traits": tr, "role": "", "from": who if who != "" else kinds[rng.randi() % kinds.size()]}


static func skill(c: Dictionary, k: String) -> int:
	var n := int(c.get("sk", {}).get(k, 3))
	for t in c.get("traits", []):
		n += int(TRAITS.get(str(t), {"fx": {}}).fx.get(k, 0))
	return clampi(n, 0, 30)


static func best_skill(c: Dictionary) -> String:
	var b := "dip"
	for k in SK:
		if skill(c, k) > skill(c, b):
			b = k
	return b


static func by_id(id: int) -> Dictionary:
	for c in st().list:
		if int(c.id) == id:
			return c
	return {}


## Подружжя й дорослі діти самі приходять до двору.
static func sync_family() -> void:
	var s := st()
	var fam := Family.st()
	if not fam.spouse.is_empty() and not s.list.any(func(c): return str(c.get("fam", "")) == "spouse"):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(str(fam.spouse.name))
		var c := _make(rng, "подружжя")
		c.name = str(fam.spouse.name)
		c.female = bool(fam.spouse.get("female", true))
		c.fam = "spouse"
		_add(c)
	for k in fam.kids:
		if Family.age(k) < Family.HEIR_AGE:
			continue
		if s.list.any(func(c): return str(c.get("fam", "")) == "kid:" + str(k.name)):
			continue
		var e: Dictionary = s.edu.get(str(k.name), {"focus": "mar", "tutor": -1, "xp": 0})
		var lvl := clampi(int(e.xp) / 40, 0, 3)
		var c2 := {"name": str(k.name), "female": bool(k.female), "age": Family.age(k), "sk": {}, "traits": [], "role": "", "from": "твоя дитина", "fam": "kid:" + str(k.name), "edu": [str(e.focus), lvl]}
		for sk in SK:
			c2.sk[sk] = 3 + (3 + lvl * 3 if sk == str(e.focus) else 1)
		c2.traits = [["brave", "charming", "greedy", "deceitful", "wise"][SK.find(str(e.focus))]]
		_add(c2)


static func _add(c: Dictionary) -> void:
	var s := st()
	c.id = int(s.next)
	s.next = int(s.next) + 1
	s.list.append(c)


## Гості: раз на 10 днів до двору приходять 2–3 охочі служити.
static func guests() -> Array:
	var s := st()
	if _day() - int(s.guest_day) >= 10:
		s.guest_day = _day()
		s.guests = []
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("guest:%d:%d" % [_day(), int(Game.state.get("seed", 1))])
		for i in rng.randi_range(2, 3):
			s.guests.append(_make(rng))
	return s.guests


static func court_cap() -> int:
	return 4 + 2 * int(Domain.st().title) + Domain.towns().size() / 2


static func invite(i: int) -> String:
	var s := st()
	if i < 0 or i >= s.guests.size():
		return "Гостя вже немає."
	if s.list.size() >= court_cap():
		return "Двір переповнений (%d). Вищий титул і більше поселень — більший двір." % court_cap()
	var cost: int = 100 + 30 * s.list.size()
	var p := Player.ensure(Game.state)
	if int(p.gold) < cost:
		return "Кімната, мантія й місце за столом — %d 💰." % cost
	p.gold = int(p.gold) - cost
	var c: Dictionary = s.guests[i]
	s.guests.remove_at(i)
	_add(c)
	return ""


static func dismiss(id: int) -> void:
	var c := by_id(id)
	if c.is_empty() or str(c.get("fam", "")) != "":
		return
	unassign(c)
	st().list.erase(c)


static func unassign(c: Dictionary) -> void:
	var role := str(c.get("role", ""))
	if role.begins_with("office:"):
		Orgs.fire(role.substr(7))
	elif role.begins_with("general:"):
		for b in Domain.st().bands:
			if int(b.get("general", -1)) == int(c.id):
				b.erase("general")
	elif role.begins_with("tutor:"):
		var e: Dictionary = st().edu.get(role.substr(6), {})
		e.tutor = -1
	c.role = ""


## Призначити придворного на посаду двору (Orgs.offices) — бонус від його навички.
static func appoint(id: int, office: String) -> String:
	var c := by_id(id)
	if c.is_empty():
		return "Нікого."
	if not Orgs.open_offices().has(office):
		return "Ця посада відкривається з вищим титулом."
	unassign(c)
	for o in st().list:
		if str(o.get("role", "")) == "office:" + office:
			o.role = ""
	var k: String = OFFICE_SKILL[office]
	var tr := "honest"
	if c.traits.has("greedy"):
		tr = "greedy"
	elif c.traits.has("lazy"):
		tr = "lazy"
	elif skill(c, k) >= 12:
		tr = "genius"
	elif c.traits.has("ambitious") or c.traits.has("brave"):
		tr = "diligent"
	Orgs.ensure().offices[office] = {"name": c.name, "female": c.female, "skill": clampi(skill(c, k), 1, 10), "trait": tr, "age": int(c.age), "post": office, "unpaid": 0, "court": int(c.id)}
	c.role = "office:" + office
	return ""


## Генерал загону: +2% сили за кожне очко «Війська».
static func make_general(id: int, band: Dictionary) -> String:
	var c := by_id(id)
	if c.is_empty():
		return "Нікого."
	unassign(c)
	for o in st().list:
		if str(o.get("role", "")) == "general:%d" % int(band.id):
			o.role = ""
	band.general = int(c.id)
	c.role = "general:%d" % int(band.id)
	return ""


static func general_bonus(b: Dictionary) -> float:
	var c := by_id(int(b.get("general", -1)))
	return 0.0 if c.is_empty() else minf(0.5, 0.02 * skill(c, "mar"))


# ---------------------------------------------------------------- освіта дітей

static func kids_learning() -> Array:
	return Family.st().kids.filter(func(k): return Family.age(k) >= 4 and Family.age(k) < Family.HEIR_AGE)


static func edu(kid: Dictionary) -> Dictionary:
	var s := st()
	var nm := str(kid.name)
	if not s.edu.has(nm):
		s.edu[nm] = {"focus": "mar", "tutor": -1, "xp": 0}
	return s.edu[nm]


static func set_focus(kid: Dictionary, f: String) -> void:
	edu(kid).focus = f


static func set_tutor(kid: Dictionary, id: int) -> String:
	var c := by_id(id)
	if c.is_empty():
		return "Нікого."
	unassign(c)
	var e := edu(kid)
	var old := by_id(int(e.tutor))
	if not old.is_empty():
		old.role = ""
	e.tutor = int(c.id)
	c.role = "tutor:" + str(kid.name)
	return ""


static func edu_stars(kid: Dictionary) -> int:
	return clampi(int(edu(kid).xp) / 40, 0, 3) + 1


# ---------------------------------------------------------------- день

static func daily(pol: Politics) -> Array:
	var out: Array = []
	sync_family()
	for k in kids_learning():
		var e := edu(k)
		var t := by_id(int(e.tutor))
		e.xp = int(e.xp) + 1 + (skill(t, str(e.focus)) / 4 if not t.is_empty() else 0)
	# придворні старішають раз на рік (360 днів) і зрідка йдуть
	if int(pol.P.day) % 60 == 0:
		for c in st().list.duplicate():
			if str(c.get("fam", "")) == "" and str(c.get("role", "")) == "" and randf() < 0.1:
				st().list.erase(c)
				out.append("🚪 %s покинув(ла) двір: «Без посади тут нудно, а в сусідів — бали»." % c.name)
	return out
