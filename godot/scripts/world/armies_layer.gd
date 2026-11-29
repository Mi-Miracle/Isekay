## Армії, орди, легіони демонів, мандрівні герої й місця недавніх битв на мапі світу.
## Показуються лише в розвіданих землях.
class_name ArmiesLayer
extends Node2D

var world  # world.gd
var labels: Array = []
var _mtex := {}


func _mon_tex(kind: String) -> Texture2D:
	if not _mtex.has(kind):
		var path := "res://assets/art/monsters/%s.png" % kind
		_mtex[kind] = load(path) if ResourceLoader.exists(path) else null
	return _mtex[kind]


func _seen(p: Vector2) -> bool:
	var c := Vector2i(p)
	if c.x < 0 or c.y < 0 or c.x >= Defs.W or c.y >= Defs.H:
		return false
	return world.fog[c.y * Defs.W + c.x] > 0


func _draw() -> void:
	labels.clear()
	if world == null or world.pol == null:
		return
	var pol: Politics = world.pol
	var cell: float = world.CELL
	var z: float = world.cam.zoom.x
	var k := maxf(1.0, 0.85 / z)
	var vr: Rect2 = world.markers.view_rect.grow(cell * 6)
	var t := Time.get_ticks_msec() / 1000.0
	var day := int(pol.P.day)
	# плавний рух між щоденними кроками: частка поточного дня × швидкість
	var frac := clampf(fmod(float(Game.state.minutes), 1440.0) / 1440.0, 0.0, 1.0)
	# битви останніх днів
	for b in pol.P.battles:
		if day - int(b.day) > 6:
			continue
		var B: Dictionary = pol.wd.baronies[b.node]
		var p := Vector2(B.x + 0.5, B.y - 0.6) * cell
		if not vr.has_point(p) or not _seen(p / cell):
			continue
		var u := cell * 0.7 * k
		var col := Color(1, 0.35, 0.3, 0.9)
		draw_line(p + Vector2(-u, -u), p + Vector2(u, u), col, u * 0.22, true)
		draw_line(p + Vector2(u, -u), p + Vector2(-u, u), col, u * 0.22, true)
	# армії
	for a in pol.P.armies:
		var pc := pol.moving_pos(int(a.node), a.path, minf(0.999, float(a.prog) + frac * float(a.get("step", 0.0))))
		var p := pc * cell
		if not vr.has_point(p) or not _seen(pc):
			continue
		var demon := pol.is_demon(int(a.realm))
		var size := float(a.size)
		var u := cell * k * (0.85 + clampf(log(maxf(size, 100.0) / 500.0) / log(10.0), 0.0, 1.2) * 0.35)
		if not a.path.is_empty():
			var nb: Dictionary = pol.wd.baronies[int(a.path[0])]
			var np := Vector2(nb.x + 0.5, nb.y + 0.5) * cell
			_dashed(p, np, Color(1, 1, 1, 0.35), 1.6 / z)
		draw_set_transform(p + Vector2(0, u * 0.5), 0, Vector2(1, 0.4))
		draw_circle(Vector2.ZERO, u * 0.9, Color(0, 0, 0, 0.3))
		draw_set_transform(Vector2.ZERO)
		var bob := sin(t * 3.0 + int(a.id)) * u * 0.06 if not a.path.is_empty() else 0.0
		var c := p + Vector2(0, -u * 0.4 + bob)
		if a.get("elite", false) or a.get("dragon", false):
			var gc := Color("#ffd36e") if a.get("elite", false) else Color("#ff5a2a")
			draw_arc(c, u * 1.05, 0, TAU, 28, Color(gc, 0.55 + 0.3 * sin(t * 5.0)), 2.6 / z, true)
			draw_circle(c, u * 1.25, Color(gc, 0.12))
		if demon:
			var dc := Color("#3a0a12") if not a.horde else Color("#3b2350")
			draw_circle(c, u * 0.72, Color(1, 0.25, 0.1, 0.35 + 0.15 * sin(t * 4.0)))
			draw_circle(c, u * 0.6, dc)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-u * 0.45, -u * 0.3), c + Vector2(-u * 0.62, -u * 0.95), c + Vector2(-u * 0.18, -u * 0.5)]), dc)
			draw_colored_polygon(PackedVector2Array([c + Vector2(u * 0.45, -u * 0.3), c + Vector2(u * 0.62, -u * 0.95), c + Vector2(u * 0.18, -u * 0.5)]), dc)
			draw_circle(c + Vector2(-u * 0.2, -u * 0.05), u * 0.1, Color(1, 0.3, 0.1))
			draw_circle(c + Vector2(u * 0.2, -u * 0.05), u * 0.1, Color(1, 0.3, 0.1))
		else:
			var rc: Color = pol.wd.realms[int(a.realm)].color
			# щит з гербовим кольором
			var sh := PackedVector2Array([c + Vector2(-u * 0.55, -u * 0.6), c + Vector2(u * 0.55, -u * 0.6), c + Vector2(u * 0.55, u * 0.05), c + Vector2(0, u * 0.7), c + Vector2(-u * 0.55, u * 0.05)])
			draw_colored_polygon(sh, Color.WHITE)
			var inner := PackedVector2Array()
			for v in sh:
				inner.append(c + (v - c) * 0.8)
			draw_colored_polygon(inner, rc)
			draw_line(c + Vector2(0, -u * 0.45), c + Vector2(0, u * 0.4), Color(1, 1, 1, 0.8), u * 0.1)
			draw_line(c + Vector2(-u * 0.3, -u * 0.15), c + Vector2(u * 0.3, -u * 0.15), Color(1, 1, 1, 0.8), u * 0.1)
			if a.patrol:
				draw_arc(c, u * 0.85, 0, TAU, 24, Color(1, 1, 1, 0.35), 1.2 / z, true)
		var B0: Dictionary = pol.wd.baronies[int(a.node)]
		if a.path.is_empty() and pol.enemies_of(int(a.realm)).has(pol.controller(B0)):
			var sp := float(a.siege)
			draw_arc(Vector2(B0.x + 0.5, B0.y + 0.5) * cell, cell * 1.7 * k, -PI / 2, -PI / 2 + TAU * sp, 32, Color(1, 0.4, 0.3, 0.9), 3.0 / z, true)
		var label := _short(size)
		if z >= 1.0:
			label = "%s · %s" % [a.name, label]
		labels.append([p + Vector2(0, u * 0.55), label, 13, Color("#ffd0d0") if demon else Color("#fff2c2"), false])
	# v0.38: Розломи Темряви — фіолетові вири
	for rf in pol.P.get("rifts", []):
		var RB: Dictionary = pol.wd.baronies[int(rf.node)]
		var rp := Vector2(RB.x + 0.5, RB.y - 1.2)
		if not vr.has_point(rp * cell) or not _seen(rp):
			continue
		var ru := cell * 1.1 * k
		for i in 3:
			var a0 := t * (1.5 + i * 0.6) + i * 2.1
			draw_arc(rp * cell, ru * (0.5 + i * 0.3), a0, a0 + PI * 1.3, 18, Color(0.7, 0.3, 1.0, 0.75 - i * 0.18), (2.4 - i * 0.5) / z, true)
		draw_circle(rp * cell, ru * 0.3, Color(0.15, 0.0, 0.25, 0.9))
		labels.append([rp * cell + Vector2(0, ru * 1.2), "🌀 Розлом Темряви · рів. %d" % int(rf.lvl), 12, Color("#d8a8ff"), false])
	# мандрівні герої
	for h in pol.P.heroes:
		if not h.alive:
			continue
		var pc := pol.moving_pos(int(h.node), h.path, minf(0.999, float(h.prog) + frac * float(h.get("step", 0.0))))
		pc += Vector2(0.9 + float(int(h.id) % 3) * 0.45 if int(h.get("lead", -1)) >= 0 else 0.9, -0.7 + float(int(h.id) % 2) * 0.4 if int(h.get("lead", -1)) >= 0 else -0.7)
		var p := pc * cell
		if not vr.has_point(p) or not _seen(pc):
			continue
		var u := cell * 0.55 * k
		var col := Color("#ff8fd0") if h.rival else Color("#ffe27a")
		var walking: bool = not h.path.is_empty()
		var hb := absf(sin(t * 7.0 + int(h.id))) * u * 0.25 if walking else 0.0
		# маленький чібі-герой: тінь, плащ, голова, меч
		draw_set_transform(p + Vector2(0, u * 0.9), 0, Vector2(1, 0.35))
		draw_circle(Vector2.ZERO, u * 0.7, Color(0, 0, 0, 0.3))
		draw_set_transform(Vector2.ZERO)
		var hp := p + Vector2(0, -hb)
		draw_circle(hp, u * 1.5, Color(col, 0.18 + 0.08 * sin(t * 5.0 + int(h.id))))
		draw_colored_polygon(PackedVector2Array([hp + Vector2(-u * 0.55, u * 0.9), hp + Vector2(u * 0.55, u * 0.9), hp + Vector2(u * 0.3, -u * 0.1), hp + Vector2(-u * 0.3, -u * 0.1)]), col.darkened(0.25))
		draw_circle(hp + Vector2(0, -u * 0.45), u * 0.42, Color("#ffe0c8"))
		draw_arc(hp + Vector2(0, -u * 0.55), u * 0.44, PI, TAU, 10, col, u * 0.25)
		var sw := sin(t * 7.0 + int(h.id)) * 0.4 if walking else 0.0
		draw_line(hp + Vector2(u * 0.5, u * 0.2), hp + Vector2(u * 0.5, u * 0.2) + Vector2.from_angle(-1.2 + sw) * u * 1.1, Color("#e8eef8"), u * 0.16, true)
		if z >= 1.0 and int(h.get("lead", -1)) < 0:
			var pn: String = " · «%s»" % h.pname if str(h.get("pname", "")) != "" and pol.P.heroes.any(func(x): return x.alive and int(x.get("lead", -1)) == int(h.id)) else ""
			labels.append([p + Vector2(0, u * 1.3), "%s%s (рів. %d, %s)%s" % ["⚔️ " if h.rival else "", h.name, h.lvl, Heroes.rank_name(h), pn], 12, col, false])
	# мандрівні зграї монстрів
	for r in Roamers.list():
		var pc := Vector2(float(r.x), float(r.y))
		var p := pc * cell
		# зграю-ціль квесту гільдія показала на мапі — її видно й крізь туман
		if not vr.has_point(p) or (not _seen(pc) and not r.has("quest")):
			continue
		var hunter: bool = r.get("hunter", false)
		var u := cell * 0.8 * k
		var tex := _mon_tex(str(r.kind))
		var bob := absf(sin(t * 6.0 + int(r.id))) * u * 0.15
		draw_set_transform(p + Vector2(0, u * 0.45), 0, Vector2(1, 0.35))
		draw_circle(Vector2.ZERO, u * 0.8, Color(0, 0, 0, 0.32))
		draw_set_transform(Vector2.ZERO)
		if hunter:
			draw_circle(p, u * 1.3, Color(1, 0.15, 0.1, 0.25 + 0.12 * sin(t * 6.0)))
		elif r.has("quest"):
			# v0.41: ціль квесту — золоте коло й знак оклику
			draw_circle(p, u * 1.35, Color(1, 0.85, 0.3, 0.18 + 0.1 * sin(t * 4.0)))
			draw_arc(p, u * 1.35, 0, TAU, 28, Color("#ffd36e"), 2.4 / z, true)
		elif not r.get("calm", false):
			draw_arc(p, u * 1.05, 0, TAU, 24, Color(1, 0.45, 0.35, 0.55), 1.6 / z, true)
		var fl := 1.0 if float(r.tx) >= float(r.x) else -1.0
		for i in mini(3, int(r.n)):
			var off := Vector2((i - 1) * u * 0.55, -i % 2 * u * 0.2)
			var sz := u * (1.3 if i == 0 else 0.95)
			var q := p + off + Vector2(0, -bob)
			if tex != null:
				var w := sz * tex.get_width() / float(tex.get_height())
				draw_set_transform(q, 0, Vector2(fl, 1))
				draw_texture_rect(tex, Rect2(-w / 2, -sz, w, sz), false, Color(1, 0.6, 0.6) if hunter else Color.WHITE)
				draw_set_transform(Vector2.ZERO)
			else:
				draw_circle(q + Vector2(0, -sz * 0.4), sz * 0.4, Color("#a05cff"))
		if z >= 0.9:
			labels.append([p + Vector2(0, u * 0.7), "%s %s ×%d · рів. %d" % [Roamers.icon(r), r.name, int(r.n), int(r.lvl)], 13 if r.has("quest") else 12, Color("#ff9d9d") if hunter else (Color("#ffe27a") if r.has("quest") else Color("#ffd6c2")), false])
		if r.has("quest"):
			labels.append([p + Vector2(0, -u * 1.9 - bob), "❗", 20, Color("#ffd36e"), false])
	# мітки гравця
	for pin in Nav.st().pins:
		var pp := (Vector2(float(pin[0]), float(pin[1])) + Vector2(0.5, 0.5)) * cell
		if not vr.has_point(pp):
			continue
		var u2 := cell * 0.6 * k
		draw_line(pp, pp + Vector2(0, -u2 * 2.0), Color.WHITE, u2 * 0.15, true)
		draw_colored_polygon(PackedVector2Array([pp + Vector2(0, -u2 * 2.0), pp + Vector2(u2 * 1.3, -u2 * 1.6), pp + Vector2(0, -u2 * 1.2)]), Color("#ff6a9a"))
		if z >= 0.8:
			labels.append([pp + Vector2(0, u2 * 0.8), "📍 " + str(pin[2]), 12, Color("#ffd6ec"), false])
	# v0.32: загони героя
	for bd in Domain.st().bands:
		var p := Vector2(float(bd.x), float(bd.y)) * cell
		if not vr.has_point(p):
			continue
		var u := cell * 0.75 * k
		draw_set_transform(p + Vector2(0, u * 0.4), 0, Vector2(1, 0.35))
		draw_circle(Vector2.ZERO, u * 0.9, Color(0, 0, 0, 0.3))
		draw_set_transform(Vector2.ZERO)
		draw_circle(p, u * (1.2 + 0.08 * sin(t * 4.0)), Color(1, 0.45, 0.75, 0.3))
		for i in 3:
			var q := p + Vector2((i - 1) * u * 0.5, -absf(sin(t * 6.0 + i)) * u * 0.1)
			draw_rect(Rect2(q + Vector2(-u * 0.16, -u * 0.55), Vector2(u * 0.32, u * 0.5)), Color("#5a6a8a"))
			draw_circle(q + Vector2(0, -u * 0.7), u * 0.17, Color("#f2d2b6"))
			draw_line(q + Vector2(u * 0.22, -u * 0.2), q + Vector2(u * 0.22, -u * 1.0), Color("#d8dde6"), maxf(1.0, u * 0.06))
		draw_line(p + Vector2(-u * 0.6, 0), p + Vector2(-u * 0.6, -u * 1.6), Color(0.3, 0.2, 0.1), maxf(1.0, u * 0.08))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-u * 0.6, -u * 1.6), p + Vector2(u * 0.3, -u * 1.4), p + Vector2(-u * 0.6, -u * 1.15)]), Color("#e05a9a"))
		if z >= 0.6:
			labels.append([p + Vector2(0, u * 0.9), "⚑ %s ×%d" % [bd.name, Domain.band_count(bd)], 12, Color("#ffc4e1"), false])
	# каравани героя (туди й назад)
	var day_f := float(Game.state.minutes) / 1440.0
	for cv in Caravans.st().list:
		var pc := Caravans.pos(world.wd, cv, day_f)
		var p := pc * cell
		if not vr.has_point(p):
			continue
		var u := cell * 0.5 * k
		draw_circle(p, u * 1.3, Color(1, 0.85, 0.4, 0.3))
		draw_rect(Rect2(p - Vector2(u, u * 0.5), Vector2(u * 2.0, u)), Color("#c8955a"))
		draw_circle(p + Vector2(u * 1.1, -u * 0.5), u * 0.45, Color("#c8955a"))
		if z >= 1.0:
			labels.append([p + Vector2(0, u * 1.4), "🐫 караван", 12, Game.C_GOLD, false])
	# v0.36: власні каравани героя
	for cv in Economy.st().cvs:
		var p2 := Economy.cv_pos(world.wd, cv, day_f) * cell
		if not vr.has_point(p2):
			continue
		var u2 := cell * 0.5 * k
		draw_circle(p2, u2 * 1.4, Color(1, 0.6, 0.85, 0.35))
		draw_rect(Rect2(p2 - Vector2(u2, u2 * 0.5), Vector2(u2 * 2.0, u2)), Color("#d77aa8"))
		draw_circle(p2 + Vector2(u2 * 1.1, -u2 * 0.5), u2 * 0.45, Color("#d77aa8"))
		if z >= 1.0:
			labels.append([p2 + Vector2(0, u2 * 1.4), "🐪 " + str(cv.name), 12, Color("#ffb3d9"), false])
	world.markers.label_layer.queue_redraw()


static func _short(n: float) -> String:
	if n >= 1000:
		return "%.1fк" % (n / 1000.0)
	return str(int(n))


func _dashed(a: Vector2, b: Vector2, col: Color, w: float) -> void:
	var d := a.distance_to(b)
	var n := int(d / 6.0)
	for i in range(0, n, 2):
		draw_line(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), col, w)


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var ang := -PI / 2 + i * PI / 5
		pts.append(c + Vector2(cos(ang), sin(ang)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, col)
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.3, 0.15, 0.05, 0.8), 1.0, true)
