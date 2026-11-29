## v0.35 — «Престол» (P): велике вікно стратегії в дусі Crusader Kings III / Total War / Bannerlord.
## Угорі — герб, ім'я, титул і ресурси; ліворуч — розділи; праворуч — картки. Розділи: Персонаж, Шляхи (дерева перків),
## Амбіції (нескінченні орієнтири), Дипломатія, Інтриги, Торгівля, Війна, Нагороди, Сюжети. Також — вікно події з вибором.
class_name ThroneUI
extends RefCounted

const TABS := [["char", "👤 Персонаж"], ["court", "👑 Двір і династія"], ["paths", "🧭 Шляхи"], ["peaks", "🌟 Амбіції"], ["diplo", "🕊️ Дипломатія"], ["intrigue", "🗡️ Інтриги"],
	["trade", "💰 Торгівля"], ["holds", "🏴 Шахти й гільдія"], ["war", "⚔️ Війна"], ["awards", "🎖️ Нагороди"], ["story", "📖 Сюжети"]]

# аніме-палітра: глибокий індиго, сакура, лаванда, м'ята, небо, вершки
const BG := Color("#1f1838")
const CARD := Color("#2b2350")
const LINE := Color("#6b5aa8")
const GOLD := Color("#ffd98a")
const SAKURA := Color("#ff9ecf")
const SKY := Color("#9ad8ff")
const MINT := Color("#8ff0c8")
const LAVENDER := Color("#c9b0ff")

static var sel_trade := "market"
static var _theme: Theme = null


static func _sb(bg: Color, border: Color, bw := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	return sb


## Власна тема вікна: круглі пастельні кнопки з підсвіткою, як в аніме-меню.
static func theme() -> Theme:
	if _theme != null:
		return _theme
	var th: Theme = Game.theme.duplicate() if Game.theme != null else Theme.new()
	th.set_stylebox("normal", "Button", _sb(Color("#3a2f6b"), Color("#6b5aa8")))
	th.set_stylebox("hover", "Button", _sb(Color("#4a3c86"), SAKURA))
	th.set_stylebox("pressed", "Button", _sb(Color("#ff9ecf"), Color("#ffd1e8")))
	th.set_stylebox("hover_pressed", "Button", _sb(Color("#ffb3d9"), Color.WHITE))
	th.set_stylebox("disabled", "Button", _sb(Color("#2a2344"), Color("#3d3466"), 1))
	th.set_stylebox("focus", "Button", _sb(Color(0, 0, 0, 0), SKY, 2))
	th.set_color("font_color", "Button", Color("#fff4fb"))
	th.set_color("font_hover_color", "Button", Color.WHITE)
	th.set_color("font_pressed_color", "Button", Color("#2b1240"))
	th.set_color("font_hover_pressed_color", "Button", Color("#2b1240"))
	th.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.38))
	_theme = th
	return th

static var sel_path := "war"
static var sel_scheme := "sway"
static var sel_city := -1


static func box(bg: Color, border: Color, rad := 10, bw := 2, pad := 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad * 0.7
	sb.content_margin_bottom = pad * 0.7
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 4
	return sb


static func card(parent: Control, border := LINE, bg := CARD) -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", box(bg, Color(border, 0.85), 16, 2, 14))
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pc.add_child(v)
	parent.add_child(pc)
	return v


static func lbl(parent: Control, text: String, size := 16, col := Color.WHITE, wrap := true) -> Label:
	var l := Game.make_label(text, size, col, 2)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(l)
	return l


static func head(parent: Control, text: String, col := GOLD) -> Label:
	var l := Game.make_label(text, 22, col, 4, Game.title_font)
	parent.add_child(l)
	return l


static func bar(parent: Control, v: float, col: Color, text := "") -> void:
	var pb := ProgressBar.new()
	pb.min_value = 0
	pb.max_value = 1.0
	pb.value = clampf(v, 0.0, 1.0)
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 16)
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fg := StyleBoxFlat.new()
	fg.bg_color = col
	fg.set_corner_radius_all(6)
	var bgs := StyleBoxFlat.new()
	bgs.bg_color = Color(0, 0, 0, 0.45)
	bgs.set_corner_radius_all(6)
	pb.add_theme_stylebox_override("fill", fg)
	pb.add_theme_stylebox_override("background", bgs)
	if text != "":
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		parent.add_child(h)
		var t := Game.make_label(text, 14, Color(1, 1, 1, 0.85), 2)
		t.custom_minimum_size.x = 230
		h.add_child(t)
		h.add_child(pb)
	else:
		parent.add_child(pb)


static func btn(parent: Control, text: String, cb: Callable, disabled := false, size := 15) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = disabled
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


static func row(parent: Control, sep := 8) -> HFlowContainer:
	var r := HFlowContainer.new()
	r.add_theme_constant_override("h_separation", sep)
	r.add_theme_constant_override("v_separation", sep)
	parent.add_child(r)
	return r


static func chip(parent: Control, text: String, col := GOLD) -> void:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", box(Color(0, 0, 0, 0.35), Color(col, 0.6), 14, 1, 10))
	pc.add_child(Game.make_label(text, 16, col, 2))
	parent.add_child(pc)


# ---------------------------------------------------------------- головне вікно

static func open(h: Hud, tab := "char") -> void:
	Ventures.bind(h.world.pol)
	var s := Paths.st()
	var p := Player.ensure(Game.state)
	var root := PanelContainer.new()
	root.add_theme_stylebox_override("panel", box(BG, SAKURA.darkened(0.15), 22, 3, 16))
	root.custom_minimum_size = Vector2(1500, 840)
	root.theme = theme()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	root.add_child(v)
	# верхня смуга: герб, ім'я, титул, ресурси
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	v.add_child(top)
	var crest := Game.make_label(Domain.title().icon, 46, Color.WHITE, 0)
	top.add_child(crest)
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 0)
	top.add_child(nv)
	nv.add_child(Game.make_label("%s %s" % [Domain.title_name(), Game.state.get("hero_name", "Герой")], 26, GOLD, 4, Game.title_font))
	var sd := Domain.side()
	nv.add_child(Game.make_label("%s · зосередження: %s %s" % [h.world.wd.realms[sd].full_name if sd >= 0 else "вільний меч", Paths.PATHS[s.focus].icon, Paths.PATHS[s.focus].name], 14, Color(1, 1, 1, 0.75), 2))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 8)
	top.add_child(chips)
	chip(chips, "💰 %d" % int(p.gold))
	chip(chips, "✨ %d престижу" % int(s.prestige), Color("#e8d0ff"))
	chip(chips, "🌟 %d слави" % int(s.renown), Color("#a8f0c0"))
	chip(chips, "⭐ %d заслуг" % int(Domain.st().merit), Color("#ffb37a"))
	chip(chips, "🎖️ %d" % s.awards.size(), Color("#7ad0ff"))
	# тіло: меню ліворуч, вміст праворуч
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	var nav := VBoxContainer.new()
	nav.add_theme_constant_override("separation", 6)
	nav.custom_minimum_size.x = 210
	body.add_child(nav)
	for t in TABS:
		var b := Button.new()
		b.text = t[1]
		b.toggle_mode = true
		b.button_pressed = t[0] == tab
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(210, 42)
		b.add_theme_font_size_override("font_size", 18)
		var tid: String = t[0]
		b.pressed.connect(func(): open(h, tid))
		nav.add_child(b)
	if not s.pending.is_empty():
		btn(nav, "❗ Подія чекає", func(): h.open_path_event(str(s.pending[0])), false, 17)
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(1240, 660)
	body.add_child(sc)
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 10)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(c)
	match tab:
		"char":
			_char(h, c)
		"court":
			_court(h, c)
		"holds":
			_holds(h, c)
		"paths":
			_paths(h, c)
		"peaks":
			_peaks(h, c)
		"diplo":
			_diplo(h, c)
		"intrigue":
			_intrigue(h, c)
		"trade":
			_trade(h, c)
		"war":
			_war(h, c)
		"awards":
			_awards(h, c)
		"story":
			_story(h, c)
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(bottom)
	bottom.add_child(Game.make_label("P — Престол · Y — торгівля · L — володіння · M — мапа    ", 14, Color(1, 1, 1, 0.45), 0))
	var cl := btn(bottom, "Закрити (Esc)", h.close_overlay, false, 18)
	cl.custom_minimum_size = Vector2(260, 0)
	h._show_overlay(root, 0.6)


static func _char(h: Hud, c: VBoxContainer) -> void:
	var s := Paths.st()
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	c.add_child(r)
	for k in Paths.SKILLS:
		var cv := card(r)
		cv.add_child(Game.make_label(Paths.SKILLS[k].icon, 30, Color.WHITE, 0))
		cv.add_child(Game.make_label(str(Paths.skill(k)), 34, GOLD, 4, Game.title_font))
		cv.add_child(Game.make_label(Paths.SKILLS[k].name, 15, Color(1, 1, 1, 0.8), 2))
	var pv := card(c)
	head(pv, "🧭 Шляхи життя — зосередження дає +6 досвіду щодня й +25% до досвіду шляху")
	for k in Paths.PATHS:
		var P: Dictionary = Paths.PATHS[k]
		var l := Paths.level(k)
		var nx := Paths.next_xp(k)
		var prev: int = 0 if l == 0 else Paths.LEVELS[l - 1]
		var frac := 1.0 if nx < 0 else float(int(s.xp[k]) - prev) / float(nx - prev)
		bar(pv, frac, P.color, "%s %s — рів. %d %s" % [P.icon, P.name, l, ("(очок: %d)" % Paths.points(k)) if Paths.points(k) > 0 else ""])
	var fr := row(pv)
	for k in Paths.PATHS:
		var kk: String = k
		var b := btn(fr, "%s %s" % [Paths.PATHS[k].icon, "Зосередитись" if str(s.focus) != k else "✔ Зосереджено"], func():
			s.focus = kk
			open(h, "char"), str(s.focus) == k)
		b.tooltip_text = Paths.PATHS[k].desc
	var ov := card(c)
	head(ov, "📜 Коротко")
	var d := Domain.st()
	lbl(ov, "Поселень %d · жителів %d · дружина %d/%d · загонів %d · майстерень %d · торгових угод %d · змов %d · компроматів %d · претензій %d · перемог %d · вдалих змов %d · мирів %d" % [
		d.towns.size(), Domain.total_pop(), Army.count(), Army.cap(Player.ensure(Game.state)), d.bands.size(), s.shops.size(), s.pacts.values().filter(func(x): return x == "trade").size(),
		s.schemes.size(), s.hooks.size(), s.claims.size(), Paths.stat("battles"), Paths.stat("schemes_ok"), Paths.stat("peace")], 15)
	var best := ""
	var bv := -1.0
	for k in Paths.PEAKS:
		if Paths.peak_value(k) > bv:
			bv = Paths.peak_value(k)
			best = k
	lbl(ov, "Найближча амбіція: %s %s (рівень %d) — %d%%. Гра нескінченна: меч, монета, слово, тінь, гільдія, острів — усе одразу або що завгодно." % [Paths.PEAKS[best].icon, Paths.PEAKS[best].name, Paths.amb_tier(best) + 1, int(bv * 100)], 15, MINT)
	if Island.owned():
		lbl(ov, "🏝️ Острів «%s»: поселень %d%s." % [Island.name_of(), Island.towns(h.world.wd).size(), " · 👑 Острівне королівство" if bool(Island.st().get("king", false)) else ""], 15, SKY)


static func _skills_text(c: Dictionary) -> String:
	var bits: Array = []
	for k in Court.SK:
		bits.append("%s%d" % [Paths.SKILLS[k].icon, Court.skill(c, k)])
	return " ".join(PackedStringArray(bits))


static func _role_text(c: Dictionary) -> String:
	var r := str(c.get("role", ""))
	if r.begins_with("office:"):
		return "%s %s" % [Orgs.OFFICES[r.substr(7)].icon, Orgs.OFFICES[r.substr(7)].name]
	if r.begins_with("general:"):
		return "⚑ генерал загону"
	if r.begins_with("tutor:"):
		return "📚 наставник(ця) %s" % r.substr(6)
	return "без посади"


static func _court(h: Hud, c: VBoxContainer) -> void:
	Court.sync_family()
	var s := Court.st()
	var fam := Family.st()
	lbl(c, "👑 Двір і династія. Придворні мають навички й риси — признач їх на посади, генералами загонів чи наставниками дітей. Діти вчаться: обери фокус і наставника — у %d років отримають освіту 1–4★." % Family.HEIR_AGE, 15, SAKURA.lightened(0.3))
	var dv := card(c, SAKURA.darkened(0.2))
	head(dv, "🌳 Династія «%s»" % str(Game.state.get("hero_name", "Героя")).get_slice(" ", 0), SAKURA.lightened(0.2))
	lbl(dv, "Подружжя: %s · дітей: %d" % [str(fam.spouse.name) if not fam.spouse.is_empty() else "немає (шлюб — у вікні Родина, F)", fam.kids.size()], 15)
	for k in fam.kids:
		var age := Family.age(k)
		var kr := row(dv)
		if age >= Family.HEIR_AGE:
			lbl(kr, "%s %s, %d р. — дорослий(а), при дворі %s" % ["👧" if k.female else "👦", k.name, age, k.talent[0]], 15).custom_minimum_size.x = 900
			continue
		if age < 4:
			lbl(kr, "👶 %s, %d р. — ще мале, вчитися зарано" % [k.name, age], 15, Color(1, 1, 1, 0.65))
			continue
		var e := Court.edu(k)
		var tut := Court.by_id(int(e.tutor))
		lbl(kr, "%s %s, %d р. · фокус %s %s · наставник: %s · освіта зараз %s" % ["👧" if k.female else "👦", k.name, age, Paths.SKILLS[e.focus].icon, Paths.SKILLS[e.focus].name,
			tut.name if not tut.is_empty() else "нема", "★".repeat(Court.edu_stars(k))], 15).custom_minimum_size.x = 900
		var fr := row(dv)
		var kk: Dictionary = k
		for sk in Court.SK:
			var ss: String = sk
			var b := btn(fr, "%s %s" % [Paths.SKILLS[sk].icon, Paths.SKILLS[sk].name], func():
				Court.set_focus(kk, ss)
				open(h, "court"), false, 13)
			b.toggle_mode = true
			b.button_pressed = str(e.focus) == sk
		for cc in s.list:
			if str(cc.get("fam", "")) == "kid:" + str(k.name):
				continue
			var cid := int(cc.id)
			btn(fr, "📚 %s (%s%d)" % [cc.name, Paths.SKILLS[e.focus].icon, Court.skill(cc, e.focus)], func():
				Court.set_tutor(kk, cid)
				open(h, "court"), int(e.tutor) == cid, 13)
	var pv := card(c)
	head(pv, "🎭 Придворні (%d/%d)" % [s.list.size(), Court.court_cap()])
	if s.list.is_empty():
		lbl(pv, "Двір порожній. Запроси гостей нижче.", 15, Color(1, 1, 1, 0.6))
	for cc in s.list:
		var cid := int(cc.id)
		var tr: Array = cc.traits.map(func(t): return Court.TRAITS[t].name)
		lbl(pv, "%s %s, %d р. (%s) · %s · %s · %s%s" % ["👩" if cc.female else "👨", cc.name, int(cc.age), cc.from, _skills_text(cc), ", ".join(PackedStringArray(tr)), _role_text(cc),
			(" · освіта %s %s" % [Court.EDU[cc.edu[0]][int(cc.edu[1])], "★".repeat(int(cc.edu[1]) + 1)]) if cc.has("edu") else ""], 15, GOLD if str(cc.role) != "" else Color.WHITE)
		var r := row(pv)
		for ok in Orgs.open_offices():
			var oo: String = ok
			btn(r, "%s %s" % [Orgs.OFFICES[ok].icon, Orgs.OFFICES[ok].name], func():
				if not h._err(Court.appoint(cid, oo)):
					h.toast("📜 %s — тепер %s." % [Court.by_id(cid).name, Orgs.OFFICES[oo].name], GOLD)
					open(h, "court"), str(cc.role) == "office:" + ok, 13)
		for b in Domain.st().bands:
			var bb: Dictionary = b
			btn(r, "⚑ Генерал «%s»" % b.name, func():
				if not h._err(Court.make_general(cid, bb)):
					h.toast("⚑ %s очолив(ла) «%s»: +%d%% сили." % [Court.by_id(cid).name, bb.name, int(Court.general_bonus(bb) * 100)], GOLD)
					open(h, "court"), str(cc.role) == "general:%d" % int(b.id), 13)
		if str(cc.role) != "":
			btn(r, "Зняти з посади", func():
				Court.unassign(Court.by_id(cid))
				open(h, "court"), false, 13)
		if str(cc.get("fam", "")) == "":
			btn(r, "🚪 Відпустити", func():
				Court.dismiss(cid)
				open(h, "court"), false, 13)
	var gv := card(c, MINT.darkened(0.3))
	head(gv, "🚪 Гості біля брами (оновлюються раз на 10 днів)", MINT)
	var gs := Court.guests()
	if gs.is_empty():
		lbl(gv, "Сьогодні ніхто не прийшов. Навіть бард.", 15, Color(1, 1, 1, 0.6))
	for i in gs.size():
		var g: Dictionary = gs[i]
		var tr2: Array = g.traits.map(func(t): return Court.TRAITS[t].name)
		var r2 := row(gv)
		lbl(r2, "%s %s, %d р. — %s · %s · %s" % ["👩" if g.female else "👨", g.name, int(g.age), g.from, _skills_text(g), ", ".join(PackedStringArray(tr2))], 15).custom_minimum_size.x = 900
		var ii: int = i
		btn(r2, "Запросити (%d💰)" % (100 + 30 * Court.st().list.size()), func():
			if not h._err(Court.invite(ii)):
				open(h, "court"), false, 14)


static func _holds(h: Hud, c: VBoxContainer) -> void:
	var wd: WorldData = h.world.wd
	var s := Holdings.st()
	lbl(c, "🏴 Захоплені шахти й підземелля дають руду, золото й спорядження, що його виносять авантюристи. Захопити можна зачищене підземелля (вікно підземелля на мапі). Своя гільдія приймає контракти.", 15, SKY)
	var hv := card(c)
	head(hv, "🏴 Твої шахти й підземелля (%d)" % s.list.size())
	if s.list.is_empty():
		lbl(hv, "Поки нічого. Зачисти підземелля — сам(а) або контрактом гільдії «⚔️ Зачистити підземелля» — і захопи його.", 15, Color(1, 1, 1, 0.6))
	for hd in s.list:
		var d: Dictionary = wd.dungeons[int(hd.id)]
		var r := row(hv)
		lbl(r, "%s %s · рів. %d · охорона %d · %s · дохід %d 💰%s" % ["⛏️" if Holdings.is_mine(d) else "🕳️", d.name, int(hd.lvl), int(hd.guards),
			("видобуто руди %d" % int(hd.mined)) if Holdings.is_mine(d) else "авантюристи нишпорять", int(hd.earned), " · ⚠️ монстри повернулись!" if int(hd.lost_day) >= 0 else ""], 15, Color.WHITE if int(hd.lost_day) < 0 else SAKURA).custom_minimum_size.x = 900
		var hh: Dictionary = hd
		btn(r, "⬆️ Рівень (%d💰)" % (600 * int(hd.lvl)), func():
			if not h._err(Holdings.upgrade(hh)):
				open(h, "holds"), int(hd.lvl) >= 5, 14)
	var lv := card(c, GOLD.darkened(0.4))
	head(lv, "📦 Склади поселень — сюди авантюристи носять знахідки (місця ∞)")
	var lr := row(lv)
	var au := btn(lr, "Автопродаж знахідок: %s" % ("так" if bool(s.auto_sell) else "ні"), func():
		s.auto_sell = not bool(s.auto_sell)
		open(h, "holds"), false, 14)
	au.toggle_mode = true
	au.button_pressed = bool(s.auto_sell)
	var p := Player.ensure(Game.state)
	var any := false
	for tw in Domain.towns():
		var wh: Array = Domain.warehouse(tw)
		if wh.is_empty():
			continue
		any = true
		var tr := row(lv)
		lbl(tr, "🏘️ «%s» — %d речей" % [tw.name, wh.size()], 15, GOLD).custom_minimum_size.x = 520
		btn(tr, "💰 Продати все (%d 💰)" % wh.reduce(func(acc, it): return acc + int(int(it.get("price", 50)) * 0.6), 0), func():
			var g := 0
			for it in wh:
				g += int(int(it.get("price", 50)) * 0.6)
			wh.clear()
			p.gold = int(p.gold) + g
			h.toast("Продано зі складу на %d 💰." % g, GOLD)
			open(h, "holds"), false, 13)
		for i in mini(wh.size(), 8):
			var it: Dictionary = wh[i]
			var r2 := row(lv)
			lbl(r2, "   %s (рів. %d) · %d 💰" % [str(it.get("name", "річ")), int(it.get("lvl", 1)), int(int(it.get("price", 50)) * 0.6)], 14).custom_minimum_size.x = 700
			var ii: int = i
			btn(r2, "🎒 У сумку", func():
				if Player.give_item(p, wh[ii]):
					wh.remove_at(ii)
				else:
					h._err("Сумка повна.")
				open(h, "holds"), false, 13)
		if wh.size() > 8:
			lbl(lv, "   …і ще %d. Решта — у садибі поселення («Скриня» → склад)." % (wh.size() - 8), 13, Color(1, 1, 1, 0.55))
	for i in s.loot.size():
		any = true
		var it2: Dictionary = s.loot[i]
		var r3 := row(lv)
		lbl(r3, "%s (рів. %d) · без поселення" % [str(it2.get("name", "річ")), int(it2.get("lvl", 1))], 14).custom_minimum_size.x = 700
		var jj: int = i
		btn(r3, "🎒 У сумку", func():
			if Player.give_item(p, s.loot[jj]):
				s.loot.remove_at(jj)
			open(h, "holds"), false, 13)
	if not any:
		lbl(lv, "Склади порожні. Захопи підземелля — авантюристи самі принесуть здобич у найближче поселення.", 14, Color(1, 1, 1, 0.6))
	var gv := card(c, MINT.darkened(0.3))
	var G := Orgs.guild("adv")
	head(gv, "📋 Твоя гільдія авантюристів", MINT)
	if G.is_empty():
		lbl(gv, "Гільдії ще немає: збудуй «Гільдію авантюристів» у поселенні (Контора, потрібен титул барона). Вступити до гільдії міста й брати її квести можна, як і раніше, у будь-якому місті.", 15, Color(1, 1, 1, 0.65))
	else:
		lbl(gv, "%s · членів %d · репутація %d · сила %.0f · контрактів %d/%d. Видавай завдання — авантюристи виконують їх самі, з шансом успіху від сили гільдії." % [G.name, int(G.members), int(G.rep), Holdings.guild_power(), s.contracts.size(), 2 + Orgs.guild_lvl("adv")], 15)
		for ct in s.contracts:
			lbl(gv, "⏳ %s %s — до дня %d" % [Holdings.CONTRACTS[ct.kind].icon, Holdings.CONTRACTS[ct.kind].name, int(ct.due)], 14, GOLD)
		var r3 := row(gv)
		for k in Holdings.CONTRACTS:
			var C: Dictionary = Holdings.CONTRACTS[k]
			var kk: String = k
			var b := btn(r3, "%s %s (%d💰, %d дн.)" % [C.icon, C.name, int(C.cost), int(C.days)], func():
				if not h._err(Holdings.issue(kk)):
					h.toast("📋 Контракт вивішено на дошці гільдії!", MINT)
					open(h, "holds"), false, 13)
			b.tooltip_text = C.desc


static func _paths(h: Hud, c: VBoxContainer) -> void:
	var r := row(c)
	for k in Paths.PATHS:
		var kk: String = k
		var b := btn(r, "%s %s (%d)" % [Paths.PATHS[k].icon, Paths.PATHS[k].name, Paths.level(k)], func():
			sel_path = kk
			open(h, "paths"), false, 17)
		b.toggle_mode = true
		b.button_pressed = k == sel_path
	var P: Dictionary = Paths.PATHS[sel_path]
	lbl(c, "%s %s — %s Вільних очок: %d. Досвід: %d (наступний рівень — %s)." % [P.icon, P.name, P.desc, Paths.points(sel_path), int(Paths.st().xp[sel_path]),
		str(Paths.next_xp(sel_path)) if Paths.next_xp(sel_path) > 0 else "максимум"], 16, Color("#ffd6ec"))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	c.add_child(cols)
	for bi in P.branches.size():
		var br: Array = P.branches[bi]
		var cv := card(cols, P.color.darkened(0.3))
		head(cv, br[0], P.color.lightened(0.2))
		for pi in br[1].size():
			var pk: Array = br[1][pi]
			var owned := Paths.has(pk[0])
			var why := Paths.can_take(sel_path, bi, pi)
			var pc := PanelContainer.new()
			pc.add_theme_stylebox_override("panel", box(Color(P.color, 0.35) if owned else Color(0, 0, 0, 0.3), P.color if owned or why == "" else Color(1, 1, 1, 0.15), 10, 2, 10))
			cv.add_child(pc)
			var pv := VBoxContainer.new()
			pc.add_child(pv)
			pv.add_child(Game.make_label(("✔ " if owned else "") + str(pk[1]), 18, GOLD if owned else Color.WHITE, 2))
			lbl(pv, pk[2], 14, Color(1, 1, 1, 0.8))
			if not owned:
				var bb := btn(pv, "Взяти перк" if why == "" else why, func():
					if not h._err(Paths.take(sel_path, bi, pi)):
						h.toast("🧭 Новий перк: %s!" % pk[1], GOLD)
						open(h, "paths"), why != "", 13)
				bb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if pi < br[1].size() - 1:
				var ar := Game.make_label("▼", 16, Color(P.color, 0.7), 0)
				ar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				cv.add_child(ar)


static func _peaks(h: Hud, c: VBoxContainer) -> void:
	lbl(c, "🌟 Гра нескінченна — тут немає фіналу. Амбіції лише показують, куди можна рости. Досягнув рівня — ціль подвоюється, а ти отримуєш престиж. Іди всіма шляхами одночасно, як хочеш.", 16, SAKURA.lightened(0.3))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	c.add_child(grid)
	for k in Paths.PEAKS:
		var K: Dictionary = Paths.PEAKS[k]
		var t := Paths.amb_tier(k)
		var col: Color = Paths.PATHS[K.path].color
		var cv := card(grid, col.darkened(0.1))
		cv.custom_minimum_size = Vector2(605, 0)
		head(cv, "%s %s · рівень %d" % [K.icon, K.name, t], col.lightened(0.35))
		lbl(cv, K.desc, 14, Color(1, 1, 1, 0.7))
		bar(cv, Paths.peak_value(k), col, "До рівня %d: %d%%" % [t + 1, int(Paths.peak_value(k) * 100)])
		for part in Paths.peak_progress(k):
			bar(cv, float(part[0]) / float(part[1]), Color(col, 0.55), "  %s: %d / %d" % [part[2], int(part[0]), int(part[1])])


static func _diplo(h: Hud, c: VBoxContainer) -> void:
	var pol: Politics = h.world.pol
	var s := Paths.st()
	lbl(c, "🕊️ Дипломатія %d · угод %d/%d. Подарунки й посли підіймають прихильність; з 30+ — торгові угоди, з 60+ — союз. Прихильність 70+ або компромат дозволяють вимагати маєтки за претензіями." % [
		Paths.skill("dip"), s.pacts.values().filter(func(x): return x == "trade").size(), Ventures.pact_slots()], 15, Color("#ffd6ec"))
	for S in pol.P.realms:
		var id := int(S.id)
		if bool(S.dead) or pol.is_demon(id):
			continue
		var R: Dictionary = h.world.wd.realms[id]
		var op := Ventures.opinion(id)
		var cv := card(c, R.color.darkened(0.2))
		var tags: Array = []
		if id == Domain.side():
			tags.append("👑 твій сюзерен")
		if Domain.side() >= 0 and pol.at_war(id, Domain.side()):
			tags.append("⚔️ ворог сюзерена")
		if s.pacts.has(str(id)):
			tags.append("📜 торгова угода" if s.pacts[str(id)] == "trade" else "🤝 союз")
		if s.hooks.has(id):
			tags.append("📁 компромат")
		head(cv, "%s — %s" % [R.full_name, pol.ruler_full(id)], R.color.lightened(0.35))
		lbl(cv, "Стабільність %d%% · 💰 %s · війн: %d %s" % [int(S.stability), Politics.fmt(int(S.gold)), pol.wars_of(id).size(), " · ".join(PackedStringArray(tags))], 14, Color(1, 1, 1, 0.8))
		bar(cv, (op + 100) / 200.0, Color("#7ad0ff") if op >= 0 else Color("#e0605a"), "Прихильність до тебе: %+d" % op)
		var r := row(cv)
		btn(r, "🎁 Подарунок (%d💰)" % Ventures.gift_cost(), func():
			if not h._err(Ventures.gift(id)):
				h.toast("🎁 Дар прийнято з поклоном.", GOLD)
				open(h, "diplo"))
		btn(r, "✉️ Посли", func():
			var m := Ventures.envoy(id)
			if m.begins_with("Ще рано"):
				h._err(m)
			else:
				h.toast(m, Color("#a8f0c0"), 5.0)
			open(h, "diplo"))
		if not s.pacts.has(str(id)):
			btn(r, "📜 Торгова угода", func():
				if not h._err(Ventures.trade_pact(id)):
					h.toast("📜 Угоду підписано: +%d 💰 щодня." % Ventures.pact_income(id), GOLD)
					open(h, "diplo"), op < 30)
			btn(r, "🤝 Союз", func():
				if not h._err(Ventures.alliance(id)):
					h.toast("🤝 Союз укладено!", GOLD)
					open(h, "diplo"), op < 60)
		else:
			btn(r, "❌ Розірвати угоду", func():
				s.pacts.erase(str(id))
				Ventures.add_opinion(id, -15)
				open(h, "diplo"))
	var wv := card(c)
	head(wv, "⚖️ Війни світу — стань посередником")
	var any := false
	for w in pol.P.wars:
		if pol.is_demon(int(w.leader_a)) or pol.is_demon(int(w.leader_d)):
			continue
		any = true
		var r2 := row(wv)
		lbl(r2, "«%s»: %s ⚔ %s · рахунок %d" % [w.name, pol.rname(int(w.leader_a)), pol.rname(int(w.leader_d)), int(w.score)], 14).custom_minimum_size.x = 820
		var ww: Dictionary = w
		btn(r2, "🕊️ Запропонувати мир", func():
			var m := Ventures.mediate(pol, ww)
			h.toast(m, Color("#a8f0c0"), 6.0)
			open(h, "diplo"))
	if not any:
		lbl(wv, "Зараз між людськими державами мир. Насолоджуйся — це ненадовго.", 15, Color(1, 1, 1, 0.6))


static func _intrigue(h: Hud, c: VBoxContainer) -> void:
	var pol: Politics = h.world.pol
	var s := Paths.st()
	lbl(c, "🗡️ Інтриги %d · сила змов %.1f/день · змов %d/%d. Шпигунмайстер і гільдія злодіїв допомагають. Кожного дня змову можуть розкрити!" % [
		Paths.skill("int"), Ventures.scheme_power(), s.schemes.size(), Ventures.scheme_slots()], 15, Color("#ffd6ec"))
	var av := card(c)
	head(av, "Активні змови")
	if s.schemes.is_empty():
		lbl(av, "Жодної. Підозріло чесно.", 15, Color(1, 1, 1, 0.6))
	for sc in s.schemes:
		var S: Dictionary = Ventures.SCHEMES[sc.kind]
		bar(av, float(sc.prog) / float(sc.diff), Color("#c9a0ff"), "%s %s → %s" % [S.icon, S.name, pol.rname(int(sc.target))])
	var nv := card(c)
	head(nv, "Нова змова")
	var r := row(nv)
	for k in Ventures.SCHEMES:
		var kk: String = k
		var b := btn(r, "%s %s" % [Ventures.SCHEMES[k].icon, Ventures.SCHEMES[k].name], func():
			sel_scheme = kk
			open(h, "intrigue"))
		b.toggle_mode = true
		b.button_pressed = k == sel_scheme
		b.tooltip_text = Ventures.SCHEMES[k].desc
	lbl(nv, "%s — %s. Складність %d. Обери ціль:" % [Ventures.SCHEMES[sel_scheme].name, Ventures.SCHEMES[sel_scheme].desc, int(Ventures.SCHEMES[sel_scheme].diff)], 14, Color(1, 1, 1, 0.75))
	var tr := row(nv)
	for S2 in pol.P.realms:
		var id := int(S2.id)
		if bool(S2.dead) or pol.is_demon(id):
			continue
		btn(tr, "%s (%+d)" % [pol.rname(id), Ventures.opinion(id)], func():
			if not h._err(Ventures.start_scheme(sel_scheme, id)):
				h.toast("🗡️ Змову розпочато. Тихо…", Color("#c9a0ff"))
				open(h, "intrigue"), false, 14)
	var hv := card(c)
	head(hv, "📁 Компромат і 📜 претензії")
	lbl(hv, "На гачку: %s" % (", ".join(PackedStringArray(s.hooks.map(func(i): return pol.ruler_full(int(i))))) if not s.hooks.is_empty() else "нікого"), 15)
	lbl(hv, "Претензії: %s (керувати — у розділі «⚔️ Війна»)" % (", ".join(PackedStringArray(s.claims.map(func(i): return h.world.wd.baronies[int(i)].name))) if not s.claims.is_empty() else "немає"), 15)


## Ринок, де стоїть герой (у місті чи поруч на мапі), або найближчий — лише для перегляду.
static func _market_here(h: Hud) -> Array:
	var wd: WorldData = h.world.wd
	if h.world.town != null and h.world.town.b.has("id") and not h.world.town.b.has("own") and not h.world.town.b.has("own_home"):
		var tb: Dictionary = h.world.town.b
		if int(tb.id) >= 0 and int(tb.id) < wd.baronies.size() and wd.baronies[int(tb.id)].name == tb.name:
			return [wd.baronies[int(tb.id)], true]
	var hc := Vector2(h.world.hero_cell())
	var best: Dictionary = {}
	var bd := 1e9
	for b in Economy.markets(wd):
		var d := Vector2(int(b.x), int(b.y)).distance_to(hc)
		if d < bd:
			bd = d
			best = b
	return [best, bd <= 2.5]


static func _trade(h: Hud, c: VBoxContainer) -> void:
	var r := row(c)
	for t in [["market", "🏪 Ринок"], ["prices", "📊 Ціни світу"], ["caravans", "🐪 Каравани"], ["shops", "🏭 Майстерні й угоди"], ["news", "📰 Новини ринку"]]:
		var tid: String = t[0]
		var b := btn(r, t[1], func():
			sel_trade = tid
			open(h, "trade"), false, 17)
		b.toggle_mode = true
		b.button_pressed = tid == sel_trade
	match sel_trade:
		"market":
			_trade_market(h, c)
		"prices":
			_trade_prices(h, c)
		"caravans":
			_trade_caravans(h, c)
		"shops":
			_trade_shops(h, c)
		"news":
			var nv := card(c)
			head(nv, "📰 Новини ринку")
			if Economy.st().log.is_empty():
				lbl(nv, "Поки тихо. Купці грають у кості й скаржаться на податки.", 15, Color(1, 1, 1, 0.6))
			for e in Economy.st().log:
				lbl(nv, "День %d · %s" % [int(e.d), e.t], 15)


static func _trade_market(h: Hud, c: VBoxContainer) -> void:
	var wd: WorldData = h.world.wd
	var mh := _market_here(h)
	var b: Dictionary = mh[0]
	var here: bool = mh[1]
	if b.is_empty():
		lbl(c, "Ринків поблизу немає.", 16)
		return
	var p := Player.ensure(Game.state)
	var top := card(c, SAKURA.darkened(0.2))
	head(top, "🏪 Ринок %s · %s" % [b.name, h.world.pol.rname(int(b.owner))], SAKURA.lightened(0.2))
	lbl(top, ("Ти тут — можна купувати й продавати. " if here else "Ти не в місті — ціни видно, а торгувати можна, лише прийшовши сюди. ") +
		"Вантаж %d/%d · 💰 %d. Купівля піднімає ціну, продаж — знижує. Торгові перки й угоди збільшують прибуток." % [Economy.cargo_count(), Economy.cargo_cap(), int(p.gold)], 14, Color(1, 1, 1, 0.8))
	var g := GridContainer.new()
	g.columns = 7
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 6)
	c.add_child(g)
	for t in ["Товар", "Купити", "Продати", "Ринок", "Запас", "У тебе", "Дії"]:
		g.add_child(Game.make_label(t, 15, GOLD, 2))
	for k in Economy.GOODS:
		var G: Dictionary = Economy.GOODS[k]
		var pr := Economy.price(wd, b, k)
		var ratio := float(pr) / float(G.base)
		var tr := "▼ дешево" if ratio < 0.8 else ("▲ дорого" if ratio > 1.3 else "≈ норма")
		var tc := MINT if ratio < 0.8 else (SAKURA if ratio > 1.3 else Color(1, 1, 1, 0.7))
		g.add_child(Game.make_label("%s %s" % [G.icon, G.name], 16, Color.WHITE, 2))
		g.add_child(Game.make_label("%d 💰" % Economy.buy_price(wd, b, k), 16, Color.WHITE, 2))
		g.add_child(Game.make_label("%d 💰" % Economy.sell_price(wd, b, k), 16, Color.WHITE, 2))
		g.add_child(Game.make_label(tr, 15, tc, 2))
		g.add_child(Game.make_label(str(int(Economy.market(wd, b)[k])), 15, Color(1, 1, 1, 0.75), 2))
		var have := int(Economy.st().cargo.get(k, 0))
		g.add_child(Game.make_label(str(have) if have > 0 else "—", 15, GOLD if have > 0 else Color(1, 1, 1, 0.4), 2))
		var ar := HBoxContainer.new()
		ar.add_theme_constant_override("separation", 4)
		g.add_child(ar)
		var kk: String = k
		for q in [1, 10]:
			var qq: int = q
			btn(ar, "+%d" % q, func():
				if not h._err(Economy.buy(wd, b, kk, qq)):
					Audio.sfx("buy")
					open(h, "trade"), not here, 14)
		btn(ar, "Продати все", func():
			var got := Economy.sell(wd, b, kk, have)
			h.toast("Продано за %d 💰." % got, GOLD)
			Audio.sfx("coin")
			open(h, "trade"), not here or have <= 0, 14)


static func _near_markets(h: Hud, n: int) -> Array:
	var wd: WorldData = h.world.wd
	var hc := Vector2(h.world.hero_cell())
	var ms := Economy.markets(wd).filter(func(b): return b.type in ["city", "capital", "town", "port", "mine", "fortress"])
	ms.sort_custom(func(a, b): return Vector2(int(a.x), int(a.y)).distance_to(hc) < Vector2(int(b.x), int(b.y)).distance_to(hc))
	return ms.slice(0, n)


static func _trade_prices(h: Hud, c: VBoxContainer) -> void:
	var wd: WorldData = h.world.wd
	var ms := _near_markets(h, 7)
	lbl(c, "📊 Ціни продажу в найближчих містах. 🟢 — дешево (купуй), 🌸 — дорого (продавай). Знизу — найкращі угоди просто зараз.", 15, SKY)
	var g := GridContainer.new()
	g.columns = ms.size() + 1
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 5)
	c.add_child(g)
	g.add_child(Game.make_label("Товар", 15, GOLD, 2))
	for b in ms:
		g.add_child(Game.make_label(str(b.name), 14, GOLD, 2))
	for k in Economy.GOODS:
		g.add_child(Game.make_label("%s %s" % [Economy.GOODS[k].icon, Economy.GOODS[k].name], 15, Color.WHITE, 2))
		for b in ms:
			var pr := Economy.price(wd, b, k)
			var ratio := float(pr) / float(Economy.GOODS[k].base)
			g.add_child(Game.make_label(str(pr), 15, MINT if ratio < 0.8 else (SAKURA if ratio > 1.3 else Color(1, 1, 1, 0.8)), 2))
	var deals: Array = []
	for a in ms:
		for b in ms:
			if a == b:
				continue
			for k in Economy.GOODS:
				var gain := Economy.sell_price(wd, b, k) - Economy.buy_price(wd, a, k)
				if gain > 0:
					deals.append([gain, k, a, b])
	deals.sort_custom(func(x, y): return x[0] > y[0])
	var dv := card(c, MINT.darkened(0.3))
	head(dv, "💡 Найкращі угоди (за одиницю)", MINT)
	if deals.is_empty():
		lbl(dv, "Ціни вирівнялись — вигідних угод поблизу немає. Глянь далі або зачекай на новини ринку.", 15, Color(1, 1, 1, 0.6))
	for d in deals.slice(0, 6):
		lbl(dv, "%s %s: купити в %s → продати в %s · +%d 💰 за одиницю" % [Economy.GOODS[d[1]].icon, Economy.GOODS[d[1]].name, d[2].name, d[3].name, int(d[0])], 15)


static func _trade_caravans(h: Hud, c: VBoxContainer) -> void:
	var wd: WorldData = h.world.wd
	var s := Economy.st()
	var cap := 1 + Paths.level("trade") / 2 + int(Paths.bonus("pact_slots"))
	lbl(c, "🐪 Власні каравани (%d/%d): самі шукають найвигідніший рейс поруч, купують дешево й продають дорого. Надлишок понад 1500 💰 обігових — тобі. Небезпека: розбійники, війни, окуповані землі. Охорона береже вантаж і везе більше." % [s.cvs.size(), cap], 15, SKY)
	for i in s.cvs.size():
		var cv: Dictionary = s.cvs[i]
		var cc := card(c, SAKURA.darkened(0.3))
		var status := ""
		if int(cv.to) >= 0:
			status = "у дорозі %s → %s (прибуття: день %d)" % [wd.baronies[int(cv.from)].name, wd.baronies[int(cv.to)].name, int(cv.eta)]
		else:
			status = "чекає в %s" % wd.baronies[int(cv.at)].name
		head(cc, "🐪 «%s» — веде %s" % [cv.name, cv.leader], SAKURA.lightened(0.25))
		var cg: Array = []
		for g in cv.cargo:
			cg.append("%s ×%d" % [Economy.GOODS[g].icon, int(cv.cargo[g])])
		lbl(cc, "%s · вантаж: %s · обігові %d 💰 · прибуток %+d 💰 за %d рейсів · охорона %d/3 · місткість %d%s" % [status, ", ".join(PackedStringArray(cg)) if not cg.is_empty() else "порожньо",
			int(cv.gold), int(cv.profit), int(cv.trips), int(cv.guards), Economy.cv_cap(cv), (" · останній рейс: " + str(cv.last)) if str(cv.get("last", "")) != "" else ""], 15)
		var rr := row(cc)
		var cvv: Dictionary = cv
		var gl := int(cv.guards)
		btn(rr, "🛡️ Охорона (%d 💰)" % Economy.GUARD_COST[gl] if gl < Economy.GUARD_COST.size() else "🛡️ Охорона найкраща", func():
			if not h._err(Economy.guard_up(cvv)):
				open(h, "trade"), gl >= Economy.GUARD_COST.size(), 14)
		btn(rr, "📦 Розпустити (+%d 💰)" % int(cv.gold), func():
			Player.ensure(Game.state).gold = int(Player.ensure(Game.state).gold) + int(cvv.gold)
			s.cvs.erase(cvv)
			open(h, "trade"), int(cv.to) >= 0, 14)
	var nv := card(c)
	head(nv, "➕ Новий караван — %d 💰 (включно з 1000 обігових). Обери рідне місто:" % Economy.CARAVAN_COST)
	var r := row(nv)
	for b in _near_markets(h, 6):
		var bb: Dictionary = b
		btn(r, "🐪 %s" % b.name, func():
			if not h._err(Economy.buy_caravan(wd, bb)):
				h.toast("🐪 Караван вирушить із %s, щойно знайде вигідний рейс!" % bb.name, GOLD, 5.0)
				open(h, "trade"), s.cvs.size() >= cap, 14)


static func _trade_shops(h: Hud, c: VBoxContainer) -> void:
	var pol: Politics = h.world.pol
	var s := Paths.st()
	var daily := 0
	for sh in s.shops:
		daily += int(sh.get("last", 0))
	for k in s.pacts:
		if s.pacts[k] == "trade":
			daily += Ventures.pact_income(int(k))
	lbl(c, "🏭 Майстерні %d/%d · дохід ~%d 💰/день · торговий прибуток за весь час %d 💰. Дохід майстерні залежить від ціни її товару в місті — живий ринок!" % [s.shops.size(), Ventures.shop_cap(), daily, Paths.stat("trade_earned")], 15, SKY)
	var mv := card(c)
	head(mv, "🏭 Твої майстерні")
	if s.shops.is_empty():
		lbl(mv, "Поки жодної. Купи першу нижче — і золото капатиме, поки ти рубаєш слизів.", 15, Color(1, 1, 1, 0.6))
	for i in s.shops.size():
		var sh: Dictionary = s.shops[i]
		var B: Dictionary = h.world.wd.baronies[int(sh.city)]
		var gk: String = Ventures.SHOPS[sh.kind].get("good", "beer")
		var r := row(mv)
		lbl(r, "%s %s %s у %s · %s за %d 💰 · %s · заробила %d 💰" % [Ventures.SHOPS[sh.kind].icon, Ventures.SHOPS[sh.kind].name, "★".repeat(int(sh.lvl)), B.name, Economy.GOODS[gk].name.to_lower(),
			Economy.price(h.world.wd, B, gk), "⏸ війна!" if bool(sh.get("paused", false)) else "+%d/день" % Ventures.shop_income(pol, sh), int(sh.earned)], 15).custom_minimum_size.x = 880
		var ii: int = i
		btn(r, "⬆️ Рівень (%d💰)" % (Ventures.shop_cost(sh.kind) * int(sh.lvl)), func():
			if not h._err(Ventures.upgrade_shop(ii)):
				open(h, "trade"), int(sh.lvl) >= 3)
	var bv := card(c)
	head(bv, "🛒 Купити майстерню")
	var cities := Ventures.shop_cities(h.world.wd, Vector2i(h.world.hero_cell()))
	if sel_city < 0 or not cities.any(func(x): return int(x.id) == sel_city):
		sel_city = int(cities[0].id) if not cities.is_empty() else -1
	var cr := row(bv)
	for cb in cities:
		var cid := int(cb.id)
		var b := btn(cr, "%s (рів. %d)" % [cb.name, int(cb.dev)], func():
			sel_city = cid
			open(h, "trade"), false, 14)
		b.toggle_mode = true
		b.button_pressed = cid == sel_city
	if sel_city >= 0:
		var kr := row(bv)
		var sc: Dictionary = h.world.wd.baronies[sel_city]
		for k in Ventures.SHOPS:
			var kk: String = k
			var g2: String = Ventures.SHOPS[k].good
			btn(kr, "%s %s — %d💰 (%s тут %d)" % [Ventures.SHOPS[k].icon, Ventures.SHOPS[k].name, Ventures.shop_cost(k), Economy.GOODS[g2].icon, Economy.price(h.world.wd, sc, g2)], func():
				if not h._err(Ventures.buy_shop(kk, h.world.wd.baronies[sel_city])):
					h.toast("🏭 Нова майстерня в %s!" % h.world.wd.baronies[sel_city].name, GOLD)
					open(h, "trade"), false, 14)
	var pv := card(c)
	head(pv, "📜 Торгові угоди")
	var any := false
	for k in s.pacts:
		if s.pacts[k] == "trade":
			any = true
			lbl(pv, "%s: +%d 💰/день" % [pol.rname(int(k)), Ventures.pact_income(int(k))], 15)
	if not any:
		lbl(pv, "Угод немає. Укладай їх у розділі «🕊️ Дипломатія» (прихильність 30+).", 15, Color(1, 1, 1, 0.6))


static func _war(h: Hud, c: VBoxContainer) -> void:
	var pol: Politics = h.world.pol
	var s := Paths.st()
	var p := Player.ensure(Game.state)
	var bp := 0.0
	for b in Domain.st().bands:
		bp += Domain.band_power(b)
	lbl(c, "⚔️ Військо %d · дружина %d/%d (сила %d) · загонів %d (сила %d) · перемог %d · доктрина: %s" % [Paths.skill("mar"), Army.count(), Army.cap(p), int(Army.power(p)),
		Domain.st().bands.size(), int(bp), Paths.stat("battles"), Ventures.DOCTRINES[s.doctrine].name], 15, Color("#ffd6ec"))
	var dv := card(c)
	head(dv, "🎯 Доктрина бою — від неї залежить сила загонів")
	var dr := HBoxContainer.new()
	dr.add_theme_constant_override("separation", 10)
	dv.add_child(dr)
	for k in Ventures.DOCTRINES:
		var D: Dictionary = Ventures.DOCTRINES[k]
		var on: bool = str(s.doctrine) == k
		var cv := card(dr, GOLD if on else LINE, Color("#3a2d63") if on else CARD)
		cv.add_child(Game.make_label("%s %s" % [D.icon, D.name], 17, GOLD if on else Color.WHITE, 2))
		lbl(cv, D.desc, 13, Color(1, 1, 1, 0.75))
		var kk: String = k
		btn(cv, "✔ Обрано" if on else "Обрати", func():
			if not h._err(Ventures.set_doctrine(kk)):
				open(h, "war"), on, 14)
	var mv := card(c)
	head(mv, "🪙 Найманський контракт")
	if not s.contract.is_empty():
		lbl(mv, "Служиш %s до %d дня: +%d 💰/день, досвід війни, наприкінці — слава й прихильність." % [pol.rname(int(s.contract.realm)), int(s.contract.until), Ventures.contract_pay(pol)], 15, GOLD)
	else:
		lbl(mv, "30 днів служби: щоденна платня (більша, якщо наймач воює), досвід шляху «Полководець».", 14, Color(1, 1, 1, 0.75))
		var r := row(mv)
		for S in pol.P.realms:
			var id := int(S.id)
			if bool(S.dead) or pol.is_demon(id) or (Domain.side() >= 0 and pol.at_war(id, Domain.side())):
				continue
			btn(r, "%s%s" % [pol.rname(id), " ⚔" if not pol.wars_of(id).is_empty() else ""], func():
				if not h._err(Ventures.sign_contract(pol, id)):
					h.toast("🪙 Контракт підписано з %s!" % pol.rname(id), GOLD)
					open(h, "war"), false, 14)
	var cv2 := card(c)
	head(cv2, "📜 Претензії на маєтки")
	if s.claims.is_empty():
		lbl(cv2, "Претензій немає. Сфабрикуй їх змовою «📜 Сфабрикувати претензію» в розділі «🗡️ Інтриги».", 15, Color(1, 1, 1, 0.6))
	for bid in s.claims.duplicate():
		var B: Dictionary = h.world.wd.baronies[int(bid)]
		var r2 := row(cv2)
		lbl(r2, "%s (%s) · укріплення %d · розвиток %d" % [B.name, pol.rname(int(B.owner)), int(B.fort), int(B.dev)], 15).custom_minimum_size.x = 560
		var bb := int(bid)
		btn(r2, "🕊️ Вимагати", func():
			if not h._err(Ventures.press_claim(pol, bb, false)):
				h.toast("📜 %s поступився маєтком! Нове поселення на мапі." % pol.rname(int(B.owner)), GOLD, 6.0)
				open(h, "war"))
		btn(r2, "⚔️ Захопити силою", func():
			var e := Ventures.press_claim(pol, bb, true)
			if e == "":
				h.toast("⚔️ Маєток %s захоплено! Нове поселення на мапі." % B.name, GOLD, 6.0)
			else:
				h.toast(e, Color("#ffb3b3"), 6.0)
			open(h, "war"))
		btn(r2, "👑 Оголосити війну", func():
			if not h._err(Ventures.claim_war(pol, bb)):
				h.toast("👑 Війну оголошено! Твій союзник іде на %s." % pol.rname(int(B.owner)), GOLD, 6.0)
				open(h, "war"), int(Domain.st().title) < 3)
	var fv := card(c)
	head(fv, "🗺️ Фронти твого сюзерена")
	var sd := Domain.side()
	var wars: Array = pol.wars_of(sd) if sd >= 0 else []
	if wars.is_empty():
		lbl(fv, "Мир. Ковалі нудьгують, барди пишуть про кохання.", 15, Color(1, 1, 1, 0.6))
	for w in wars:
		var att: bool = w.attackers.has(sd)
		var sc := float(w.score) * (1.0 if att else -1.0)
		bar(fv, (sc + 100.0) / 200.0, Color("#a8f0c0") if sc >= 0 else Color("#e0605a"), "«%s» проти %s: %+d" % [w.name, pol.rname(int(w.leader_d if att else w.leader_a)), int(sc)])


static func _awards(h: Hud, c: VBoxContainer) -> void:
	var s := Paths.st()
	lbl(c, "🎖️ Нагороди: %d / %d. Кожна дає +25 престижу." % [s.awards.size(), Paths.AWARDS.size()], 16, Color("#ffd6ec"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	c.add_child(grid)
	for k in Paths.AWARDS:
		var A: Array = Paths.AWARDS[k]
		var got: bool = s.awards.has(k)
		var cv := card(grid, GOLD if got else Color(1, 1, 1, 0.12), Color("#3a2d63") if got else Color("#231c40"))
		cv.custom_minimum_size = Vector2(390, 0)
		cv.add_child(Game.make_label("%s %s" % [A[0], A[1]], 18, GOLD if got else Color(1, 1, 1, 0.45), 2))
		lbl(cv, A[2], 13, Color(1, 1, 1, 0.75 if got else 0.4))


static func _story(h: Hud, c: VBoxContainer) -> void:
	var s := Paths.st()
	lbl(c, "📖 Сюжетні арки шляхів (за мотивами улюблених аніме й манґи). Нові розділи відкриваються з рівнем шляху й приходять як події з вибором.", 15, Color("#ffd6ec"))
	if not s.pending.is_empty():
		btn(c, "❗ Відкрити подію, що чекає", func(): h.open_path_event(str(s.pending[0])), false, 18)
	for k in PathsData.ARCS:
		var ch := int(s.story.get(k, 0))
		var cv := card(c, Paths.PATHS[k].color.darkened(0.2))
		head(cv, "%s «%s»" % [Paths.PATHS[k].icon, PathsData.ARCS[k]], Paths.PATHS[k].color.lightened(0.3))
		bar(cv, ch / 5.0, Paths.PATHS[k].color, "Розділів: %d / 5" % ch)
		if ch < 5:
			var need: int = PathsData.NEED_LVL[ch]
			var t: String = PathsData.STORY[k][ch].title
			lbl(cv, "Далі: «%s» — %s" % [t, "відкрито, чекай події" if Paths.level(k) >= need and (ch > 0 or str(s.focus) == k or Paths.level(k) >= 1) else "потрібен рівень шляху %d%s" % [maxi(need, 1 if ch == 0 else need), " або зосередження" if ch == 0 else ""]], 14, Color(1, 1, 1, 0.75))
		else:
			lbl(cv, "Арку завершено. Ти вже легенда цієї історії.", 14, GOLD)


# ---------------------------------------------------------------- вікно події

static func fx_text(fx: Dictionary) -> String:
	var names := {"gold": "💰", "prestige": "✨", "renown": "🌟", "merit": "⭐", "treasury": "🏦", "happy": "😊", "pop": "👥", "liege_opinion": "👑"}
	var bits: Array = []
	for k in fx:
		if names.has(k):
			bits.append("%s %+d" % [names[k], int(fx[k])])
		elif str(k).begins_with("xp_"):
			bits.append("📈 %s +%d досвіду" % [Paths.PATHS[str(k).substr(3)].name, int(fx[k])])
		elif k == "hero":
			bits.append("🌟 новий герой")
		elif k == "award":
			bits.append("🎖️ нагорода")
		elif k == "focus":
			bits.append("🧭 зосередження")
	return " · ".join(PackedStringArray(bits))


static func open_event(h: Hud, id: String) -> void:
	var e := PathsData.by_id(id)
	if e.is_empty():
		Paths.st().pending.erase(id)
		return
	var root := PanelContainer.new()
	var col: Color = Paths.PATHS[e.path].color if e.has("path") else Color("#ff7eb6")
	root.add_theme_stylebox_override("panel", box(BG, col, 16, 3, 18))
	root.custom_minimum_size = Vector2(940, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	root.add_child(v)
	if e.has("arc"):
		var a := Game.make_label("%s «%s» · розділ %d з 5" % [Paths.PATHS[e.path].icon, e.arc, int(e.ch)], 16, col.lightened(0.3), 2)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(a)
	var art := Game.make_label(str(e.art), 64, Color.WHITE, 0)
	art.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(art)
	var t := Game.make_label(str(e.title), 34, GOLD, 6, Game.title_font)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var tv := card(v)
	var tx := lbl(tv, str(e.text), 18, Color("#fff4fa"))
	tx.custom_minimum_size.x = 860
	for i in e.opts.size():
		var o: Dictionary = e.opts[i]
		var ii: int = i
		var b := Button.new()
		b.text = "%s\n%s" % [o.t, fx_text(o.fx) + (" · 🍀 може пощастити" if o.has("lucky") else "")]
		b.custom_minimum_size = Vector2(860, 64)
		b.add_theme_font_size_override("font_size", 17)
		b.focus_mode = Control.FOCUS_ALL
		b.pressed.connect(func():
			var res := PathsData.choose(id, ii)
			h.close_overlay()
			h.toast("📖 %s%s" % [o.t, (" → " + res) if res != "" else ""], col.lightened(0.3), 7.0)
			h.set_player(Player.short(Player.ensure(Game.state))))
		v.add_child(b)
		if i == 0:
			b.grab_focus.call_deferred()
	h._show_overlay(root, 0.7)
