## Поселення, яким можна ходити: площа з фонтаном, будівлі закладів навколо, мешканці й герої.
## WASD — рух, ЛКМ — іти сюди, E — увійти до закладу / поговорити, Esc або брама внизу — вийти.
class_name Town
extends Node2D

signal finished

const TILE := 32.0
const HERO_R := 10.0

const VILLAGER_LINES := [
	"Кажуть, у підземеллі біля нас бос — справжній красень. Страшний красень.",
	"Податки знову підняли. На пиріжки, мабуть.",
	"Ти ісекайник? У нас їх тут щотижня. Один навіть нормальний був.",
	"Вантажівку бачив? Я — ні. І слава Люмі.",
	"Гільдія шукає сміливців. Платять мало, зате весело.",
	"Король хороший. Ну, принаймні корона в нього блискуча.",
	"Не ходи вночі за браму. Там... ну, темно.",
	"Мій кіт розуміє людську мову. Просто ігнорує.",
	"Чув, у таверні сьогодні суп. Учора теж був суп. Це той самий суп.",
	"Коваль каже, його мечі найкращі. Мечі кажуть інакше.",
	"Учора тут пройшов герой. Розбив усі глечики. Шукав, каже, сердечка.",
	"Я теж колись був авантюристом. Потім мені в коліно влучила стріла. Тепер я продаю ріпу.",
	"Не говори з тим дідом біля фонтана. Він дає квести за три мідяки і цілий день їх пояснює.",
	"Кажуть, богиня Люмі колись загубила свою шкарпетку. Шукає досі. Якщо знайдеш — не віддавай задешево.",
	"У нас слиз завівся в льосі. Ми назвали його Петром. Він тепер член родини.",
	"Мій син хоче стати героєм. Я хочу, щоб він став бухгалтером. Компроміс — бухгалтер гільдії.",
	"Ти чого так дивишся? У мене над головою немає знаку оклику. Квестів не роздаю!",
	"Купи в мене кавун. Він магічний. Ну, він круглий. Це вже майже магія.",
	"Дракона бачили над горами! Або це був дуже великий голуб. Ми досі сперечаємось.",
	"Наш староста каже, що все під контролем. Наш староста щойно втік від гусака.",
	"Якщо побачиш у підземеллі скриню з зубами — це не скриня. Повір. Мій кум уже не перевірить.",
	"Ісекайники завжди питають, де тут гільдія. А потім питають, де тут туалет. В такому порядку.",
	"Кажуть, якщо тричі сказати «Люмі» в дзеркало — вона прийде і попросить позичити грошей.",
	"Хліб подорожчав. Кажуть, це через політику королівства. Я думаю, через пекаря.",
	"Ти той самий герой, що врятував сусіднє село? Ні? Тоді хоч допоможи курей зловити.",
	"Бард у таверні знову співає про героя. Співає погано, але з душею. Особливо фальшиві ноти.",
	"Я не плітку тобі кажу, а важливу новину: в мельника кіт став мером.",
	"Тихіше! Тут поруч живе відьма. Вона робить найкращі пиріжки. І трохи проклинає.",
]

const ICONS := {
	"Гільдія": "📋", "Таверна": "🍺", "Крамниця": "🛒", "Кузня": "⚒️", "Алхімік": "⚗️", "Наставник": "🎓",
	"Храм": "⛪", "Арена": "🏟️", "Двір": "👑", "Ринок": "💰", "Стайня": "🐴", "Маєтки": "🏠", "Магічна лавка": "🔮",
	"Колізей": "🏛️", "Староста": "🧓", "Гавань": "⚓", "Ратуша": "🏛️", "Шахта": "⛏️", "Мій дім": "🏠", "Мої землі": "🏰",
	"Дім": "🏠", "Город": "🌱", "Скриня": "🧰", "Кухня": "🍳", "Бібліотека": "📚", "Майстерня": "🔨", "Алхімічна лабораторія": "⚗️",
	"Оранжерея": "🌱", "Льох": "🛢️", "Садиба": "🏰", "Ферма": "🌾", "Лісопильня": "🪵", "Каменоломня": "🪨", "Корчма": "🍺",
	"Торжок": "💰", "Каплиця Люмі": "⛪", "Казарма": "🛡️", "Лісоповал": "🪵", "Мисливська заимка": "🏹", "Житловий квартал": "🏘️",
	"Гільдія авантюристів": "⚔️", "Гільдія злодіїв": "🗝️", "Торгова гільдія": "⚖️", "Командорство ордену": "🗡️",
	"Ліжко": "🛏️", "Камін": "🔥", "Шафа": "🚪", "Кухонна піч": "🍳", "Робочий стіл": "🗄️", "Верстак": "🔨", "Ювелірний стіл": "💍",
	"Алхімічний стіл": "⚗️", "Колиска": "👶", "Контора": "🗄️", "Рибальня": "🐟", "Рудня": "⛏️", "Комора": "🏚️", "Мури": "🧱",
	"Стіл управителя": "📜", "Мапа володінь": "🗺️", "Скарбниця": "💰", "Трон": "👑", "Погріб": "🛢️", "Курник": "🐔", "Пасіка": "🐝", "Тренувальний двір": "🎯", "Вольєр": "🐾",
}

var world
var b: Dictionary
var W := 34
var H := 24
var buildings: Array = []     # {name, rect: Rect2i, door: Vector2i, color}
var plaza := Rect2i()
var gate := Vector2i()
var trees: Array = []
var npcs: Array = []
var hero: Hero
var cam: Camera2D
var map_layer: Node2D
var ent_layer: Node2D
var daylight: CanvasModulate
var done := false
var _near: Dictionary = {}
var _bubble := {"text": "", "pos": Vector2.ZERO, "t": 0.0}
var _path: Array = []
var realm_col := Color.WHITE
## v0.29: «town» — поселення; «home» — власне подвір'я з домом і городом; «land» — свої землі з поселенцями.
var mode := "town"
var fields: Array = []         # Rect2i — грядки (дім) або лани (землі)
var huts: Array = []           # Rect2i — хати поселенців (без входу)
var walled := false            # кам'яні мури по краю (міста, столиці, фортеці)
var props: Array = []          # [вид, Vector2 px] — ліхтарі, лавки, бочки, ящики, клумби, вози
var chimneys: Array = []       # позиції димарів (заповнює MapLayer, дим малює AnimLayer)
var zones: Array = []          # v0.34: [{kind, name, rect: Rect2i}] — квартали земель (житло, ремесла, поля, ліс, копальні)
var decor: Array = []          # v0.34: [вид, Vector2 px, k] — каміння, колоди, вулики, кури, опудала, ставок…
var walls_in: Array = []       # v0.34: Rect2i — внутрішні стіни, ставки (непрохідні)
var anim_layer: Node2D
var _bg_t := 0.0


func setup(w, barony: Dictionary, m := "town") -> void:
	world = w
	b = barony
	mode = m
	Audio.music("town" if mode == "town" else "home")
	Audio.sfx("door")
	realm_col = world.wd.realms[b.owner].color
	if mode == "home":
		var lvl := int(Estate.house().get("lvl", 0))
		W = 30 + lvl * 3
		H = 22 + lvl * 2
		realm_col = Color("#e05a9a")
		_layout_home()
		_make_props()
		return
	if mode == "interior":
		var lvl2 := int(Estate.house().get("lvl", 0))
		W = 20 + lvl2 * 2
		H = 14 + mini(lvl2, 2)
		realm_col = Color("#c04a7a")
		_layout_interior()
		return
	if mode == "manor":
		var tr := int(Estate.land().get("tier", 0))
		W = 16 + tr * 2
		H = 12 + mini(tr, 2)
		realm_col = Color("#c04a7a")
		_layout_manor()
		return
	if mode == "land":
		var tier := int(Estate.land().get("tier", 0))
		W = 52 + tier * 8
		H = 38 + tier * 5
		realm_col = Color("#c9a26a")
		_layout_land()
		_make_props()
		return
	match b.type:
		"village":
			W = 28
			H = 20
		"capital":
			W = 46
			H = 32
		"city":
			W = 40
			H = 28
		_:
			W = 34
			H = 24
	walled = b.type in ["city", "capital", "fortress"]
	_layout()
	_make_props()


func _layout() -> void:
	var rng := Rng.new((int(b.id) * 7919 + 17) & Rng.M32)
	var pw := int(W * 0.32)
	var ph := int(H * 0.3)
	plaza = Rect2i(W / 2 - pw / 2, H / 2 - ph / 2 - 1, pw, ph)
	gate = Vector2i(W / 2, H - 1)
	var names: Array = Defs.SETTLEMENT[b.type].services.duplicate()
	if not names.has("Двір") and not names.has("Староста"):
		names.push_front("Ратуша")
	if b.type == "mine":
		names.append("Шахта")
	if not names.has("Гавань") and Travel.is_harbor(world.wd, b):
		names.append("Гавань")
	if not names.has("Маєтки") and b.type in ["town", "city", "capital", "port"]:
		names.append("Маєтки")
	var bw := 7 if b.type == "capital" else 6
	var bh := 5 if b.type == "capital" else 4
	# слоти навколо площі: верхній ряд, ліва й права колони, нижні кути (не на головній дорозі)
	var slots: Array = []
	var gap := 2
	var x := 2
	while x + bw < W - 1:
		slots.append(Vector2i(x, plaza.position.y - bh - gap))
		x += bw + 1
	var y := plaza.position.y
	while y + bh < H - 3:
		slots.append(Vector2i(plaza.position.x - bw - gap, y))
		slots.append(Vector2i(plaza.end.x + gap, y))
		y += bh + 2
	x = 2
	while x + bw < W - 1:
		var sx := Vector2i(x, plaza.end.y + gap + 1)
		if absi(x + bw / 2 - W / 2) > bw / 2 + 2 and sx.y + bh < H - 1:
			slots.append(sx)
		x += bw + 1
	slots = slots.filter(func(s): return s.x >= 1 and s.y >= 1 and s.x + bw <= W - 1 and s.y + bh <= H - 2)
	# ближчі до площі — першими
	var pc := Vector2(plaza.get_center())
	slots.sort_custom(func(a, c): return Vector2(a).distance_to(pc) < Vector2(c).distance_to(pc))
	var used: Array = []
	for n in names:
		var placed := false
		for s in slots:
			var r := Rect2i(s, Vector2i(bw, bh))
			var ok := not r.grow(1).intersects(plaza)
			for u in used:
				if r.grow(1).intersects(u):
					ok = false
					break
			if ok:
				used.append(r)
				var hue: Color = [Color("#f4ead8"), Color("#efe2cf"), Color("#e8dcc8"), Color("#f1e6e0")][rng.rangei(0, 3)]
				buildings.append({"name": n, "rect": r, "door": Vector2i(r.position.x + bw / 2, r.end.y), "wall": hue})
				placed = true
				break
		if not placed:
			break
	for i in 40:
		var t := Vector2i(rng.rangei(1, W - 2), rng.rangei(1, H - 3))
		if _walkable_tile(t) and not plaza.grow(2).has_point(t) and absi(t.x - W / 2) > 2:
			trees.append(t)
	var n_npc := 4 + int(b.dev)
	for i in n_npc:
		npcs.append(_make_npc(rng, false, {}))
	for h in world.pol.P.heroes:
		if h.alive and int(h.node) == int(b.id) and h.path.is_empty():
			npcs.append(_make_npc(rng, true, h))


## Подвір'я (v0.34): дім угорі з ґанком, кам'яна стежка до хвіртки, криниця, обгороджений город,
## прибудови з власним виглядом (курник з курми, вулики, манекени…), сад, ставок у садибі, фонтан у маєтку.
func _layout_home() -> void:
	var h := Estate.house()
	var rng := Rng.new((int(b.id) * 104729 + 5) & Rng.M32)
	gate = Vector2i(W / 2, H - 1)
	var lvl := int(h.get("lvl", 0))
	var main := Rect2i(W / 2 - 4 - lvl / 2, 2, 8 + lvl, 5 + mini(lvl, 2))
	buildings.append({"name": "Дім", "rect": main, "door": Vector2i(main.position.x + main.size.x / 2, main.end.y), "wall": Color("#f4ead8"), "kind": "house", "lvl": lvl})
	# криниця ліворуч від стежки
	plaza = Rect2i(W / 2 - 7, main.end.y + 2, 2, 2)
	# прибудови: дві ліворуч угорі, решта — колонкою праворуч
	var spots := [Vector2i(2, 2), Vector2i(2, 7), Vector2i(W - 8, 2), Vector2i(W - 8, 7), Vector2i(W - 8, 12), Vector2i(W - 8, 17)]
	var si := 0
	for k in h.get("annex", []):
		if not Estate.ANNEXES.has(k) or si >= spots.size():
			continue
		var r := Rect2i(spots[si], Vector2i(6, 4))
		si += 1
		buildings.append({"name": Estate.ANNEXES[k].name, "rect": r, "door": Vector2i(r.position.x + 3, r.end.y), "wall": Color("#efe2cf"), "kind": "annex_" + str(k)})
		match str(k):
			"coop":
				for i in 4:
					decor.append(["chicken", (Vector2(r.position.x + 0.8 + i * 1.3, r.end.y + 1.6 + (i % 2) * 0.5)) * TILE, rng.next()])
			"apiary":
				for i in 3:
					decor.append(["hive", (Vector2(r.end.x + 0.5, r.position.y + 1 + i * 1.2)) * TILE, rng.next()])
			"training":
				decor.append(["dummy", (Vector2(r.position.x - 0.6, r.end.y + 1.6)) * TILE, 0.0])
				decor.append(["target", (Vector2(r.end.x - 0.4, r.end.y + 1.8)) * TILE, 0.0])
			"kennel":
				decor.append(["doghouse", (Vector2(r.end.x - 1.0, r.end.y + 1.8)) * TILE, 0.0])
			"cellar":
				decor.append(["hatch", (Vector2(r.position.x + 1.0, r.end.y + 1.5)) * TILE, 0.0])
	# город — обгороджені грядки внизу ліворуч
	var np: int = Estate.plots_cap()
	var gw := maxi(10, mini(W / 2 - 4, 2 + ((np + 1) / 2) * 2))
	var G := Rect2i(2, H - 9, gw, 6)
	var cols := maxi(1, (G.size.x - 1) / 2)
	for i in np:
		var cx := i % cols
		var cy := i / cols
		fields.append(Rect2i(G.position.x + 1 + cx * 2, G.position.y + 1 + cy * 3, 1, 2))
	buildings.append({"name": "Город", "rect": G, "door": Vector2i(G.position.x + G.size.x / 2, G.position.y), "wall": Color.TRANSPARENT, "field": true})
	decor.append(["scarecrow", (Vector2(G.end.x - 1.0, G.position.y + 1.5)) * TILE, 0.0])
	# сад, клумби, лавка, мотузка з білизною, поштова скринька
	for i in 3:
		decor.append(["flowerbed", (Vector2(main.position.x + 1.2 + i * (main.size.x - 2) / 2.0, main.end.y + 0.9)) * TILE, rng.next()])
	decor.append(["bench", (Vector2(W / 2 - 4.5, main.end.y + 3.2)) * TILE, 0.0])
	decor.append(["mailbox", (Vector2(W / 2 + 1.6, H - 1.4)) * TILE, 0.0])
	decor.append(["laundry", (Vector2(W / 2 + 3.0, main.end.y + 2.5)) * TILE, 0.0])
	if lvl >= 2:
		var pond := Rect2i(W / 2 + 2, H - 7, 5, 3)
		if pond.end.x < W - 9:
			walls_in.append(pond)
			decor.append(["pond", Vector2(pond.position) * TILE, float(pond.size.x)])
	if lvl >= 3:
		decor.append(["fountain", (Vector2(W / 2.0, main.end.y + 4.5)) * TILE, 0.0])
		walls_in.append(Rect2i(W / 2 - 1, main.end.y + 4, 2, 1))
	# фруктові дерева по краях
	for i in 26:
		var t := Vector2i(rng.rangei(1, W - 2), rng.rangei(1, H - 3))
		var ok := _walkable_tile(t) and absi(t.x - W / 2) > 2 and not G.grow(1).has_point(t) and not main.grow(2).has_point(t) and not plaza.grow(1).has_point(t)
		if ok:
			trees.append(t)
	var fam := Family.st()
	if not fam.spouse.is_empty():
		var sp := _make_npc(rng, false, {})
		sp.name = str(fam.spouse.name)
		sp.female = bool(fam.spouse.get("female", true))
		sp.family = true
		npcs.append(sp)
	for k in fam.kids:
		var kd := _make_npc(rng, false, {})
		kd.name = str(k.get("name", "дитина"))
		kd.kid = true
		kd.family = true
		npcs.append(kd)


## Свої землі (v0.34) — квартали: угорі садиба й контора, ліворуч житловий квартал (хати рядами),
## посередині ремесла й служби навколо площі, праворуч ліс і копальні, унизу поля; рибальня — біля ставка.
## Будівля одна на вид — з рівнем (що вищий, то більша й гарніша).
func _layout_land() -> void:
	var L := Estate.land()
	var rng := Rng.new((int(b.id) * 7907 + 11) & Rng.M32)
	gate = Vector2i(W / 2, H - 1)
	var tier := int(L.get("tier", 0))
	var lv: Dictionary = L.get("lv", {})
	var xl := int(W * 0.24)
	var xr := int(W * 0.76)
	var yf := int(H * 0.68)
	var keep := Rect2i(W / 2 - 4 - tier, 1, 8 + tier * 2, 5 + mini(tier, 2))
	buildings.append({"name": "Садиба", "rect": keep, "door": Vector2i(keep.position.x + keep.size.x / 2, keep.end.y), "wall": Color("#d9cdb8") if tier < 2 else Color("#b9b2a8"), "kind": "keep", "lvl": tier})
	var office := Rect2i(keep.end.x + 2, 2, 4, 3)
	buildings.append({"name": "Контора", "rect": office, "door": Vector2i(office.position.x + 2, office.end.y), "wall": Color("#efe2cf")})
	plaza = Rect2i(W / 2 - 3, keep.end.y + 4 + tier, 6, 3)
	var zh := Rect2i(1, 2, xl - 2, yf - 3)
	var zc := Rect2i(xl, keep.end.y + 1, xr - xl, yf - keep.end.y - 2)
	var zfo := Rect2i(xr + 1, 1, W - xr - 2, int(H * 0.34))
	var zmi := Rect2i(xr + 1, zfo.end.y + 1, W - xr - 2, yf - zfo.end.y - 2)
	var zfi := Rect2i(1, yf, W - 2, H - yf - 2)
	zones = [
		{"kind": "house", "name": "🏘️ Житловий квартал", "rect": zh},
		{"kind": "craft", "name": "🏛️ Ремесла й служби", "rect": zc},
		{"kind": "forest", "name": "🌲 Ліс", "rect": zfo},
		{"kind": "mine", "name": "⛏️ Копальні", "rect": zmi},
		{"kind": "field", "name": "🌾 Поля", "rect": zfi},
	]
	var bld := func(key: String, r: Rect2i, kind := "") -> void:
		var B: Dictionary = Estate.LAND_BUILD[key]
		buildings.append({"name": B.name, "rect": r, "door": Vector2i(r.position.x + r.size.x / 2, r.end.y), "wall": Color("#efe2cf"),
			"kind": kind if kind != "" else key, "key": key, "lvl": int(lv.get(key, 0))})
	# --- житловий квартал: дошка старости + хати рядами вздовж вуличок
	var hl := int(lv.get("houses", 1))
	var board := Rect2i(zh.position.x + zh.size.x / 2 - 1, zh.end.y - 2, 2, 1)
	bld.call("houses", board, "board")
	var nh := clampi(int(L.get("pop", 0)) / 5 + 1, 1, 60)
	var hw := 3 if hl < 3 else 4
	var yy := zh.position.y + 1
	var placed := 0
	while yy + 2 < zh.end.y - 3 and placed < nh:
		var xx := zh.position.x + 1
		while xx + hw <= zh.end.x and placed < nh:
			var hr := Rect2i(xx, yy, hw, 2)
			if not hr.grow(1).intersects(board):
				huts.append(hr)
				placed += 1
			xx += hw + 1
		yy += 4
	# --- ремесла й служби: ділянки навколо площі, розмір будівлі росте з рівнем
	var slots: Array = []
	var sy := zc.position.y + 1
	while sy + 4 <= zc.end.y:
		var sx := zc.position.x + 1
		while sx + 6 <= zc.end.x:
			var r0 := Rect2i(sx, sy, 6, 4)
			if absi(sx + 3 - W / 2) > 5 and not r0.grow(1).intersects(plaza) and not r0.grow(1).intersects(keep) and not r0.grow(1).intersects(office):
				slots.append(Vector2i(sx, sy))
			sx += 7
		sy += 5
	var pc := Vector2(plaza.get_center())
	slots.sort_custom(func(a, c): return Vector2(a).distance_to(pc) < Vector2(c).distance_to(pc))
	var si := 0
	for k in lv:
		if not Estate.LAND_BUILD.has(k) or str(Estate.LAND_BUILD[k].zone) != "craft":
			continue
		if si >= slots.size():
			break
		var l := int(lv[k])
		var sz := Vector2i(4 + mini(l, 2), 3 + (1 if l >= 3 else 0))
		var s0: Vector2i = slots[si]
		si += 1
		bld.call(k, Rect2i(s0 + Vector2i((6 - sz.x) / 2, 4 - sz.y), sz))
	# --- ліс: лісоповал і мисливці, довкола — густі ялини
	if int(lv.get("sawmill", 0)) > 0:
		var sr := Rect2i(zfo.position.x + 1, zfo.end.y - 4, 5, 3)
		bld.call("sawmill", sr)
		for i in mini(4, int(lv.sawmill) + 1):
			decor.append(["logs", (Vector2(sr.end.x + 0.6, sr.position.y + 0.6 + i * 0.8)) * TILE, float(i)])
	if int(lv.get("hunter", 0)) > 0:
		var hr2 := Rect2i(zfo.end.x - 4, zfo.end.y - 4, 3, 3)
		bld.call("hunter", hr2)
		decor.append(["pelts", (Vector2(hr2.position.x - 0.6, hr2.end.y - 0.2)) * TILE, 0.0])
	# --- копальні: рудня (вхід у гору) і каменоломня (кар'єр)
	if int(lv.get("mine", 0)) > 0:
		var mr := Rect2i(zmi.position.x + 1, zmi.position.y + 1, 4, 3)
		bld.call("mine", mr)
		decor.append(["orecart", (Vector2(mr.end.x + 0.8, mr.end.y - 0.1)) * TILE, 0.0])
	if int(lv.get("quarry", 0)) > 0:
		var qr := Rect2i(zmi.end.x - 6, zmi.end.y - 4, 5, 3)
		if int(lv.get("mine", 0)) > 0 and qr.intersects(Rect2i(zmi.position.x, zmi.position.y, 7, 5)):
			qr.position.y = zmi.end.y - 3
		bld.call("quarry", qr)
	for i in 10 + zmi.size.x:
		var rp := Vector2i(rng.rangei(zmi.position.x, zmi.end.x - 1), rng.rangei(zmi.position.y, zmi.end.y - 1))
		decor.append(["rock", (Vector2(rp) + Vector2(0.5, 0.8)) * TILE, rng.next()])
	# --- поля: амбар, лани (більше рівень ферми — більше ланів), стоги, опудало; ставок з рибальнею
	var fl := int(lv.get("farm", 0))
	if int(lv.get("fishery", 0)) > 0:
		var pond := Rect2i(zfi.position.x + 1, zfi.end.y - 4, 7, 4)
		walls_in.append(pond)
		decor.append(["pond", Vector2(pond.position) * TILE, float(pond.size.x)])
		bld.call("fishery", Rect2i(pond.end.x, pond.position.y + 1, 3, 2), "pier")
	if fl > 0:
		var barn := Rect2i(W / 2 + 3, zfi.position.y + 1, 5, 3)
		bld.call("farm", barn, "barn")
		decor.append(["hay", (Vector2(barn.end.x + 1.0, barn.end.y - 0.2)) * TILE, 0.0])
		decor.append(["scarecrow", (Vector2(W / 2.0 - 4.5, zfi.position.y + 2.0)) * TILE, 0.0])
	var nf := fl * 3 + int(L.get("pop", 0)) / 25
	var fy := zfi.position.y + 1
	while fy + 3 <= zfi.end.y and nf > 0:
		var fx := zfi.position.x + 1
		while fx + 5 <= zfi.end.x and nf > 0:
			var fr := Rect2i(fx, fy, 5, 3)
			var ok0 := absi(fr.get_center().x - W / 2) > 5
			for bd in buildings:
				if fr.grow(1).intersects(bd.rect):
					ok0 = false
			for w0 in walls_in:
				if fr.grow(1).intersects(w0):
					ok0 = false
			if ok0:
				fields.append(fr)
				nf -= 1
			fx += 6
		fy += 4
	# --- дерева: ліс густий, у кварталах — по кілька
	for i in zfo.size.x * zfo.size.y / 2:
		var t := Vector2i(rng.rangei(zfo.position.x, zfo.end.x - 1), rng.rangei(zfo.position.y, zfo.end.y - 1))
		if _walkable_tile(t) and not _near_bld(t, 1):
			trees.append(t)
	for i in 14:
		var t2 := Vector2i(rng.rangei(1, xr), rng.rangei(1, yf - 1))
		if _walkable_tile(t2) and absi(t2.x - W / 2) > 3 and not _near_bld(t2, 1) and not plaza.grow(2).has_point(t2):
			trees.append(t2)
	for i in mini(28, 2 + int(L.get("pop", 0)) / 6):
		npcs.append(_make_npc(rng, false, {}))


func _near_bld(t: Vector2i, g: int) -> bool:
	for bd in buildings:
		if bd.rect.grow(g).has_point(t):
			return true
	for hr in huts:
		if hr.grow(g).has_point(t):
			return true
	for w0 in walls_in:
		if w0.grow(g).has_point(t):
			return true
	return false


## Дім усередині (v0.34): кілька кімнат — спальня ліворуч, вітальня з каміном посередині, кухня праворуч,
## майстерня внизу; між ними стіни з проходами. Меблі для дій — «будівлі», решта — декор.
func _layout_interior() -> void:
	gate = Vector2i(W / 2, H - 1)
	var lvl := int(Estate.house().get("lvl", 0))
	var xl := int(W * 0.32)
	var xr := int(W * 0.68)
	var yh := int(H * 0.6)
	plaza = Rect2i(W / 2 - 1, yh + 2, 2, 1)
	# стіни кімнат (з проходами)
	walls_in.append(Rect2i(xl, 3, 1, yh - 5))
	walls_in.append(Rect2i(xr, 3, 1, yh - 5))
	walls_in.append(Rect2i(0, yh, W / 2 - 1, 1))
	walls_in.append(Rect2i(W / 2 + 2, yh, W - W / 2 - 2, 1))
	var add := func(name: String, r: Rect2i) -> void:
		buildings.append({"name": name, "rect": r, "door": Vector2i(r.position.x + r.size.x / 2, r.end.y), "wall": Color.WHITE})
	add.call("Ліжко", Rect2i(1, 3, 3, 3))
	add.call("Шафа", Rect2i(xl - 2, 3, 2, 2))
	add.call("Камін", Rect2i(W / 2 - 1, 1, 3, 2))
	add.call("Робочий стіл", Rect2i(W / 2 - 1, 5, 3, 2))
	add.call("Кухонна піч", Rect2i(xr + 1, 3, 2, 2))
	add.call("Скриня", Rect2i(W - 3, 3, 2, 1))
	add.call("Верстак", Rect2i(1, H - 4, 3, 2))
	add.call("Ювелірний стіл", Rect2i(5, H - 4, 2, 2))
	add.call("Алхімічний стіл", Rect2i(W - 4, H - 4, 3, 2))
	if not Family.st().kids.is_empty():
		add.call("Колиска", Rect2i(1, 7, 2, 1))
	# декор: килими, картини, рослини, стіл зі стільцями, полиці, бочки, люстра
	var T := TILE
	decor.append(["rug", Vector2(1.2, 6.4) * T, Vector2(xl - 1.6, yh - 6.8).x])
	decor.append(["rug_big", Vector2(xl + 1.5, yh - 2.7) * T, float(xr - xl - 3)])
	decor.append(["rug", Vector2(xr + 1.4, 5.6) * T, float(W - xr - 2.4)])
	for px in [xl + 1.6, xr - 2.6]:
		decor.append(["painting", Vector2(px, 0.7) * T, px])
	decor.append(["painting", Vector2(1.5, 0.7) * T, 3.0])
	decor.append(["window_box", Vector2(W - 4.0, 0.6) * T, 0.0])
	for pp in [Vector2(xl + 0.6, yh - 0.6), Vector2(xr - 0.4, yh - 0.6), Vector2(W - 0.7, yh - 0.6), Vector2(0.7, H - 1.0), Vector2(W - 0.7, H - 1.0)]:
		decor.append(["plant", pp * T, pp.x])
	decor.append(["dining", Vector2(W / 2.0, yh - 1.3) * T, 0.0])
	decor.append(["shelf", Vector2(W - 2.6, 5.6) * T, 0.0])
	decor.append(["barrel", Vector2(xr + 1.5, yh - 0.7) * T, 0.0])
	decor.append(["sacks", Vector2(W / 2.0 + 4.0, H - 1.6) * T, 0.0])
	decor.append(["candles", Vector2(3.5, 2.6) * T, 0.0])
	if lvl >= 2:
		decor.append(["chandelier", Vector2(W / 2.0, 4.2) * T, 0.0])
		decor.append(["armor", Vector2(xl + 1.2, 3.8) * T, 0.0])
	if lvl >= 3:
		decor.append(["piano", Vector2(xl + 2.4, yh - 1.0) * T, 0.0])
	var rng := Rng.new((int(b.id) * 31 + 3) & Rng.M32)
	var fam := Family.st()
	if not fam.spouse.is_empty():
		var sp := _make_npc(rng, false, {})
		sp.name = str(fam.spouse.name)
		sp.female = bool(fam.spouse.get("female", true))
		sp.family = true
		npcs.append(sp)
	for k in fam.kids:
		var kd := _make_npc(rng, false, {})
		kd.kid = true
		kd.family = true
		npcs.append(kd)


## v0.32: садиба у власному поселенні — повноцінний дім лорда з керуванням усіма володіннями.
func _layout_manor() -> void:
	gate = Vector2i(W / 2, H - 1)
	plaza = Rect2i(W / 2 - 1, H / 2 + 1, 2, 1)
	var add := func(name: String, r: Rect2i) -> void:
		buildings.append({"name": name, "rect": r, "door": Vector2i(r.position.x + r.size.x / 2, r.end.y), "wall": Color.WHITE})
	add.call("Ліжко", Rect2i(1, 3, 3, 3))
	add.call("Шафа", Rect2i(4, 2, 2, 2))
	add.call("Камін", Rect2i(W / 2 - 1, 1, 3, 2))
	add.call("Мапа володінь", Rect2i(W - 6, 1, 3, 2))
	add.call("Скриня", Rect2i(W - 3, 3, 2, 1))
	add.call("Кухонна піч", Rect2i(W - 3, 6, 2, 2))
	add.call("Стіл управителя", Rect2i(W / 2 - 2, H / 2 - 1, 4, 2))
	add.call("Скарбниця", Rect2i(1, H - 4, 3, 2))
	if int(Domain.st().title) >= 1:
		add.call("Трон", Rect2i(W - 5, H - 4, 3, 2))
	var rng := Rng.new((int(b.id) * 37 + 9) & Rng.M32)
	var fam := Family.st()
	if not fam.spouse.is_empty():
		var sp := _make_npc(rng, false, {})
		sp.name = str(fam.spouse.name)
		sp.female = bool(fam.spouse.get("female", true))
		sp.family = true
		npcs.append(sp)


## Реквізит: ліхтарі вздовж дороги й на площі, лавки, клумби, бочки й ящики біля будівель, вози.
func _make_props() -> void:
	var rng := Rng.new((int(b.id) * 4517 + mode.length()) & Rng.M32)
	var T := TILE
	var mx := W / 2.0
	if mode == "town" or mode == "land":
		for c in [plaza.position + Vector2i(-1, -1), Vector2i(plaza.end.x + 1, plaza.position.y - 1), Vector2i(plaza.position.x - 1, plaza.end.y + 1), plaza.end + Vector2i(1, 1)]:
			props.append(["lamp", (Vector2(c) + Vector2(0.5, 0.9)) * T])
		var y := plaza.end.y + 3
		while y < H - 1:
			props.append(["lamp", Vector2((mx - 2.0) * T, (y + 0.9) * T)])
			props.append(["lamp", Vector2((mx + 2.0) * T, (y + 0.9) * T)])
			y += 4
		props.append(["bench", (Vector2(plaza.position.x + 1, plaza.position.y) + Vector2(0, -0.6)) * T])
		props.append(["bench", (Vector2(plaza.end.x - 1, plaza.end.y) + Vector2(0, 1.4)) * T])
		props.append(["flowers", (Vector2(plaza.position.x - 1.5, plaza.get_center().y + 0.5)) * T])
		props.append(["flowers", (Vector2(plaza.end.x + 1.5, plaza.get_center().y + 0.5)) * T])
	for bd in buildings:
		if bd.get("field", false):
			continue
		var r: Rect2i = bd.rect
		if rng.chance(0.55):
			props.append(["barrel" if rng.chance(0.5) else "crate", (Vector2(r.end.x, r.end.y) + Vector2(0.4, 0.2)) * T])
		if rng.chance(0.4):
			props.append(["flowers", (Vector2(r.position.x + 1.2, r.end.y + 0.8)) * T])
	if mode == "town" and rng.chance(0.7):
		props.append(["cart", (Vector2(mx + 3.5, H - 3.0)) * T])
	if mode == "land":
		for i in 3:
			props.append(["cart" if i == 0 else "crate", (Vector2(rng.rangei(2, W - 3), rng.rangei(H / 2, H - 2)) + Vector2(0.5, 0.9)) * T])
	# не ставимо реквізит на будівлі й дорогу до брами
	props = props.filter(func(pp): return _walkable_tile(Vector2i(pp[1] / T - Vector2(0, 0.5))) and absf(pp[1].x / T - mx) > 1.2 or pp[0] == "lamp")


func _make_npc(rng: Rng, hero_npc: bool, h: Dictionary) -> Dictionary:
	var pos := Vector2(plaza.position + Vector2i(rng.rangei(0, plaza.size.x - 1), rng.rangei(0, plaza.size.y - 1))) * TILE + Vector2(16, 16)
	return {"pos": pos, "target": pos, "t": rng.rangef(0, 3), "hair": [Color("#3b2a1a"), Color("#e8c26a"), Color("#c0392b"), Color("#222"), Color("#9b6bd1"), Color("#f2f2f2")][rng.rangei(0, 5)],
		"cloth": Color.from_hsv(rng.next(), 0.45, 0.85), "skin": [Color("#ffe0cc"), Color("#f1c7a5"), Color("#c99a72")][rng.rangei(0, 2)],
		"hero": hero_npc, "h": h, "female": rng.chance(0.5), "face": 1.0}


func _ready() -> void:
	map_layer = MapLayer.new()
	map_layer.t = self
	add_child(map_layer)
	anim_layer = AnimLayer.new()
	anim_layer.t = self
	add_child(anim_layer)
	ent_layer = EntLayer.new()
	ent_layer.t = self
	add_child(ent_layer)
	hero = Hero.new()
	hero.cell = TILE * 0.85
	add_child(hero)
	hero.position = _safe_spawn((Vector2(gate) + Vector2(0.5, -1.5)) * TILE)
	daylight = CanvasModulate.new()
	add_child(daylight)
	cam = Camera2D.new()
	cam.zoom = Vector2(1.5, 1.5)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 7.0
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(W * TILE)
	cam.limit_bottom = int(H * TILE)
	add_child(cam)
	cam.make_current()
	cam.position = hero.position
	cam.reset_smoothing()
	_add_lamps()


func _add_lamps() -> void:
	var g := GradientTexture2D.new()
	g.width = 256
	g.height = 256
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 0.85, 0.55, 1))
	gr.set_color(1, Color(1, 0.8, 0.5, 0))
	g.gradient = gr
	var corners := [plaza.position, Vector2i(plaza.end.x, plaza.position.y), Vector2i(plaza.position.x, plaza.end.y), plaza.end]
	for c in corners:
		var l := PointLight2D.new()
		l.texture = g
		l.texture_scale = 1.6
		l.position = Vector2(c) * TILE
		l.name = "Lamp"
		add_child(l)
	var hl := PointLight2D.new()
	hl.texture = g
	hl.texture_scale = 1.2
	hl.name = "HeroLamp"
	add_child(hl)


func _process(delta: float) -> void:
	if done:
		return
	if not Game.selftest:
		Game.state.minutes = float(Game.state.minutes) + delta * float(Game.settings.get("time_flow", 8.0))
		_bg_t -= delta
		if _bg_t <= 0.0:
			_bg_t = 1.0
			world.tick_world_bg()
	var h := Game.hour_of(Game.state.minutes)
	daylight.color = Game.daylight(h)
	var night := h < 6.0 or h >= 19.0
	for c in get_children():
		if c is PointLight2D:
			c.enabled = night
			if c.name == "HeroLamp":
				c.position = hero.position
	if world.hud.is_modal():
		hero.moving = false
		return
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir != Vector2.ZERO:
		_path.clear()
		unstick()
	elif not _path.is_empty():
		var tp: Vector2 = _path[0]
		if (tp - hero.position).length() < 6:
			_path.pop_front()
		else:
			dir = (tp - hero.position).normalized()
	hero.running = Input.is_key_pressed(KEY_SHIFT)
	var spd := 160.0 * (1.6 if hero.running else 1.0)
	var np := _slide(hero.position, dir * spd * delta)
	hero.moving = np.distance_to(hero.position) > 0.1
	hero.position = np
	if absf(dir.x) > 0.1:
		hero.facing = signf(dir.x)
	if hero.position.y > (H - 0.6) * TILE:
		leave()
		return
	cam.position = hero.position
	_update_npcs(delta)
	_update_near()
	_bubble.t = maxf(0, float(_bubble.t) - delta)
	ent_layer.queue_redraw()


func _update_npcs(delta: float) -> void:
	for n in npcs:
		n.t = float(n.t) - delta
		var to: Vector2 = n.target - n.pos
		if to.length() < 4 or n.t <= 0:
			if n.t <= 0:
				n.t = randf_range(2.0, 6.0)
				var tgt := Vector2(randf_range(1, W - 2), randf_range(1, H - 3)) * TILE
				if randf() < 0.6:
					tgt = (Vector2(plaza.position) + Vector2(randf() * plaza.size.x, randf() * plaza.size.y)) * TILE
				if _free(tgt):
					n.target = tgt
			continue
		var step: Vector2 = to.normalized() * 55.0 * delta
		n.pos = _slide(n.pos, step)
		if absf(step.x) > 0.01:
			n.face = signf(step.x)


func _update_near() -> void:
	_near = {}
	var hp := hero.position
	var best := 1.6 * TILE
	for bd in buildings:
		var dp := (Vector2(bd.door) + Vector2(0.5, 0.3)) * TILE
		var d := hp.distance_to(dp)
		if d < best:
			best = d
			_near = {"kind": "building", "b": bd}
	for n in npcs:
		var d: float = hp.distance_to(n.pos)
		if d < minf(best, 1.3 * TILE):
			best = d
			_near = {"kind": "npc", "n": n}
	if hp.distance_to((Vector2(gate) + Vector2(0.5, 0.5)) * TILE) < 1.8 * TILE:
		_near = {"kind": "gate"}
	var txt := ""
	match _near.get("kind", ""):
		"building":
			txt = "E — %s %s" % [ICONS.get(_near.b.name, "🏠"), _near.b.name]
		"npc":
			txt = "E — поговорити" + ((" з %s" % _near.n.h.name) if _near.n.hero else "")
		"gate":
			if mode == "town" or (mode == "land" and b.has("own")) or (mode == "home" and b.has("own_home")):
				txt = "E — вийти з поселення"
			elif mode == "interior":
				txt = "E — вийти на подвір'я"
			elif mode == "manor":
				txt = "E — вийти на вулицю"
			else:
				txt = "E — повернутися в %s" % b.name
	world.hud.set_prompt(txt)
	map_layer.highlight = _near.b.name if _near.get("kind", "") == "building" else ""


func _unhandled_input(event: InputEvent) -> void:
	if done or world.hud.is_modal():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E, KEY_ENTER:
				interact()
			KEY_ESCAPE:
				leave()
			KEY_I:
				world.hud.open_inventory(b)
			KEY_H:
				world.hud.open_house(b)
			KEY_L:
				world.hud.open_land(b)
			KEY_U:
				world.hud.open_hearts()
			KEY_C:
				world.hud.open_clan(b)
			KEY_F:
				world.hud.open_family()
			KEY_J:
				world.hud.open_chronicle()
			KEY_K:
				world.hud.open_kingdoms()
			KEY_P:
				world.hud.open_throne()
			KEY_Y:
				world.hud._quick("Y")
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var tgt := get_global_mouse_position()
		if _free(tgt):
			_path = [tgt]
		get_viewport().set_input_as_handled()


func interact() -> void:
	match _near.get("kind", ""):
		"gate":
			leave()
		"npc":
			var n: Dictionary = _near.n
			var line: String = Heroes.line(n.h) if n.hero else VILLAGER_LINES.pick_random()
			if n.get("family", false):
				line = ["Як добре, що ти вдома! Вечеря на столі.", "Тату/мамо, дивись, я зловив жука!", "Ти знову весь у болоті. Йди помийся, герою.", "Сусіди питали, коли ти врятуєш світ. Я сказав(ла) — після обіду."].pick_random() if not n.get("kid", false) else ["Покатай мене на драконі!", "Я теж буду героєм! Дай меч!", "А Люмі справжня?", "Я з'їв(ла) всі пиріжки. Це був не я."].pick_random()
			elif mode == "land":
				line = ["Пане/пані, врожай цього року — на диво!", "Дякуємо за землю! Діти вже бігають по полю.", "Корова знову втекла в ліс. Шукаємо.", "Кажуть, у сусідньому баронстві податки вищі. Ми вас любимо!", "Будуйте мури — розбійники бродять."].pick_random()
			_bubble = {"text": line, "pos": n.pos, "t": 3.5}
			Voice.say(str(n.h.name) if n.hero else "Городянин%d" % (int(n.pos.x) * 31 + int(n.pos.y)), line, "f" if n.get("female", false) else "m")
		"building":
			hero.moving = false
			if mode == "town" and _near.b.name in ["Мій дім", "Мої землі"]:
				world.enter_place.call_deferred(b, "home" if _near.b.name == "Мій дім" else "land")
				return
			if mode == "home" and _near.b.name == "Дім":
				world.enter_place.call_deferred(b, "interior")
				return
			if mode == "land" and _near.b.name == "Садиба":
				world.enter_place.call_deferred(b, "manor")
				return
			world.hud.open_service(b, _near.b.name)


func leave() -> void:
	if done:
		return
	done = true
	world.hud.set_prompt("")
	finished.emit()


func _walkable_tile(t: Vector2i) -> bool:
	if t.x < 0 or t.y < 0 or t.x >= W or t.y >= H:
		return false
	for bd in buildings:
		if bd.get("field", false):
			continue  # грядки й лани — ходити можна, вони не заважають
		if bd.rect.has_point(t):
			return false
	for hr in huts:
		if hr.has_point(t):
			return false
	for wr in walls_in:
		if wr.has_point(t):
			return false
	if (mode == "interior" or mode == "manor") and t.y < 3:
		return false
	if walled and (t.x == 0 or t.x == W - 1 or t.y == 0):
		return false
	return true


func _free(pos: Vector2) -> bool:
	var c := Vector2(plaza.get_center()) * TILE
	if mode != "interior" and mode != "manor" and pos.distance_to(c) < TILE * (1.1 if mode != "home" else 0.75):
		return false  # фонтан / криниця
	for o in [Vector2(-HERO_R, -HERO_R * 0.5), Vector2(HERO_R, -HERO_R * 0.5), Vector2(-HERO_R, HERO_R * 0.5), Vector2(HERO_R, HERO_R * 0.5)]:
		var t := Vector2i(floori((pos.x + o.x) / TILE), floori((pos.y + o.y) / TILE))
		if not _walkable_tile(t):
			return false
	return true


## Якщо точка появи потрапила в меблі чи будівлю — шукаємо найближче вільне місце (щоб не застрягти).
func _safe_spawn(pos: Vector2) -> Vector2:
	if _free(pos):
		return pos
	for r in range(1, 12):
		for k in 16:
			var q := pos + Vector2.from_angle(k * TAU / 16.0) * r * TILE * 0.5
			if _free(q):
				return q
	return pos


## Застряг (наприклад, після перебудови) — WASD усе одно виштовхне на вільне місце.
func unstick() -> void:
	if hero != null and not _free(hero.position):
		hero.position = _safe_spawn(hero.position)


func _slide(pos: Vector2, step: Vector2) -> Vector2:
	var np := pos + Vector2(step.x, 0)
	if _free(np):
		pos = np
	np = pos + Vector2(0, step.y)
	if _free(np):
		pos = np
	return pos


## Земля, дороги, мури, будівлі, дерева, реквізит — статично (перемальовується рідко).
class MapLayer extends Node2D:
	var t
	var highlight := "":
		set(v):
			if v != highlight:
				highlight = v
				queue_redraw()
	var _redraw_t := 0.0
	var _night := false

	func _process(d: float) -> void:
		# раз на кілька секунд — щоб вікна засвітились увечері
		_redraw_t -= d
		if _redraw_t <= 0.0:
			_redraw_t = 4.0
			var h := Game.hour_of(Game.state.minutes)
			var n := h < 6.0 or h >= 19.0
			if n != _night:
				_night = n
				queue_redraw()

	func _draw() -> void:
		var T: float = t.TILE
		var font: Font = Game.ui_font
		var h := Game.hour_of(Game.state.minutes)
		_night = h < 6.0 or h >= 19.0
		t.chimneys.clear()
		if t.mode == "interior" or t.mode == "manor":
			TownArt.interior(self, t.W, t.H, T, t.buildings, _night, int(Estate.house().get("lvl", 0)) if t.mode == "interior" else 3 + mini(1, int(Estate.land().get("tier", 0)) / 2))
			for dc in t.decor:
				if str(dc[0]).begins_with("rug"):
					EstateArt.decor(self, dc, T, _night)
			for wr in t.walls_in:
				EstateArt.partition(self, wr, T)
			for dc in t.decor:
				if not str(dc[0]).begins_with("rug"):
					EstateArt.decor(self, dc, T, _night)
			for bd in t.buildings:
				if highlight == bd.name:
					var r0 := Rect2(Vector2(bd.rect.position) * T, Vector2(bd.rect.size) * T)
					draw_rect(r0.grow(3), Color("#ffd36e"), false, 2.0)
				_tag(bd, T, font)
			return
		var base := Color("#7cbf55") if t.mode != "land" else Color("#86b958")
		TownArt.ground(self, t.W, t.H, T, base, t.mode)
		for z in t.zones:
			EstateArt.zone(self, z, T, font)
		if t.mode == "land":
			EstateArt.lanes(self, t.huts, T)
		# дороги: бруківка в містах, ґрунтові в селах, на подвір'ї й у землях
		var mx: float = t.W / 2.0
		var paved: bool = t.mode == "town" and t.b.type in ["city", "capital", "town", "port", "fortress"]
		var road_r := Rect2((mx - 1.5) * T, t.plaza.end.y * T, 3 * T, (t.H - t.plaza.end.y) * T)
		var pg: Rect2i = t.plaza.grow(2)
		var pr2 := Rect2(Vector2(pg.position) * T, Vector2(pg.size) * T)
		if paved:
			TownArt.cobble(self, road_r, Color("#a9a196"), 1.0)
			TownArt.cobble(self, pr2, Color("#b4aca0"), 2.0)
		else:
			draw_rect(road_r.grow(3), Color("#b89a6e"))
			draw_rect(road_r, Color("#c9ae84"))
			draw_rect(pr2.grow(3), Color("#b89a6e"))
			draw_rect(pr2, Color("#c9ae84"))
		for bd in t.buildings:
			var dp := (Vector2(bd.door) + Vector2(0.5, 0.6)) * T
			TownArt.dirt_path(self, dp, Vector2(clampf(dp.x, pr2.position.x, pr2.end.x), clampf(dp.y, pr2.position.y, pr2.end.y)), T * 0.7)
		# площа
		if t.mode == "town" or t.mode == "land":
			var pr := Rect2(Vector2(t.plaza.position) * T, Vector2(t.plaza.size) * T)
			if paved:
				draw_arc(pr.get_center(), minf(pr.size.x, pr.size.y) * 0.62, 0, TAU, 40, Color("#8a8478"), 3)
			var fc: Vector2 = Vector2(t.plaza.get_center()) * T
			draw_circle(fc + Vector2(4, 6), T * 1.25, Color(0, 0, 0, 0.2))
			draw_circle(fc, T * 1.25, Color("#9a948a"))
			draw_circle(fc, T * 1.05, Color("#3f86c0"))
			draw_circle(fc, T * 0.3, Color("#c9c2b4"))
		elif t.mode == "home":
			# криниця
			var fc2: Vector2 = Vector2(t.plaza.get_center()) * T
			draw_circle(fc2 + Vector2(3, 5), T * 0.75, Color(0, 0, 0, 0.2))
			draw_circle(fc2, T * 0.75, Color("#8a8478"))
			draw_circle(fc2, T * 0.5, Color("#2a4a6a"))
			draw_rect(Rect2(fc2.x - T * 0.8, fc2.y - T * 1.4, 4, T * 1.2), Color("#5a3a22"))
			draw_rect(Rect2(fc2.x + T * 0.8 - 4, fc2.y - T * 1.4, 4, T * 1.2), Color("#5a3a22"))
			draw_colored_polygon(PackedVector2Array([fc2 + Vector2(-T, -T * 1.3), fc2 + Vector2(T, -T * 1.3), fc2 + Vector2(0, -T * 1.9)]), Color("#9a4a2a"))
		for dc in t.decor:
			if str(dc[0]) in ["pond", "fountain"]:
				EstateArt.decor(self, dc, T, _night)
		# грядки / лани
		var plots: Array = Estate.house().get("plots", [])
		var fi := 0
		for f in t.fields:
			var crop := "farm" if t.mode == "land" else ""
			var ripe: bool = t.mode == "land"
			if t.mode == "home" and fi < plots.size():
				crop = str(plots[fi].crop)
				ripe = Estate.ripe(plots[fi])
			TownArt.field(self, Rect2(Vector2(f.position) * T, Vector2(f.size) * T), T, crop, ripe)
			fi += 1
		# огорожі й мури
		if t.walled:
			var stone := Color("#9a948a")
			var gx: float = t.gate.x * T
			TownArt.wall_h(self, 0, t.W * T, T * 0.9, T, stone)
			for yy in range(1, t.H):
				draw_rect(Rect2(0, yy * T - T * 0.1, T * 0.7, T * 1.1), stone)
				draw_rect(Rect2(t.W * T - T * 0.7, yy * T - T * 0.1, T * 0.7, T * 1.1), stone)
			TownArt.wall_h(self, 0, gx - T * 1.5, t.H * T, T, stone)
			TownArt.wall_h(self, gx + T * 2.5, t.W * T, t.H * T, T, stone)
			for c in [Vector2(T * 0.4, T * 1.2), Vector2(t.W * T - T * 0.4, T * 1.2)]:
				TownArt.tower(self, c, T, stone, t.realm_col.darkened(0.3))
		elif t.mode == "home" and int(Estate.house().get("lvl", 0)) >= 2:
			var hx: float = (t.W - 0.5) * T
			var hy: float = (t.H - 0.3) * T
			if int(Estate.house().get("lvl", 0)) >= 4:
				var sc := Color("#b9b2a8")
				TownArt.wall_h(self, 0, t.W * T, T * 0.9, T, sc)
				TownArt.wall_h(self, 0, (t.gate.x - 1.5) * T, t.H * T, T, sc)
				TownArt.wall_h(self, (t.gate.x + 2.5) * T, t.W * T, t.H * T, T, sc)
				for yy in range(1, t.H):
					draw_rect(Rect2(0, yy * T - T * 0.1, T * 0.6, T * 1.1), sc)
					draw_rect(Rect2(t.W * T - T * 0.6, yy * T - T * 0.1, T * 0.6, T * 1.1), sc)
			else:
				EstateArt.hedge_h(self, Vector2(T * 0.5, T * 0.8), Vector2(hx, T * 0.8))
				EstateArt.hedge_v(self, Vector2(T * 0.5, T), Vector2(T * 0.5, hy))
				EstateArt.hedge_v(self, Vector2(hx, T), Vector2(hx, hy))
				EstateArt.hedge_h(self, Vector2(T * 0.5, hy), Vector2((t.gate.x - 1) * T, hy))
				EstateArt.hedge_h(self, Vector2((t.gate.x + 2) * T, hy), Vector2(hx, hy))
		elif t.mode == "home":
			TownArt.fence_h(self, Vector2(T * 0.5, T * 1.0), Vector2((t.W - 0.5) * T, T * 1.0))
			TownArt.fence_v(self, Vector2(T * 0.5, T), Vector2(T * 0.5, (t.H - 0.5) * T))
			TownArt.fence_v(self, Vector2((t.W - 0.5) * T, T), Vector2((t.W - 0.5) * T, (t.H - 0.5) * T))
			TownArt.fence_h(self, Vector2(T * 0.5, (t.H - 0.2) * T), Vector2((t.gate.x - 1) * T, (t.H - 0.2) * T))
			TownArt.fence_h(self, Vector2((t.gate.x + 2) * T, (t.H - 0.2) * T), Vector2((t.W - 0.5) * T, (t.H - 0.2) * T))
		elif t.mode == "land":
			var tier := int(Estate.land().get("tier", 0))
			var wl := int(Estate.land().get("lv", {}).get("walls", 0))
			if tier >= 2 or wl >= 2:
				var st2 := Color("#9a948a")
				TownArt.wall_h(self, 0, t.W * T, T * 0.9, T, st2)
				TownArt.wall_h(self, 0, (t.gate.x - 1.5) * T, t.H * T, T, st2)
				TownArt.wall_h(self, (t.gate.x + 2.5) * T, t.W * T, t.H * T, T, st2)
				if wl >= 3:
					for c in [Vector2(T * 0.4, T * 1.2), Vector2(t.W * T - T * 0.4, T * 1.2), Vector2(T * 0.4, t.H * T), Vector2(t.W * T - T * 0.4, t.H * T)]:
						TownArt.tower(self, c, T, st2, t.realm_col.darkened(0.3))
			else:
				var pal := Color("#8a6a40")
				for x in range(0, t.W):
					if absi(x - t.gate.x) > 1:
						for yy2 in [T * 0.6, t.H * T]:
							draw_colored_polygon(PackedVector2Array([Vector2(x * T + 2, yy2), Vector2(x * T + T - 2, yy2), Vector2(x * T + T - 2, yy2 - T * 0.7), Vector2(x * T + T * 0.5, yy2 - T * 0.95), Vector2(x * T + 2, yy2 - T * 0.7)]), pal.darkened(0.05 * (x % 3)))
		# все, що має висоту, — у порядку зверху вниз (дальнє — першим)
		var items: Array = []
		for tr in t.trees:
			items.append([float(tr.y) + 0.9, "tree", tr])
		for hr in t.huts:
			items.append([float(hr.end.y), "hut", hr])
		for bd in t.buildings:
			if not bd.get("field", false):
				items.append([float(bd.rect.end.y), "bld", bd])
		for pp in t.props:
			items.append([float(pp[1].y) / T, "prop", pp])
		for dc in t.decor:
			if not (str(dc[0]) in ["pond", "fountain"]):
				items.append([float(dc[1].y) / T, "decor", dc])
		items.sort_custom(func(x, y): return x[0] < y[0])
		for it in items:
			match it[1]:
				"tree":
					var tp := (Vector2(it[2]) + Vector2(0.5, 0.8)) * T
					TownArt.tree(self, tp, T, TownArt.h1(it[2].x, it[2].y), t.mode == "land" and TownArt.h1(it[2].y, it[2].x) > 0.6)
				"hut":
					TownArt.hut(self, Rect2(Vector2(it[2].position) * T, Vector2(it[2].size) * T), T, TownArt.h1(it[2].position.x, it[2].position.y))
				"bld":
					var bd: Dictionary = it[2]
					var r := Rect2(Vector2(bd.rect.position) * T, Vector2(bd.rect.size) * T)
					var sp = EstateArt.special(self, bd, T, _night, t.realm_col)
					if sp != null:
						continue
					var style := "wood" if (t.mode == "land" and bd.name != "Садиба" and int(bd.get("lvl", 0)) < 3) or (t.mode == "town" and t.b.type in ["village", "mine"]) else ""
					var ch := TownArt.building(self, r, bd.name, T, t.realm_col, bd.wall, _night, style)
					if ch != Vector2.INF:
						t.chimneys.append(ch)
				"decor":
					EstateArt.decor(self, it[2], T, _night)
				"prop":
					var pp: Array = it[2]
					match str(pp[0]):
						"lamp":
							TownArt.lamp_post(self, pp[1])
						"bench":
							TownArt.bench(self, pp[1])
						"barrel":
							TownArt.barrel(self, pp[1])
						"crate":
							TownArt.crate(self, pp[1])
						"flowers":
							TownArt.flowerbed(self, Rect2(pp[1] - Vector2(T, T * 0.4), Vector2(T * 2, T * 0.6)), TownArt.h1(pp[1].x, pp[1].y))
						"cart":
							draw_rect(Rect2(pp[1] + Vector2(-18, -16), Vector2(36, 12)), Color("#8a5a2e"))
							draw_circle(pp[1] + Vector2(-12, -2), 6, Color("#4a3020"))
							draw_circle(pp[1] + Vector2(12, -2), 6, Color("#4a3020"))
							draw_circle(pp[1] + Vector2(0, -20), 7, Color("#e8c24a"))
		# вивіски — поверх усього
		for bd in t.buildings:
			var r := Rect2(Vector2(bd.rect.position) * T, Vector2(bd.rect.size) * T)
			var lbl: String = "%s %s" % [ICONS.get(bd.name, "🏠"), bd.name]
			if bd.get("field", false):
				var lw := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 14
				var lp := Vector2(r.position.x + r.size.x * 0.5 - lw / 2, r.position.y - 30)
				draw_rect(Rect2(lp, Vector2(lw, 23)), Color("#4a3020") if highlight != bd.name else Color("#7a1e5c"))
				draw_string(font, lp + Vector2(7, 17), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
			else:
				TownArt.sign(self, r, lbl, highlight == bd.name, font)
			if t.mode == "land" and bd.has("key"):
				EstateArt.lvl_badge(self, r, int(bd.get("lvl", 0)), font)
		var gp: Vector2 = Vector2(t.gate) * T
		var gl := "Брама" if t.mode == "town" else ("Хвіртка" if t.mode == "home" else "В'їзд")
		draw_string_outline(font, gp + Vector2(-T * 1.2, -6), gl, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 3, Color(0.1, 0.05, 0.1, 0.8))
		draw_string(font, gp + Vector2(-T * 1.2, -6), gl, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.95))

	func _tag(bd: Dictionary, T: float, font: Font) -> void:
		var lbl: String = "%s %s" % [ICONS.get(bd.name, "🪑"), bd.name]
		var r := Rect2(Vector2(bd.rect.position) * T, Vector2(bd.rect.size) * T)
		var w := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 10
		var p := Vector2(r.get_center().x - w / 2, r.position.y - 20)
		var hl: bool = highlight == bd.name
		draw_rect(Rect2(p, Vector2(w, 18)), Color(0.15, 0.08, 0.12, 0.85) if not hl else Color("#7a1e5c"))
		draw_string(font, p + Vector2(5, 14), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)


## Анімоване: вода фонтана, дим із димарів, вогонь у каміні й кузні.
class AnimLayer extends Node2D:
	var t

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var T: float = t.TILE
		var tm := Time.get_ticks_msec() / 1000.0
		if t.mode == "town" or t.mode == "land":
			var fc: Vector2 = Vector2(t.plaza.get_center()) * T
			for i in 8:
				var a := tm * 1.3 + i * TAU / 8
				draw_circle(fc + Vector2.from_angle(a) * T * (0.55 + 0.1 * sin(tm * 3 + i)), 2.5, Color(1, 1, 1, 0.6))
			var jet := 0.8 + 0.15 * sin(tm * 6.0)
			draw_line(fc, fc + Vector2(0, -T * jet), Color(0.8, 0.95, 1, 0.85), 4)
			draw_circle(fc + Vector2(0, -T * jet), 4, Color(0.9, 0.97, 1, 0.8))
		for ch in t.chimneys:
			for k in 4:
				var ph := fmod(tm * 0.35 + k * 0.25 + ch.x * 0.01, 1.0)
				var sp: Vector2 = ch + Vector2(sin(tm + k) * 4 + ph * 14, -20 - ph * 48)
				draw_circle(sp, 4 + ph * 9, Color(0.85, 0.85, 0.9, 0.42 * (1.0 - ph)))
		for bd in t.buildings:
			if bd.name == "Кузня":
				var r := Rect2(Vector2(bd.rect.position) * T, Vector2(bd.rect.size) * T)
				var fp := Vector2(r.end.x + 13, r.end.y - 14)
				draw_circle(fp, 7 + 2 * sin(tm * 12), Color(1, 0.5, 0.1, 0.7))
				draw_circle(fp, 4, Color(1, 0.9, 0.4))
			elif bd.name == "Камін" and (t.mode == "interior" or t.mode == "manor"):
				var r2 := Rect2(Vector2(bd.rect.position) * T, Vector2(bd.rect.size) * T)
				var c := Vector2(r2.get_center().x, r2.end.y - 8)
				for f in 5:
					var fx := (f - 2) * 6.0
					var fh := 14 + 8 * sin(tm * 9 + f * 1.7)
					draw_colored_polygon(PackedVector2Array([c + Vector2(fx - 5, 0), c + Vector2(fx + 5, 0), c + Vector2(fx, -fh)]), Color(1, 0.55 + 0.1 * sin(tm * 7 + f), 0.1, 0.9))
				draw_circle(c + Vector2(0, -4), 6, Color(1, 0.9, 0.5, 0.9))


## Мешканці, герої й бульбашка з репліками.
class EntLayer extends Node2D:
	var t

	func _draw() -> void:
		var tm := Time.get_ticks_msec() / 1000.0
		var font: Font = Game.ui_font
		for n in t.npcs:
			var p: Vector2 = n.pos
			var bob := sin(tm * 6.0 + p.x) * 1.5 if (n.target - p).length() > 4 else 0.0
			draw_set_transform(p + Vector2(0, 2), 0, Vector2(1, 0.4))
			draw_circle(Vector2.ZERO, 9, Color(0, 0, 0, 0.25))
			draw_set_transform(p + Vector2(0, bob), 0, Vector2(n.face, 1))
			draw_colored_polygon(PackedVector2Array([Vector2(-8, -2), Vector2(8, -2), Vector2(6, -18), Vector2(-6, -18)]), n.cloth)
			draw_circle(Vector2(0, -26), 9, n.skin)
			draw_colored_polygon(PackedVector2Array([Vector2(-10, -24), Vector2(-9, -33), Vector2(0, -37), Vector2(9, -33), Vector2(10, -24), Vector2(6, -30), Vector2(-6, -30)]), n.hair)
			if n.female:
				draw_rect(Rect2(-10, -26, 3, 12), n.hair)
				draw_rect(Rect2(7, -26, 3, 12), n.hair)
			draw_circle(Vector2(3, -25), 1.6, Color("#2a1a33"))
			draw_set_transform(Vector2.ZERO)
			if n.hero:
				var col := Color("#ff8fd0") if n.h.rival else Color("#ffe27a")
				var label: String = "⭐ %s (рів. %d)" % [n.h.name, int(n.h.lvl)]
				draw_string_outline(font, p + Vector2(-80, -44), label, HORIZONTAL_ALIGNMENT_CENTER, 160, 12, 3, Color(0.1, 0.03, 0.12))
				draw_string(font, p + Vector2(-80, -44), label, HORIZONTAL_ALIGNMENT_CENTER, 160, 12, col)
		if float(t._bubble.t) > 0:
			var bp: Vector2 = t._bubble.pos + Vector2(0, -60)
			var txt: String = t._bubble.text
			var w := 280.0
			var lines := font.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, w, 14)
			var r := Rect2(bp - Vector2(w / 2 + 10, lines.y + 10), Vector2(w + 20, lines.y + 16))
			draw_rect(r, Color(1, 1, 1, 0.95))
			draw_rect(r, Color("#7a1e5c"), false, 2.0)
			draw_multiline_string(font, r.position + Vector2(10, 18), txt, HORIZONTAL_ALIGNMENT_LEFT, w, 14, -1, Color("#2a1a33"))
