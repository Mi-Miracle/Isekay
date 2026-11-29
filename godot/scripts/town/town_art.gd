## Малювання поселень, подвір'я, земель та інтер'єру дому (v0.30): «реалістичніший» вигляд —
## трава з плямами й кущиками, бруківка з каменів, фахверкові й кам'яні будинки з черепицею,
## вікнами з віконницями й квітами, димарі, мури з вежами, паркани, реквізит (бочки, ящики, ліхтарі, лавки).
## Усе статичне малюється один раз у Town.MapLayer; анімоване (дим, вода, вогонь) — у Town.AnimLayer.
class_name TownArt
extends RefCounted

const STONE_BUILD := ["Храм", "Гільдія", "Двір", "Ратуша", "Колізей", "Магічна лавка", "Садиба", "Наставник"]
const ROOFS := {"Храм": Color("#5d6fa8"), "Гільдія": Color("#2f5aa8"), "Таверна": Color("#9a4a2a"), "Кузня": Color("#4d4440"),
	"Шахта": Color("#4d4440"), "Двір": Color("#7a2a4a"), "Ратуша": Color("#7a2a4a"), "Крамниця": Color("#b5652e"), "Алхімік": Color("#4f7a4a"),
	"Магічна лавка": Color("#5a3a8a"), "Ринок": Color("#b5652e"), "Стайня": Color("#8a6a3a"), "Мій дім": Color("#c04a7a"), "Мої землі": Color("#c04a7a"),
	"Дім": Color("#c04a7a"), "Садиба": Color("#7a2a4a"), "Колізей": Color("#a08660"), "Гавань": Color("#3a6a8a"), "Корчма": Color("#9a4a2a"),
	"Каплиця Люмі": Color("#d77aa8")}


static func h1(x: float, y: float, s := 0.0) -> float:
	return absf(fmod(sin(x * 12.9898 + y * 78.233 + s * 37.719) * 43758.5453, 1.0))


# ---------------------------------------------------------------- земля

static func ground(ci: CanvasItem, W: int, H: int, T: float, base: Color, mode: String) -> void:
	ci.draw_rect(Rect2(-T * 4, -T * 4, (W + 8) * T, (H + 8) * T), base.darkened(0.12))
	ci.draw_rect(Rect2(0, 0, W * T, H * T), base)
	# м'які плями іншої трави — без сітки
	for i in W * H / 2:
		var x := h1(i, 1.3) * W
		var y := h1(i, 7.7) * H
		var r := T * (0.7 + h1(i, 3.1) * 1.3)
		var c := base.lightened(0.08) if h1(i, 5.5) > 0.5 else base.darkened(0.07)
		ci.draw_circle(Vector2(x, y) * T, r, Color(c, 0.45))
	# кущики трави й квіти
	for i in W * H * 2:
		var p := Vector2(h1(i, 11.1) * W, h1(i, 13.3) * H) * T
		var k := h1(i, 17.7)
		if k < 0.7:
			ci.draw_line(p, p + Vector2(-2, -5), base.darkened(0.25), 1.4)
			ci.draw_line(p, p + Vector2(1.5, -6), base.darkened(0.2), 1.4)
		elif k < 0.8 and mode != "land":
			ci.draw_circle(p, 2.2, [Color("#ffd6ec"), Color("#fff3a8"), Color("#c9e4ff"), Color("#ffb3b3")][int(k * 100) % 4])


static func dirt_path(ci: CanvasItem, a: Vector2, b: Vector2, w: float) -> void:
	ci.draw_line(a, b, Color("#b89a6e"), w + 4)
	ci.draw_line(a, b, Color("#c9ae84"), w)
	var n := int(a.distance_to(b) / 9.0)
	for i in n:
		var p := a.lerp(b, float(i) / maxf(1, n)) + Vector2(h1(i, a.x) - 0.5, h1(i, a.y) - 0.5) * w * 0.8
		ci.draw_circle(p, 1.4, Color("#a88d62"))


## Бруківка: прямокутник із каменів різного відтінку.
static func cobble(ci: CanvasItem, r: Rect2, base: Color, seed_v := 0.0) -> void:
	ci.draw_rect(r, base.darkened(0.25))
	var s := 9.0
	var y := r.position.y + 1
	var row := 0
	while y < r.end.y - 2:
		var x := r.position.x + (s * 0.5 if row % 2 == 1 else 0.0) + 1
		while x < r.end.x - 2:
			var k := h1(x, y, seed_v)
			var w := minf(s - 1.5 + k * 3.0, r.end.x - x - 1)
			var c := base.lightened(k * 0.12) if k > 0.5 else base.darkened(k * 0.1)
			ci.draw_rect(Rect2(x, y, w, s - 2), c)
			ci.draw_line(Vector2(x, y), Vector2(x + w, y), c.lightened(0.15), 1.0)
			x += w + 1.5
		y += s
		row += 1


# ---------------------------------------------------------------- дерева й реквізит

static func tree(ci: CanvasItem, p: Vector2, T: float, k: float, pine := false) -> void:
	ci.draw_set_transform(p + Vector2(4, 8), 0, Vector2(1, 0.4))
	ci.draw_circle(Vector2.ZERO, T * 0.6, Color(0, 0, 0, 0.22))
	ci.draw_set_transform(Vector2.ZERO)
	ci.draw_rect(Rect2(p.x - 3.5, p.y - 8, 7, 16), Color("#5f4128"))
	ci.draw_line(p + Vector2(-1, -6), p + Vector2(-1, 6), Color("#7a5634"), 1.5)
	if pine:
		for i in 3:
			var w := T * (0.7 - i * 0.17)
			var yy := p.y - 6 - i * T * 0.38
			ci.draw_colored_polygon(PackedVector2Array([Vector2(p.x - w, yy), Vector2(p.x + w, yy), Vector2(p.x, yy - T * 0.6)]), Color("#2f6a44").lightened(i * 0.06))
		return
	var g := Color("#3e8a3a").lerp(Color("#5a9a3a"), k)
	ci.draw_circle(p + Vector2(0, -T * 0.55), T * 0.62, g.darkened(0.28))
	ci.draw_circle(p + Vector2(-T * 0.22, -T * 0.72), T * 0.45, g)
	ci.draw_circle(p + Vector2(T * 0.24, -T * 0.66), T * 0.4, g.darkened(0.08))
	ci.draw_circle(p + Vector2(-T * 0.05, -T * 0.92), T * 0.32, g.lightened(0.12))
	ci.draw_circle(p + Vector2(-T * 0.2, -T * 0.98), T * 0.12, g.lightened(0.3))
	if k > 0.75:
		for i in 4:
			ci.draw_circle(p + Vector2((h1(i, k) - 0.5) * T, -T * 0.5 - h1(k, i) * T * 0.5), 2.4, Color("#e8453c"))


static func barrel(ci: CanvasItem, p: Vector2) -> void:
	ci.draw_rect(Rect2(p.x - 7, p.y - 16, 14, 16), Color("#8a5a2e"))
	ci.draw_rect(Rect2(p.x - 7, p.y - 13, 14, 2), Color("#4a4a4a"))
	ci.draw_rect(Rect2(p.x - 7, p.y - 5, 14, 2), Color("#4a4a4a"))
	ci.draw_line(p + Vector2(-2, -16), p + Vector2(-2, 0), Color("#6a4420"), 1)
	ci.draw_line(p + Vector2(3, -16), p + Vector2(3, 0), Color("#6a4420"), 1)
	ci.draw_rect(Rect2(p.x - 7, p.y - 17, 14, 3), Color("#a07040"))


static func crate(ci: CanvasItem, p: Vector2, s := 14.0) -> void:
	ci.draw_rect(Rect2(p.x - s / 2, p.y - s, s, s), Color("#b08850"))
	ci.draw_rect(Rect2(p.x - s / 2, p.y - s, s, s), Color("#7a5a30"), false, 1.5)
	ci.draw_line(p + Vector2(-s / 2, -s), p + Vector2(s / 2, 0), Color("#7a5a30"), 1.5)


static func lamp_post(ci: CanvasItem, p: Vector2) -> void:
	ci.draw_rect(Rect2(p.x - 1.5, p.y - 34, 3, 34), Color("#2f2a33"))
	ci.draw_rect(Rect2(p.x - 6, p.y - 42, 12, 10), Color("#2f2a33"))
	ci.draw_rect(Rect2(p.x - 4, p.y - 40, 8, 6), Color("#ffe6a0"))
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-7, -42), p + Vector2(7, -42), p + Vector2(0, -48)]), Color("#2f2a33"))


static func bench(ci: CanvasItem, p: Vector2) -> void:
	ci.draw_rect(Rect2(p.x - 14, p.y - 8, 28, 5), Color("#8a5a2e"))
	ci.draw_rect(Rect2(p.x - 14, p.y - 14, 28, 3), Color("#a06a3a"))
	ci.draw_rect(Rect2(p.x - 12, p.y - 3, 3, 4), Color("#3a3a3a"))
	ci.draw_rect(Rect2(p.x + 9, p.y - 3, 3, 4), Color("#3a3a3a"))


static func flowerbed(ci: CanvasItem, r: Rect2, k: float) -> void:
	ci.draw_rect(r, Color("#6b4a2b"))
	ci.draw_rect(r, Color("#8a8070"), false, 2.0)
	for i in int(r.size.x / 6):
		var p := r.position + Vector2(3 + i * 6, r.size.y * (0.35 + 0.3 * h1(i, k)))
		ci.draw_circle(p, 2.6, [Color("#ff7aa8"), Color("#ffd36e"), Color("#b98aff"), Color("#ff6a5a")][(i + int(k * 10)) % 4])
		ci.draw_circle(p, 1.0, Color("#fff8e0"))


static func fence_h(ci: CanvasItem, a: Vector2, b: Vector2, col := Color("#a07a4a")) -> void:
	ci.draw_line(a + Vector2(0, -8), b + Vector2(0, -8), col, 2.5)
	ci.draw_line(a + Vector2(0, -15), b + Vector2(0, -15), col, 2.5)
	var n := int(a.distance_to(b) / 12.0)
	for i in n + 1:
		var p := a.lerp(b, float(i) / maxf(1, n))
		ci.draw_rect(Rect2(p.x - 2, p.y - 20, 4, 20), col.darkened(0.15))


static func fence_v(ci: CanvasItem, a: Vector2, b: Vector2, col := Color("#a07a4a")) -> void:
	ci.draw_line(a, b, col, 3.0)
	var n := int(a.distance_to(b) / 12.0)
	for i in n + 1:
		var p := a.lerp(b, float(i) / maxf(1, n))
		ci.draw_rect(Rect2(p.x - 2, p.y - 14, 4, 14), col.darkened(0.15))


## Кам'яний мур із зубцями (горизонтальний відрізок).
static func wall_h(ci: CanvasItem, x0: float, x1: float, y: float, T: float, stone: Color) -> void:
	ci.draw_rect(Rect2(x0, y - T * 0.9, x1 - x0, T * 0.9), stone)
	ci.draw_rect(Rect2(x0, y - T * 0.9, x1 - x0, 4), stone.lightened(0.18))
	var bx := x0
	var row := 0
	for yy in [y - T * 0.6, y - T * 0.3]:
		bx = x0 + (6.0 if row % 2 == 1 else 0.0)
		while bx < x1:
			ci.draw_line(Vector2(bx, yy - T * 0.3), Vector2(bx, yy), stone.darkened(0.2), 1)
			bx += 14
		ci.draw_line(Vector2(x0, yy), Vector2(x1, yy), stone.darkened(0.2), 1)
		row += 1
	var cx := x0
	while cx < x1 - 6:
		ci.draw_rect(Rect2(cx, y - T * 0.9 - 7, 8, 7), stone.lightened(0.08))
		cx += 14


static func tower(ci: CanvasItem, c: Vector2, T: float, stone: Color, roof: Color) -> void:
	ci.draw_rect(Rect2(c.x - T * 0.7, c.y - T * 1.6, T * 1.4, T * 1.6), stone)
	ci.draw_rect(Rect2(c.x - T * 0.7, c.y - T * 1.6, T * 1.4, T * 1.6), stone.darkened(0.25), false, 1.5)
	ci.draw_rect(Rect2(c.x - 3, c.y - T * 1.1, 6, 10), Color("#1a1420"))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-T * 0.85, -T * 1.6), c + Vector2(T * 0.85, -T * 1.6), c + Vector2(0, -T * 2.7)]), roof)
	ci.draw_line(c + Vector2(0, -T * 2.7), c + Vector2(0, -T * 3.1), Color("#3a2a20"), 1.5)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -T * 3.1), c + Vector2(10, -T * 3.0), c + Vector2(0, -T * 2.9)]), roof.lightened(0.3))


# ---------------------------------------------------------------- будинки

static func roof_of(name: String, realm_col: Color) -> Color:
	return ROOFS.get(name, realm_col.darkened(0.2).lerp(Color("#a0522d"), 0.45))


## Будинок у псевдо-3D: фундамент, стіни (фахверк / камінь / дерево), вікна з віконницями й квітами,
## арочні двері, черепичний дах зі звисом, димар. Повертає позицію димаря (для диму) або Vector2.INF.
static func building(ci: CanvasItem, r: Rect2, name: String, T: float, realm_col: Color, wall_col: Color, night: bool, style := "") -> Vector2:
	var stone := style == "stone" or name in STONE_BUILD
	var wood := style == "wood"
	var roof := roof_of(name, realm_col)
	var wall_top := r.position.y + r.size.y * 0.4
	# тінь
	ci.draw_colored_polygon(PackedVector2Array([r.position + Vector2(r.size.x, r.size.y * 0.4), r.end + Vector2(10, 4), Vector2(r.position.x + 12, r.end.y + 6), Vector2(r.position.x, r.end.y)]), Color(0, 0, 0, 0.22))
	# стіни
	var wc := wall_col
	if stone:
		wc = Color("#c9c2b4")
	elif wood:
		wc = Color("#b88a5a")
	ci.draw_rect(Rect2(r.position.x, wall_top, r.size.x, r.end.y - wall_top), wc)
	if stone:
		var row := 0
		var yy := wall_top + 6
		while yy < r.end.y - 4:
			ci.draw_line(Vector2(r.position.x, yy), Vector2(r.end.x, yy), wc.darkened(0.15), 1)
			var xx := r.position.x + (8.0 if row % 2 == 1 else 0.0)
			while xx < r.end.x:
				ci.draw_line(Vector2(xx, yy - 7), Vector2(xx, yy), wc.darkened(0.15), 1)
				xx += 16
			yy += 7
			row += 1
	elif wood:
		var yy2 := wall_top + 5
		while yy2 < r.end.y:
			ci.draw_line(Vector2(r.position.x, yy2), Vector2(r.end.x, yy2), wc.darkened(0.22), 1.5)
			yy2 += 6
	else:
		# фахверк: балки
		var beam := Color("#5a3a22")
		ci.draw_rect(Rect2(r.position.x, wall_top, r.size.x, 4), beam)
		ci.draw_rect(Rect2(r.position.x, r.end.y - 8, r.size.x, 3), beam)
		var n := maxi(2, int(r.size.x / (T * 1.3)))
		for i in n + 1:
			var bx := r.position.x + r.size.x * float(i) / n
			ci.draw_rect(Rect2(bx - 2, wall_top, 4, r.end.y - wall_top - 6), beam)
			if i < n and i % 2 == 0:
				var nx := r.position.x + r.size.x * float(i + 1) / n
				ci.draw_line(Vector2(bx, wall_top + 4), Vector2(nx, wall_top + (r.end.y - wall_top) * 0.45), beam, 3)
	# фундамент
	ci.draw_rect(Rect2(r.position.x - 2, r.end.y - 6, r.size.x + 4, 6), Color("#8a8478"))
	for i in int(r.size.x / 10):
		ci.draw_line(Vector2(r.position.x + i * 10, r.end.y - 6), Vector2(r.position.x + i * 10, r.end.y), Color("#6a645a"), 1)
	# вікна
	var wy := wall_top + (r.end.y - wall_top) * 0.28
	var wn := maxi(2, int(r.size.x / (T * 1.6)))
	var door_x := r.position.x + r.size.x * 0.5
	for i in wn:
		var wx := r.position.x + r.size.x * (float(i) + 0.5) / wn
		if absf(wx - door_x) < T * 0.75:
			continue
		var ww := T * 0.55
		var wh := T * 0.62
		var wr := Rect2(wx - ww / 2, wy, ww, wh)
		ci.draw_rect(wr.grow(2), Color("#4a3424"))
		var glass := Color("#ffd98a") if night else Color("#8ec4e8")
		ci.draw_rect(wr, glass)
		if not night:
			ci.draw_colored_polygon(PackedVector2Array([wr.position, wr.position + Vector2(ww * 0.45, 0), wr.position + Vector2(0, wh * 0.45)]), Color(1, 1, 1, 0.45))
		ci.draw_line(Vector2(wx, wy), Vector2(wx, wy + wh), Color("#4a3424"), 2)
		ci.draw_line(Vector2(wx - ww / 2, wy + wh / 2), Vector2(wx + ww / 2, wy + wh / 2), Color("#4a3424"), 2)
		var sh := roof.darkened(0.1)
		ci.draw_rect(Rect2(wr.position.x - 7, wy - 1, 6, wh + 2), sh)
		ci.draw_rect(Rect2(wr.end.x + 1, wy - 1, 6, wh + 2), sh)
		ci.draw_rect(Rect2(wr.position.x - 3, wr.end.y + 2, ww + 6, 5), Color("#6b4a2b"))
		for f in 4:
			ci.draw_circle(Vector2(wr.position.x + 1 + f * ww / 3.0, wr.end.y + 2), 2.4, [Color("#ff7aa8"), Color("#ffd36e"), Color("#ff6a5a"), Color("#b98aff")][f % 4])
	# двері
	var dw := T * 0.72
	var dh := T * 1.0
	var dr := Rect2(door_x - dw / 2, r.end.y - dh - 2, dw, dh)
	ci.draw_rect(dr.grow(2), Color("#3a2618"))
	ci.draw_rect(dr, Color("#7a4e2c"))
	ci.draw_circle(Vector2(door_x, dr.position.y + 1), dw / 2, Color("#3a2618"))
	ci.draw_circle(Vector2(door_x, dr.position.y + 2), dw / 2 - 2, Color("#7a4e2c"))
	for k in 3:
		ci.draw_line(Vector2(dr.position.x + dw * (k + 1) / 4.0, dr.position.y), Vector2(dr.position.x + dw * (k + 1) / 4.0, dr.end.y), Color("#5a3a20"), 1)
	ci.draw_circle(Vector2(dr.end.x - 5, dr.position.y + dh * 0.55), 2.2, Color("#ffd36e"))
	ci.draw_rect(Rect2(dr.position.x - 4, r.end.y - 2, dw + 8, 4), Color("#9a9488"))
	# дах
	var ov := 9.0
	var top := r.position.y - T * 0.35
	var poly := PackedVector2Array([Vector2(r.position.x - ov, wall_top + 5), Vector2(r.end.x + ov, wall_top + 5), Vector2(r.end.x - r.size.x * 0.1, top), Vector2(r.position.x + r.size.x * 0.1, top)])
	ci.draw_colored_polygon(poly, roof)
	var rows := int((wall_top + 5 - top) / 7.0)
	for i in rows:
		var yy3 := top + 7 + i * 7
		var t := (yy3 - top) / (wall_top + 5 - top)
		var lx := lerpf(r.position.x + r.size.x * 0.1, r.position.x - ov, t)
		var rx := lerpf(r.end.x - r.size.x * 0.1, r.end.x + ov, t)
		ci.draw_line(Vector2(lx, yy3), Vector2(rx, yy3), roof.darkened(0.2), 1.2)
		var xx2 := lx + (5.0 if i % 2 == 1 else 0.0)
		while xx2 < rx:
			ci.draw_line(Vector2(xx2, yy3 - 7), Vector2(xx2, yy3), roof.darkened(0.14), 1.0)
			xx2 += 10
	ci.draw_line(Vector2(r.position.x + r.size.x * 0.1, top), Vector2(r.end.x - r.size.x * 0.1, top), roof.darkened(0.35), 4)
	ci.draw_line(Vector2(r.position.x - ov, wall_top + 5), Vector2(r.end.x + ov, wall_top + 5), roof.darkened(0.4), 3)
	ci.draw_line(Vector2(r.position.x + r.size.x * 0.1, top), Vector2(r.position.x - ov, wall_top + 5), roof.lightened(0.15), 2)
	# особливості
	var chim := Vector2.INF
	match name:
		"Храм", "Каплиця Люмі":
			tower(ci, Vector2(r.position.x + r.size.x * 0.5, top + 4), T, Color("#d8d2c4"), roof)
		"Двір", "Ратуша", "Садиба":
			tower(ci, Vector2(r.position.x + T * 0.6, wall_top + 2), T, Color("#c9c2b4"), roof)
			tower(ci, Vector2(r.end.x - T * 0.6, wall_top + 2), T, Color("#c9c2b4"), roof)
		"Гільдія":
			for bx2 in [r.position.x + T * 0.5, r.end.x - T * 0.5]:
				ci.draw_rect(Rect2(bx2 - 7, wall_top + 8, 14, 26), Color("#2f5aa8"))
				ci.draw_colored_polygon(PackedVector2Array([Vector2(bx2 - 7, wall_top + 34), Vector2(bx2 + 7, wall_top + 34), Vector2(bx2, wall_top + 40)]), Color("#2f5aa8"))
				ci.draw_circle(Vector2(bx2, wall_top + 18), 4, Color("#ffd36e"))
		_:
			chim = Vector2(r.end.x - r.size.x * 0.25, top + 6)
			ci.draw_rect(Rect2(chim.x - 6, chim.y - 16, 12, 20), Color("#8a5a4a"))
			ci.draw_rect(Rect2(chim.x - 8, chim.y - 19, 16, 4), Color("#6a4038"))
	if name in ["Таверна", "Корчма"]:
		barrel(ci, Vector2(r.position.x - 6, r.end.y + 2))
		barrel(ci, Vector2(r.position.x + 10, r.end.y + 4))
	elif name in ["Кузня"]:
		ci.draw_rect(Rect2(r.end.x + 2, r.end.y - 12, 22, 7), Color("#3a3a40"))
		ci.draw_rect(Rect2(r.end.x + 8, r.end.y - 5, 10, 7), Color("#2a2a30"))
	elif name in ["Крамниця", "Ринок", "Торжок"]:
		for k2 in 2:
			var sx := r.position.x - 4 + k2 * (r.size.x - 20)
			crate(ci, Vector2(sx + 8, r.end.y + 6))
	elif name in ["Стайня"]:
		fence_h(ci, Vector2(r.end.x + 2, r.end.y), Vector2(r.end.x + T * 1.5, r.end.y))
		ci.draw_circle(Vector2(r.end.x + T * 0.8, r.end.y - 6), 8, Color("#e8c86a"))
	return chim


## Вивіска: кронштейн і дошка з назвою (підсвічена — коли герой поруч).
static func sign(ci: CanvasItem, r: Rect2, label: String, hl: bool, font: Font) -> void:
	var fs := 15
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 14
	var wall_top := r.position.y + r.size.y * 0.4
	var sp := Vector2(r.position.x + r.size.x * 0.5 - w / 2, wall_top - 2)
	ci.draw_rect(Rect2(sp + Vector2(3, 3), Vector2(w, 23)), Color(0, 0, 0, 0.3))
	ci.draw_rect(Rect2(sp, Vector2(w, 23)), Color("#4a3020") if not hl else Color("#7a1e5c"))
	ci.draw_rect(Rect2(sp, Vector2(w, 23)), Color("#ffd36e") if hl else Color("#c9a26a"), false, 2.0)
	ci.draw_string(font, sp + Vector2(7, 17), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


## Хата з солом'яним дахом (поселенці, село).
static func hut(ci: CanvasItem, r: Rect2, T: float, k: float) -> void:
	ci.draw_rect(Rect2(r.position + Vector2(6, 8), r.size), Color(0, 0, 0, 0.2))
	var wall_top := r.position.y + r.size.y * 0.35
	ci.draw_rect(Rect2(r.position.x, wall_top, r.size.x, r.end.y - wall_top), Color("#e6d6b4").darkened(k * 0.1))
	ci.draw_rect(Rect2(r.position.x, r.end.y - 4, r.size.x, 4), Color("#8a8070"))
	var thatch := Color("#c9a24a").darkened(k * 0.15)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(r.position.x - 6, wall_top + 4), Vector2(r.end.x + 6, wall_top + 4), Vector2(r.end.x - r.size.x * 0.2, r.position.y - T * 0.3), Vector2(r.position.x + r.size.x * 0.2, r.position.y - T * 0.3)]), thatch)
	for i in 8:
		var x := r.position.x + r.size.x * (i + 0.5) / 8.0
		ci.draw_line(Vector2(x, r.position.y - T * 0.2), Vector2(x + (i - 4) * 1.5, wall_top + 3), thatch.darkened(0.18), 1)
	ci.draw_rect(Rect2(r.position.x + r.size.x * 0.4, r.end.y - T * 0.65, T * 0.45, T * 0.62), Color("#6b4a2b"))
	ci.draw_rect(Rect2(r.position.x + 6, wall_top + 8, T * 0.4, T * 0.35), Color("#8ec4e8"))
	ci.draw_rect(Rect2(r.position.x + 6, wall_top + 8, T * 0.4, T * 0.35), Color("#4a3424"), false, 1.5)


## Грядка / лан: рядки землі й рослини за видом.
static func field(ci: CanvasItem, r: Rect2, T: float, crop: String, ripe: bool) -> void:
	ci.draw_rect(r.grow(3), Color("#8a6a40"))
	ci.draw_rect(r, Color("#6b4a2b"))
	var rows := maxi(2, int(r.size.y / (T * 0.5)))
	for i in rows:
		var y := r.position.y + (i + 0.5) * r.size.y / rows
		ci.draw_line(Vector2(r.position.x + 3, y + 4), Vector2(r.end.x - 3, y + 4), Color("#4e321c"), 3)
		var n := int(r.size.x / 11)
		for k in n:
			var p := Vector2(r.position.x + 6 + k * 11, y + 2)
			match crop:
				"wheat", "farm":
					ci.draw_line(p, p + Vector2(0, -12), Color("#b89a40"), 2)
					ci.draw_circle(p + Vector2(0, -13), 3, Color("#e8c24a") if ripe else Color("#9ac25a"))
				"pumpkin":
					ci.draw_circle(p + Vector2(0, -3), 5 if ripe else 3, Color("#e8892e") if ripe else Color("#7fb04a"))
				"beet", "onion", "garlic":
					ci.draw_line(p, p + Vector2(-3, -9), Color("#4f9a3a"), 2)
					ci.draw_line(p, p + Vector2(3, -9), Color("#4f9a3a"), 2)
					if ripe:
						ci.draw_circle(p + Vector2(0, 1), 3, Color("#a03a6a") if crop == "beet" else Color("#f0e6d0"))
				"berry":
					ci.draw_circle(p + Vector2(0, -5), 5, Color("#3f8a3a"))
					if ripe:
						ci.draw_circle(p + Vector2(-2, -6), 1.8, Color("#e8453c"))
						ci.draw_circle(p + Vector2(2, -4), 1.8, Color("#ffd36e"))
				"moonflower":
					ci.draw_line(p, p + Vector2(0, -10), Color("#4f9a3a"), 2)
					ci.draw_circle(p + Vector2(0, -11), 3.5 if ripe else 2, Color("#d8e6ff"))
				"fireleaf":
					ci.draw_colored_polygon(PackedVector2Array([p, p + Vector2(-4, -8), p + Vector2(0, -13), p + Vector2(4, -8)]), Color("#e86a2e") if ripe else Color("#9ac25a"))
				"":
					pass
				_:
					ci.draw_line(p, p + Vector2(0, -8), Color("#4f9a3a"), 2)
					ci.draw_circle(p + Vector2(0, -9), 3, Color("#7fd06a") if not ripe else Color("#c9ff8a"))


# ---------------------------------------------------------------- інтер'єр дому

## Кімната: дощата підлога, стіна зі шпалерами й вікнами, килим, меблі (кожна — у своєму прямокутнику).
static func interior(ci: CanvasItem, W: int, H: int, T: float, furniture: Array, night: bool, lvl: int) -> void:
	ci.draw_rect(Rect2(-T * 6, -T * 6, (W + 12) * T, (H + 12) * T), Color("#140c18"))
	# підлога
	var floor_c: Color = [Color("#9a6a40"), Color("#a5764a"), Color("#8a5c38"), Color("#b08050"), Color("#b8946a")][clampi(lvl, 0, 4)]
	ci.draw_rect(Rect2(0, T * 3, W * T, (H - 3) * T), floor_c)
	var y := T * 3.0
	var row := 0
	while y < H * T:
		ci.draw_line(Vector2(0, y), Vector2(W * T, y), floor_c.darkened(0.2), 1.5)
		var x := (T * 1.3 if row % 2 == 1 else 0.0)
		while x < W * T:
			ci.draw_line(Vector2(x, y), Vector2(x, y + T * 0.5), floor_c.darkened(0.18), 1)
			if h1(x, y) > 0.8:
				ci.draw_circle(Vector2(x + T * 0.6, y + T * 0.25), 1.6, floor_c.darkened(0.3))
			x += T * 2.6
		y += T * 0.5
		row += 1
	# стіна
	var wall: Color = [Color("#d9c7a5"), Color("#e8d0c8"), Color("#cfd8e8"), Color("#e6d6f0"), Color("#f0e0c0")][clampi(lvl, 0, 4)]
	ci.draw_rect(Rect2(0, 0, W * T, T * 3), wall)
	for i in int(W * T / 18):
		ci.draw_line(Vector2(i * 18, 0), Vector2(i * 18, T * 2.4), wall.darkened(0.06), 4)
	ci.draw_rect(Rect2(0, T * 2.4, W * T, T * 0.6), Color("#6b4a2b"))
	ci.draw_rect(Rect2(0, T * 2.4, W * T, 3), Color("#8a6a40"))
	# вікна
	for wx in [W * 0.22, W * 0.78]:
		var wr := Rect2(wx * T - T * 0.8, T * 0.5, T * 1.6, T * 1.4)
		ci.draw_rect(wr.grow(4), Color("#5a3a22"))
		var sky := Color("#1a2448") if night else Color("#9fd0f0")
		ci.draw_rect(wr, sky)
		if night:
			ci.draw_circle(wr.position + Vector2(T * 1.1, T * 0.4), 6, Color("#fff6d0"))
		else:
			ci.draw_circle(wr.position + Vector2(T * 0.4, T * 1.0), 9, Color(1, 1, 1, 0.8))
		ci.draw_line(Vector2(wr.get_center().x, wr.position.y), Vector2(wr.get_center().x, wr.end.y), Color("#5a3a22"), 3)
		ci.draw_line(Vector2(wr.position.x, wr.get_center().y), Vector2(wr.end.x, wr.get_center().y), Color("#5a3a22"), 3)
		ci.draw_rect(Rect2(wr.position.x - 8, wr.position.y - 6, 10, wr.size.y + 12), Color("#c04a7a"))
		ci.draw_rect(Rect2(wr.end.x - 2, wr.position.y - 6, 10, wr.size.y + 12), Color("#c04a7a"))
	# килим
	var rc := Rect2(W * 0.3 * T, H * 0.5 * T, W * 0.4 * T, H * 0.28 * T)
	ci.draw_rect(rc, Color("#8a2a4a"))
	ci.draw_rect(rc.grow(-6), Color("#b0405a"))
	ci.draw_rect(rc.grow(-12), Color("#8a2a4a"), false, 2)
	# меблі
	for f in furniture:
		furniture_piece(ci, Rect2(Vector2(f.rect.position) * T, Vector2(f.rect.size) * T), str(f.name), T, night)
	# двері внизу
	var dx := W * 0.5 * T
	ci.draw_rect(Rect2(dx - T * 0.8, (H - 0.3) * T, T * 1.6, T * 0.3), Color("#5a3a22"))


static func furniture_piece(ci: CanvasItem, r: Rect2, name: String, T: float, night: bool) -> void:
	ci.draw_rect(Rect2(r.position + Vector2(4, 6), r.size), Color(0, 0, 0, 0.2))
	match name:
		"Ліжко":
			ci.draw_rect(r, Color("#6b4a2b"))
			ci.draw_rect(Rect2(r.position + Vector2(4, 4), Vector2(r.size.x - 8, r.size.y - 8)), Color("#f4ead8"))
			ci.draw_rect(Rect2(r.position + Vector2(6, 6), Vector2(r.size.x - 12, T * 0.6)), Color("#ffffff"))
			ci.draw_rect(Rect2(r.position + Vector2(4, T * 0.9), Vector2(r.size.x - 8, r.size.y - T * 0.9 - 4)), Color("#c04a7a"))
			for i in 4:
				ci.draw_line(r.position + Vector2(6, T * 1.1 + i * 9), r.position + Vector2(r.size.x - 6, T * 1.1 + i * 9), Color("#a03a66"), 1.5)
		"Скарбниця":
			ci.draw_rect(r, Color("#6a4a2a"))
			ci.draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.38)), Color("#8a6a3a"))
			for i in 5:
				ci.draw_circle(r.position + Vector2(r.size.x * (0.2 + i * 0.15), r.size.y * 0.15), 5, Color("#ffd36e"))
			ci.draw_rect(r, Color("#3a2414"), false, 2)
		"Мапа володінь":
			ci.draw_rect(r, Color("#5a3a22"))
			ci.draw_rect(r.grow(-4), Color("#e8d8b0"))
			ci.draw_colored_polygon(PackedVector2Array([r.position + Vector2(r.size.x * 0.2, r.size.y * 0.7), r.position + Vector2(r.size.x * 0.35, r.size.y * 0.25), r.position + Vector2(r.size.x * 0.7, r.size.y * 0.3), r.position + Vector2(r.size.x * 0.8, r.size.y * 0.75)]), Color("#9ac46a"))
			for i in 3:
				ci.draw_circle(r.position + Vector2(r.size.x * (0.35 + i * 0.15), r.size.y * (0.45 + 0.08 * (i % 2))), 3, Color("#e05a9a"))
		"Трон":
			ci.draw_rect(Rect2(r.position + Vector2(r.size.x * 0.15, 0), Vector2(r.size.x * 0.7, r.size.y * 0.75)), Color("#c9a24a"))
			ci.draw_rect(Rect2(r.position + Vector2(r.size.x * 0.25, r.size.y * 0.12), Vector2(r.size.x * 0.5, r.size.y * 0.5)), Color("#a02a4a"))
			ci.draw_rect(Rect2(r.position + Vector2(r.size.x * 0.05, r.size.y * 0.55), Vector2(r.size.x * 0.9, r.size.y * 0.3)), Color("#b08a3a"))
			ci.draw_circle(r.position + Vector2(r.size.x * 0.5, r.size.y * 0.05), 5, Color("#ffe27a"))
		"Скриня":
			ci.draw_rect(r, Color("#8a5a2b"))
			ci.draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.38)), Color("#a8743a"))
			ci.draw_rect(Rect2(r.position.x + r.size.x * 0.42, r.position.y + r.size.y * 0.28, r.size.x * 0.16, r.size.y * 0.25), Color("#ffd36e"))
			ci.draw_rect(r, Color("#4a3020"), false, 2)
		"Камін":
			ci.draw_rect(r, Color("#8a8478"))
			for i in 4:
				ci.draw_line(r.position + Vector2(0, r.size.y * i / 4.0), r.position + Vector2(r.size.x, r.size.y * i / 4.0), Color("#6a645a"), 1)
			var fr := Rect2(r.position + Vector2(r.size.x * 0.22, r.size.y * 0.35), Vector2(r.size.x * 0.56, r.size.y * 0.6))
			ci.draw_rect(fr, Color("#1a1210"))
			ci.draw_rect(Rect2(r.position.x - 4, r.position.y, r.size.x + 8, 6), Color("#5a3a22"))
		"Кухонна піч":
			ci.draw_rect(r, Color("#e8e0d0"))
			ci.draw_rect(Rect2(r.position + Vector2(6, r.size.y * 0.5), Vector2(r.size.x - 12, r.size.y * 0.4)), Color("#2a2020"))
			ci.draw_circle(r.position + Vector2(r.size.x * 0.3, r.size.y * 0.22), 6, Color("#3a3a40"))
			ci.draw_circle(r.position + Vector2(r.size.x * 0.7, r.size.y * 0.22), 6, Color("#3a3a40"))
			ci.draw_rect(Rect2(r.position + Vector2(r.size.x * 0.6, -10), Vector2(12, 10)), Color("#8a8478"))
		"Робочий стіл", "Стіл управителя":
			ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.2), Vector2(r.size.x, r.size.y * 0.55)), Color("#8a5a2e"))
			ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.2), Vector2(r.size.x, 4)), Color("#a8743a"))
			ci.draw_circle(r.get_center() + Vector2(-8, -2), 5, Color("#f4ead8"))
			ci.draw_rect(Rect2(r.get_center() + Vector2(6, -10), Vector2(4, 10)), Color("#fff6d0"))
			ci.draw_circle(r.get_center() + Vector2(8, -12), 3, Color("#ffb34a") if night else Color("#fff6d0"))
			for cx in [r.position.x - 6, r.end.x - 6]:
				ci.draw_rect(Rect2(cx, r.get_center().y - 4, 12, 14), Color("#6b4a2b"))
		"Книжкова шафа":
			ci.draw_rect(r, Color("#5a3a22"))
			for sh in 4:
				var sy := r.position.y + 6 + sh * (r.size.y - 10) / 4.0
				ci.draw_line(Vector2(r.position.x, sy + (r.size.y - 10) / 4.0 - 2), Vector2(r.end.x, sy + (r.size.y - 10) / 4.0 - 2), Color("#3a2414"), 2)
				var bx := r.position.x + 4
				var k := 0
				while bx < r.end.x - 6:
					var bw := 4.0 + h1(bx, sy) * 4.0
					ci.draw_rect(Rect2(bx, sy, bw, (r.size.y - 10) / 4.0 - 4), [Color("#a03a3a"), Color("#3a6aa0"), Color("#4a8a4a"), Color("#c9a24a"), Color("#7a4aa0")][k % 5])
					bx += bw + 1
					k += 1
		"Верстак":
			ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.3), Vector2(r.size.x, r.size.y * 0.5)), Color("#7a5a3a"))
			ci.draw_rect(Rect2(r.position + Vector2(r.size.x * 0.15, r.size.y * 0.05), Vector2(r.size.x * 0.3, r.size.y * 0.25)), Color("#3a3a40"))
			ci.draw_line(r.position + Vector2(r.size.x * 0.6, r.size.y * 0.1), r.position + Vector2(r.size.x * 0.85, r.size.y * 0.3), Color("#5a3a22"), 3)
			ci.draw_rect(Rect2(r.position + Vector2(r.size.x * 0.55, r.size.y * 0.05), Vector2(10, 8)), Color("#6a6a70"))
		"Алхімічний стіл":
			ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.35), Vector2(r.size.x, r.size.y * 0.45)), Color("#5a4a6a"))
			for i in 4:
				var fp := r.position + Vector2(10 + i * (r.size.x - 20) / 3.0, r.size.y * 0.3)
				ci.draw_circle(fp, 6, [Color("#7dff9a"), Color("#c9a7ff"), Color("#ff9a7a"), Color("#7ad0ff")][i])
				ci.draw_rect(Rect2(fp + Vector2(-2, -12), Vector2(4, 8)), Color(1, 1, 1, 0.6))
		"Ювелірний стіл":
			ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.35), Vector2(r.size.x, r.size.y * 0.45)), Color("#6a4a7a"))
			ci.draw_rect(Rect2(r.position + Vector2(r.size.x * 0.15, r.size.y * 0.15), Vector2(r.size.x * 0.3, r.size.y * 0.2)), Color("#c9c2b4"))
			for i in 3:
				ci.draw_colored_polygon(PackedVector2Array([r.position + Vector2(r.size.x * (0.55 + i * 0.13), r.size.y * 0.3), r.position + Vector2(r.size.x * (0.6 + i * 0.13), r.size.y * 0.2), r.position + Vector2(r.size.x * (0.65 + i * 0.13), r.size.y * 0.3), r.position + Vector2(r.size.x * (0.6 + i * 0.13), r.size.y * 0.38)]), [Color("#7ad0ff"), Color("#ff7aa8"), Color("#7dff9a")][i])
		"Шафа":
			ci.draw_rect(r, Color("#7a4e2c"))
			ci.draw_line(Vector2(r.get_center().x, r.position.y + 4), Vector2(r.get_center().x, r.end.y - 4), Color("#4a3020"), 2)
			ci.draw_circle(Vector2(r.get_center().x - 5, r.get_center().y), 2, Color("#ffd36e"))
			ci.draw_circle(Vector2(r.get_center().x + 5, r.get_center().y), 2, Color("#ffd36e"))
		"Колиска":
			ci.draw_rect(r, Color("#e8d0b0"))
			ci.draw_rect(r.grow(-4), Color("#c9e4ff"))
		_:
			ci.draw_circle(r.get_center(), minf(r.size.x, r.size.y) * 0.35, Color("#4f9a3a"))
			ci.draw_rect(Rect2(r.get_center() + Vector2(-8, 4), Vector2(16, 14)), Color("#b0603a"))
