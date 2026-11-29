## v0.35 — справи героя у великому світі: дипломатія з державами (прихильність, подарунки, посли, торгові угоди,
## союзи, мир), змови (чутки, схилити, пограбувати скарбницю, претензія, компромат, диверсія), торговий дім
## (майстерні в містах), найманські контракти, доктрини бою і претензії на маєтки (вимагати, захопити, війна).
## Стан — у Paths.st(): opinion, cool, pacts, schemes, claims, hooks, shops, doctrine, contract.
class_name Ventures
extends RefCounted

const SHOPS := {
	"brewery": {"name": "Пивоварня", "icon": "🍺", "cost": 1500, "good": "beer"},
	"weaver": {"name": "Ткацька", "icon": "🧵", "cost": 2000, "good": "cloth"},
	"oil": {"name": "Виноробня", "icon": "🍷", "cost": 1800, "good": "wine"},
	"salt": {"name": "Солеварня", "icon": "🧂", "cost": 2200, "good": "salt"},
	"smithy": {"name": "Збройня", "icon": "⚒️", "cost": 2600, "good": "weapons"},
	"potion": {"name": "Зіллєварня", "icon": "⚗️", "cost": 3000, "good": "potions"},
	"furrier": {"name": "Хутрова майстерня", "icon": "🦊", "cost": 2400, "good": "furs"},
	"spicer": {"name": "Пряна крамниця", "icon": "🌶️", "cost": 3400, "good": "spice"},
}

const SCHEMES := {
	"sway": {"name": "Схилити на свій бік", "icon": "💐", "diff": 80, "desc": "+25 прихильності правителя"},
	"rumor": {"name": "Поширити чутки", "icon": "🗣️", "diff": 70, "desc": "Стабільність держави падає"},
	"steal": {"name": "Пограбувати скарбницю", "icon": "💰", "diff": 110, "desc": "Частина казни — тобі"},
	"claim": {"name": "Сфабрикувати претензію", "icon": "📜", "diff": 120, "desc": "Права на маєток цієї держави"},
	"hook": {"name": "Зібрати компромат", "icon": "📁", "diff": 130, "desc": "Правитель у тебе на гачку"},
	"sabotage": {"name": "Диверсія", "icon": "🔥", "diff": 100, "desc": "Військо держави тане"},
}

const DOCTRINES := {
	"shield": {"name": "Стіна щитів", "icon": "🛡️", "desc": "+10% сили загонів, гарнізони міцніші", "power": 0.1},
	"cavalry": {"name": "Кавалерійський удар", "icon": "🐎", "desc": "+15% сили загонів", "power": 0.15},
	"archers": {"name": "Лучники й засідки", "icon": "🏹", "desc": "+10% сили, +1 заслуга за перемогу", "power": 0.1},
	"magic": {"name": "Магічний залп", "icon": "🔮", "desc": "+20% сили (потрібна Вченість 8)", "power": 0.2},
}


static func _day() -> int:
	return int(Game.state.get("day_ticked", 0))


static var _P: Politics = null


static func bind(pol: Politics) -> void:
	_P = pol


static func _pol() -> Politics:
	return _P


# ---------------------------------------------------------------- прихильність

static func opinion(id: int) -> int:
	var s := Paths.st()
	if s.opinion.has(str(id)):
		return int(s.opinion[str(id)])
	var base := 0
	if id == Domain.side():
		base = 30
	return base


static func add_opinion(id: int, v: int) -> void:
	var s := Paths.st()
	if v > 0:
		v = int(v * (1.0 + Paths.bonus("opinion_gain")))
	s.opinion[str(id)] = clampi(opinion(id) + v, -100, 100)


static func _cool(key: String, days: int) -> String:
	var s := Paths.st()
	if int(s.cool.get(key, -999)) > _day():
		return "Ще рано: %d дн." % (int(s.cool[key]) - _day())
	s.cool[key] = _day() + days
	return ""


static func gift_cost() -> int:
	return 200 + 150 * int(Domain.st().title)


static func gift(id: int) -> String:
	var p := Player.ensure(Game.state)
	if int(p.gold) < gift_cost():
		return "Подарунок гідний правителя коштує %d 💰." % gift_cost()
	var e := _cool("gift%d" % id, 10)
	if e != "":
		return e
	p.gold = int(p.gold) - gift_cost()
	add_opinion(id, int(10 * (1.0 + Paths.bonus("gift"))))
	Paths.gain("diplo", 20)
	return ""


static func envoy(id: int) -> String:
	var e := _cool("envoy%d" % id, 7)
	if e != "":
		return e
	Paths.add_stat("envoys")
	var ch := 0.35 + Paths.skill("dip") * 0.035 + Paths.bonus("envoy")
	Paths.gain("diplo", 25)
	if randf() < ch:
		add_opinion(id, 12)
		return "✉️ Посли повернулися з усмішками: +12 прихильності."
	add_opinion(id, -3)
	return "✉️ Посла ввічливо вислухали й нагодували. Без результату (−3)."


static func pact_slots() -> int:
	return 1 + Paths.skill("dip") / 6 + int(Paths.bonus("pact_slots"))


static func trade_pact(id: int) -> String:
	var s := Paths.st()
	if opinion(id) < 30:
		return "Потрібна прихильність 30+ (зараз %d)." % opinion(id)
	if s.pacts.values().filter(func(x): return x == "trade").size() >= pact_slots():
		return "Більше торгових угод не потягнеш (%d). Розвивай Дипломатію." % pact_slots()
	var pol := _pol()
	if pol != null and Domain.side() >= 0 and pol.at_war(id, Domain.side()):
		return "Ця держава воює з твоїм сюзереном."
	s.pacts[str(id)] = "trade"
	Paths.gain("trade", 40)
	Paths.gain("diplo", 30)
	return ""


static func alliance(id: int) -> String:
	var s := Paths.st()
	if opinion(id) < 60:
		return "Союз — лише з прихильністю 60+ (зараз %d)." % opinion(id)
	if int(Domain.st().title) < 2 and Paths.bonus("alliance") <= 0:
		return "Держави укладають союзи з герцогами й вище (або перк «Голос королів»)."
	s.pacts[str(id)] = "alliance"
	Paths.add_prestige(40)
	Paths.gain("diplo", 60)
	return ""


static func pact_income(id: int) -> int:
	var pol := _pol()
	var n := 18
	if pol != null:
		n += pol.wd.baronies.filter(func(b): return int(b.owner) == id).size() / 3
	return int(n * (1.0 + Paths.bonus("pact_income")))


static func mediate(pol: Politics, war: Dictionary) -> String:
	var a := int(war.leader_a)
	var b := int(war.leader_d)
	if pol.is_demon(a) or pol.is_demon(b):
		return "З демонами миру не укласти — вони навіть чай п'ють зі злістю."
	if opinion(a) < 25 or opinion(b) < 25:
		return "Обидві сторони мають довіряти тобі (прихильність 25+)."
	var e := _cool("peace%d" % int(war.id), 15)
	if e != "":
		return e
	var ch := (0.25 + Paths.skill("dip") * 0.03) * (1.0 + Paths.bonus("peace"))
	Paths.gain("diplo", 50)
	if randf() < ch:
		pol._end_war(war, int(pol.P.day), "white")
		Paths.add_stat("peace")
		Paths.add_prestige(30)
		Domain.add_merit(2 + int(Paths.bonus("peace_merit")))
		add_opinion(a, 8)
		add_opinion(b, 8)
		return "🕊️ «%s» завершено миром за твоїм посередництвом!" % war.name
	return "Переговори зірвались: обидві сторони хочуть ще трохи повоювати."


# ---------------------------------------------------------------- змови

static func scheme_slots() -> int:
	return 1 + int(Paths.bonus("scheme_slots")) + (1 if Orgs.office_bonus("spymaster") > 0 else 0)


static func scheme_power() -> float:
	var n := 3.0 + Paths.skill("int") * 1.2 + Orgs.guild_lvl("thief") * 1.5 + Orgs.office_bonus("spymaster") * 15
	return n * (1.0 + Paths.bonus("scheme_power"))


static func start_scheme(kind: String, id: int) -> String:
	var s := Paths.st()
	if s.schemes.size() >= scheme_slots():
		return "Одночасно — не більше %d змов." % scheme_slots()
	if s.schemes.any(func(x): return x.kind == kind and int(x.target) == id):
		return "Така змова вже триває."
	var diff := float(SCHEMES[kind].diff)
	if kind == "claim":
		diff /= 1.0 + Paths.bonus("claim_speed")
	s.schemes.append({"kind": kind, "target": id, "prog": 0.0, "diff": diff, "day": _day()})
	return ""


static func _scheme_day(pol: Politics, sc: Dictionary) -> String:
	var id := int(sc.target)
	var S: Dictionary = pol.st(id)
	var name := pol.rname(id)
	sc.prog = float(sc.prog) + scheme_power() * randf_range(0.6, 1.2)
	var disc := 0.015 * (1.0 - Paths.bonus("scheme_secret")) * (1.0 + float(sc.diff) / 200.0)
	if randf() < disc:
		Paths.st().schemes.erase(sc)
		add_opinion(id, -30)
		Paths.add_prestige(-10)
		return "🚨 Змову «%s» проти %s розкрито! Правитель розлючений (−30 прихильності)." % [SCHEMES[sc.kind].name, name]
	if float(sc.prog) < float(sc.diff):
		return ""
	Paths.st().schemes.erase(sc)
	Paths.add_stat("schemes_ok")
	Paths.gain("intrigue", 60)
	var p := Player.ensure(Game.state)
	match str(sc.kind):
		"sway":
			add_opinion(id, 25)
			return "💐 %s тепер тепліше дивиться на тебе (+25)." % pol.ruler_full(id)
		"rumor":
			S.stability = maxf(0.0, float(S.stability) - 10.0 * (1.0 + Paths.bonus("rumor")))
			return "🗣️ Чутки про правителя (%s) облетіли всі таверни. Стабільність держави падає." % pol.ruler_full(id)
		"steal":
			var g := int(minf(float(S.gold) * 0.05, 2500.0))
			S.gold = float(S.gold) - g
			p.gold = int(p.gold) + g
			Paths.gain("trade", 10)
			return "💰 Скарбницю %s тихенько полегшено на %d 💰." % [name, g]
		"claim":
			var own := pol.wd.baronies.filter(func(b): return int(b.owner) == id and not Paths.st().claims.has(int(b.id)) and int(pol.wd.realms[id].capital) != int(b.id))
			if own.is_empty():
				return "📜 Претензію склали… але маєтків, на які можна претендувати, не знайшли."
			var cb: Dictionary = own[randi() % own.size()]
			Paths.st().claims.append(int(cb.id))
			return "📜 У старих архівах «знайшлися» твої права на %s (%s). Тепер можна вимагати маєток." % [cb.name, name]
		"hook":
			if not Paths.st().hooks.has(id):
				Paths.st().hooks.append(id)
			return "📁 Є компромат! %s тепер дуже уважно тебе слухає." % pol.ruler_full(id)
		"sabotage":
			S.manpower = maxf(0.0, float(S.manpower) * (1.0 - 0.15 * (1.0 + Paths.bonus("sabotage"))))
			return "🔥 Склади й стайні %s згоріли «випадково». Військо держави поменшало." % name
	return ""


# ---------------------------------------------------------------- торговий дім

static func shop_cap() -> int:
	return 2 + Paths.level("trade")


static func shop_cost(kind: String) -> int:
	return int(int(SHOPS[kind].cost) * (1.0 - Paths.bonus("shop_cost")))


## Міста для майстерень: великі поселення неподалік героя (до 8).
static func shop_cities(wd: WorldData, hero: Vector2i) -> Array:
	var c := wd.baronies.filter(func(b): return b.type in ["city", "capital", "town", "port"])
	c.sort_custom(func(a, b): return Vector2(int(a.x), int(a.y)).distance_to(Vector2(hero)) < Vector2(int(b.x), int(b.y)).distance_to(Vector2(hero)))
	return c.slice(0, 8)


static func buy_shop(kind: String, city: Dictionary) -> String:
	var s := Paths.st()
	if s.shops.size() >= shop_cap():
		return "Більше майстерень не встежиш (%d). Розвивай шлях «Торговий дім»." % shop_cap()
	if s.shops.any(func(x): return int(x.city) == int(city.id) and x.kind == kind):
		return "Така майстерня в цьому місті вже твоя."
	var p := Player.ensure(Game.state)
	var c := shop_cost(kind)
	if int(p.gold) < c:
		return "Потрібно %d 💰." % c
	p.gold = int(p.gold) - c
	s.shops.append({"kind": kind, "city": int(city.id), "lvl": 1, "earned": 0, "last": 0, "paused": false})
	Paths.gain("trade", 60)
	return ""


static func upgrade_shop(i: int) -> String:
	var sh: Dictionary = Paths.st().shops[i]
	if int(sh.lvl) >= 3:
		return "Найвищий рівень."
	var c := shop_cost(sh.kind) * int(sh.lvl)
	var p := Player.ensure(Game.state)
	if int(p.gold) < c:
		return "Потрібно %d 💰." % c
	p.gold = int(p.gold) - c
	sh.lvl = int(sh.lvl) + 1
	Paths.gain("trade", 40)
	return ""


static func shop_income(pol: Politics, sh: Dictionary) -> int:
	var b: Dictionary = pol.wd.baronies[int(sh.city)]
	var S: Dictionary = pol.st(int(b.owner))
	var base := float(SHOPS[sh.kind].cost) * 0.012 * int(sh.lvl)
	base *= 0.6 + int(b.dev) * 0.1
	base *= clampf(float(S.get("stability", 60)) / 60.0, 0.4, 1.3)
	# жива економіка: дорожчий товар у місті — більший дохід майстерні; її товар додається на ринок
	var g: String = SHOPS[sh.kind].good
	base *= clampf(float(Economy.price(pol.wd, b, g)) / float(Economy.GOODS[g].base), 0.4, 2.5)
	return int(base * (1.0 + Paths.bonus("trade_income")))


# ---------------------------------------------------------------- військо

static func doctrine_power() -> float:
	var d: Dictionary = DOCTRINES.get(str(Paths.st().doctrine), DOCTRINES.shield)
	return float(d.power) * (1.0 + Paths.bonus("doctrine"))


static func set_doctrine(k: String) -> String:
	if k == "magic" and Paths.skill("lea") < 8:
		return "Магічний залп вимагає Вченості 8."
	Paths.st().doctrine = k
	return ""


static func sign_contract(pol: Politics, id: int) -> String:
	var s := Paths.st()
	if not s.contract.is_empty() and int(s.contract.until) > _day():
		return "Вже маєш контракт з %s." % pol.rname(int(s.contract.realm))
	if pol.is_demon(id):
		return "Демонам не служимо. Навіть за печиво."
	if Domain.side() >= 0 and pol.at_war(id, Domain.side()):
		return "Ця держава воює з твоїм сюзереном."
	if opinion(id) < 0:
		return "Вони тобі не довіряють (прихильність < 0)."
	s.contract = {"realm": id, "until": _day() + 30, "days": 0}
	Paths.gain("war", 30)
	return ""


static func contract_pay(pol: Politics) -> int:
	var s := Paths.st()
	if s.contract.is_empty():
		return 0
	var n: int = 20 + Army.count() / 2 + Domain.st().bands.size() * 10
	if not pol.wars_of(int(s.contract.realm)).is_empty():
		n = int(n * 1.5)
	return n


## Претензія: вимагати маєток (прихильність 70+ або компромат) або захопити силою.
static func press_claim(pol: Politics, bid: int, force: bool) -> String:
	var s := Paths.st()
	var B: Dictionary = pol.wd.baronies[bid]
	var R := int(B.owner)
	if Domain.st().towns.size() >= Domain.cap_towns():
		return "Титул не дозволяє більше поселень."
	if not force:
		var hooked: bool = s.hooks.has(R)
		if opinion(R) < 70 and not hooked:
			return "Правитель відмовляє. Потрібна прихильність 70+ або компромат."
		if hooked:
			s.hooks.erase(R)
		else:
			add_opinion(R, -20)
	else:
		var p := Player.ensure(Game.state)
		var mine := Army.power(p) + Army.hero_power(p) * 5
		for b in Domain.st().bands:
			mine += Domain.band_power(b)
		mine *= 1.0 + Paths.bonus("siege") + doctrine_power()
		var def := float(int(B.fort) * 140 + int(B.dev) * 70)
		if mine < def * randf_range(0.7, 1.2):
			for k in Army.st().troops.keys():
				Army.st().troops[k] = int(int(Army.st().troops[k]) * 0.7)
			add_opinion(R, -25)
			return "⚔️ Штурм %s відбито! Дружина втратила третину людей. (сила %d проти ~%d)" % [B.name, int(mine), int(def)]
		add_opinion(R, -40)
		Paths.on_victory()
		Paths.add_renown(30)
	var e := Domain.found(pol.wd, Vector2i(int(B.x), int(B.y)), true)
	if e != "":
		return e
	s.claims.erase(bid)
	Paths.add_prestige(60)
	Domain.add_merit(10)
	return ""


static func claim_war(pol: Politics, bid: int) -> String:
	var B: Dictionary = pol.wd.baronies[bid]
	var R := int(B.owner)
	var me := Domain.side()
	if int(Domain.st().title) < 3 or me < 0:
		return "Війну за претензію оголошує лише король (разом із союзником)."
	var w = pol.declare_war(me, R, int(pol.P.day), Rng.new(randi()), "претензія героя на %s" % B.name, bid)
	if w == null:
		return "Війну оголосити не вдалося (вже воюють або це неможливо)."
	Paths.st().claims.erase(bid)
	Paths.gain("war", 80)
	return ""


# ---------------------------------------------------------------- день

static func daily(pol: Politics) -> Array:
	_P = pol
	var s := Paths.st()
	var out: Array = []
	var p := Player.ensure(Game.state)
	var day := int(pol.P.day)
	# майстерні
	var earned := 0
	for sh in s.shops.duplicate():
		var b: Dictionary = pol.wd.baronies[int(sh.city)]
		var ow := int(b.owner)
		sh.paused = Domain.side() >= 0 and pol.at_war(ow, Domain.side())
		if sh.paused:
			if randf() < 0.03 * (1.0 - Paths.bonus("shop_safe")):
				s.shops.erase(sh)
				out.append("⚠️ %s конфіскувала твою %s у %s через війну!" % [pol.rname(ow), SHOPS[sh.kind].name.to_lower(), b.name])
			continue
		var g := shop_income(pol, sh)
		sh.earned = int(sh.earned) + g
		sh.last = g
		earned += g
	# торгові угоди
	for k in s.pacts.keys():
		var id := int(k)
		if bool(pol.st(id).get("dead", false)):
			s.pacts.erase(k)
			continue
		if Domain.side() >= 0 and pol.at_war(id, Domain.side()):
			s.pacts.erase(k)
			add_opinion(id, -10)
			out.append("📜 Угоду з %s розірвано: вони воюють з твоїм сюзереном." % pol.rname(id))
			continue
		if s.pacts[k] == "trade":
			earned += pact_income(id)
	if earned > 0:
		p.gold = int(p.gold) + earned
		Paths.add_stat("trade_earned", earned)
		Paths.gain("trade", 2 + earned / 60)
	# найманський контракт
	if not s.contract.is_empty():
		var cid := int(s.contract.realm)
		if Domain.side() >= 0 and pol.at_war(cid, Domain.side()):
			out.append("📜 Контракт з %s розірвано — вони стали ворогами твого сюзерена." % pol.rname(cid))
			s.contract = {}
		elif day > int(s.contract.until):
			Paths.add_renown(20)
			add_opinion(cid, 15)
			out.append("📜 Найманський контракт з %s завершено: +слава, +15 прихильності." % pol.rname(cid))
			s.contract = {}
		else:
			p.gold = int(p.gold) + contract_pay(pol)
			Paths.gain("war", 4 if pol.wars_of(cid).is_empty() else 10)
	# змови
	for sc in s.schemes.duplicate():
		var m := _scheme_day(pol, sc)
		if m != "":
			out.append(m)
	# щомісяця: компромат приносить золото, союзники — подарунки, прихильність повільно згасає
	if day % 30 == 0:
		if Paths.bonus("hook_gold") > 0 and not s.hooks.is_empty():
			var hg: int = 120 * s.hooks.size()
			p.gold = int(p.gold) + hg
			out.append("📁 «Добровільні пожертви» від правителів на гачку: +%d 💰." % hg)
		if Paths.bonus("ally_gift") > 0:
			var al: Array = s.pacts.keys().filter(func(k): return s.pacts[k] == "alliance")
			if not al.is_empty():
				p.gold = int(p.gold) + 250 * al.size()
				out.append("💍 Союзники надіслали дари: +%d 💰." % (250 * al.size()))
		for k in s.opinion.keys():
			var v := int(s.opinion[k])
			if not s.pacts.has(k) and v > 0:
				s.opinion[k] = v - 1
	for id in s.hooks:
		if Paths.bonus("hook_opinion") > 0 and opinion(int(id)) < int(Paths.bonus("hook_opinion")):
			s.opinion[str(id)] = int(Paths.bonus("hook_opinion"))
	return out
