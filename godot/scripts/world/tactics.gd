## v0.37 — покроковий бій армій (у дусі Total War / Battle Brothers). Поле 14×8 клітинок з лісом і пагорбами,
## загони-стеки: твоя дружина за типами військ, герой, загони неподалік (з генералами), проти — армія держави чи орди.
## Хід: обери загін → клітинка (рух) → ворог (атака). Контри: кіннота б'є лучників, ополченці-списоносці — кінноту,
## лучники — піхоту; ліс +захист, пагорб +дальність і шкода. Кінець — коли одна сторона розбита чи тікає.
class_name Tactics
extends Control

signal finished(res: Dictionary)

const GW := 14
const GH := 8
const TS := 68.0
const UT := {
	"militia": {"name": "Ополченці", "icon": "🧑‍🌾", "hp": 10.0, "atk": 2.6, "def": 1.0, "rng": 1, "mov": 2, "cls": "inf", "col": Color("#8fb3ff")},
	"archers": {"name": "Лучники", "icon": "🏹", "hp": 8.0, "atk": 2.4, "def": 0.3, "rng": 4, "mov": 2, "cls": "rng", "col": Color("#8ff0c8")},
	"knights": {"name": "Лицарі", "icon": "🐎", "hp": 24.0, "atk": 6.5, "def": 3.0, "rng": 1, "mov": 4, "cls": "cav", "col": Color("#ffd98a")},
	"mages": {"name": "Бойові маги", "icon": "🧙", "hp": 9.0, "atk": 8.0, "def": 0.3, "rng": 3, "mov": 2, "cls": "mag", "col": Color("#c9b0ff")},
	"griffins": {"name": "Грифони", "icon": "🦅", "hp": 30.0, "atk": 11.0, "def": 2.0, "rng": 1, "mov": 5, "cls": "fly", "col": Color("#ffb37a")},
	"hero": {"name": "Герой", "icon": "⭐", "hp": 1.0, "atk": 1.0, "def": 2.0, "rng": 1, "mov": 3, "cls": "hero", "col": Color("#ff9ecf")},
	"spear": {"name": "Списоносці", "icon": "🔱", "hp": 11.0, "atk": 2.6, "def": 1.5, "rng": 1, "mov": 2, "cls": "inf", "col": Color("#e0605a")},
	"bow": {"name": "Стрільці", "icon": "🎯", "hp": 8.0, "atk": 2.3, "def": 0.3, "rng": 4, "mov": 2, "cls": "rng", "col": Color("#e0905a")},
	"horse": {"name": "Вершники", "icon": "🏇", "hp": 20.0, "atk": 5.5, "def": 2.5, "rng": 1, "mov": 4, "cls": "cav", "col": Color("#d0705a")},
	"imp": {"name": "Біси", "icon": "👺", "hp": 9.0, "atk": 3.0, "def": 0.5, "rng": 1, "mov": 3, "cls": "inf", "col": Color("#b04060")},
	"ogre": {"name": "Огри", "icon": "👹", "hp": 40.0, "atk": 9.0, "def": 2.0, "rng": 1, "mov": 2, "cls": "inf", "col": Color("#803050")},
	"hellbow": {"name": "Пекельні лучники", "icon": "🔥", "hp": 9.0, "atk": 3.0, "def": 0.5, "rng": 4, "mov": 2, "cls": "rng", "col": Color("#ff5050")},
}
const COUNTER := {"cav": {"rng": 1.6, "mag": 1.6}, "inf": {"cav": 1.4}, "rng": {"inf": 1.2}, "mag": {"inf": 1.3, "cav": 1.2}, "fly": {"rng": 1.5, "mag": 1.5}}

var units: Array = []
var terr := {}            # Vector2i → "forest" | "hill" | "rock"
var sel := -1
var turn := 1
var log_lines: Array = []
var ended := false
var hud: Hud
var army: Dictionary = {}
var _info: Label
var _log: Label
var _hover := Vector2i(-1, -1)
var origin := Vector2.ZERO
var killed_enemy0 := 0.0


func setup(h: Hud, a: Dictionary, bands: Array) -> void:
	hud = h
	army = a
	var p := Player.ensure(Game.state)
	var pol: Politics = h.world.pol
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("tac:%d:%d" % [int(a.get("id", 0)), int(Game.state.get("day_ticked", 0))])
	for i in 12:
		var c := Vector2i(rng.randi_range(3, GW - 4), rng.randi_range(0, GH - 1))
		terr[c] = ["forest", "forest", "hill", "rock"][rng.randi() % 4]
	# свої
	var y := 0
	for k in Army.st().troops:
		if int(Army.st().troops[k]) > 0 and UT.has(k):
			_add(k, int(Army.st().troops[k]), 0, Vector2i(1 if UT[k].cls != "rng" else 0, y % GH), "army", 1.0)
			y += 1
	var hu := _add("hero", 1, 0, Vector2i(1, mini(GH - 1, y)), "hero", 1.0)
	hu.hp_each = Player.max_hp(p) * 3.0
	hu.hp = hu.hp_each
	hu.atk = Army.hero_power(p) * 0.6
	hu.name = str(Game.state.get("hero_name", "Герой"))
	y += 1
	for b in bands:
		for k in b.troops:
			if int(b.troops[k]) > 0 and UT.has(k) and y < GH * 2:
				var u := _add(k, int(b.troops[k]), 0, Vector2i(2, y % GH), "band:%d" % int(b.id), 1.0 + Domain.band_power(b) / maxf(1.0, _raw(b)) - 1.0)
				u.name = "%s (%s)" % [UT[k].name, b.name]
				y += 1
	# вороги: сила армії → стеки
	var demon := pol.is_demon(int(a.realm))
	var pow := Army.enemy_power(pol, a)
	var mix: Array = [["imp", 0.45], ["ogre", 0.3], ["hellbow", 0.25]] if demon else [["spear", 0.45], ["bow", 0.3], ["horse", 0.25]]
	var ey := 0
	for m in mix:
		var T: Dictionary = UT[m[0]]
		var share: float = pow * float(m[1])
		var per := float(T.atk) * 0.5
		var n := maxi(3, int(share / per))
		var stacks := 1 if n < 60 else 2
		for sidx in stacks:
			_add(m[0], n / stacks, 1, Vector2i(GW - 1 - (1 if T.cls == "rng" else 2) + (0 if T.cls != "rng" else 0), (ey * 2 + 1) % GH), "enemy", 1.0)
			ey += 1
	for u in units:
		if int(u.side) == 1:
			killed_enemy0 += float(u.n)
	_build_ui()
	_say("⚔️ Бій почався! Обери свій загін (клік), потім — куди йти або кого атакувати. Пробіл — кінець ходу.")


func _raw(b: Dictionary) -> float:
	var s := 0.0
	for k in b.troops:
		if Army.TROOPS.has(k):
			s += float(Army.TROOPS[k].power) * int(b.troops[k])
	return s


func _add(type: String, n: int, side: int, at: Vector2i, src: String, mul: float) -> Dictionary:
	var T: Dictionary = UT[type]
	while _unit_at(at) != null:
		at.y = (at.y + 1) % GH
		if at.y == 0:
			at.x += 1 if side == 0 else -1
	var u := {"type": type, "name": T.name, "icon": T.icon, "n": n, "n0": n, "hp_each": float(T.hp), "hp": float(T.hp) * n, "atk": float(T.atk) * mul, "def": float(T.def),
		"rng": int(T.rng), "mov": int(T.mov), "cls": T.cls, "side": side, "pos": at, "moved": false, "acted": false, "src": src, "col": T.col}
	units.append(u)
	return u


func _unit_at(c: Vector2i):
	for u in units:
		if u.n > 0 and u.pos == c:
			return u
	return null


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ThroneUI.box(Color("#1f1838", 0.94), Color("#ff9ecf"), 16, 2, 12))
	panel.position = Vector2(20, 612)
	panel.custom_minimum_size = Vector2(1560, 270)
	panel.theme = ThroneUI.theme()
	add_child(panel)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	panel.add_child(hb)
	_info = Game.make_label("", 17, Color.WHITE, 2)
	_info.custom_minimum_size = Vector2(620, 0)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hb.add_child(_info)
	_log = Game.make_label("", 15, Color("#ffd6ec"), 2)
	_log.custom_minimum_size = Vector2(620, 0)
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hb.add_child(_log)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	hb.add_child(vb)
	ThroneUI.btn(vb, "⏭️ Кінець ходу (Пробіл)", end_turn, false, 17)
	ThroneUI.btn(vb, "⚡ Автобій", func(): auto_resolve(), false, 17)
	ThroneUI.btn(vb, "🏳️ Відступити", func(): _finish(false, true), false, 17)
	origin = Vector2((1600 - GW * TS) / 2.0, 44)
	_refresh()


func _say(t: String) -> void:
	log_lines.push_front(t)
	if log_lines.size() > 7:
		log_lines.resize(7)
	if _log:
		_log.text = "\n".join(PackedStringArray(log_lines))


func _refresh() -> void:
	var mine := 0
	var theirs := 0
	for u in units:
		if u.n > 0:
			if int(u.side) == 0:
				mine += int(u.n)
			else:
				theirs += int(u.n)
	var s := "Хід %d · твоїх воїнів %d · ворогів %d" % [turn, mine, theirs]
	if sel >= 0 and sel < units.size():
		var u: Dictionary = units[sel]
		s += "\n%s %s ×%d · ❤ %d · ⚔ %.1f · 🛡 %.1f · дальність %d · рух %d%s%s" % [u.icon, u.name, int(u.n), int(u.hp), float(u.atk), float(u.def), int(u.rng), int(u.mov),
			" · вже ходив" if u.moved else "", " · вже бив" if u.acted else ""]
		s += "\nКонтри: кіннота → лучники й маги, списоносці → кіннота, лучники → піхота. Ліс: +захист. Пагорб: +дальність і шкода."
	else:
		s += "\nОбери свій загін кліком. Підсвічено: 🟦 куди можна піти, 🟥 кого можна вдарити."
	_info.text = s
	queue_redraw()


func _cell_at(pos: Vector2) -> Vector2i:
	var c := Vector2i(floori((pos.x - origin.x) / TS), floori((pos.y - origin.y) / TS))
	return c if c.x >= 0 and c.y >= 0 and c.x < GW and c.y < GH else Vector2i(-1, -1)


func _reach(u: Dictionary) -> Dictionary:
	var out := {}
	if u.moved:
		return out
	var front: Array = [u.pos]
	var dist := {u.pos: 0}
	while not front.is_empty():
		var c: Vector2i = front.pop_front()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if n.x < 0 or n.y < 0 or n.x >= GW or n.y >= GH or dist.has(n):
				continue
			if terr.get(n, "") == "rock" and u.cls != "fly":
				continue
			if _unit_at(n) != null:
				continue
			var cost: int = int(dist[c]) + (2 if terr.get(n, "") == "forest" and u.cls == "cav" else 1)
			if cost > int(u.mov):
				continue
			dist[n] = cost
			out[n] = true
			front.append(n)
	return out


func _dist(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


func _can_hit(u: Dictionary, t: Dictionary) -> bool:
	if u.acted or int(t.side) == int(u.side) or int(t.n) <= 0:
		return false
	var r := int(u.rng) + (1 if terr.get(u.pos, "") == "hill" and int(u.rng) > 1 else 0)
	return _dist(u.pos, t.pos) <= r


func _strike(u: Dictionary, t: Dictionary, retaliate := true) -> void:
	var mult := float(COUNTER.get(u.cls, {}).get(t.cls, 1.0))
	if terr.get(u.pos, "") == "hill":
		mult *= 1.15
	if u.cls == "cav" and u.moved:
		mult *= 1.3  # таранний удар
	if int(u.side) == 0:
		mult *= 1.0 + Ventures.doctrine_power()
	var n_eff := float(u.n) if u.type != "hero" else 1.0
	var dmg := n_eff * float(u.atk) * mult * randf_range(0.85, 1.15)
	var armor := float(t.def) * (1.5 if terr.get(t.pos, "") == "forest" else 1.0)
	dmg = maxf(dmg * 0.25, dmg - armor * float(t.n) * 0.25)
	t.hp = maxf(0.0, float(t.hp) - dmg)
	var before := int(t.n)
	t.n = int(ceil(float(t.hp) / float(t.hp_each))) if float(t.hp) > 0.0 else 0
	var lost := before - int(t.n)
	_say("%s %s б'ють %s %s: −%d%s" % [u.icon, u.name, t.icon, t.name, lost, (" (×%.1f)" % mult) if mult > 1.05 else ""])
	if int(t.n) <= 0:
		_say("💀 %s %s розбито!" % [t.icon, t.name])
	elif retaliate and _dist(u.pos, t.pos) <= 1 and int(t.rng) <= 1:
		var tn := float(t.n) if t.type != "hero" else 1.0
		var back := tn * float(t.atk) * 0.5 * randf_range(0.8, 1.1)
		u.hp = maxf(0.0, float(u.hp) - maxf(back * 0.25, back - float(u.def) * float(u.n) * 0.25))
		var b0 := int(u.n)
		u.n = int(ceil(float(u.hp) / float(u.hp_each))) if float(u.hp) > 0.0 else 0
		if b0 - int(u.n) > 0:
			_say("   ↩️ відповідь: −%d" % (b0 - int(u.n)))


func _gui_input(e: InputEvent) -> void:
	if ended:
		return
	if e is InputEventMouseMotion:
		_hover = _cell_at(e.position)
		queue_redraw()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		click(_cell_at(e.position))
		accept_event()


func _unhandled_key_input(e: InputEvent) -> void:
	if not ended and e is InputEventKey and e.pressed and e.keycode == KEY_SPACE:
		end_turn()
		get_viewport().set_input_as_handled()


func click(c: Vector2i) -> void:
	if c.x < 0:
		return
	var t = _unit_at(c)
	if t != null and int(t.side) == 0:
		sel = units.find(t)
		_refresh()
		return
	if sel < 0:
		return
	var u: Dictionary = units[sel]
	if t != null and int(t.side) == 1:
		if _can_hit(u, t):
			_strike(u, t)
			u.acted = true
			u.moved = true
			_check_end()
		else:
			_say("Задалеко! Підійди ближче або обери стрільців.")
		_refresh()
		return
	if _reach(u).has(c):
		u.pos = c
		u.moved = true
		_refresh()


func end_turn() -> void:
	if ended:
		return
	_enemy_turn()
	if ended:
		return
	turn += 1
	for u in units:
		u.moved = false
		u.acted = false
	_check_end()
	_refresh()


func _enemy_turn() -> void:
	for u in units:
		if int(u.side) != 1 or int(u.n) <= 0:
			continue
		u.moved = false
		u.acted = false
		var target = null
		var bd := 999
		for t in units:
			if int(t.side) == 0 and int(t.n) > 0:
				var d := _dist(u.pos, t.pos)
				# кіннота шукає стрільців, решта — найближчих
				if u.cls == "cav" and (t.cls == "rng" or t.cls == "mag"):
					d -= 3
				if d < bd:
					bd = d
					target = t
		if target == null:
			break
		if not _can_hit(u, target):
			var best: Vector2i = u.pos
			var best_d := _dist(u.pos, target.pos)
			for c in _reach(u):
				var dd := _dist(c, target.pos)
				if int(u.rng) > 1 and dd < 2:
					continue
				if dd < best_d:
					best_d = dd
					best = c
			u.pos = best
			u.moved = true
		if _can_hit(u, target):
			_strike(u, target)
			u.acted = true
		_check_end()
		if ended:
			return


func _side_alive(side: int) -> int:
	var n := 0
	for u in units:
		if int(u.side) == side:
			n += int(u.n)
	return n


func _check_end() -> void:
	if ended:
		return
	var me := _side_alive(0)
	var them := _side_alive(1)
	var hero_dead := false
	for u in units:
		if u.type == "hero" and int(u.n) <= 0:
			hero_dead = true
	if them <= 0 or float(them) < killed_enemy0 * 0.25:
		_say("🏆 Ворог тікає з поля бою!")
		_finish(true, false)
	elif me <= 0 or hero_dead:
		_say("😵 Твої сили розбито…")
		_finish(false, false)


## Автобій: обидві сторони ходять, доки хтось не переможе (максимум 30 ходів).
func auto_resolve() -> void:
	var guard := 0
	while not ended and guard < 30:
		guard += 1
		for u in units:
			if int(u.side) != 0 or int(u.n) <= 0:
				continue
			var target = null
			var bd := 999
			for t in units:
				if int(t.side) == 1 and int(t.n) > 0 and _dist(u.pos, t.pos) < bd:
					bd = _dist(u.pos, t.pos)
					target = t
			if target == null:
				break
			if not _can_hit(u, target):
				var best: Vector2i = u.pos
				for c in _reach(u):
					if _dist(c, target.pos) < _dist(best, target.pos):
						best = c
				u.pos = best
				u.moved = true
			if _can_hit(u, target):
				_strike(u, target)
				u.acted = true
			_check_end()
			if ended:
				return
		end_turn()


func _finish(win: bool, fled: bool) -> void:
	if ended:
		return
	ended = true
	var killed := 0
	var lost := 0
	for u in units:
		var dn := int(u.n0) - int(u.n)
		if int(u.side) == 1:
			killed += dn
		elif u.type != "hero":
			lost += dn
	var res := {"win": win, "fled": fled, "killed_frac": float(killed) / maxf(1.0, killed_enemy0), "lost": lost, "units": units}
	finished.emit(res)


func _draw() -> void:
	var font: Font = Game.ui_font
	draw_rect(Rect2(Vector2.ZERO, size), Color("#141024"))
	var cur = units[sel] if sel >= 0 and sel < units.size() else null
	var reach: Dictionary = _reach(cur) if cur != null and int(cur.side) == 0 else {}
	for y in GH:
		for x in GW:
			var c := Vector2i(x, y)
			var r := Rect2(origin + Vector2(x, y) * TS, Vector2(TS, TS))
			var base := Color("#7cb85a") if (x + y) % 2 == 0 else Color("#74b052")
			draw_rect(r, base)
			match terr.get(c, ""):
				"forest":
					draw_rect(r, Color("#3f7a3a", 0.75))
					for i in 3:
						var tp := r.position + Vector2(14 + i * 20, 44 - (i % 2) * 14)
						draw_colored_polygon(PackedVector2Array([tp + Vector2(-10, 8), tp + Vector2(10, 8), tp + Vector2(0, -16)]), Color("#2f5f2a"))
				"hill":
					draw_circle(r.get_center() + Vector2(0, 10), TS * 0.42, Color("#a89a64", 0.8))
				"rock":
					draw_rect(r.grow(-10), Color("#8a8276"))
			if reach.has(c):
				draw_rect(r.grow(-3), Color("#9ad8ff", 0.35))
			draw_rect(r, Color(0, 0, 0, 0.12), false, 1.0)
			if c == _hover:
				draw_rect(r.grow(-2), Color("#ffd98a", 0.8), false, 2.0)
	for i in units.size():
		var u: Dictionary = units[i]
		if int(u.n) <= 0:
			continue
		var r2 := Rect2(origin + Vector2(u.pos) * TS, Vector2(TS, TS)).grow(-6)
		var mine: bool = int(u.side) == 0
		var bg: Color = u.col if mine else u.col.darkened(0.2)
		if cur != null and int(cur.side) == 0 and not mine and _can_hit(cur, u):
			draw_rect(r2.grow(4), Color("#ff5070", 0.6))
		draw_rect(r2, Color(bg, 0.92))
		draw_rect(r2, Color("#ffffff") if i == sel else (Color("#1f1838") if mine else Color("#3a0a1a")), false, 3.0 if i == sel else 2.0)
		draw_string(font, r2.position + Vector2(6, 30), str(u.icon), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
		draw_string_outline(font, r2.position + Vector2(30, 52), str(int(u.n)) if u.type != "hero" else "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 4, Color(0, 0, 0, 0.8))
		draw_string(font, r2.position + Vector2(30, 52), str(int(u.n)) if u.type != "hero" else "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
		var fr := float(u.hp) / maxf(1.0, float(u.hp_each) * float(u.n0))
		draw_rect(Rect2(r2.position + Vector2(0, r2.size.y - 6), Vector2(r2.size.x, 6)), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(r2.position + Vector2(0, r2.size.y - 6), Vector2(r2.size.x * fr, 6)), Color("#8ff0c8") if mine else Color("#ff6080"))
		if mine and u.moved and u.acted:
			draw_rect(r2, Color(0, 0, 0, 0.35))
	draw_string_outline(font, Vector2(origin.x, 28), "⚔️ %s · хід %d · твої — ліворуч, ворог — праворуч" % [army.get("name", "Битва"), turn], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 5, Color(0, 0, 0, 0.8))
	draw_string(font, Vector2(origin.x, 28), "⚔️ %s · хід %d · твої — ліворуч, ворог — праворуч" % [army.get("name", "Битва"), turn], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#ffd98a"))
