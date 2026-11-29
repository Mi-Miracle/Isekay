## v0.34 — мапа володінь: частина світу довкола твоїх земель. Місцевість, кордони держав, сусідні міста,
## твої поселення (за рівнем), баронства й герцогства (кольорові області), угіддя — поля, ліси, копальні, берег
## (з рівнями), загони й дім. Клік по поселенню — його панель керування.
class_name DomainMap
extends Control

signal picked(town_id: int)

const TCOL := [Color("#1d3f6e"), Color("#2f62a0"), Color("#e6d39a"), Color("#8cc063"), Color("#4f8f45"), Color("#a39a64"),
	Color("#8a837a"), Color("#e8eef2"), Color("#e3c27a"), Color("#c9d6c8"), Color("#5f7a52"), Color("#6a5a5a"), Color("#3f8a3a")]
const SITE_ICON := {"field": "🌾", "forest": "🌲", "mine": "⛏️", "water": "🐟"}
const SITE_KEYS := {"field": ["farm"], "forest": ["sawmill", "hunter"], "mine": ["mine", "quarry"], "water": ["fishery"]}
const BAR_COL := [Color("#ff7ab8"), Color("#7ad0ff"), Color("#ffd36e"), Color("#a8f0c0"), Color("#c9a0ff"), Color("#ffb37a")]

var wd: WorldData
var origin := Vector2i.ZERO
var span := Vector2i(48, 28)
var cs := 20.0
var hover_id := -1
var _tex: ImageTexture


func setup(world_data: WorldData, hero := Vector2i(-1, -1)) -> void:
	wd = world_data
	var d := Domain.st()
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := Vector2i(-1, -1)
	var pts: Array = []
	for t in d.towns:
		pts.append(Vector2i(int(t.x), int(t.y)))
	var h := Estate.house()
	if not h.is_empty() and int(h.get("barony", -1)) >= 0 and int(h.barony) < wd.baronies.size():
		pts.append(Vector2i(int(wd.baronies[int(h.barony)].x), int(wd.baronies[int(h.barony)].y)))
	if pts.is_empty():
		pts.append(hero if hero.x >= 0 else Vector2i(Defs.W / 2, Defs.H / 2))
	for p in pts:
		lo = Vector2i(mini(lo.x, p.x), mini(lo.y, p.y))
		hi = Vector2i(maxi(hi.x, p.x), maxi(hi.y, p.y))
	var c := (lo + hi) / 2
	span = Vector2i(maxi(48, hi.x - lo.x + 20), maxi(28, hi.y - lo.y + 14))
	span.y = maxi(span.y, int(span.x * 0.56))
	span.x = maxi(span.x, int(span.y / 0.56))
	origin = Vector2i(clampi(c.x - span.x / 2, 0, maxi(0, Defs.W - span.x)), clampi(c.y - span.y / 2, 0, maxi(0, Defs.H - span.y)))
	custom_minimum_size = Vector2(980, 550)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bake()


func _bake() -> void:
	var img := Image.create(span.x, span.y, false, Image.FORMAT_RGBA8)
	for y in span.y:
		for x in span.x:
			var cc := origin + Vector2i(x, y)
			if not wd.in_bounds(cc):
				img.set_pixel(x, y, Color.BLACK)
				continue
			var col: Color = TCOL[clampi(wd.terrain_at(cc), 0, TCOL.size() - 1)]
			var bi := wd.cell_barony[cc.y * Defs.W + cc.x]
			if bi >= 0 and bi < wd.baronies.size():
				var ow := int(wd.baronies[bi].owner)
				if ow >= 0 and ow < wd.realms.size():
					col = col.lerp(wd.realms[ow].color, 0.18)
			if wd.river[cc.y * Defs.W + cc.x] > 0:
				col = col.lerp(Color("#4a8ad0"), 0.6)
			img.set_pixel(x, y, col)
	_tex = ImageTexture.create_from_image(img)


func _cell_px(c: Vector2) -> Vector2:
	return (c - Vector2(origin)) * cs + Vector2(cs, cs) * 0.5


func _draw() -> void:
	cs = minf(size.x / span.x, size.y / span.y)
	var font: Font = Game.ui_font
	draw_texture_rect(_tex, Rect2(Vector2.ZERO, Vector2(span) * cs), false)
	# сусідні міста й села (не твої)
	for b in wd.baronies:
		var p := Vector2(int(b.x), int(b.y))
		if not Rect2(Vector2(origin), Vector2(span)).has_point(p):
			continue
		var px := _cell_px(p)
		draw_circle(px, cs * 0.35, Color(0.1, 0.1, 0.15, 0.8))
		draw_circle(px, cs * 0.25, wd.realms[int(b.owner)].color if int(b.owner) >= 0 else Color.GRAY)
		_txt(font, px + Vector2(-cs, cs * 0.95), str(b.name), 12, Color(1, 1, 1, 0.75))
	var d := Domain.st()
	# герцогства й баронства — кольорові області під поселеннями
	for du in d.duchies:
		for bid in du.baronies:
			for B in d.baronies:
				if int(B.id) == int(bid):
					for tid in B.towns:
						var t := Domain.town(int(tid))
						if not t.is_empty():
							draw_circle(_cell_px(Vector2(int(t.x), int(t.y))), cs * 4.2, Color("#ffd36e", 0.12))
	var bi2 := 0
	for B in d.baronies:
		var bc: Color = BAR_COL[bi2 % BAR_COL.size()]
		bi2 += 1
		var pts: Array = []
		for tid in B.towns:
			var t := Domain.town(int(tid))
			if not t.is_empty():
				pts.append(_cell_px(Vector2(int(t.x), int(t.y))))
				draw_circle(pts[-1], cs * 2.8, Color(bc, 0.2))
		for i in pts.size():
			for j in range(i + 1, pts.size()):
				draw_line(pts[i], pts[j], Color(bc, 0.55), 3.0)
		if not pts.is_empty():
			_txt(font, pts[0] + Vector2(-cs * 2, -cs * 2.6), "🛡️ " + str(B.name), 15, bc.lightened(0.3))
	for du in d.duchies:
		var seat := Vector2.INF
		for bid in du.baronies:
			for B in d.baronies:
				if int(B.id) == int(bid) and not B.towns.is_empty():
					var t := Domain.town(int(B.towns[0]))
					if not t.is_empty() and seat == Vector2.INF:
						seat = _cell_px(Vector2(int(t.x), int(t.y)))
		if seat != Vector2.INF:
			_txt(font, seat + Vector2(-cs * 2.5, -cs * 3.6), "👑 " + str(du.name), 17, Color("#ffd36e"))
	# угіддя й поселення
	for t in d.towns:
		var c0 := Vector2(int(t.x), int(t.y))
		var px := _cell_px(c0)
		var sites := Domain.site_cells(wd, t)
		for z in sites:
			var lv := 0
			for k in SITE_KEYS[z]:
				lv += Domain.lvl(t, k)
			var sp := _cell_px(Vector2(sites[z]))
			draw_line(px, sp, Color(1, 1, 1, 0.25 if lv > 0 else 0.1), 1.5)
			draw_circle(sp, cs * 0.55, Color(0.08, 0.06, 0.04, 0.75 if lv > 0 else 0.35))
			_txt(font, sp + Vector2(-cs * 0.42, cs * 0.3), SITE_ICON[z], int(cs * 0.6), Color(1, 1, 1, 1.0 if lv > 0 else 0.4))
			if lv > 0:
				_txt(font, sp + Vector2(cs * 0.4, -cs * 0.2), str(lv), 12, Color("#ffd36e"))
		var hl: bool = int(t.id) == hover_id or int(t.id) == int(d.get("cur", -1))
		var r := cs * (0.55 + 0.15 * int(t.tier))
		draw_circle(px + Vector2(2, 3), r + 3, Color(0, 0, 0, 0.35))
		draw_circle(px, r + 3, Color("#ffd36e") if hl else Color("#3a1a2e"))
		draw_circle(px, r, Color("#c04a7a"))
		_txt(font, px + Vector2(-cs * 0.45, cs * 0.3), ["🏡", "🏘️", "🏙️", "🏰"][clampi(int(t.tier), 0, 3)], int(cs * 0.75), Color.WHITE)
		var lbl := "%s · 👥%d · 🛡️%d" % [t.name, int(t.pop), int(t.garrison)]
		_txt(font, px + Vector2(-cs * 2.0, r + cs * 0.9), lbl, 14, Color.WHITE)
	# дім героя
	var h := Estate.house()
	if not h.is_empty() and int(h.get("barony", -1)) >= 0 and int(h.barony) < wd.baronies.size():
		var hb: Dictionary = wd.baronies[int(h.barony)]
		_txt(font, _cell_px(Vector2(int(hb.x), int(hb.y))) + Vector2(cs * 0.3, -cs * 0.4), "🏠", int(cs * 0.8), Color.WHITE)
	# загони
	for bd in d.bands:
		var bp := _cell_px(Vector2(float(bd.x) - 0.5, float(bd.y) - 0.5))
		draw_circle(bp, cs * 0.4, Color("#2a3a8a"))
		_txt(font, bp + Vector2(-cs * 0.3, cs * 0.25), "⚑", int(cs * 0.6), Color.WHITE)
	# легенда
	var leg := "🏡🏘️🏙️🏰 поселення · 🌾 поля · 🌲 ліс · ⛏️ копальні · 🐟 берег (цифра — рівень) · ⚑ загони · 🏠 дім · клік — керувати"
	draw_rect(Rect2(0, size.y - 26, size.x, 26), Color(0, 0, 0, 0.55))
	_txt(font, Vector2(8, size.y - 8), leg, 14, Color(1, 1, 1, 0.9))


func _txt(font: Font, p: Vector2, s: String, fs: int, col: Color) -> void:
	draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0.05, 0.03, 0.06, 0.85))
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _town_at(pos: Vector2) -> int:
	var best := -1
	var bd := cs * 1.2
	for t in Domain.st().towns:
		var dd := _cell_px(Vector2(int(t.x), int(t.y))).distance_to(pos)
		if dd < bd:
			bd = dd
			best = int(t.id)
	return best


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var h := _town_at(e.position)
		if h != hover_id:
			hover_id = h
			queue_redraw()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var id := _town_at(e.position)
		if id >= 0:
			picked.emit(id)
			accept_event()
