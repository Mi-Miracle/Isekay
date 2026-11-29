## Освітлення мапи світу (v0.28): вогні міст уночі, світіння підземель і Цитаделі,
## тіні від хмар удень. Лежить в окремому CanvasLayer, тож CanvasModulate дня/ночі його не затемнює.
class_name LightsLayer
extends Node2D

var world  # world.gd
var _glow: Texture2D
var _cloud: Texture2D
var clouds_node: Node2D


func _ready() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.45))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	_glow = gt
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	var cg := Gradient.new()
	cg.set_color(0, Color(0, 0, 0.05, 0.22))
	cg.set_color(1, Color(0, 0, 0.05, 0))
	var ct := GradientTexture2D.new()
	ct.gradient = cg
	ct.fill = GradientTexture2D.FILL_RADIAL
	ct.fill_from = Vector2(0.5, 0.5)
	ct.fill_to = Vector2(1.0, 0.5)
	ct.width = 128
	ct.height = 128
	_cloud = ct


## Наскільки темно: 0 — день, 1 — глибока ніч.
func darkness() -> float:
	var c: Color = Game.daylight(Game.hour_of(Game.state.minutes))
	return clampf((1.0 - c.v) / 0.28, 0.0, 1.0)


func _seen(c: Vector2i) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= Defs.W or c.y >= Defs.H:
		return false
	return world.fog[c.y * Defs.W + c.x] > 0


func _light(p: Vector2, r: float, col: Color) -> void:
	draw_texture_rect(_glow, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, col)


func _draw() -> void:
	if world == null or world.wd == null or not bool(Game.settings.get("map_lights", true)):
		return
	var wd: WorldData = world.wd
	var cell: float = world.CELL
	var vr: Rect2 = world.markers.view_rect.grow(cell * 4)
	var t := Time.get_ticks_msec() / 1000.0
	var dk := darkness()
	# вогні поселень: що більше місто, то яскравіше; тремтять, як смолоскипи
	if dk > 0.02:
		for b in wd.baronies:
			var p := Vector2(b.x + 0.5, b.y + 0.5) * cell
			if not vr.has_point(p) or not _seen(Vector2i(b.x, b.y)):
				continue
			var big := {"capital": 3.2, "city": 2.6, "town": 2.0, "port": 2.2, "fortress": 1.8, "castle": 1.8}.get(str(b.type), 1.3) as float
			var fl := 0.92 + 0.08 * sin(t * 9.0 + float(b.id) * 1.7)
			_light(p, cell * big * 1.3 * fl, Color(1.0, 0.72, 0.35, 0.8 * dk))
			_light(p, cell * big * 0.5, Color(1.0, 0.88, 0.6, 0.75 * dk))
	# підземелля світяться на обрії; Цитадель і Пекельні брами — червоним, завжди
	for d in wd.dungeons:
		var p2 := Vector2(d.x + 0.5, d.y + 0.5) * cell
		if not vr.has_point(p2) or not _seen(Vector2i(d.x, d.y)):
			continue
		var hell: bool = str(d.type) == "hellgate"
		var pulse := 0.8 + 0.2 * sin(t * 2.0 + float(d.id))
		if d.get("final", false):
			_light(p2, cell * 6.0 * pulse, Color(1.0, 0.1, 0.05, 0.35 + 0.3 * dk))
		elif hell:
			_light(p2, cell * 3.5 * pulse, Color(1.0, 0.25, 0.08, 0.25 + 0.3 * dk))
		elif dk > 0.02:
			_light(p2, cell * 2.2 * pulse, Color(0.7, 0.3, 1.0, 0.4 * dk))
		if Saga.is_shard(int(d.id)) and not Saga.st().got.any(func(x): return int(x) == int(d.id)):
			_light(p2, cell * 3.0 * pulse, Color(1.0, 0.82, 0.3, 0.25 + 0.35 * dk))
	# мисливці Темряви — зловісне сяйво
	for r in Roamers.list():
		if r.get("hunter", false):
			var p3 := Vector2(float(r.x), float(r.y)) * cell
			if vr.has_point(p3) and _seen(Vector2i(int(r.x), int(r.y))):
				_light(p3, cell * 2.4, Color(1.0, 0.1, 0.05, 0.4))
	# герой несе ліхтар уночі
	if dk > 0.3:
		_light(world.hero.position, cell * 3.0, Color(1.0, 0.85, 0.6, 0.35 * dk))


## Тіні від хмар: окремий вузол у світі (під CanvasModulate), повільно пливуть за вітром.
class CloudShadows extends Node2D:
	var lights: LightsLayer

	func _draw() -> void:
		var world = lights.world
		if world == null or not bool(Game.settings.get("map_lights", true)):
			return
		var dk := lights.darkness()
		if dk > 0.6:
			return
		var cell: float = world.CELL
		var vr: Rect2 = world.markers.view_rect
		var t := Time.get_ticks_msec() / 1000.0
		var wind := Vector2(1.0, 0.25) * t * cell * 0.35
		var span := cell * 46.0
		var a := (1.0 - dk / 0.6)
		var x0 := floorf((vr.position.x - wind.x) / span) - 1
		var y0 := floorf((vr.position.y - wind.y) / span) - 1
		var nx := int(vr.size.x / span) + 3
		var ny := int(vr.size.y / span) + 3
		for gx in nx:
			for gy in ny:
				var ix := int(x0) + gx
				var iy := int(y0) + gy
				var h := absi(hash(Vector2i(ix, iy))) % 1000
				if h > 420:
					continue
				var c := Vector2(ix * span + (h % 37) * cell, iy * span + (h % 23) * cell) + wind
				var r := cell * (10.0 + (h % 11))
				for k in 3:
					var o := Vector2((k - 1) * r * 0.7, ((h >> k) % 5 - 2) * r * 0.12)
					draw_texture_rect(lights._cloud, Rect2(c + o - Vector2(r, r * 0.6), Vector2(r * 2.0, r * 1.2)), false, Color(1, 1, 1, a))
