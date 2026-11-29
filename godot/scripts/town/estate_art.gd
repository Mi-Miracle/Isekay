## v0.34 — малювання власних земель, подвір'я й дому: квартали з різною землею, особливі будівлі
## (рудня, каменоломня, лісоповал, рибальня, амбар, прибудови), декор (каміння, колоди, вулики, кури, ставок)
## і внутрішні стіни та меблі-прикраси в домі. Усе статичне — малює Town.MapLayer.
class_name EstateArt
extends RefCounted

const ZONE_TINT := {
	"house": Color("#9ccb6a"), "craft": Color("#c9b48a"), "field": Color("#a8b860"),
	"forest": Color("#4f8a3e"), "mine": Color("#9a8f80"), "water": Color("#7fb0c8"),
}


static func h1(x: float, y: float, s := 0.0) -> float:
	return TownArt.h1(x, y, s)


# ---------------------------------------------------------------- квартали

static func zone(ci: CanvasItem, z: Dictionary, T: float, font: Font) -> void:
	var r := Rect2(Vector2(z.rect.position) * T, Vector2(z.rect.size) * T)
	var c: Color = ZONE_TINT.get(z.kind, Color("#86b958"))
	# м'які краї: кілька шарів, що трохи виходять за межі
	ci.draw_rect(r.grow(T * 0.35), Color(c, 0.25))
	ci.draw_rect(r, Color(c, 0.55))
	match str(z.kind):
		"craft":
			for i in int(r.size.x * r.size.y / (T * T) / 3):
				var p := r.position + Vector2(h1(i, 2.2, r.position.x), h1(i, 4.4, r.position.y)) * r.size
				ci.draw_circle(p, 2.0 + h1(i, 9.1) * 2.5, Color("#b09a72", 0.6))
		"mine":
			for i in int(r.size.x * r.size.y / (T * T) / 2):
				var p2 := r.position + Vector2(h1(i, 3.3, r.position.x), h1(i, 5.5)) * r.size
				ci.draw_circle(p2, 1.5 + h1(i, 7.7) * 2.0, Color("#7d7468", 0.7))
		"forest":
			for i in int(r.size.x * r.size.y / (T * T)):
				var p3 := r.position + Vector2(h1(i, 6.6, r.position.y), h1(i, 8.8)) * r.size
				ci.draw_circle(p3, 3.0 + h1(i, 1.1) * 4.0, Color("#3d6e30", 0.5))
		"field":
			for i in int(r.size.y / 6.0):
				ci.draw_line(Vector2(r.position.x, r.position.y + i * 6), Vector2(r.end.x, r.position.y + i * 6), Color("#8f9d4c", 0.25), 1.0)
	# назва кварталу — на землі, ненав'язливо
	var lbl: String = z.name
	var fs := 15
	var w := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var lp := Vector2(r.position.x + 6, r.position.y + 18)
	ci.draw_rect(Rect2(lp - Vector2(4, 15), Vector2(w + 8, 20)), Color(0.1, 0.07, 0.04, 0.45))
	ci.draw_string(font, lp, lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.98, 0.9, 0.92))


## Вуличка між рядами хат у житловому кварталі.
static func lanes(ci: CanvasItem, huts: Array, T: float) -> void:
	var rows := {}
	for hr in huts:
		var y := int(hr.end.y)
		if not rows.has(y):
			rows[y] = [hr.position.x, hr.end.x]
		rows[y][0] = mini(rows[y][0], hr.position.x)
		rows[y][1] = maxi(rows[y][1], hr.end.x)
	for y in rows:
		var a := Vector2(rows[y][0] - 0.5, y + 0.55) * T
		var b := Vector2(rows[y][1] + 0.5, y + 0.55) * T
		TownArt.dirt_path(ci, a, b, T * 0.55)


# ---------------------------------------------------------------- особливі будівлі

## Малює будівлю особливого виду; повертає позицію димаря (Vector2.INF — нема) або null, якщо вид звичайний.
static func special(ci: CanvasItem, bd: Dictionary, T: float, night: bool, col: Color):
	var r := Rect2(Vector2(bd.rect.position) * T, Vector2(bd.rect.size) * T)
	var kind := str(bd.get("kind", ""))
	match kind:
		"board":
			_shadow(ci, r)
			ci.draw_rect(Rect2(r.position.x + 6, r.position.y - T * 0.6, 5, r.size.y + T * 0.6), Color("#5a3a22"))
			ci.draw_rect(Rect2(r.end.x - 11, r.position.y - T * 0.6, 5, r.size.y + T * 0.6), Color("#5a3a22"))
			var bb := Rect2(r.position.x, r.position.y - T * 0.9, r.size.x, T * 0.75)
			ci.draw_rect(bb, Color("#8a5a2e"))
			ci.draw_rect(bb.grow(-3), Color("#c9a26a"))
			for i in 3:
				ci.draw_rect(Rect2(bb.position.x + 6 + i * 18, bb.position.y + 5, 13, 10), Color("#f4ead8"))
			return Vector2.INF
		"mine":
			_shadow(ci, r)
			# скеля з чорним входом і дерев'яною рамою
			var pts := PackedVector2Array([r.position + Vector2(0, r.size.y), r.position + Vector2(T * 0.3, T * 0.4), r.position + Vector2(r.size.x * 0.45, -T * 0.6), r.position + Vector2(r.size.x * 0.8, T * 0.1), r.end + Vector2(0, 0)])
			ci.draw_colored_polygon(pts, Color("#7a7268"))
			ci.draw_colored_polygon(PackedVector2Array([pts[1], pts[2], r.position + Vector2(r.size.x * 0.5, T * 0.4)]), Color("#948b7f"))
			var ent := Rect2(r.position.x + r.size.x * 0.3, r.position.y + r.size.y * 0.35, r.size.x * 0.4, r.size.y * 0.65)
			ci.draw_rect(ent, Color("#161210"))
			ci.draw_rect(Rect2(ent.position.x - 5, ent.position.y - 5, 6, ent.size.y + 5), Color("#6a4628"))
			ci.draw_rect(Rect2(ent.end.x - 1, ent.position.y - 5, 6, ent.size.y + 5), Color("#6a4628"))
			ci.draw_rect(Rect2(ent.position.x - 7, ent.position.y - 9, ent.size.x + 14, 6), Color("#7a5230"))
			ci.draw_line(Vector2(ent.get_center().x - 10, r.end.y), Vector2(ent.get_center().x - 10, r.end.y + T * 0.6), Color("#5a4a3a"), 2)
			ci.draw_line(Vector2(ent.get_center().x + 10, r.end.y), Vector2(ent.get_center().x + 10, r.end.y + T * 0.6), Color("#5a4a3a"), 2)
			if night:
				ci.draw_circle(ent.position + Vector2(-2, 6), 4, Color("#ffd36e"))
			return Vector2.INF
		"quarry":
			ci.draw_rect(r.grow(4), Color("#8d8478"))
			ci.draw_rect(r, Color("#a8a092"))
			for i in 3:
				var st := r.grow(-6 - i * 7)
				if st.size.x > 4 and st.size.y > 4:
					ci.draw_rect(st, Color("#b9b1a3").darkened(0.06 * i))
			for i in 6:
				var bp := r.position + Vector2(h1(i, r.position.x) * r.size.x, h1(i, r.position.y) * r.size.y)
				ci.draw_rect(Rect2(bp, Vector2(8, 6)), Color("#d2cbbd"))
			# кран-журавель
			ci.draw_line(r.end + Vector2(-6, 0), r.end + Vector2(-6, -T * 1.6), Color("#6a4628"), 3)
			ci.draw_line(r.end + Vector2(-6, -T * 1.6), r.end + Vector2(-T * 1.4, -T * 1.2), Color("#6a4628"), 3)
			ci.draw_line(r.end + Vector2(-T * 1.4, -T * 1.2), r.end + Vector2(-T * 1.4, -T * 0.5), Color("#3a2a1a"), 1)
			return Vector2.INF
		"pier":
			ci.draw_rect(Rect2(r.position.x - T * 1.2, r.position.y + 6, r.size.x * 0.7 + T * 1.2, T * 0.7), Color("#9a6a3a"))
			for i in 5:
				ci.draw_line(Vector2(r.position.x - T * 1.2 + i * 14, r.position.y + 6), Vector2(r.position.x - T * 1.2 + i * 14, r.position.y + 6 + T * 0.7), Color("#7a4a22"), 1)
			var hut := Rect2(r.position.x + r.size.x * 0.25, r.position.y - T * 0.6, r.size.x * 0.75, r.size.y + T * 0.2)
			TownArt.hut(ci, hut, T, 0.3)
			# сітка сушиться
			for i in 4:
				ci.draw_line(Vector2(hut.end.x + 4, hut.position.y + 6 + i * 6), Vector2(hut.end.x + 18, hut.position.y + 10 + i * 6), Color(1, 1, 1, 0.5), 1)
			return Vector2.INF
	return null


## Рівень будівлі — зірочки під вивіскою.
static func lvl_badge(ci: CanvasItem, r: Rect2, lvl: int, font: Font) -> void:
	if lvl <= 0:
		return
	var s := "★".repeat(lvl)
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 8
	var p := Vector2(r.get_center().x - w / 2, r.position.y - 8)
	ci.draw_rect(Rect2(p, Vector2(w, 15)), Color(0.2, 0.1, 0.18, 0.85))
	ci.draw_string(font, p + Vector2(4, 12), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#ffd36e"))


static func _shadow(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_rect(Rect2(r.position + Vector2(5, r.size.y - 4), Vector2(r.size.x, 8)), Color(0, 0, 0, 0.18))


# ---------------------------------------------------------------- декор

static func decor(ci: CanvasItem, d: Array, T: float, night: bool) -> void:
	var p: Vector2 = d[1]
	var k := float(d[2])
	match str(d[0]):
		"rock":
			var s := 5.0 + k * 7.0
			ci.draw_circle(p + Vector2(2, 3), s, Color(0, 0, 0, 0.18))
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-s, 0), p + Vector2(-s * 0.6, -s * 0.9), p + Vector2(s * 0.3, -s * 1.1), p + Vector2(s, -s * 0.2), p + Vector2(s * 0.7, s * 0.3), p + Vector2(-s * 0.5, s * 0.35)]), Color("#8a8276").lightened(k * 0.15))
			ci.draw_line(p + Vector2(-s * 0.5, -s * 0.6), p + Vector2(s * 0.2, -s * 0.8), Color(1, 1, 1, 0.25), 2)
			if k > 0.8:
				ci.draw_circle(p + Vector2(s * 0.2, -s * 0.3), 2.5, Color("#e0a84a"))  # жилка руди
		"logs":
			for i in 3:
				var lp := p + Vector2(i * 5 - 5, -i * 6)
				ci.draw_rect(Rect2(lp, Vector2(26, 7)), Color("#8a5a2e"))
				ci.draw_circle(lp + Vector2(26, 3.5), 3.8, Color("#d8b884"))
				ci.draw_circle(lp + Vector2(26, 3.5), 1.6, Color("#a07a48"))
		"pelts":
			ci.draw_line(p + Vector2(-14, 0), p + Vector2(-14, -26), Color("#5a3a22"), 3)
			ci.draw_line(p + Vector2(14, 0), p + Vector2(14, -26), Color("#5a3a22"), 3)
			ci.draw_line(p + Vector2(-16, -24), p + Vector2(16, -24), Color("#5a3a22"), 3)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-10, -22), p + Vector2(10, -22), p + Vector2(8, -6), p + Vector2(0, -2), p + Vector2(-8, -6)]), Color("#a0703a"))
		"orecart":
			ci.draw_rect(Rect2(p + Vector2(-14, -16), Vector2(28, 12)), Color("#5a5a62"))
			ci.draw_circle(p + Vector2(-8, -12), 5, Color("#c08040"))
			ci.draw_circle(p + Vector2(4, -14), 5, Color("#8a8276"))
			ci.draw_circle(p + Vector2(-9, -2), 4, Color("#2a2a2a"))
			ci.draw_circle(p + Vector2(9, -2), 4, Color("#2a2a2a"))
		"hay":
			ci.draw_circle(p + Vector2(2, 2), 15, Color(0, 0, 0, 0.15))
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-15, 0), p + Vector2(-11, -18), p + Vector2(0, -26), p + Vector2(11, -18), p + Vector2(15, 0)]), Color("#e0c060"))
			for i in 4:
				ci.draw_line(p + Vector2(-10 + i * 6, -2), p + Vector2(-8 + i * 5, -18), Color("#b89a40"), 1)
		"scarecrow":
			ci.draw_line(p, p + Vector2(0, -34), Color("#6a4628"), 3)
			ci.draw_line(p + Vector2(-14, -24), p + Vector2(14, -24), Color("#6a4628"), 3)
			ci.draw_rect(Rect2(p + Vector2(-8, -26), Vector2(16, 14)), Color("#c0504a"))
			ci.draw_circle(p + Vector2(0, -34), 6, Color("#e8d8a8"))
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-10, -37), p + Vector2(10, -37), p + Vector2(0, -48)]), Color("#8a6a3a"))
		"chicken":
			var q := p + Vector2(sin(k * 9.0) * 3, 0)
			ci.draw_circle(q, 5, Color.WHITE if k > 0.3 else Color("#c08040"))
			ci.draw_circle(q + Vector2(4, -4), 3, Color.WHITE if k > 0.3 else Color("#c08040"))
			ci.draw_circle(q + Vector2(5, -7), 1.6, Color("#e03030"))
			ci.draw_line(q + Vector2(7, -4), q + Vector2(9, -3.5), Color("#e0a020"), 1.5)
		"hive":
			ci.draw_rect(Rect2(p + Vector2(-9, -16), Vector2(18, 16)), Color("#e0b040"))
			for i in 3:
				ci.draw_line(p + Vector2(-9, -12 + i * 5), p + Vector2(9, -12 + i * 5), Color("#a07820"), 1)
			ci.draw_rect(Rect2(p + Vector2(-11, -19), Vector2(22, 4)), Color("#8a5a2e"))
			ci.draw_circle(p + Vector2(0, -3), 2, Color("#3a2a10"))
			for i in 3:
				ci.draw_circle(p + Vector2(12 + i * 4, -18 - i * 3), 1.3, Color("#1a1a1a"))
		"dummy":
			ci.draw_line(p, p + Vector2(0, -36), Color("#6a4628"), 3)
			ci.draw_line(p + Vector2(-12, -26), p + Vector2(12, -26), Color("#6a4628"), 3)
			ci.draw_rect(Rect2(p + Vector2(-7, -30), Vector2(14, 18)), Color("#c8a870"))
			ci.draw_circle(p + Vector2(0, -36), 6, Color("#d8b884"))
		"target":
			ci.draw_line(p + Vector2(-6, 0), p + Vector2(0, -20), Color("#6a4628"), 2)
			ci.draw_line(p + Vector2(6, 0), p + Vector2(0, -20), Color("#6a4628"), 2)
			for i in 3:
				ci.draw_circle(p + Vector2(0, -24), 12 - i * 4, [Color.WHITE, Color("#d04040"), Color("#ffd36e")][i])
		"doghouse":
			ci.draw_rect(Rect2(p + Vector2(-12, -16), Vector2(24, 16)), Color("#a0703a"))
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-15, -15), p + Vector2(15, -15), p + Vector2(0, -28)]), Color("#9a4a2a"))
			ci.draw_circle(p + Vector2(0, -5), 6, Color("#2a1a10"))
			ci.draw_circle(p + Vector2(20, -5), 6, Color("#e8d0a8"))  # песик
			ci.draw_circle(p + Vector2(24, -10), 4, Color("#e8d0a8"))
		"hatch":
			ci.draw_rect(Rect2(p + Vector2(-14, -10), Vector2(28, 18)), Color("#6a4628"))
			ci.draw_line(p + Vector2(0, -10), p + Vector2(0, 8), Color("#4a2e18"), 2)
			ci.draw_circle(p + Vector2(-4, -1), 2, Color("#c0a060"))
		"flowerbed":
			TownArt.flowerbed(ci, Rect2(p - Vector2(T * 0.8, T * 0.25), Vector2(T * 1.6, T * 0.5)), k)
		"bench":
			TownArt.bench(ci, p)
		"mailbox":
			ci.draw_line(p, p + Vector2(0, -20), Color("#6a4628"), 3)
			ci.draw_rect(Rect2(p + Vector2(-7, -28), Vector2(14, 9)), Color("#3a6ab0"))
			ci.draw_line(p + Vector2(7, -28), p + Vector2(7, -36), Color("#d04040"), 2)
		"laundry":
			ci.draw_line(p + Vector2(-T, 0), p + Vector2(-T, -30), Color("#6a4628"), 2)
			ci.draw_line(p + Vector2(T, 0), p + Vector2(T, -30), Color("#6a4628"), 2)
			ci.draw_line(p + Vector2(-T, -28), p + Vector2(T, -28), Color(1, 1, 1, 0.7), 1)
			for i in 4:
				ci.draw_rect(Rect2(p + Vector2(-T + 4 + i * 14, -28), Vector2(10, 12)), [Color("#ffd6ec"), Color("#c9e4ff"), Color.WHITE, Color("#fff3a8")][i])
		"pond":
			var w := k * T
			var pr := Rect2(p, Vector2(w, T * (3.0 if k < 6 else 4.0)))
			ci.draw_rect(pr.grow(5), Color("#7a9a50"))
			var c := pr.get_center()
			var pts := PackedVector2Array()
			for i in 24:
				var a := i * TAU / 24.0
				pts.append(c + Vector2(cos(a) * pr.size.x * 0.5, sin(a) * pr.size.y * 0.5) * (0.92 + 0.08 * sin(a * 3.0)))
			ci.draw_colored_polygon(pts, Color("#3f86c0"))
			ci.draw_circle(c + Vector2(-pr.size.x * 0.2, -pr.size.y * 0.1), 7, Color("#5a9a50"))  # латаття
			ci.draw_circle(c + Vector2(pr.size.x * 0.15, pr.size.y * 0.12), 5, Color("#5a9a50"))
			ci.draw_circle(c + Vector2(pr.size.x * 0.15, pr.size.y * 0.12), 2, Color("#ffb3d9"))
		"fountain":
			ci.draw_circle(p + Vector2(3, 5), T * 1.0, Color(0, 0, 0, 0.2))
			ci.draw_circle(p, T * 1.0, Color("#c9c2b4"))
			ci.draw_circle(p, T * 0.82, Color("#3f86c0"))
			ci.draw_circle(p, T * 0.25, Color("#e0d8c8"))
		# --- дім усередині
		"rug", "rug_big":
			var rw := k * T
			var rh := T * (2.2 if d[0] == "rug_big" else 1.4)
			var rr := Rect2(p, Vector2(maxf(T, rw), rh))
			ci.draw_rect(rr, Color("#a03a4a") if d[0] == "rug_big" else Color("#3a5a8a"))
			ci.draw_rect(rr.grow(-5), Color("#c8505e") if d[0] == "rug_big" else Color("#4f78a8"))
			ci.draw_rect(rr.grow(-5), Color("#ffd36e", 0.8), false, 1.5)
			ci.draw_circle(rr.get_center(), minf(rr.size.x, rr.size.y) * 0.22, Color("#ffd36e", 0.55))
		"painting":
			var fr := Rect2(p, Vector2(T * 1.1, T * 0.8))
			ci.draw_rect(fr.grow(3), Color("#b08a3a"))
			var sky: Color = [Color("#9ad0f0"), Color("#f0b0c8"), Color("#c0e0a0")][int(k) % 3]
			ci.draw_rect(fr, sky)
			ci.draw_colored_polygon(PackedVector2Array([fr.position + Vector2(0, fr.size.y), fr.position + Vector2(fr.size.x * 0.35, fr.size.y * 0.35), fr.position + Vector2(fr.size.x * 0.7, fr.size.y), ]), Color("#5a8a50"))
			ci.draw_circle(fr.position + Vector2(fr.size.x * 0.75, fr.size.y * 0.3), 4, Color("#fff3a8"))
		"window_box":
			var wr := Rect2(p, Vector2(T * 1.6, T * 1.3))
			ci.draw_rect(wr.grow(3), Color("#6a4628"))
			ci.draw_rect(wr, Color("#1a2a4a") if night else Color("#bfe4ff"))
			ci.draw_line(wr.position + Vector2(wr.size.x / 2, 0), wr.position + Vector2(wr.size.x / 2, wr.size.y), Color("#6a4628"), 2)
			ci.draw_line(wr.position + Vector2(0, wr.size.y / 2), wr.position + Vector2(wr.size.x, wr.size.y / 2), Color("#6a4628"), 2)
			if night:
				ci.draw_circle(wr.position + Vector2(10, 8), 3, Color("#fff8d0"))
		"plant":
			ci.draw_rect(Rect2(p + Vector2(-7, -10), Vector2(14, 10)), Color("#b5652e"))
			for i in 5:
				var a2 := -PI / 2 + (i - 2) * 0.45
				ci.draw_line(p + Vector2(0, -10), p + Vector2(0, -10) + Vector2.from_angle(a2) * 16, Color("#3d8a3e"), 4)
		"dining":
			ci.draw_rect(Rect2(p + Vector2(-T * 1.2, -T * 0.5), Vector2(T * 2.4, T * 0.9)), Color("#8a5a2e"))
			ci.draw_rect(Rect2(p + Vector2(-T * 1.1, -T * 0.42), Vector2(T * 2.2, T * 0.72)), Color("#a8743e"))
			for sx in [-T * 0.8, 0.0, T * 0.8]:
				ci.draw_rect(Rect2(p + Vector2(sx - 7, -T * 0.85), Vector2(14, 9)), Color("#6a4628"))
				ci.draw_rect(Rect2(p + Vector2(sx - 7, T * 0.42), Vector2(14, 9)), Color("#6a4628"))
			ci.draw_circle(p + Vector2(-T * 0.5, -4), 6, Color.WHITE)
			ci.draw_circle(p + Vector2(T * 0.5, -4), 6, Color.WHITE)
			ci.draw_circle(p + Vector2(0, -6), 4, Color("#e8c24a"))  # пиріжок
		"shelf":
			ci.draw_rect(Rect2(p + Vector2(-T, -T * 0.6), Vector2(T * 2, T * 0.25)), Color("#6a4628"))
			for i in 4:
				ci.draw_circle(p + Vector2(-T * 0.7 + i * T * 0.45, -T * 0.72), 5, [Color("#d0d8e0"), Color("#b5652e"), Color("#4f7a4a"), Color("#e0c060")][i])
		"barrel":
			TownArt.barrel(ci, p)
		"sacks":
			for i in 3:
				ci.draw_circle(p + Vector2(i * 11 - 11, -6 - (i % 2) * 4), 8, Color("#d8c090"))
		"candles":
			for i in 3:
				ci.draw_rect(Rect2(p + Vector2(i * 7 - 7, -10), Vector2(4, 10)), Color("#f4ead8"))
				ci.draw_circle(p + Vector2(i * 7 - 5, -13), 2.5 if not night else 4.0, Color("#ffd36e"))
		"chandelier":
			ci.draw_line(p + Vector2(0, -T * 1.6), p, Color("#8a7040"), 2)
			ci.draw_arc(p, 18, 0, PI, 12, Color("#b08a3a"), 3)
			for i in 5:
				var cp := p + Vector2(-18 + i * 9, 2)
				ci.draw_circle(cp, 3 if not night else 5, Color("#ffd36e"))
		"armor":
			ci.draw_rect(Rect2(p + Vector2(-8, -24), Vector2(16, 20)), Color("#b8c0c8"))
			ci.draw_circle(p + Vector2(0, -30), 7, Color("#a8b0b8"))
			ci.draw_line(p + Vector2(12, -36), p + Vector2(12, 0), Color("#d0d8e0"), 2)
		"piano":
			ci.draw_rect(Rect2(p + Vector2(-T * 0.9, -T * 0.7), Vector2(T * 1.8, T * 0.8)), Color("#2a1a1a"))
			ci.draw_rect(Rect2(p + Vector2(-T * 0.8, -T * 0.05), Vector2(T * 1.6, 7)), Color.WHITE)
			for i in 8:
				ci.draw_line(p + Vector2(-T * 0.8 + i * T * 0.2, -T * 0.05), p + Vector2(-T * 0.8 + i * T * 0.2, -T * 0.05 + 7), Color("#2a1a1a"), 1)


## Внутрішня стіна кімнати: дерев'яні панелі з темним верхом.
static func partition(ci: CanvasItem, r: Rect2i, T: float) -> void:
	var rr := Rect2(Vector2(r.position) * T, Vector2(r.size) * T)
	ci.draw_rect(Rect2(rr.position + Vector2(4, 6), rr.size), Color(0, 0, 0, 0.2))
	ci.draw_rect(rr, Color("#c9a87a"))
	ci.draw_rect(Rect2(rr.position, Vector2(rr.size.x, minf(rr.size.y, 8))), Color("#7a5634"))
	if rr.size.x > rr.size.y:
		for i in int(rr.size.x / 16.0):
			ci.draw_line(rr.position + Vector2(i * 16, 8), rr.position + Vector2(i * 16, rr.size.y), Color("#a8875a"), 1)
	else:
		ci.draw_rect(Rect2(rr.position.x, rr.position.y, 4, rr.size.y), Color("#a8875a"))


## Живопліт (для садиби) — горизонтальний.
static func hedge_h(ci: CanvasItem, a: Vector2, b: Vector2) -> void:
	var n := int(a.distance_to(b) / 12.0)
	for i in n + 1:
		var p := a.lerp(b, float(i) / maxf(1, n))
		ci.draw_circle(p + Vector2(0, 3), 9, Color("#2f6a2a"))
		ci.draw_circle(p, 8, Color("#3f8a3a").lightened(h1(i, a.y) * 0.12))


static func hedge_v(ci: CanvasItem, a: Vector2, b: Vector2) -> void:
	hedge_h(ci, a, b)
