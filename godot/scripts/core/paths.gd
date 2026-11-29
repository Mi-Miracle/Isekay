## v0.35 — «Шляхи життя» (як у Crusader Kings III): навички героя, п'ять шляхів розвитку з деревами перків,
## досвід за дії, престиж і слава, нагороди, амбіції (нескінченні орієнтири — війна, торгівля, дипломатія,
## інтриги, гільдія або все разом) і сюжетні арки за мотивами аніме й манґи (події з вибором, як у CK3).
## Стан: Game.state.paths = {focus, xp{}, perks[], prestige, renown, awards[], story{}, pending[], ev_day, seen{}, stats{},
##   opinion{}, cool{}, pacts{}, schemes[], claims[], hooks[], shops[], doctrine, contract{}, peaks[]}.
class_name Paths
extends RefCounted

const SKILLS := {
	"dip": {"name": "Дипломатія", "icon": "🕊️"},
	"mar": {"name": "Військо", "icon": "⚔️"},
	"ste": {"name": "Управління", "icon": "📒"},
	"int": {"name": "Інтриги", "icon": "🗡️"},
	"lea": {"name": "Вченість", "icon": "📚"},
}

## Досвід, потрібний для рівнів шляху 1..9 (кожен рівень — 1 очко перка).
const LEVELS := [100, 250, 450, 700, 1000, 1400, 1900, 2500, 3200]

## П'ять шляхів, у кожного три гілки по три перки. Перк гілки відкривається, коли взято попередній.
## fx — ключ ефекту й величина (сумується в bonus()).
const PATHS := {
	"war": {"name": "Полководець", "icon": "⚔️", "skill": "mar", "color": Color("#e0605a"), "desc": "Битви, загони, завоювання. Від сотника до Великого Генерала.",
		"branches": [
			["Стратег", [["tactician", "Тактик", "Доктрини бою вдвічі сильніші", {"doctrine": 1.0}], ["logistics", "Логістика", "+20% до ліміту дружини", {"army_cap": 0.2}], ["grand_general", "Великий генерал", "Загони +20% сили", {"band_power": 0.2}]]],
			["Лицар", [["drillmaster", "Муштра", "+25% до набору в гарнізони", {"levy": 0.25}], ["banner", "Під прапором", "+10% сили загонів, +2 заслуги за перемогу", {"band_power": 0.1, "merit_win": 2}], ["living_legend", "Жива легенда", "+50% слави від усього", {"renown_gain": 0.5}]]],
			["Завойовник", [["claimant", "Претендент", "Претензії фабрикуються вдвічі швидше", {"claim_speed": 1.0}], ["siegecraft", "Облоговий майстер", "+30% сили при захопленні маєтків", {"siege": 0.3}], ["conqueror", "Завойовник", "Захоплені маєтки дають +50% престижу", {"prestige_gain": 0.5}]]],
		]},
	"trade": {"name": "Торговий дім", "icon": "💰", "skill": "ste", "color": Color("#ffd36e"), "desc": "Майстерні, торгові угоди й каравани. Золото — теж армія.",
		"branches": [
			["Майстерні", [["artisan", "Цехмайстер", "+20% доходу майстерень", {"trade_income": 0.2}], ["cheap_build", "Свої будівельники", "Майстерні на 25% дешевші", {"shop_cost": 0.25}], ["guildmaster", "Голова цеху", "+30% доходу майстерень", {"trade_income": 0.3}]]],
			["Каравани", [["caravaneer", "Караванник", "Торгові угоди дають +40% доходу", {"pact_income": 0.4}], ["safe_roads", "Безпечні шляхи", "Майстерні рідше конфіскують у війну", {"shop_safe": 0.5}], ["spice_road", "Шовковий шлях", "+1 торгова угода понад ліміт", {"pact_slots": 1}]]],
			["Лихвар", [["tax_farmer", "Відкупник", "+15% золота з власних поселень", {"tax": 0.15}], ["banker", "Банкір", "Скарбниця приносить 1% на день", {"interest": 0.01}], ["golden_tongue", "Золотий язик", "Подарунки на 50% дієвіші", {"gift": 0.5}]]],
		]},
	"diplo": {"name": "Дипломат", "icon": "🕊️", "skill": "dip", "color": Color("#7ad0ff"), "desc": "Посли, союзи, шлюби й мир. Перемога без жодного меча.",
		"branches": [
			["Посол", [["envoy", "Красномовство", "Посли успішніші на 25%", {"envoy": 0.25}], ["charming", "Чарівність", "+50% до прихильності від усього", {"opinion_gain": 0.5}], ["voice", "Голос королів", "Відкриває союзи на рівних", {"alliance": 1}]]],
			["Сват", [["matchmaker", "Сват", "Шлюбні союзи дешевші", {"marriage": 0.5}], ["family_ties", "Кровні узи", "Союзники щомісяця дарують золото", {"ally_gift": 1}], ["dynast", "Династ", "+30% престижу", {"prestige_gain": 0.3}]]],
			["Миротворець", [["mediator", "Посередник", "Мирні переговори вдвічі успішніші", {"peace": 1.0}], ["neutral", "Нейтралітет", "Інтриги проти тебе розкриваються вдвічі частіше", {"counter": 1.0}], ["peacemaker", "Батько миру", "Кожен мир — +3 заслуги й нагорода", {"peace_merit": 3}]]],
		]},
	"intrigue": {"name": "Тіньовий майстер", "icon": "🗡️", "skill": "int", "color": Color("#c9a0ff"), "desc": "Чутки, шпигуни, шантаж і змови. Хто знає таємниці — той править.",
		"branches": [
			["Шпигун", [["spy", "Шпигун", "+25% сили змов", {"scheme_power": 0.25}], ["shadows", "Тіні", "Змови вдвічі рідше розкривають", {"scheme_secret": 0.5}], ["web", "Павутина", "+1 одночасна змова", {"scheme_slots": 1}]]],
			["Інтриган", [["rumors", "Пліткар", "Чутки б'ють удвічі сильніше", {"rumor": 1.0}], ["blackmail", "Шантажист", "Компромат приносить золото щомісяця", {"hook_gold": 1}], ["puppeteer", "Ляльковод", "Компромат змушує правителів слухатись (+40 прихильності)", {"hook_opinion": 40}]]],
			["Тіньовий лорд", [["thief_lord", "Король злодіїв", "Гільдія злодіїв +50% доходу", {"thief": 0.5}], ["saboteur", "Диверсант", "Диверсії вдвічі руйнівніші", {"sabotage": 1.0}], ["mastermind", "Геній за шахівницею", "+50% сили змов і +1 змова", {"scheme_power": 0.5, "scheme_slots": 1}]]],
		]},
	"guild": {"name": "Легенда гільдії", "icon": "📋", "skill": "lea", "color": Color("#a8f0c0"), "desc": "Квести, підземелля, монстри й нагороди. Шлях авантюриста до S-рангу і далі.",
		"branches": [
			["Мисливець", [["hunter", "Мисливець на монстрів", "+30% слави за перемоги", {"renown_gain": 0.3}], ["bounty", "Мисливець за головами", "+40 💰 за кожен квест гільдії", {"guild_gold": 40}], ["slayer", "Драконобій", "Боси дають +5 престижу", {"boss_prestige": 5}]]],
			["Шукач скарбів", [["delver", "Нишпорка", "+30 💰 за кожне підземелля", {"dungeon_gold": 30}], ["lucky", "Везунчик", "Випадкові події частіше добрі", {"luck": 1}], ["treasure_lord", "Скарбошукач", "+60 💰 за підземелля", {"dungeon_gold": 60}]]],
			["Наставник", [["mentor", "Наставник", "Герої з'являються частіше", {"hero_chance": 0.5}], ["academy", "Академія", "+50% досвіду всіх шляхів", {"xp_all": 0.5}], ["sage", "Мудрець", "+3 до всіх навичок", {"all_skills": 3}]]],
		]},
}

## Дії → досвід шляхів.
const NOTE_XP := {"kill": ["guild", 2], "dungeon": ["guild", 40], "guild": ["guild", 35], "guild_reg": ["guild", 20], "town": ["diplo", 3]}

## Амбіції — орієнтири, а не фінал: гра нескінченна. Кожна амбіція має рівні; досягнув — ціль подвоюється.
## Можна йти всіма шляхами одночасно.
const PEAKS := {
	"conqueror": {"name": "Завойовник", "icon": "⚔️", "path": "war", "desc": "Поселення, перемоги, баронства."},
	"merchant": {"name": "Торгова імперія", "icon": "💰", "path": "trade", "desc": "Майстерні, каравани, торговий прибуток."},
	"peacemaker": {"name": "Голуб миру", "icon": "🕊️", "path": "diplo", "desc": "Дружні держави, союзи, укладені миру."},
	"shadow": {"name": "Тіньовий володар", "icon": "🗡️", "path": "intrigue", "desc": "Компромат, вдалі змови, сила злодіїв."},
	"legend": {"name": "Легенда гільдії", "icon": "📋", "path": "guild", "desc": "Квести, підземелля, нагороди, слава."},
	"islander": {"name": "Володар хвиль", "icon": "🏝️", "path": "trade", "desc": "Острів, острівні поселення, жителі острова."},
}

const AWARDS := {
	"first_blood": ["🩸", "Перша кров", "Перша перемога загону чи дружини"],
	"iron_banner": ["🚩", "Залізний прапор", "10 перемог у боях"],
	"general_star": ["🌟", "Зоря генерала", "25 перемог у боях"],
	"merchant_seal": ["⚖️", "Печатка купця", "Перша майстерня"],
	"golden_jug": ["🏺", "Золотий глечик", "10 000 💰 торгового прибутку"],
	"silk_road": ["🐫", "Шовкова нитка", "3 торгові угоди одночасно"],
	"dove": ["🕊️", "Білий голуб", "Перший укладений мир"],
	"friend_kings": ["🤝", "Друг королів", "3 держави з прихильністю 60+"],
	"ring_alliance": ["💍", "Перстень союзу", "Перший союз чи шлюбний союз"],
	"black_cat": ["🐈‍⬛", "Чорний кіт", "Перша вдала змова"],
	"chess_master": ["♟️", "Майстер шахівниці", "10 вдалих змов"],
	"guild_medal": ["🎖️", "Медаль гільдії", "Ранг гільдії B"],
	"s_rank": ["🏅", "Знак S-рангу", "Ранг гільдії S"],
	"delver": ["🕳️", "Глибинний нишпорка", "10 пройдених підземель"],
	"baron_ring": ["💠", "Баронський перстень", "Титул барона"],
	"ducal_crown": ["👑", "Герцогська корона", "Титул герцога"],
	"bread_crown": ["🍞", "Хлібна корона", "500 жителів у землях"],
	"story_war": ["⚔️", "Меч Великого Генерала", "Пройдено арку «Шлях генерала»"],
	"story_trade": ["🦊", "Хвіст лисиці-богині", "Пройдено арку «Лисиця і монета»"],
	"story_diplo": ["📜", "Печатка реаліста", "Пройдено арку «Реаліст на троні»"],
	"story_intrigue": ["🎭", "Маска короля", "Пройдено арку «Шахова партія тіней»"],
	"story_guild": ["✨", "Квітка, що пам'ятає", "Пройдено арку «Після походу героїв»"],
	"island_lord": ["🏝️", "Ключ від острова", "Отримано власний острів"],
	"dragon_tax": ["🐉", "Податківець драконів", "Допоміг(ла) дракону задекларувати скарб"],
	"island_crown": ["🌊", "Корона хвиль", "Проголошено Острівне королівство"],
	"caravan_lord": ["🐪", "Пан караванів", "3 власні каравани"],
	"market_shark": ["🦈", "Ринкова акула", "50 000 💰 торгового прибутку"],
}


# ---------------------------------------------------------------- стан

static func st() -> Dictionary:
	if not (Game.state.get("paths") is Dictionary):
		Game.state.paths = {}
	var s: Dictionary = Game.state.paths
	if not s.has("focus"):
		s.focus = "war"
	for k in ["xp", "story", "seen", "stats", "opinion", "cool", "pacts", "contract"]:
		if not (s.get(k) is Dictionary):
			s[k] = {}
	for k in ["perks", "awards", "pending", "schemes", "claims", "hooks", "shops", "peaks"]:
		if not (s.get(k) is Array):
			s[k] = []
	for k in PATHS:
		s.xp[k] = int(s.xp.get(k, 0))
	for k in ["prestige", "renown"]:
		s[k] = int(s.get(k, 0))
	s.ev_day = int(s.get("ev_day", -99))
	if not s.has("doctrine"):
		s.doctrine = "shield"
	return s


static func stat(k: String) -> int:
	return int(st().stats.get(k, 0))


static func add_stat(k: String, n := 1) -> void:
	st().stats[k] = stat(k) + n


## Рівень шляху (0..9) — скільки порогів досвіду пройдено.
static func level(path: String) -> int:
	var x := int(st().xp.get(path, 0))
	var n := 0
	for t in LEVELS:
		if x >= t:
			n += 1
	return n


static func next_xp(path: String) -> int:
	var l := level(path)
	return LEVELS[l] if l < LEVELS.size() else -1


static func perks_in(path: String) -> int:
	var n := 0
	for br in PATHS[path].branches:
		for pk in br[1]:
			if st().perks.has(pk[0]):
				n += 1
	return n


static func points(path: String) -> int:
	return level(path) - perks_in(path)


static func has(perk: String) -> bool:
	var s = Game.state.get("paths")
	return s is Dictionary and s.get("perks", []).has(perk)


static func perk_def(perk: String) -> Array:
	for p in PATHS:
		for br in PATHS[p].branches:
			for pk in br[1]:
				if pk[0] == perk:
					return pk
	return []


## Сума ефекту key з усіх взятих перків (+ доктрина бою для band_power).
static func bonus(key: String) -> float:
	var s = Game.state.get("paths")
	if not (s is Dictionary):
		return 0.0
	var n := 0.0
	for perk in s.get("perks", []):
		var d := perk_def(str(perk))
		if not d.is_empty():
			n += float(d[3].get(key, 0.0))
	return n


## Перк можна взяти, якщо є очко шляху і взято попередній перк у гілці.
static func can_take(path: String, bi: int, pi: int) -> String:
	var br: Array = PATHS[path].branches[bi]
	var pk: Array = br[1][pi]
	if st().perks.has(pk[0]):
		return "Вже взято."
	if pi > 0 and not st().perks.has(br[1][pi - 1][0]):
		return "Спершу — «%s»." % br[1][pi - 1][1]
	if points(path) <= 0:
		return "Потрібне очко шляху (рівень %d → %d: %d досвіду)." % [level(path), level(path) + 1, next_xp(path)]
	return ""


static func take(path: String, bi: int, pi: int) -> String:
	var e := can_take(path, bi, pi)
	if e != "":
		return e
	st().perks.append(PATHS[path].branches[bi][1][pi][0])
	return ""


static func gain(path: String, n: int) -> void:
	if not PATHS.has(path) or n <= 0:
		return
	var mul := 1.0 + bonus("xp_all") + (0.25 if str(st().focus) == path else 0.0)
	st().xp[path] = int(st().xp[path]) + int(n * mul)


static func add_prestige(n: int) -> void:
	st().prestige = int(st().prestige) + int(n * (1.0 + bonus("prestige_gain")))


static func add_renown(n: int) -> void:
	st().renown = int(st().renown) + int(n * (1.0 + bonus("renown_gain")))


## Навичка героя: база 4 + рівень відповідного шляху + перки + рівень героя / 8.
static func skill(k: String) -> int:
	var n := 4 + int(bonus("all_skills"))
	for p in PATHS:
		if PATHS[p].skill == k:
			n += level(p) + perks_in(p)
	var pl := Player.ensure(Game.state)
	n += int(pl.get("lvl", 1)) / 8
	if k == "mar":
		n += int(Domain.st().title)
	return n


## Хук на Saga.note: квести, підземелля, вбивства, відвідини міст дають досвід шляхів і бонуси перків.
static func on_note(kind: String, data: Dictionary = {}) -> void:
	if not NOTE_XP.has(kind):
		return
	gain(NOTE_XP[kind][0], int(NOTE_XP[kind][1]))
	var p := Player.ensure(Game.state)
	match kind:
		"guild":
			add_stat("quests")
			p.gold = int(p.gold) + int(bonus("guild_gold"))
			add_renown(3)
		"dungeon":
			add_stat("dungeons")
			p.gold = int(p.gold) + int(bonus("dungeon_gold"))
			add_renown(5)
		"kill":
			if bool(data.get("boss", false)):
				add_prestige(int(bonus("boss_prestige")))
				add_renown(4)
				gain("guild", 15)


## Перемога в бою (загін чи дружина): досвід війни, заслуги, слава.
static func on_victory(n := 1) -> void:
	add_stat("battles", n)
	gain("war", 25 * n)
	add_renown(2 * n)
	if bonus("merit_win") > 0:
		Domain.add_merit(int(bonus("merit_win")) * n)


# ---------------------------------------------------------------- вершини й нагороди

static func amb_tier(key: String) -> int:
	return int(st().get("amb", {}).get(key, 0))


static func peak_progress(key: String) -> Array:
	var d := Domain.st()
	var m := 1 << amb_tier(key)
	var parts: Array = []
	match key:
		"conqueror":
			parts = [[d.towns.size(), 3 * m, "поселень"], [stat("battles"), 10 * m, "перемог"], [d.baronies.size(), m, "баронств"]]
		"merchant":
			parts = [[st().shops.size() + Economy.st().cvs.size(), 2 * m, "майстерень і караванів"], [stat("trade_earned"), 10000 * m, "💰 прибутку"]]
		"peacemaker":
			var friends := 0
			for k in st().opinion:
				if int(st().opinion[k]) >= 60:
					friends += 1
			parts = [[friends, 2 * m, "друзів-держав"], [st().pacts.size(), m, "угод і союзів"], [stat("peace"), m, "мирів"]]
		"shadow":
			parts = [[st().hooks.size(), 2 * m, "компроматів"], [stat("schemes_ok"), 4 * m, "вдалих змов"]]
		"legend":
			parts = [[stat("quests"), 10 * m, "квестів гільдії"], [stat("dungeons"), 4 * m, "підземель"], [int(st().renown), 150 * m, "слави"]]
		"islander":
			var pop := 0
			var its: Array = Island.towns(Game.world) if Game.world != null else []
			for t in its:
				pop += int(t.pop)
			parts = [[1 if Island.owned() else 0, 1, "острів"], [Island.towns(Game.world).size() if Game.world != null else 0, 2 * m, "поселень на острові"], [pop, 60 * m, "жителів острова"]]
	return parts


static func peak_value(key: String) -> float:
	var parts := peak_progress(key)
	if parts.is_empty():
		return 0.0
	var s := 0.0
	for p in parts:
		s += clampf(float(p[0]) / float(p[1]), 0.0, 1.0)
	return s / parts.size()


static func give_award(id: String) -> String:
	if st().awards.has(id) or not AWARDS.has(id):
		return ""
	st().awards.append(id)
	add_prestige(25)
	return "🎖️ Нагорода: %s %s — %s! (+престиж)" % [AWARDS[id][0], AWARDS[id][1], AWARDS[id][2]]


static func _check_awards() -> Array:
	var out: Array = []
	var d := Domain.st()
	var g := Guild.rank_i(Guild.state())
	var friends := 0
	for k in st().opinion:
		if int(st().opinion[k]) >= 60:
			friends += 1
	var conds := {
		"first_blood": stat("battles") >= 1, "iron_banner": stat("battles") >= 10, "general_star": stat("battles") >= 25,
		"merchant_seal": not st().shops.is_empty(), "golden_jug": stat("trade_earned") >= 10000,
		"silk_road": st().pacts.values().filter(func(x): return x == "trade").size() >= 3,
		"dove": stat("peace") >= 1, "friend_kings": friends >= 3, "ring_alliance": st().pacts.values().has("alliance"),
		"black_cat": stat("schemes_ok") >= 1, "chess_master": stat("schemes_ok") >= 10,
		"guild_medal": g >= 4, "s_rank": g >= 6, "delver": stat("dungeons") >= 10,
		"baron_ring": int(d.title) >= 1, "island_lord": Island.owned(), "caravan_lord": Economy.st().cvs.size() >= 3, "market_shark": stat("trade_earned") >= 50000, "ducal_crown": int(d.title) >= 2, "bread_crown": Domain.total_pop() >= 500,
	}
	for k in conds:
		if conds[k]:
			var m := give_award(k)
			if m != "":
				out.append(m)
	if not (st().get("amb") is Dictionary):
		st().amb = {}
	for k in PEAKS:
		if peak_value(k) >= 1.0:
			var t := amb_tier(k) + 1
			st().amb[k] = t
			add_prestige(60 * t)
			out.append("🌟 Амбіцію «%s %s» досягнуто — рівень %d! Барди складають пісню, а нова ціль уже вдвічі більша." % [PEAKS[k].icon, PEAKS[k].name, t])
	return out


# ---------------------------------------------------------------- день

## Щоденний хід: досвід зосередження, події, нагороди, торгівля, змови, дипломатія (Ventures).
static func daily(pol: Politics) -> Array:
	var s := st()
	var day := int(pol.P.day)
	var out: Array = []
	gain(str(s.focus), 6)
	if bonus("interest") > 0 and int(Domain.st().treasury) > 0:
		Domain.st().treasury = int(Domain.st().treasury) + int(int(Domain.st().treasury) * minf(0.01, bonus("interest")))
	out.append_array(Ventures.daily(pol))
	out.append_array(_check_awards())
	# сюжет: черговий розділ, коли рівень шляху дозволяє; або випадкова подія
	# острів у тумані — раз, коли герой уже на ногах (від 90-го дня й 10 рівня)
	if s.pending.is_empty() and not Island.owned() and not s.seen.has("r_island") and Island.cx >= 0 and day >= 90 and int(Player.ensure(Game.state).lvl) >= 10:
		s.pending.append("r_island")
		s.ev_day = day
	if s.pending.is_empty() and day - int(s.ev_day) >= 4:
		var ev := PathsData.next_story(s)
		if ev.is_empty() and randf() < 0.12:
			ev = PathsData.random_event(s)
		if not ev.is_empty():
			s.pending.append(str(ev.id))
			s.ev_day = day
	return out


## Застосувати наслідки вибору в події. Повертає короткий підсумок.
static func apply(fx: Dictionary) -> String:
	var p := Player.ensure(Game.state)
	var bits: Array = []
	for k in fx:
		var v = fx[k]
		match str(k):
			"gold":
				p.gold = maxi(0, int(p.gold) + int(v))
				bits.append("%+d 💰" % int(v))
			"prestige":
				add_prestige(int(v))
				bits.append("%+d престижу" % int(v))
			"renown":
				add_renown(int(v))
				bits.append("%+d слави" % int(v))
			"merit":
				Domain.add_merit(int(v))
				bits.append("%+d ⭐" % int(v))
			"treasury":
				Domain.st().treasury = maxi(0, int(Domain.st().treasury) + int(v))
				bits.append("%+d у скарбницю" % int(v))
			"happy":
				for t in Domain.towns():
					t.happy = clampi(int(t.happy) + int(v), 0, 100)
				bits.append("%+d настрою жителів" % int(v))
			"pop":
				var t0 := Domain.cur()
				if not t0.is_empty():
					t0.incoming = int(t0.incoming) + int(v)
					bits.append("+%d поселенців" % int(v))
			"liege_opinion":
				var sd := Domain.side()
				if sd >= 0:
					Ventures.add_opinion(sd, int(v))
					bits.append("%+d прихильності сюзерена" % int(v))
			"hero":
				var h := Orgs._new_hero(str(v), randi())
				bits.append("новий герой: %s" % h.name)
			"award":
				var m := give_award(str(v))
				if m != "":
					bits.append(m)
			"focus":
				st().focus = str(v)
			"island_offer":
				bits.append(Island.accept_offer(Game.world))
			"island":
				var e := Island.grant(Game.world)
				bits.append("🏝️ острів «%s» тепер твій! Пливи туди з будь-якої гавані" % Island.name_of() if e == "" else e)
			_:
				if str(k).begins_with("xp_"):
					gain(str(k).substr(3), int(v))
					bits.append("+%d досвіду «%s»" % [int(v), PATHS[str(k).substr(3)].name])
	return ", ".join(PackedStringArray(bits))
