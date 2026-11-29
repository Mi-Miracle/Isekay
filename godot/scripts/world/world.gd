## Мапа світу: генерація у фоні, рендер рельєфу шейдером, вільний рух героя (WASD або клік),
## камера з плавним зумом, туман війни, день і ніч, поселення й підземелля, збереження.
extends Node2D

const CELL := 16.0
const WALK_CELLS_PER_SEC := 3.2
const MINUTES_PER_CELL := 20.0
const REVEAL := 7

var wd: WorldData
var fog := PackedByteArray()
var _fog_img: Image
var _fog_tex: ImageTexture

var terrain: Sprite2D
var fog_sprite: Sprite2D
var roads: RoadsLayer
var markers: MarkersLayer
var path_layer: PathLayer
var hero: Hero
var cam: Camera2D
var daynight: CanvasModulate
var hud: Hud
var pol: Politics
var armies_layer: ArmiesLayer
var _realm_tex: ImageTexture
var _realm_img_tex: ImageTexture
var _seen_seq := 0
var dungeon: Dungeon = null
var town: Town = null
var _near_army: Dictionary = {}
var _track_t := 0.0
var last_dungeon: Dictionary = {}
var _lab_cl: CanvasLayer

var _terrain_mat: ShaderMaterial
var _realm_mix := 0.0
var _realm_target := 0.0
var _zoom_target := 2.2
## v0.32: ширший діапазон наближення мапи (коліщатко, +/−).
const ZOOM_MIN := 0.15
const ZOOM_MAX := 9.0
var _path: Array[Vector2i] = []
var _thread: Thread
var _ready_done := false
var _last_cell := Vector2i(-1, -1)
var _last_barony := -2
var _last_realm := -2
var _last_landmark := -2
var _near: Dictionary = {}
var _near_kind := ""
var _autosave_t := 0.0
var _mood_t := 0.0
var _mood_pending := ""
var _mood_n := 0
var _tired_said := false
var _ch_lvl := -1
var _ch_low := false
var _ch_rich := false
var _ch_night := false
var _ch_storm := false
var _ch_realm := false
var lights: LightsLayer
var _roam_t := 0.0
var _saga_t := 0.0


func _ready() -> void:
	hud = Hud.new()
	hud.world = self
	add_child(hud)
	if Game.state.is_empty():
		Game.new_game("Мандрівник")
	var seed_v: int = int(Game.state.seed)
	_thread = Thread.new()
	_thread.start(_generate.bind(seed_v))


func _generate(seed_v: int) -> void:
	var g := WorldGen.new()
	g.progress = func(f: float, t: String): hud.set_loading.call_deferred(f, t)
	var data := g.generate(seed_v)
	_on_generated.call_deferred(data)


func _on_generated(data: WorldData) -> void:
	_thread.wait_to_finish()
	wd = data
	Great.apply(wd)
	Island.apply(wd)
	Holdings.place_isle(wd)
	Game.world = wd
	Domain.migrate(wd)
	pol = Politics.new(wd)
	if Game.state.has("politics") and Game.state.politics is Dictionary:
		pol.restore(Game.state.politics)
	else:
		pol.init_state()
	if not Game.state.has("day_ticked"):
		Game.state.day_ticked = Game.day_of(Game.state.minutes)
	_seen_seq = int(pol.P.get("seq", 0))
	_tune_paths()
	_build_scene()
	_ready_done = true
	hud.hide_loading()
	_update_location(true)
	Audio.resync()
	_world_music(true)
	Twitch.command.connect(_on_viewer)
	Twitch.status_changed.connect(_on_twitch_status)
	if Game.state.get("intro_done", false) == false:
		Game.state.intro_done = true
		hud.banner("Ласкаво просимо до Дивосвіту", "%s, вантажівка-кун зробила свою справу. Люмі передає привіт і нагадує: M — мапа, Esc — меню." % Game.state.hero_name)
	if Game.state.get("rebirth_hello", false):
		Game.state.erase("rebirth_hello")
		hud.speech([{"who": "Люмі", "icon": "🌸", "gender": "f", "text": "%s (Нова гра+ %d)" % [Chatter.LUMI.rebirth.pick_random(), Fun.ng()]}])
	if Game.selftest:
		_selftest()


func _exit_tree() -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()


# ---------------------------------------------------------------- build

func _build_scene() -> void:
	var W := Defs.W
	var H := Defs.H
	# дані рельєфу в текстуру
	var data := PackedByteArray()
	data.resize(W * H * 4)
	var span := maxf(0.001, wd.peak_level - wd.sea_level + 0.15)
	for i in W * H:
		data[i * 4] = wd.terrain[i]
		data[i * 4 + 1] = int(clampf((wd.height[i] - wd.sea_level) / span, 0.0, 1.0) * 255.0)
		data[i * 4 + 2] = 255 if wd.river[i] else 0
		data[i * 4 + 3] = 255
	var data_tex := ImageTexture.create_from_image(Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, data))
	# держави (хто контролює землю — з урахуванням окупації)
	_realm_tex = ImageTexture.create_from_image(Image.create_from_data(W, H, false, Image.FORMAT_R8, _realm_bytes()))
	var rc_img := Image.create(maxi(1, wd.realms.size()), 1, false, Image.FORMAT_RGBA8)
	for r in wd.realms:
		rc_img.set_pixel(r.id, 0, r.color)
	var rc_tex := ImageTexture.create_from_image(rc_img)

	terrain = Sprite2D.new()
	terrain.texture = data_tex
	terrain.centered = false
	terrain.scale = Vector2(CELL, CELL)
	_terrain_mat = ShaderMaterial.new()
	_terrain_mat.shader = load("res://shaders/terrain.gdshader")
	_terrain_mat.set_shader_parameter("data_tex", data_tex)
	_terrain_mat.set_shader_parameter("realm_tex", _realm_tex)
	_terrain_mat.set_shader_parameter("realm_col", rc_tex)
	_terrain_mat.set_shader_parameter("realm_count", float(maxi(1, wd.realms.size())))
	_terrain_mat.set_shader_parameter("size", Vector2(W, H))
	terrain.material = _terrain_mat
	add_child(terrain)

	roads = RoadsLayer.new()
	add_child(roads)
	roads.setup(wd, CELL)

	# туман
	fog = Game.decode_fog()
	if fog.size() != W * H:
		fog = PackedByteArray()
		fog.resize(W * H)
	_fog_img = Image.create_from_data(W, H, false, Image.FORMAT_L8, fog)
	_fog_tex = ImageTexture.create_from_image(_fog_img)

	markers = MarkersLayer.new()
	add_child(markers)
	markers.setup(wd, fog, CELL)

	var wl := WeatherLayer.new()
	wl.world = self
	add_child(wl)
	Weather.roll(Game.day_of(Game.state.minutes))

	var lab_cl := CanvasLayer.new()
	lab_cl.layer = 1
	add_child(lab_cl)
	_lab_cl = lab_cl
	var lab := MarkersLayer.LabelLayer.new()
	lab.markers = markers
	lab_cl.add_child(lab)
	markers.label_layer = lab

	armies_layer = ArmiesLayer.new()
	armies_layer.world = self
	add_child(armies_layer)
	lab.extra = armies_layer

	path_layer = PathLayer.new()
	path_layer.world = self
	add_child(path_layer)

	fog_sprite = Sprite2D.new()
	fog_sprite.texture = _fog_tex
	fog_sprite.centered = false
	fog_sprite.scale = Vector2(CELL, CELL)
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/fog.gdshader")
	fm.set_shader_parameter("fog_tex", _fog_tex)
	fm.set_shader_parameter("size", Vector2(W, H))
	fog_sprite.material = fm
	add_child(fog_sprite)

	hero = Hero.new()
	hero.cell = CELL
	add_child(hero)
	var hc = Game.state.get("hero_cell", null)
	var start: Vector2
	sailing = bool(Game.state.get("sailing", false)) and Travel.has_ship()
	if hc is Array and hc.size() == 2:
		start = Vector2(float(hc[0]), float(hc[1]))
		if sailing and Defs.is_land(wd.terrain_at(Vector2i(start))):
			sailing = false
	else:
		var sb: Dictionary = wd.baronies[wd.start_barony]
		start = Vector2(sb.x + 0.5, sb.y + 2.6)
		if not wd.walkable(Vector2i(start)):
			start = Vector2(sb.x + 0.5, sb.y + 0.5)
	if not sailing and not wd.walkable(Vector2i(start)):
		var sb2: Dictionary = wd.baronies[wd.start_barony]
		start = Vector2(sb2.x + 0.5, sb2.y + 0.5)
	hero.position = start * CELL
	hero.boat = sailing
	# fog sits above the hero? no — hero always visible above fog
	move_child(hero, get_child_count() - 1)

	cam = Camera2D.new()
	cam.position = hero.position
	cam.zoom = Vector2.ONE * _zoom_target
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(W * CELL)
	cam.limit_bottom = int(H * CELL)
	add_child(cam)
	cam.make_current()

	daynight = CanvasModulate.new()
	add_child(daynight)

	# v0.28: освітлення мапи й тіні хмар
	var lcl := CanvasLayer.new()
	lcl.layer = 0
	lcl.follow_viewport_enabled = true
	add_child(lcl)
	lights = LightsLayer.new()
	lights.world = self
	lcl.add_child(lights)
	var clouds := LightsLayer.CloudShadows.new()
	clouds.lights = lights
	add_child(clouds)
	move_child(clouds, fog_sprite.get_index())
	lights.clouds_node = clouds

	_build_minimap()
	_reveal(true)


func _build_minimap() -> void:
	const COL := ["#1d4e89", "#2f7fc1", "#e8d9a0", "#8fcf5a", "#3f8f3a", "#a7b85e", "#8d8174", "#f1f4f8", "#e9c46a", "#c9d6d3", "#5c7a3e", "#5a2a26", "#2e7d32"]
	var cols: Array = COL.map(func(c): return Color(c))
	var img := Image.create(Defs.W, Defs.H, false, Image.FORMAT_RGBA8)
	for i in Defs.W * Defs.H:
		var x := i % Defs.W
		var y := i / Defs.W
		var c: Color = cols[wd.terrain[i]]
		if wd.river[i]:
			c = Color("#4aa3df")
		if wd.road[i]:
			c = c.lerp(Color("#7a4b2a"), 0.7)
		c.a = 1.0 if Defs.is_land(wd.terrain[i]) else 0.5
		img.set_pixel(x, y, c)
	_realm_img_tex = ImageTexture.create_from_image(_realm_image())
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/minimap.gdshader")
	mat.set_shader_parameter("fog_tex", _fog_tex)
	mat.set_shader_parameter("realm_img", _realm_img_tex)
	hud.minimap.texture = ImageTexture.create_from_image(img)
	hud.minimap.material = mat
	hud.map_mat = mat


func _ctrl_of_cell(i: int) -> int:
	var b := wd.cell_barony[i]
	if b < 0 or not Defs.is_land(wd.terrain[i]):
		return -1
	var B: Dictionary = wd.baronies[b]
	return int(B.occ) if int(B.occ) >= 0 else int(B.owner)


func _realm_bytes() -> PackedByteArray:
	var realm := PackedByteArray()
	realm.resize(Defs.W * Defs.H)
	for i in Defs.W * Defs.H:
		realm[i] = _ctrl_of_cell(i) + 1
	return realm


func _realm_image() -> Image:
	var img := Image.create(Defs.W, Defs.H, false, Image.FORMAT_RGBA8)
	var cols: Array = wd.realms.map(func(r): return r.color)
	for i in Defs.W * Defs.H:
		var c := _ctrl_of_cell(i)
		if c >= 0:
			img.set_pixel(i % Defs.W, i / Defs.W, cols[c])
	return img


## Кордони змінилися (війна, повстання) — оновити мапу й міні-мапу.
func _refresh_realms() -> void:
	_realm_tex.update(Image.create_from_data(Defs.W, Defs.H, false, Image.FORMAT_R8, _realm_bytes()))
	_realm_img_tex.update(_realm_image())
	pol.owner_dirty = false
	_last_barony = -2


# ---------------------------------------------------------------- helpers for HUD

func hero_cell() -> Vector2:
	return hero.position / CELL if hero else Vector2.ZERO


func view_cells() -> Rect2:
	if cam == null:
		return Rect2()
	var vs := get_viewport_rect().size / cam.zoom
	return Rect2((cam.get_screen_center_position() - vs / 2.0) / CELL, vs / CELL)


func path_target():
	if _path.is_empty():
		return null
	return Vector2(_path[_path.size() - 1]) + Vector2(0.5, 0.5)


func describe_cell(c: Vector2i) -> String:
	if not wd.in_bounds(c):
		return ""
	var i := c.y * Defs.W + c.x
	if fog[i] == 0:
		return "Нерозвідані землі · ЛКМ — прокласти шлях"
	var s: String = Defs.TERRAIN_NAME[wd.terrain[i]]
	var b := wd.barony_at(c)
	if not b.is_empty() and Defs.is_land(wd.terrain[i]):
		s = "%s · %s · %s" % [b.name, wd.realms[b.owner].full_name, s]
	var lm := wd.landmark_at(c)
	if not lm.is_empty():
		s += " · " + lm.name
	return s


func go_to_cell(c: Vector2i) -> bool:
	if not wd.walkable(c):
		return false
	var from := Vector2i(hero_cell())
	if not wd.walkable(from):
		return false
	var p := wd.astar.get_id_path(from, c)
	if p.is_empty():
		return false
	_path = p
	if _path.size() > 1:
		_path.remove_at(0)
	return true


## Шляхи для кліку мишкою: дороги — найдешевші, тож герой сам виходить на найближчу дорогу,
## іде нею й лише наприкінці сходить до цілі. Мінімальна вага 1 — евристика A* лишається чесною.
func _tune_paths() -> void:
	var A := wd.astar
	for y in Defs.H:
		for x in Defs.W:
			var i := y * Defs.W + x
			if not Defs.is_land(wd.terrain[i]):
				continue
			var c := Vector2i(x, y)
			if wd.road[i] == 2:
				A.set_point_weight_scale(c, 1.0)
			elif wd.road[i] == 1:
				A.set_point_weight_scale(c, 1.3)
			else:
				A.set_point_weight_scale(c, WorldGen.cell_cost(wd.terrain, wd.river, i) * 7.0)


func toggle_realms() -> void:
	_realm_target = 0.0 if _realm_target > 0.5 else 1.0
	hud.toast("Політична мапа: " + ("увімкнено" if _realm_target > 0.5 else "вимкнено"), Game.C_ACCENT2)


func rest_until_morning() -> void:
	var m: float = Game.state.minutes
	var day := Game.day_of(m)
	var target := day * 1440.0 + 8 * 60.0
	if target <= m:
		target += 1440.0
	Game.state.minutes = target
	var p := Player.ensure(Game.state)
	p.hp = Player.max_hp(p)
	p.mp = Player.max_mp(p)
	hud.toast("Ти добре виспався (❤ і ✦ відновлено). Люмі снилася тричі.", Game.C_GOLD)


## Відкрити клітинки туману до рівня v (150 — «з мапи», 255 — бачив сам).
func reveal_cells(cells: Array, v: int) -> void:
	for i in cells:
		if fog[i] < v:
			fog[i] = v
			_fog_img.set_pixel(int(i) % Defs.W, int(i) / Defs.W, Color8(v, v, v))
	_fog_tex.update(_fog_img)
	markers.fog = fog
	markers.queue_redraw()


## Карета: швидко доїхати до іншого міста на тому ж материку.
func coach_to(from: Dictionary, to: Dictionary) -> String:
	var r: Dictionary = {}
	for rr in Nav.coach_routes(self, from):
		if int(rr.b.id) == int(to.id):
			r = rr
	if r.is_empty():
		return "Карета туди не їде."
	var p := Player.ensure(Game.state)
	if int(p.gold) < int(r.cost):
		return "Візник хоче %d 💰. «Коні не їдять обіцянки.»" % int(r.cost)
	p.gold = int(p.gold) - int(r.cost)
	_path.clear()
	if town != null:
		town.leave()
	hud.close_overlay()
	hero.position = Vector2(to.x + 0.5, to.y + 0.5) * CELL
	cam.position = hero.position
	cam.reset_smoothing()
	Game.state.minutes = float(Game.state.minutes) + float(r.days) * 1440.0
	_last_cell = Vector2i(-1, -1)
	_reveal(true)
	_update_location(true)
	_tick_days()
	Audio.sfx("horse")
	hud.banner("🐎 %s" % to.name, "Карета довезла за %.1f дн. і %d 💰. Візник співав усю дорогу. Фальшиво." % [float(r.days), int(r.cost)])
	enter_town.call_deferred(to)
	return ""


func open_world_map_for_test() -> void:
	hud.open_world_map()


func reveal_all() -> void:
	fog.fill(255)
	_fog_img = Image.create_from_data(Defs.W, Defs.H, false, Image.FORMAT_L8, fog)
	_fog_tex.update(_fog_img)
	markers.fog = fog


func save() -> void:
	if wd == null:
		return
	Game.state.politics = pol.serialize()
	if Game.save_game(fog, hero_cell()):
		hud.toast("Гру збережено ✨", Game.C_GOLD)


# ---------------------------------------------------------------- loop

var _ev_t := 0.0


func _process(delta: float) -> void:
	if not _ready_done:
		return
	_move_hero(delta)
	_ev_t += delta
	if _ev_t > 1.5:
		_ev_t = 0.0
		_event_check()
	# v0.31: час іде сам і рівно — незалежно від того, йде герой, стоїть чи сидить у місті
	if not Game.selftest:
		Game.state.minutes = float(Game.state.minutes) + delta * float(Game.settings.get("time_flow", 8.0))
	cam.position = hero.position
	var z := cam.zoom.x
	z = lerpf(z, _zoom_target, minf(1.0, delta * 10.0))
	cam.zoom = Vector2(z, z)
	_realm_mix = lerpf(_realm_mix, _realm_target, minf(1.0, delta * 6.0))
	_terrain_mat.set_shader_parameter("realm_mix", _realm_mix)
	if hud.map_mat:
		hud.map_mat.set_shader_parameter("realm_mix", _realm_mix)
	markers.zoom = z
	markers.view_rect = Rect2(cam.get_screen_center_position() - get_viewport_rect().size / z / 2.0, get_viewport_rect().size / z)
	markers.queue_redraw()
	path_layer.queue_redraw()
	_update_daynight()
	_tick_days()
	armies_layer.queue_redraw()
	lights.queue_redraw()
	lights.clouds_node.queue_redraw()
	_roam_tick(delta)
	hud.set_clock(Game.time_text(Game.state.minutes))
	hud.set_player(Player.short(Player.ensure(Game.state)) + ((" · " + str(Travel.mount().icon)) if Travel.riding() else ""))
	_update_near()
	_chat_tick(delta)
	_track_t -= delta
	if _track_t <= 0.0:
		_track_t = 0.5
		hud.set_tracker(Nav.tracker_text(wd, hero_cell()))
	_mood_t += delta
	if _mood_t > 1.0:
		_mood_t = 0.0
		_world_music(false)
	_autosave_t += delta
	if _autosave_t > 180.0 and Game.settings.auto_save:
		_autosave_t = 0.0
		save()


## Мандрівні зграї й мисливці Темряви: рух, доспавн, бій при зіткненні.
func _roam_tick(delta: float) -> void:
	if hud.is_modal() or town != null or dungeon != null:
		return
	Saga.pol_ref = pol
	Saga.hero_ref = hero_cell()
	_roam_t -= delta
	if _roam_t <= 0.0:
		_roam_t = 3.0
		Roamers.refill(wd, hero_cell())
	var hit := Roamers.step(wd, hero_cell(), delta)
	if not hit.is_empty() and not sailing and not Game.selftest and not Game.settings.get("cheat_peace", false):
		_path.clear()
		hero.moving = false
		var hunter: bool = hit.get("hunter", false)
		hud.banner("%s %s!" % [Roamers.icon(hit), hit.name], "Малдраґор: «Тікай, тікай, маленький герою!»" if hunter else ("📋 Ціль квесту знайдено! Покажи їм, що таке гільдія." if hit.has("quest") else "Зграя помітила тебе й кидається в атаку!"))
		start_ambush(Roamers.fight(hit), {"roam": int(hit.id)})
		return
	# сюжет: Люмі дзвонить з новим розділом; Малдраґор мститься за Осколки
	_saga_t -= delta
	if _saga_t <= 0.0 and not Game.selftest:
		_saga_t = 1.0
		saga_tick()


## Сюжетні події поза боєм. Повертає, чи щось відкрилось.
func saga_tick() -> bool:
	var p := Player.ensure(Game.state)
	if Saga.ready(p):
		hud.open_saga_done(Saga.complete(p))
		return true
	var C := Saga.pending(p)
	if not C.is_empty():
		_path.clear()
		hero.moving = false
		hud.open_saga_call(C)
		return true
	var la := Saga.take_lord_attack()
	if la == "shadow":
		hud.banner("👿 Тінь Малдраґора!", "Повітря холоне. З твоєї власної тіні вилазить щось рогате й дуже незадоволене.")
		start_ambush(Saga.shadow_fight(p), {"saga_shadow": true, "xp": [80, 140], "gold": [150, 300]})
		return true
	elif la == "legion":
		var a := Saga.spawn_legion(pol, wd, hero_cell(), "Легіон Помсти")
		if not a.is_empty():
			hud.banner("😈 Легіон Помсти висадився!", "Малдраґор: «Два Осколки?! Досить! Спаліть усе довкола цього героя!» — легіон біля %s." % wd.baronies[int(a.node)].name)
			armies_layer.queue_redraw()
		return true
	return false


## Люмі оголосила розділ: позначити Осколки, викликати Легіон.
func saga_accept() -> void:
	Saga.accept(wd)
	var C := Saga.chapter()
	if C.get("id", "") == "seal":
		var cells: Array = []
		for sid in Saga.st().shards:
			var D: Dictionary = wd.dungeons[int(sid)]
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					cells.append(clampi(int(D.y) + dy, 0, Defs.H - 1) * Defs.W + clampi(int(D.x) + dx, 0, Defs.W - 1))
		reveal_cells(cells, 255)
	elif C.get("id", "") == "legion" and int(Saga.st().legion) < 0:
		Saga.spawn_legion(pol, wd, hero_cell(), "Чорний Легіон Малдраґора")
	elif C.get("id", "") == "citadel":
		for d in wd.dungeons:
			if d.get("final", false):
				var cc: Array = []
				for dy in range(-3, 4):
					for dx in range(-3, 4):
						cc.append(clampi(int(d.y) + dy, 0, Defs.H - 1) * Defs.W + clampi(int(d.x) + dx, 0, Defs.W - 1))
				reveal_cells(cc, 255)
	armies_layer.queue_redraw()


## Балачки: супутники говорять у дорозі, Люмі коментує події. Не в автотесті й не під час вікон.
func _chat_tick(delta: float) -> void:
	if hud.is_modal() or town != null or dungeon != null or Game.selftest or not Chatter.enabled():
		return
	var p := Player.ensure(Game.state)
	var s := Chatter.st()
	var ev := ""
	var lvl := int(p.lvl)
	if _ch_lvl >= 0 and lvl > _ch_lvl:
		ev = "levelup"
	_ch_lvl = lvl
	var low := float(p.hp) < Player.max_hp(p) * 0.25
	if low and not _ch_low:
		ev = "lowhp"
	_ch_low = low
	var rich := int(p.gold) >= 3000
	if rich and not _ch_rich and ev == "":
		ev = "rich"
	_ch_rich = rich
	var hr := Game.hour_of(float(Game.state.minutes))
	var night := hr >= 22.0 or hr < 4.0
	if night and not _ch_night and ev == "":
		ev = "night"
	_ch_night = night
	var storm := Weather.kind() == "storm"
	if storm and not _ch_storm and ev == "":
		ev = "storm"
	_ch_storm = storm
	if _ch_realm and ev == "":
		ev = "realm"
	if ev == "" and not Fun.festival().is_empty():
		ev = "festival"
	_ch_realm = false
	if ev != "":
		var t := Chatter.lumi(ev)
		if t != "":
			hud.speech([{"who": "Люмі", "icon": "🌸", "gender": "f", "text": t}])
			return
	if not hero.moving:
		return
	s.cd = float(s.cd) - delta
	s.lumi_cd = float(s.get("lumi_cd", 120.0)) - delta
	if float(s.cd) <= 0.0:
		s.cd = randf_range(70.0, 140.0)
		var lines := Chatter.next_lines(p, {"night": night, "weather": Weather.kind(), "mood": Audio.track})
		if not lines.is_empty():
			hud.speech(lines)
			return
	if float(s.lumi_cd) <= 0.0:
		s.lumi_cd = randf_range(160.0, 300.0)
		hud.speech([{"who": "Люмі", "icon": "🌸", "gender": "f", "text": Chatter.LUMI.walk.pick_random()}])


## Минув день (або кілька) — світ живе далі.
## Для міст і підземель: світ живе й тоді, коли мапа схована.
func tick_world_bg() -> void:
	if _ready_done and wd != null:
		_tick_days()


func _tick_days() -> void:
	var today := Game.day_of(Game.state.minutes)
	var n := 0
	while int(Game.state.day_ticked) < today and n < 40:
		Game.state.day_ticked = int(Game.state.day_ticked) + 1
		pol.tick(int(Game.state.day_ticked))
		for msg in Estate.land_daily(pol):
			hud.toast(msg, Color("#ffb37a"), 5.0)
		for msg in Family.daily(int(Game.state.day_ticked)):
			hud.toast(msg, Color("#ffc6e6"), 7.0)
		for msg in Clan.daily(int(Game.state.day_ticked)):
			hud.toast("🏯 " + msg, Color("#ffd27a"), 6.0)
		var amsg := Army.daily(Player.ensure(Game.state))
		if amsg != "":
			hud.toast(amsg, Color("#ffb3b3"), 6.0)
		for cm in Caravans.daily(wd, int(Game.state.day_ticked)):
			hud.toast(cm, Game.C_GOLD, 6.0)
			Paths.gain("trade", 30)
		for pm in Paths.daily(pol):
			hud.toast(pm, Color("#e8d0ff"), 6.0)
		for em in Economy.daily(pol):
			hud.toast(em, Color("#ffe6a8"), 5.0)
		for hm in Holdings.daily(pol):
			hud.toast(hm, Color("#c9f0ff"), 6.0)
		for cm2 in Court.daily(pol):
			hud.toast(cm2, Color("#ffd6ec"), 6.0)
		if Holdings.st().has("reveal"):
			reveal_cells(Holdings.st().reveal, 255)
			Holdings.st().erase("reveal")
		_event_check()
		if Saga.hunters_due(int(Game.state.day_ticked)) and not Game.selftest:
			var hr := Roamers.send_hunters(wd, hero_cell(), int(Player.ensure(Game.state).lvl))
			if not hr.is_empty():
				hud.toast("😈 Малдраґор: «Мої мисливці вже йдуть по твій слід, герою!» — червона зграя на мапі.", Color("#ff9d9d"), 7.0)
		var wmsg := Weather.roll(int(Game.state.day_ticked))
		if wmsg != "" and int(Game.state.day_ticked) == today:
			hud.toast(wmsg, Color("#cfe6ff"), 6.0)
		n += 1
	if n > 0:
		if pol.owner_dirty:
			_refresh_realms()
		_announce_news()


## Нові записи хроніки: важливі — тостом, решта — у стрічку новин.
func _announce_news() -> void:
	var seq := int(pol.P.get("seq", 0))
	if seq == _seen_seq:
		return
	var fresh: Array = pol.P.chronicle.filter(func(e): return int(e.get("n", 0)) > _seen_seq)
	_seen_seq = seq
	var here := wd.barony_at(Vector2i(hero_cell()))
	var my_realm := int(here.owner) if not here.is_empty() else -1
	var shown := 0
	for i in range(fresh.size() - 1, -1, -1):
		var e: Dictionary = fresh[i]
		var important: bool = e.type in ["war", "peace", "dynasty"] or (my_realm >= 0 and e.realms.has(my_realm) and e.type in ["siege", "battle", "disaster"])
		var t: String = e.text
		if t.contains("ВЕЛИКИЙ НАСТУП") or t.contains("Кривавий місяць!") or t.contains("ПРОРИВ ПІДЗЕМЕЛЛЯ") and e.realms.has(my_realm):
			hud.banner("☠️ Загроза Темряви!", t.substr(0, 140))
			Audio.sfx("thunder")
		if important and shown < 2:
			hud.toast(e.text, _news_color(e.type), 7.0)
			shown += 1
	hud.update_news(pol.P.chronicle.slice(0, 3))


static func _news_color(t: String) -> Color:
	match t:
		"war", "battle", "siege":
			return Color("#ff9a9a")
		"peace", "diplomacy":
			return Color("#a8f0c0")
		"dynasty":
			return Color("#ffd36e")
		"disaster":
			return Color("#ffb37a")
		"hero":
			return Color("#9fd8ff")
	return Color.WHITE


# ---------------------------------------------------------------- підземелля

func dungeon_info(d: Dictionary) -> Dictionary:
	return {"name": d.name, "kind": "dungeon", "dtype": d.type, "level": int(d.level), "floors": int(d.floors), "id": int(d.id), "seed": wd.world_seed * 131 + int(d.id)}


## Глибини під підземеллям: 100 рівнів, старт з рівня start (1 або контрольна точка + 1).
func depths_info(d: Dictionary, start: int) -> Dictionary:
	return {"name": "Глибини: %s" % d.name, "kind": "depths", "dtype": d.type, "level": int(d.level), "floors": 100, "id": int(d.id),
		"seed": wd.world_seed * 173 + int(d.id) * 31, "start": clampi(start, 1, 100)}


func mine_info(b: Dictionary) -> Dictionary:
	return {"name": "Шахти %s" % b.name, "kind": "mine", "dtype": "minecave", "level": maxi(1, int(b.danger)), "floors": 3, "id": 100000 + int(b.id), "seed": wd.world_seed * 137 + int(b.id) + int(Game.state.day_ticked)}


func enter_town(b: Dictionary) -> void:
	hud.close_overlay()
	town = Town.new()
	town.setup(self, b)
	town.finished.connect(_on_town_done)
	visible = false
	_lab_cl.visible = false
	set_process(false)
	hud.set_town_mode(true)
	get_tree().root.add_child(town)
	for sm in Saga.note("town", {"id": int(b.id)}):
		hud.toast(sm, Game.C_GOLD, 6.0)
	var done := Guild.event("visit", int(b.id))
	for q in done:
		hud.toast("📋 Завдання виконано: %s — %s." % [q.name, "повернись до двору: %s" % q.lord_name if q.has("lord") else "здай у гільдії"], Game.C_GOLD, 5.0)
	hud.banner(b.name, "%s · %s" % [Defs.SETTLEMENT[b.type].name, wd.realms[b.owner].full_name])
	if not Game.selftest:
		var lid := Bonds.roll_meet("arrive", str(b.type))
		if lid != "":
			get_tree().create_timer(1.2).timeout.connect(func(): if town != null and not hud.is_modal(): hud.open_legend_meet(lid))
			return
		var tev := Events.on_town()
		if not tev.is_empty():
			get_tree().create_timer(1.5).timeout.connect(func(): if town != null and not hud.is_modal(): hud.open_event(tev))


## v0.29: власні локації — подвір'я дому й свої землі. Виходиш — повертаєшся в поселення.
func enter_place(b: Dictionary, m: String) -> void:
	if town != null:
		town.done = true
		town.queue_free()
		town = null
	hud.close_overlay()
	town = Town.new()
	town.setup(self, b, m)
	town.finished.connect(_on_town_done)
	visible = false
	_lab_cl.visible = false
	set_process(false)
	hud.set_town_mode(true)
	get_tree().root.add_child(town)
	if m == "interior":
		hud.banner("🏠 Удома", "Ліжко — спати, піч — готувати, скриня — речі, стіл — керувати домом. Камін гріє.")
	elif m == "home":
		hud.banner("🏠 " + Estate.HOUSE_LEVELS[int(Estate.house().lvl)].name, "Вдома! Дім — спати й керувати, прибудови — ремесла, город — грядки.")
	elif m == "land":
		var L := Estate.land()
		hud.banner("🏰 %s «%s»" % [Estate.LAND_TIERS[int(L.tier)].name, L.name], "Жителів: %d. Садиба — твій дім і керування, Контора — будівництво." % int(L.pop))
	elif m == "manor":
		hud.banner("🏛️ Садиба «%s»" % Estate.land().get("name", ""), "Ліжко, скриня, кухня — і стіл управителя: усі твої володіння звідси.")


## v0.32: увійти у власне поселення на мапі.
func enter_own(t: Dictionary) -> void:
	Domain.set_cur(int(t.id))
	enter_place(Domain.pseudo(wd, t), "land")


func _on_town_done() -> void:
	var back: Dictionary = {}
	var back_mode := ""
	if town != null and town.mode != "town":
		back = town.b
		back_mode = "home" if town.mode == "interior" else ("land" if town.mode == "manor" else "")
		if (town.mode == "land" and back.has("own")) or (town.mode == "home" and back.has("own_home")):
			back = {}
	town.queue_free()
	town = null
	if not back.is_empty():
		if back_mode != "":
			enter_place.call_deferred(back, back_mode)
		else:
			enter_town.call_deferred(back)
		return
	visible = true
	_lab_cl.visible = true
	set_process(true)
	hud.set_town_mode(false)
	cam.make_current()
	Audio.sfx("door")
	_world_music(true)


func enter_dungeon(dinfo: Dictionary) -> void:
	if town != null:
		town.done = true
		town.queue_free()
		town = null
		hud.set_town_mode(false)
	hud.close_overlay()
	save()
	dungeon = Dungeon.new()
	dungeon.setup(dinfo)
	dungeon.bot = Game.selftest
	dungeon.hud = hud
	dungeon.finished.connect(_on_dungeon_done.bind(dinfo))
	visible = false
	hud.visible = false
	_lab_cl.visible = false
	set_process(false)
	get_tree().root.add_child(dungeon)


var combo_total := 0
var perfect_total := 0


func _on_dungeon_done(st: Dictionary, dinfo: Dictionary) -> void:
	last_dungeon = st
	combo_total += int(st.get("combo", 0))
	perfect_total += int(st.get("perfect", 0))
	dungeon.queue_free()
	dungeon = null
	visible = true
	hud.visible = true
	_lab_cl.visible = true
	set_process(true)
	cam.make_current()
	_world_music(true)
	var p := Player.ensure(Game.state)
	p.blessed = false
	p.elixir = false
	p.meal = ""
	p.rested = false
	# v0.31: час у підземеллі вже пройшов «наживо» (time_flow), окремо не додаємо
	if dinfo.has("colos"):
		_on_colos_done(st)
		save()
		return
	if dinfo.has("lordduel"):
		if st.cleared and not st.died:
			Lords.duel_won(str(dinfo.lordduel))
			Bonds.on_win(2.0)
			Audio.sfx("levelup")
			hud.banner("Поєдинок виграно!", "Чемпіон чемно вклоняється (і шукає свій зуб). Повертайся до двору по нагороду.")
		else:
			p.hp = maxf(float(p.hp), Player.max_hp(p) * 0.5)
			hud.banner("Поєдинок програно", "Чемпіон великодушно подає руку. Можна спробувати ще раз — дуель нікуди не втече.")
		if not _duel_town.is_empty():
			var bt := _duel_town
			_duel_town = {}
			enter_town.call_deferred(bt)
		save()
		return
	if dinfo.has("clanwar"):
		var R := Clan.rival(str(dinfo.clanwar))
		var won: bool = st.cleared and not st.died
		var lines := Clan.war_result(str(dinfo.clanwar), won)
		if won:
			Bonds.on_win(2.0)
			Audio.sfx("levelup")
			hud.banner("%s «%s» розбиті!" % [R.icon, R.name], " · ".join(PackedStringArray(lines)))
		else:
			p.hp = maxf(float(p.hp), Player.max_hp(p) * 0.5)
			hud.banner("Поразка від «%s»" % R.name, "Їхній чемпіон показав язика. Реванш — через %d дн. Ніхто не помер: це ж «дружній» поєдинок." % Clan.WAR_COOL)
		save()
		return
	if not st.died and Family.after_dungeon(p):
		hud.toast("💞 %s підлікувала тебе після походу (+25%% ❤)." % Family.st().spouse.name if Family.st().spouse.female else "💞 %s підлікував тебе після походу (+25%% ❤)." % Family.st().spouse.name, Color("#ffc6e6"), 4.0)
	if st.died:
		var lost := int(int(p.gold) * 0.25)
		p.gold = int(p.gold) - lost
		p.hp = Player.max_hp(p) * 0.5
		p.deaths = int(p.deaths) + 1
		hud.banner("Люмі тебе воскресила", "Ціна дива: %d 💰 і трохи гідності. «Наступного разу бери більше зілля!»" % lost)
	elif dinfo.kind == "depths":
		var dp: Dictionary = p.get("depths", {}).get(str(int(dinfo.id)), {"best": 0, "max": 0})
		hud.banner("Глибини: рівень %d" % int(st.get("depth", dinfo.start)), "Найглибше: %d · контрольна точка: %d. Наступного разу можна почати з рівня %d." % [int(dp.max), int(dp.best), int(dp.best) + 1])
	elif dinfo.has("ambush") and _chapter_id != "":
		var cid := _chapter_id
		_chapter_id = ""
		if st.cleared:
			var ch := Bonds.next_chapter(cid)
			var lines := Bonds.complete_chapter(cid)
			hud.open_chapter_done.call_deferred(cid, ch, lines)
		else:
			hud.toast("%s %s: «Нічого. Спробуємо ще раз, коли будемо готові.»" % [Bonds.L(cid).icon, Bonds.L(cid).name], Color("#ffd6ec"), 5.0)
	elif dinfo.has("ambush") and (_ambush_fx.has("roam") or _ambush_fx.has("saga_legion") or _ambush_fx.has("saga_shadow")):
		var fxx := _ambush_fx
		_ambush_fx = {}
		if fxx.has("roam"):
			if st.cleared:
				Roamers.remove(int(fxx.roam))
				Saga._bump_total("roam")
				hud.banner("Зграю розбито!", "Монстри розбіглися по кущах. Ті, що вціліли, розкажуть онукам.")
			else:
				Roamers.calm(int(fxx.roam))
		elif fxx.has("saga_legion"):
			if st.cleared:
				Saga.legion_beaten(pol, int(fxx.saga_legion))
				Audio.sfx("levelup")
				hud.banner("⚔️ Генерала Легіону переможено!", "Без командира демони розбігаються хто куди. Один навіть лишив тобі записку з вибаченнями.")
				armies_layer.queue_redraw()
			else:
				hud.banner("Генерал вистояв…", "Легіон ще тут. Прокачайся, візьми загін і спробуй знову.")
		else:
			if st.cleared:
				var ln := Events.apply({"xp": [80, 140], "gold": [150, 300]})
				hud.banner("👿 Тінь розвіяно!", "Малдраґор десь далеко чхнув від злості. " + " · ".join(PackedStringArray(ln)))
	elif dinfo.has("ambush"):
		if st.cleared:
			var lines := Events.apply(_ambush_fx)
			if str(dinfo.dtype) == "deck":
				if Travel.has_ship():
					Travel.st().ship.won = int(Travel.ship().get("won", 0)) + 1
				hud.banner("🏴‍☠️ Абордаж відбито!", " · ".join(PackedStringArray(lines)) + " · Пірати стрибають за борт. Акули задоволені.")
			else:
				hud.banner("Засідку відбито!", " · ".join(PackedStringArray(lines)) if not lines.is_empty() else "Вороги тікають, кульгаючи.")
		_ambush_fx = {}
	elif st.cleared:
		hud.banner("Підземелля зачищено!", "%s: ворогів %d, золота %d, досвіду %d." % [dinfo.name, st.kills, st.gold, st.xp])
		if dinfo.kind == "dungeon" and int(dinfo.id) >= 0:
			var D0: Dictionary = wd.dungeons[int(dinfo.id)]
			for sm in Saga.note("dungeon", {"id": int(dinfo.id)}):
				hud.toast(sm, Game.C_GOLD, 6.0)
			var sr := Saga.on_dungeon_cleared(int(dinfo.id), D0.get("final", false))
			if sr.has("shard") and not Game.selftest:
				Audio.sfx("levelup")
				hud.open_saga_shard.call_deferred(int(sr.shard), str(sr.lord))
			if sr.has("citadel"):
				Saga.weaken_darkness(pol)
		if dinfo.kind == "dungeon":
			var art := Artifacts.in_dungeon(wd, int(dinfo.id))
			if art != "" and Artifacts.give(p, art):
				var A := Artifacts.get_art(art)
				Audio.sfx("levelup")
				hud.banner("%s Знайдено артефакт!" % A.icon, "«%s» — %s Слот «Артефакт»: спорядження (I) → 🔮 Артефакти." % [A.name, A.desc])
			if str(dinfo.dtype) == "dragon" and not Pets.owned(p).has("dragon") and randf() < 0.25:
				Pets.give(p, "dragon")
				hud.toast("🥚 У гнізді боса лишилося яйце… З нього вилупився 🐲 Дракончик Іскорка! Тепер він твій.", Game.C_GOLD, 7.0)
	if not st.died and (st.cleared or st.kills > 0):
		Bonds.on_win(2.0 if st.cleared else 0.5)
		for t in Clan.on_win(2.0 if st.cleared else 0.5):
			hud.toast(t, Game.C_GOLD, 5.0)
		if not Game.selftest and not hud.is_modal():
			var lid := Bonds.roll_meet("res" if dinfo.kind == "mine" else "win")
			if lid != "":
				get_tree().create_timer(2.0).timeout.connect(func(): if town == null and dungeon == null and not hud.is_modal(): hud.open_legend_meet(lid))
	var ore_txt := ""
	for k in st.ore:
		ore_txt += " · %s ×%d" % [Player.ORES[k].name, st.ore[k]]
	hud.toast("Здобич: ворогів %d · 💰 %d · досвід %d%s" % [st.kills, st.gold, st.xp, ore_txt], Game.C_GOLD, 6.0)
	save()


func _on_colos_done(st: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	var run := colos_run
	if run.is_empty():
		return
	var f := Colosseum.foe(run)
	if st.died or not st.cleared:
		Colosseum.lose(run)
		colos_run = {}
		p.hp = Player.max_hp(p) * 0.5
		hud.banner("Вибув у раунді %d" % (int(run.round) + 1), "%s %s переміг. Натовп співчутливо свистить. Ніхто не помер — це ж шоу!" % [f.icon, f.name])
		_colos_back()
		return
	Bonds.on_win(2.0)
	if Colosseum.win_round(run):
		var lines := Colosseum.finish(run)
		var c := Colosseum.cup(run.cup)
		colos_run = {}
		Audio.sfx("levelup")
		hud.banner("%s %s твій!" % [c.icon, c.name], " · ".join(PackedStringArray(lines)))
		_colos_back()
		return
	hud.open_colos_round.call_deferred()


## Плавання з порту from до to: вийти з міста, «пропливти» (час, подія), зійти на берег і зайти в місто.
func sail_to(from: Dictionary, to: Dictionary) -> String:
	var res := Travel.sail(wd, from, to)
	if res.has("err"):
		return res.err
	_path.clear()
	if town != null:
		town.leave()
	hud.close_overlay()
	var start := Vector2(to.x + 0.5, to.y + 2.6)
	if not wd.walkable(Vector2i(start)):
		start = Vector2(to.x + 0.5, to.y + 0.5)
		for d in [Vector2(0, 1.6), Vector2(1.6, 0), Vector2(-1.6, 0), Vector2(0, -1.6), Vector2(1.6, 1.6), Vector2(-1.6, 1.6)]:
			if wd.walkable(Vector2i(start + d)):
				start += d
				break
	hero.position = start * CELL
	cam.position = hero.position
	cam.reset_smoothing()
	_last_cell = Vector2i(-1, -1)
	_reveal(true)
	_update_location(true)
	_tick_days()
	hud.set_clock(Game.time_text(Game.state.minutes))
	hud.set_player(Player.short(Player.ensure(Game.state)))
	Audio.sfx("sail")
	hud.toast(res.text, Color("#bfe6ff"), 6.0)
	if res.has("fight"):
		Audio.sfx("cannon")
		hud.banner("🏴‍☠️ Абордаж!", "%s іде на твій корабель! Захищай палубу." % res.fight.name)
		get_tree().create_timer(0.1 if Game.selftest else 1.6).timeout.connect(func(): start_ambush(res.fight, res.fx))
	hud.banner("⛵ %s" % to.name, "Пливли %.1f дн. за %d 💰 · %s" % [res.days, res.fare, wd.realms[to.owner].full_name])
	if not res.has("fight"):
		enter_town.call_deferred(to)
	return ""


var _duel_town: Dictionary = {}


## Лорди: поєдинок із чемпіоном для доручення «Честь роду», після бою — назад у місто.
func start_lord_duel(q: Dictionary, b: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	p.hp = maxf(float(p.hp), Player.max_hp(p) * 0.5)
	_duel_town = b
	Audio.sfx("roar", -4.0, 0.0)
	enter_dungeon(Lords.duel_info(q, wd.world_seed))


## Клан: виклик гільдії-суперниці на бій.
func start_clan_war(id: String) -> String:
	if not Clan.has():
		return "Немає клану."
	if Clan.war_left() > 0:
		return "Суперники ще зализують рани. Реванш — через %d дн." % Clan.war_left()
	var p := Player.ensure(Game.state)
	p.hp = maxf(float(p.hp), Player.max_hp(p) * 0.5)
	Audio.sfx("roar", -4.0, 0.0)
	enter_dungeon(Clan.war_info(id, wd.world_seed))
	return ""


## Клановий портал (з 5 рівня клану): раз на день — у місто, де зала клану.
func clan_portal() -> String:
	var err := Clan.portal_ready()
	if err != "":
		return err
	if dungeon != null:
		return "З підземелля портал не дістає."
	var b: Dictionary = wd.baronies[int(Clan.st().seat)]
	Clan.st().portal_day = Clan.today()
	_path.clear()
	if town != null:
		town.leave()
	hud.close_overlay()
	var start := Vector2(b.x + 0.5, b.y + 2.6)
	if not wd.walkable(Vector2i(start)):
		start = Vector2(b.x + 0.5, b.y + 0.5)
	hero.position = start * CELL
	cam.position = hero.position
	cam.reset_smoothing()
	_last_cell = Vector2i(-1, -1)
	_reveal(true)
	_update_location(true)
	Audio.sfx("quest")
	hud.toast("🌀 Клановий портал: %s. Пахне озоном і пиріжками." % b.name, Color("#c9a7ff"), 5.0)
	enter_town.call_deferred(b)
	return ""


var _ambush_fx: Dictionary = {}
var _chapter_id := ""
var colos_run: Dictionary = {}
var _colos_town: Dictionary = {}


# ---------------------------------------------------------------- Колізей

func start_cup(key: String, b: Dictionary) -> String:
	var err := Colosseum.can_enter(key)
	if err != "":
		return err
	colos_run = Colosseum.start(key)
	_colos_town = b
	colos_fight()
	return ""


func colos_fight() -> void:
	var p := Player.ensure(Game.state)
	p.hp = maxf(float(p.hp), Player.max_hp(p) * 0.3)
	Audio.sfx("roar", -4.0, 0.0)
	enter_dungeon(Colosseum.round_info(colos_run, wd.world_seed))


## Здатися між раундами — без призу.
func colos_give_up() -> void:
	Colosseum.lose(colos_run)
	colos_run = {}
	hud.close_overlay()
	hud.toast("🏳️ Ти вклонився публіці й пішов. Хтось кинув тобі вслід помідор. Співчутливо.", Color(1, 1, 1, 0.8), 5.0)
	_colos_back()


## Після турніру — назад у місто, де Колізей.
func _colos_back() -> void:
	if not _colos_town.is_empty():
		var b := _colos_town
		_colos_town = {}
		enter_town.call_deferred(b)


## Бій із боса розділу історії легенди (легенда точно в загоні).
func start_chapter_fight(id: String) -> void:
	if not Bonds.in_party(id):
		var pt := Bonds.party()
		if pt.size() < Bonds.party_cap():
			pt.append(id)
		else:
			pt[pt.size() - 1] = id
	_chapter_id = id
	_ambush_fx = {}
	enter_dungeon(Events.ambush_info(Bonds.chapter_fight(id), wd))


## Бій із події: арена-засідка; fx — нагорода, яка дістанеться після перемоги.
func start_ambush(fight: Dictionary, fx: Dictionary) -> void:
	_ambush_fx = fx
	var info := Events.ambush_info(fight, wd)
	# v0.29: бій просто неба — поле за місцевістю, де героя застали (море — палуба, як і раніше)
	if not info.ambush.get("deck", false) and not fight.get("indoor", false):
		info.ambush.field = field_biome(Vector2i(hero_cell()))
		info.name = "%s · %s" % [info.name, FIELD_NAMES.get(info.ambush.field, "")]
	enter_dungeon(info)


const FIELD_NAMES := {"plains": "рівнина", "steppe": "степ", "forest": "ліс", "hills": "пагорби", "mountain": "гори", "desert": "пустеля", "snow": "сніги",
	"swamp": "болото", "ash": "попелища", "jungle": "джунглі", "beach": "узбережжя", "town": "вулиці міста"}


## Біом поля бою під клітинкою: місцевість мапи; поруч із поселенням — вулиці міста; рівнина далеко від доріг на півдні — степ.
func field_biome(c: Vector2i) -> String:
	for b in wd.baronies:
		if absf(b.x - c.x) <= 1.5 and absf(b.y - c.y) <= 1.5 and not Defs.SETTLEMENT[b.type].services.is_empty():
			return "town"
	var t := wd.terrain_at(c)
	var bi: String = DungeonGen.FIELD_OF_TERRAIN[clampi(t, 0, DungeonGen.FIELD_OF_TERRAIN.size() - 1)]
	if bi == "plains" and (wd.cont[c.y * Defs.W + c.x] % 3 == 1 or c.y > Defs.H * 0.7):
		bi = "steppe"
	return bi


# ---------------------------------------------------------------- Twitch

func _on_twitch_status(text: String) -> void:
	if hud:
		hud.toast("📡 Twitch: " + text, Color("#c9a7ff"))


func _on_viewer(user: String, kind: String, _args: Array) -> void:
	if not _ready_done:
		return
	var p := Player.ensure(Game.state)
	var col := Color("#c9a7ff")
	match kind:
		"help":
			hud.toast("📡 Команди чату: !лікуй · !подарунок · !герой · !жарт · !люмі <питання> · !загін%s · у подіях голос !1 !2 !3" % (" · !орда" if Game.settings.get("twitch_chaos", true) else ""), col, 8.0)
		"heal":
			var h := Player.max_hp(p) * 0.2
			p.hp = minf(Player.max_hp(p), float(p.hp) + h)
			hud.toast("💚 %s кинув(ла) героєві цілющу травичку: +%d ❤" % [user, int(h)], Color("#9dffb0"))
			Audio.sfx("potion")
		"gift":
			if str(p.get("bless", "")) == "streamer" and not _args.has("again"):
				_on_viewer(user, kind, ["again"])
			var r := randi() % 3
			if r == 0:
				p.potions = int(p.potions) + 1
				hud.toast("🎁 %s подарував(ла) зілля! +1 🧪" % user, Game.C_GOLD)
			elif r == 1:
				p.ethers = int(p.ethers) + 1
				hud.toast("🎁 %s подарував(ла) ефір! +1 ✦" % user, Game.C_GOLD)
			else:
				var g := randi_range(15, 30) + int(p.lvl) * 3
				p.gold = int(p.gold) + g
				hud.toast("🎁 %s закинув(ла) на чай: +%d 💰" % [user, g], Game.C_GOLD)
		"hero":
			for h in pol.P.heroes:
				if h.alive and str(h.name).to_lower() == user.to_lower():
					hud.toast("📡 %s уже мандрує Дивосвітом (рів. %d)!" % [user, int(h.lvl)], col)
					return
			var nh := Heroes.make_hero(pol, Rng.new(hash(user) & 0x7fffffff), {"name": user, "lvl": randi_range(1, 5), "bio": "Глядач, що переродився з чату Twitch."})
			pol.P.heroes.append(nh)
			pol.log_event(int(pol.P.day), "📡 %s переродився в Дивосвіті як герой! З'явився біля %s." % [user, wd.baronies[int(nh.node)].name], "info")
			hud.toast("📡 %s переродився в Дивосвіті як %s!" % [user, Defs.HERO_CLASSES.get(nh.cls, "герой")], Color("#ffe27a"), 5.0)
			Audio.sfx("magic")
		"joke":
			hud.toast("😄 %s: %s" % [user, Twitch.JOKES[randi() % Twitch.JOKES.size()]], Color("#ffd6ec"), 7.0)
		"lumi":
			var q := " ".join(PackedStringArray(_args)).strip_edges()
			var ans := Fun.lumi_answer(q)
			hud.speech([{"who": "Люмі", "icon": "🌸", "gender": "f", "text": ("@%s питає: «%s» — %s" % [user, q, ans]) if q != "" else ("@%s, кличеш мене? %s" % [user, ans])}])
		"party":
			hud.toast(Fun.viewer_join(user), Color("#ffe27a"), 6.0)
			Audio.sfx("quest")
			var vl := Fun.viewer()
			if not vl.is_empty() and str(vl.name) == user:
				hud.speech([{"who": user, "icon": Fun.VIEWER_ROLES[vl.role].icon, "gender": "m", "text": Fun.VIEWER_LINES.pick_random()}])
		"horde":
			pol.P.next_horde = int(pol.P.day)
			hud.toast("😈 %s накликав(ла) орду! Вона вирине найближчими днями. Люмі ховається під стіл." % user, Color("#ff9a9a"), 6.0)
			Audio.sfx("roar")


func wait_day() -> void:
	Game.state.minutes = float(Game.state.minutes) + 1440.0
	hud.toast("Минув день. Ти сидів біля дороги й рахував ворон: %d." % randi_range(3, 99), Color("#d9c8ff"))


func _move_hero(delta: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir != Vector2.ZERO:
		_path.clear()
	elif not _path.is_empty():
		var tp := (Vector2(_path[0]) + Vector2(0.5, 0.5)) * CELL
		var to := tp - hero.position
		if to.length() < CELL * 0.25:
			_path.remove_at(0)
			if _path.is_empty():
				hero.moving = false
				return
			tp = (Vector2(_path[0]) + Vector2(0.5, 0.5)) * CELL
			to = tp - hero.position
		dir = to.normalized()
	var pl0 := Player.ensure(Game.state)
	var want_run := Input.is_key_pressed(KEY_SHIFT) and dir != Vector2.ZERO
	hero.running = want_run and Progress.run_tick(pl0, delta, Travel.riding())
	if not hero.running:
		Progress.rest_tick(pl0, delta, dir != Vector2.ZERO)
		if want_run and bool(pl0.get("tired", false)) and not _tired_said:
			_tired_said = true
			hud.toast("😮‍💨 Видихся! Біг повернеться, коли ⚡ стаміна трохи відновиться.", Color("#ffd36e"), 3.0)
	if not want_run:
		_tired_said = false
	hud.set_stamina(Progress.stamina(pl0) / Progress.stamina_max(pl0), bool(pl0.get("tired", false)))
	if dir == Vector2.ZERO:
		hero.moving = false
		return
	var c := Vector2i(hero.position / CELL)
	var ground := maxf(0.25, wd.speed_at(c))
	var rides := Travel.riding() and not sailing
	hero.mount = Travel.mount().get("color", Color.TRANSPARENT) if rides else Color.TRANSPARENT
	hero.boat = sailing
	var sp := ground * Travel.speed_mult(ground) * (1.0 + Origin.mul(Player.ensure(Game.state), "travel"))
	if sailing:
		sp = 2.2 * (1.0 + 0.2 * int(Travel.ship().get("sails", 0)))
	var cells := WALK_CELLS_PER_SEC * sp * ((1.35 if rides else 1.75) if hero.running else 1.0) * delta
	var step := dir * cells * CELL
	var np := hero.position + step
	var moved := false
	if _walk_ok(Vector2i(np / CELL)):
		hero.position = np
		moved = true
	else:
		var nx := hero.position + Vector2(step.x, 0)
		var ny := hero.position + Vector2(0, step.y)
		if absf(step.x) > 0.001 and _walk_ok(Vector2i(nx / CELL)):
			hero.position = nx
			moved = true
		elif absf(step.y) > 0.001 and _walk_ok(Vector2i(ny / CELL)):
			hero.position = ny
			moved = true
	hero.moving = moved
	if absf(dir.x) > 0.1:
		hero.facing = signf(dir.x)
	if moved:
		var dist := step.length() / CELL
		var pl := Player.ensure(Game.state)
		pl.hp = minf(Player.max_hp(pl), float(pl.hp) + dist * 0.6)
		pl.mp = minf(Player.max_mp(pl), float(pl.mp) + dist * 0.3)
		Game.state.steps = float(Game.state.get("steps", 0.0)) + dist
		if sailing:
			_sea_tick(dist)
			var nc0 := Vector2i(hero.position / CELL)
			if nc0 != _last_cell:
				_last_cell = nc0
				_reveal(false)
				_update_location(false)
			return
		var ev := Events.on_walk(dist)
		if not ev.is_empty() and not hud.is_modal():
			_path.clear()
			hero.moving = false
			hud.open_event(ev)
		elif Goddess.due() and not hud.is_modal() and not Game.selftest:
			_path.clear()
			hero.moving = false
			hud.open_goddess_call(Goddess.make_call(pl))
	var nc := Vector2i(hero.position / CELL)
	if nc != _last_cell:
		_last_cell = nc
		_reveal(false)
		_update_location(false)


## Музика мапи за місцевістю довкола героя (більшість клітинок у радіусі 3). Перемикається,
## лише коли новий настрій тримається кілька секунд, щоб не смикалась на межі лісу.
func _world_music(now: bool) -> void:
	if town != null or dungeon != null or wd == null:
		return
	var c := Vector2i(hero_cell())
	var b := wd.barony_at(c)
	var demon: bool = not b.is_empty() and pol.is_demon(int(b.owner))
	var votes := {}
	for y in range(-3, 4):
		for x in range(-3, 4):
			var t := wd.terrain_at(c + Vector2i(x, y))
			if Defs.is_land(t):
				var m := Audio.world_mood(t, demon)
				votes[m] = int(votes.get(m, 0)) + 1
	var best := "field"
	var bn := 0
	for m in votes:
		if int(votes[m]) > bn:
			bn = int(votes[m])
			best = m
	if now or Audio.track == "" or Audio.track == "title":
		Audio.music(best)
		_mood_pending = ""
		return
	if best == Audio.track:
		_mood_pending = ""
		return
	if best != _mood_pending:
		_mood_pending = best
		_mood_n = 0
	_mood_n += 1
	if _mood_n >= 3:
		Audio.music(best)
		_mood_pending = ""


func _reveal(force: bool) -> void:
	var c := Vector2i(hero_cell())
	var t := wd.terrain_at(c)
	var r := int(round(REVEAL * Weather.sight())) + (3 if t == Defs.T.HILLS else (5 if t == Defs.T.MOUNTAIN or t == Defs.T.PEAK else 0))
	var changed := force
	for y in range(c.y - r, c.y + r + 1):
		for x in range(c.x - r, c.x + r + 1):
			if x < 0 or y < 0 or x >= Defs.W or y >= Defs.H:
				continue
			var d := Vector2(x - c.x, y - c.y).length()
			if d > r:
				continue
			var i := y * Defs.W + x
			var v := 255 if d < r - 1.5 else 160
			if fog[i] < v:
				fog[i] = v
				_fog_img.set_pixel(x, y, Color8(v, v, v))
				changed = true
	if changed:
		_fog_tex.update(_fog_img)
		markers.fog = fog


func _update_location(force: bool) -> void:
	var c := Vector2i(hero_cell())
	var b := wd.barony_at(c)
	var bid: int = b.id if not b.is_empty() else -1
	var rid: int = int(b.owner) if not b.is_empty() else -1
	var lm := wd.landmark_at(c)
	var lid: int = lm.id if not lm.is_empty() else -1
	var tname: String = Defs.TERRAIN_NAME[wd.terrain_at(c)]
	if force or bid != _last_barony or lid != _last_landmark:
		if b.is_empty():
			hud.set_location("Дика місцевість", tname, "")
		else:
			var R: Dictionary = wd.realms[rid]
			var dcol := "спокійно" if b.danger < 4 else ("неспокійно" if b.danger < 10 else ("небезпечно" if b.danger < 20 else "смертельно"))
			var sub: String = "Баронство %s · %s" % [b.name, R.full_name]
			var info: String = "%s · небезпека %d (%s)" % [tname, b.danger, dcol]
			if int(b.occ) >= 0:
				info += "\n🏴 Окуповано: " + (wd.realms[b.occ].full_name if not pol.is_demon(int(b.occ)) else "сили Темряви")
			if not lm.is_empty():
				info += "\n✦ " + lm.name
			hud.set_location(b.name, sub, info)
	if not force and rid != _last_realm and rid >= 0:
		var R: Dictionary = wd.realms[rid]
		var ruler: String = R.ruler_title
		hud.banner(R.full_name, "%s · %s · «%s»" % [ruler, R.race, R.motto])
		_ch_realm = true
	elif not force and lid != _last_landmark and lid >= 0:
		hud.banner(lm.name, lm.desc)
	_last_barony = bid
	_last_realm = rid
	_last_landmark = lid
	if bid >= 0 and not (bid in Game.state.visited) and b.cell == c.y * Defs.W + c.x:
		Game.state.visited.append(bid)


func _update_near() -> void:
	var hc := hero_cell()
	if sailing:
		_near = {}
		_near_kind = ""
		_near_army = {}
		hud.set_prompt("⛵ «%s» · WASD/клік — пливти · E — зійти на берег" % Travel.ship().get("name", "корабель") if _land_spot().x >= 0 else "⛵ «%s» · WASD/клік — пливти. Шукай берег, щоб зійти (E)." % Travel.ship().get("name", "корабель"))
		return
	var best := 1.6
	_near = {}
	_near_kind = ""
	var b := wd.barony_at(Vector2i(hc))
	var cands: Array = []
	if not b.is_empty():
		cands.append(b)
		for n in b.adj:
			cands.append(wd.baronies[n])
	for bb in cands:
		var d := hc.distance_to(Vector2(bb.x + 0.5, bb.y + 0.5))
		if d < best:
			best = d
			_near = bb
			_near_kind = "b"
	for dg in wd.dungeons:
		if absf(dg.x - hc.x) > 3 or absf(dg.y - hc.y) > 3:
			continue
		var d := hc.distance_to(Vector2(dg.x + 0.5, dg.y + 0.5))
		if d < best:
			best = d
			_near = dg
			_near_kind = "d"
	if Domain.home_near(hc, best):
		var hh := Domain.home_cell()
		best = hc.distance_to(Vector2(hh) + Vector2(0.5, 0.5))
		_near = Domain.home()
		_near_kind = "h"
	var own := Domain.town_near(hc, best)
	if not own.is_empty():
		best = hc.distance_to(Vector2(float(own.x) + 0.5, float(own.y) + 0.5))
		_near = own
		_near_kind = "s"
	var band := Domain.band_near(hc, minf(best, 1.8))
	if not band.is_empty():
		best = hc.distance_to(Vector2(float(band.x), float(band.y)))
		_near = band
		_near_kind = "band"
	_near_army = {}
	for a in pol.P.armies:
		var ap: Vector2 = pol.moving_pos(int(a.node), a.path, float(a.prog))
		var d := hc.distance_to(ap)
		if d < 2.2 and d < best + 1.0 and Army.hostile(pol, a):
			best = d
			_near_army = a
	if not _near_army.is_empty():
		_near_kind = "a"
	markers.highlight = _near.id if _near_kind == "b" else -1
	if _near_kind == "a":
		hud.set_prompt("E — атакувати: %s (⚔ %s) · твоя сила ×%.1f" % [_near_army.name, Politics.fmt(int(_near_army.size)), Army.odds(Player.ensure(Game.state), pol, _near_army)])
	elif _near_kind == "b":
		hud.set_prompt("E — увійти: %s (%s)" % [_near.name, Defs.SETTLEMENT[_near.type].name])
	elif _near_kind == "d":
		hud.set_prompt("E — оглянути: %s (рів. %d)" % [_near.name, _near.level])
	elif _near_kind == "h":
		hud.set_prompt("E — додому 🏠 (%s)" % Estate.HOUSE_LEVELS[int(Estate.house().get("lvl", 0))].name)
	elif _near_kind == "s":
		hud.set_prompt("E — увійти: 🏰 %s «%s» (твої землі · 👥 %d)" % [Estate.LAND_TIERS[int(_near.tier)].name, _near.name, int(_near.pop)])
	elif _near_kind == "band":
		hud.set_prompt("E — твій загін ⚑ «%s» (%d воїнів) — взяти командування або залишити" % [_near.name, Domain.band_count(_near)])
	else:
		var sp := Crafts.spot(wd, Vector2i(hc))
		hud.set_prompt("G — порибалити 🎣" if sp == "fish" else ("G — пошукати трави 🌿" if sp == "herb" else ""))


func _update_daynight() -> void:
	daynight.color = Game.daylight(Game.hour_of(Game.state.minutes))


func _unhandled_input(event: InputEvent) -> void:
	if not _ready_done or hud.is_modal() or dungeon != null or town != null:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_target = clampf(_zoom_target * 1.15, ZOOM_MIN, ZOOM_MAX)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_target = clampf(_zoom_target / 1.15, ZOOM_MIN, ZOOM_MAX)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var c := Vector2i(get_global_mouse_position() / CELL)
			if sailing:
				_path = [c] if wd.in_bounds(c) else []
				return
			if not go_to_cell(c):
				hud.toast("Туди пішки не пройти.", Color("#ffb3b3"))
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				if not _path.is_empty():
					_path.clear()
				else:
					hud.open_pause()
			KEY_M:
				hud.open_world_map()
			KEY_TAB:
				toggle_realms()
			KEY_E, KEY_ENTER:
				if sailing:
					var le := try_land()
					if le != "":
						hud.toast(le, Color("#ffb3b3"))
				elif _near_kind == "a" and not _near_army.is_empty():
					hud.open_army_battle(_near_army)
				elif _near_kind == "b":
					if _near.type == "hellfort" or Defs.SETTLEMENT[_near.type].services.is_empty():
						hud.open_settlement(_near)
					else:
						enter_town(_near)
				elif _near_kind == "d":
					hud.open_dungeon(_near)
				elif _near_kind == "h":
					enter_place(Domain.home_pseudo(wd), "home")
				elif _near_kind == "s":
					enter_own(_near)
				elif _near_kind == "band":
					hud.open_band(_near)
			KEY_F5:
				save()
			KEY_T:
				wait_day()
			KEY_N:
				var tg := Nav.tracked(wd)
				if not tg.is_empty() and Vector2i(tg.cell).x >= 0:
					if go_to_cell(Vector2i(tg.cell)) or go_to_cell(Vector2i(tg.cell) + Vector2i(0, 1)):
						hud.toast("🎯 Шлях до цілі прокладено.", Game.C_ACCENT2)
					else:
						hud.toast("Туди пішки не дійти — може, кораблем?", Color("#ffb3b3"))
			KEY_V:
				Nav.cycle()
			KEY_G:
				var gs := Crafts.spot(wd, Vector2i(hero_cell()))
				if gs != "" and _near_kind == "":
					hud.gather(gs, Vector2i(hero_cell()))
			KEY_X:
				hud.toast(Travel.toggle_ride(), Color("#ffe6b3"))
				if Travel.riding():
					Audio.sfx("horse")
			KEY_J:
				hud.open_chronicle()
			KEY_Q:
				hud.open_quests()
			KEY_O:
				hud.open_bestiary()
			KEY_I:
				hud.open_inventory()
			KEY_B:
				hud.open_skills()
			KEY_H:
				hud.open_house({})
			KEY_L:
				hud.open_land({})
			KEY_K:
				hud.open_kingdoms()
			KEY_R:
				hud.open_heroes()
			KEY_Z:
				hud.open_threats()
			KEY_U:
				hud.open_hearts()
			KEY_C:
				hud.open_clan()
			KEY_F:
				hud.open_family()
			KEY_P:
				hud.open_throne()
			KEY_Y:
				hud._quick("Y")
			KEY_F10, KEY_QUOTELEFT:
				hud.open_cheats()
			KEY_EQUAL, KEY_KP_ADD:
				_zoom_target = clampf(_zoom_target * 1.25, ZOOM_MIN, ZOOM_MAX)
			KEY_MINUS, KEY_KP_SUBTRACT:
				_zoom_target = clampf(_zoom_target / 1.25, ZOOM_MIN, ZOOM_MAX)
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- selftest

func _selftest() -> void:
	var tree := get_tree()
	if OS.get_environment("ISEKAY_ONLY") == "v41":
		await tree.create_timer(1.5).timeout
		await _selftest_v41(tree, Player.ensure(Game.state))
		Selftest.finish(tree)
		return
	if OS.get_environment("ISEKAY_ONLY") == "v40":
		await tree.create_timer(1.5).timeout
		await _selftest_v40(tree, Player.ensure(Game.state))
		Selftest.finish(tree)
		return
	if OS.get_environment("ISEKAY_ONLY") == "v39":
		await tree.create_timer(1.5).timeout
		await _selftest_v39(tree, Player.ensure(Game.state))
		Selftest.finish(tree)
		return
	if OS.get_environment("ISEKAY_ONLY") == "v38":
		await tree.create_timer(1.5).timeout
		await _selftest_v38(tree, Player.ensure(Game.state))
		Selftest.finish(tree)
		return
	if OS.get_environment("ISEKAY_ONLY") == "v37":
		await tree.create_timer(1.5).timeout
		await _selftest_v37(tree, Player.ensure(Game.state))
		Selftest.finish(tree)
		return
	if OS.get_environment("ISEKAY_ONLY") == "v36":
		await tree.create_timer(1.5).timeout
		await _selftest_v36(tree, Player.ensure(Game.state))
		Selftest.finish(tree)
		return
	if OS.get_environment("ISEKAY_ONLY") == "v35":
		await tree.create_timer(1.5).timeout
		await _selftest_v35(tree, Player.ensure(Game.state))
		Selftest.finish(tree)
		return
	if OS.get_environment("ISEKAY_ONLY") == "v34":
		await tree.create_timer(1.5).timeout
		await _selftest_v34(tree, Player.ensure(Game.state))
		Selftest.finish(tree)
		return
	Selftest.step("world_generated", wd.baronies.size() > 200 and wd.realms.size() > 5, wd.stats())
	var missing: Array = []
	for nm in ["swing", "dash", "hit", "crit", "hurt", "kill", "coin", "buy", "levelup", "quest", "click", "open", "error", "door", "chest", "mine", "potion", "magic", "sail", "roar", "stairs", "horse"]:
		if not ResourceLoader.exists(Audio.SFX_DIR + nm + ".wav"):
			missing.append(nm)
	for nm in ["title", "field", "forest", "desert", "winter", "town", "tavern", "home", "dark", "battle", "boss", "sea", "demon"]:
		if not ResourceLoader.exists(Audio.MUSIC_DIR + nm + ".ogg"):
			missing.append(nm)
	Selftest.step("audio_world", missing.is_empty() and Audio.track in ["field", "forest", "desert", "winter", "demon"], "трек %s, бракує: %s" % [Audio.track, missing])
	await tree.create_timer(2.0).timeout
	Selftest.shot(self, "02_world_start")
	var sb: Dictionary = wd.baronies[wd.start_barony]
	var target: Dictionary = {}
	var bd := INF
	for n in sb.adj:
		var B: Dictionary = wd.baronies[n]
		var d := Vector2(B.x - sb.x, B.y - sb.y).length()
		if d < bd and wd.walkable(Vector2i(B.x, B.y)):
			bd = d
			target = B
	var ok_path := go_to_cell(Vector2i(target.x, target.y)) if not target.is_empty() else false
	Selftest.step("path_found", ok_path, target.get("name", "-"))
	var p0 := hero.position
	await tree.create_timer(3.0).timeout
	Selftest.step("hero_moves", hero.position.distance_to(p0) > CELL * 2, "%.1f клітинок" % (hero.position.distance_to(p0) / CELL))
	Selftest.shot(self, "03_walking")
	var t_end := Time.get_ticks_msec() + 12000
	while not _path.is_empty() and Time.get_ticks_msec() < t_end:
		await tree.process_frame
	Selftest.step("arrived", _path.is_empty(), describe_cell(Vector2i(hero_cell())))
	await tree.create_timer(0.5).timeout
	Selftest.step("near_settlement", _near_kind == "b", _near.get("name", "-"))
	if _near_kind == "b":
		hud.open_settlement(_near)
		await tree.create_timer(0.6).timeout
		Selftest.shot(self, "04_settlement")
		hud.close_overlay()
	# місто й гільдія
	var tb: Dictionary = _near if _near_kind == "b" else wd.baronies[wd.start_barony]
	enter_town(tb)
	await tree.create_timer(1.5).timeout
	Selftest.shot(town, "04b_town")
	var gb: Dictionary = {}
	for tbd in town.buildings:
		if tbd.name == "Таверна" or tbd.name == "Гільдія":
			gb = tbd
	if not gb.is_empty():
		town.hero.position = (Vector2(gb.door) + Vector2(0.5, 0.8)) * Town.TILE
	await tree.create_timer(0.6).timeout
	Selftest.shot(town, "04c_town_door")
	# v0.30: спершу реєстрація в гільдії
	Player.ensure(Game.state).gold = int(Player.ensure(Game.state).gold) + 100
	hud.open_guild(tb)
	await tree.create_timer(0.5).timeout
	var reg_was := Guild.registered()
	var greg_err := Guild.register(str(Game.state.get("hero_name", "Герой")))
	Selftest.shot(self, "04c2_guild_register")
	Selftest.step("v30_guild_register", not reg_was and greg_err == "" and Guild.registered() and int(Guild.state().card.no) >= 1000, "картка № %d, помилка «%s»" % [int(Guild.state().get("card", {}).get("no", 0)), greg_err])
	hud.open_guild(tb)
	await tree.create_timer(0.6).timeout
	var brd := Guild.board(wd, tb)
	var hunt: Dictionary = {}
	for q in brd:
		if q.type == "hunt" and Guild.can_take(q) and hunt.is_empty():
			hunt = q
	Guild.accept(brd[0])
	if not hunt.is_empty():
		Guild.accept(hunt)
	hud.open_guild(tb)
	await tree.create_timer(0.6).timeout
	Selftest.shot(self, "04d_guild")
	hud.close_overlay()
	var gold0 := int(Player.ensure(Game.state).gold)
	var turned := ""
	if not hunt.is_empty():
		for i in int(hunt.need):
			Guild.event("kill", hunt.target)
		for i in Guild.state().active.size():
			if Guild.state().active[i].type == "hunt":
				turned = Guild.turn_in(i)
				break
	Selftest.step("guild_quest", brd.size() >= 3 and turned != "" and int(Player.ensure(Game.state).gold) > gold0, "дошка %d, нагорода: %s" % [brd.size(), turned])
	hud.open_tavern(tb)
	await tree.create_timer(0.5).timeout
	Selftest.shot(self, "04e_tavern")
	hud.close_overlay()
	# дім, город, ремесло, землі
	var pp := Player.ensure(Game.state)
	pp.gold = 20000
	var e1 := Estate.buy_house(tb)
	Estate.build_annex("coop")
	Estate.upgrade_house()
	Estate.build_annex("library")
	Estate.plant("healroot")
	Estate.plant("healroot")
	Estate.house().plots[0].day = Estate.today() - 5
	Estate.house().plots[1].day = Estate.today() - 5
	var hv := Estate.harvest()
	pp.herbs["healroot"] = int(pp.herbs.get("healroot", 0)) + 2
	var pot0 := int(pp.potions)
	var br := Estate.brew("potion")
	pp.ore["iron"] = 6
	var fg := Estate.forge("iron", "weapon")
	Selftest.step("house_craft", e1 == "" and int(Estate.house().lvl) == 1 and int(pp.potions) > pot0 and fg.has("item"), "%s | %s | %s" % [hv, br, fg.get("item", {}).get("name", fg.get("err", ""))])
	hud.open_house(tb)
	await tree.create_timer(0.6).timeout
	Selftest.shot(self, "04f_house")
	hud.close_overlay()
	Guild.state().points = Guild.RANK_POINTS[2]
	var e2 := Estate.buy_land(tb)
	Estate.build_land("farm")
	Estate.build_land("sawmill")
	Estate.invite_settlers()
	var pop0 := int(Estate.land().pop)
	for i in 6:
		Estate.land_daily(pol)
	Selftest.step("land", e2 == "" and int(Estate.land().pop) > pop0 and int(Estate.land().gold) > 0, "%s: жителів %d → %d, казна %d" % [Estate.land().get("name", e2), pop0, int(Estate.land().pop), int(Estate.land().get("gold", 0))])
	hud.open_land(tb)
	await tree.create_timer(0.6).timeout
	Selftest.shot(self, "04g_land")
	hud.close_overlay()
	var n_bld := town.buildings.size()
	await tree.process_frame
	await tree.process_frame
	var town_track := Audio.track
	town.leave()
	while town != null:
		await tree.process_frame
	Selftest.step("town", n_bld >= 3 and town_track == "town", "%d будівель, музика %s → %s" % [n_bld, town_track, Audio.track])
	_zoom_target = 0.6
	toggle_realms()
	await tree.create_timer(1.5).timeout
	Selftest.shot(self, "05_political_zoomed_out")
	toggle_realms()
	_zoom_target = 2.2
	Game.state.minutes = float(Game.state.minutes) + 13 * 60
	await tree.create_timer(1.2).timeout
	Selftest.shot(self, "06_night")
	hud.open_world_map()
	await tree.create_timer(0.8).timeout
	Selftest.shot(self, "07_world_map")
	hud.close_overlay()
	if OS.get_environment("ISEKAY_REVEALALL") == "1":
		var saved_fog := fog.duplicate()
		var saved_pos := hero.position
		reveal_all()
		Game.state.minutes = 12 * 60.0
		var cap: Dictionary = wd.baronies[wd.realms[wd.empire_id].capital]
		hero.position = Vector2(cap.x + 0.5, cap.y + 3.0) * CELL
		_zoom_target = 1.3
		await tree.create_timer(1.5).timeout
		Selftest.shot(self, "08_capital")
		_zoom_target = 0.32
		toggle_realms()
		await tree.create_timer(1.5).timeout
		Selftest.shot(self, "09_overview_realms")
		toggle_realms()
		var mt := -1
		for i in range(Defs.W * 120, Defs.W * Defs.H):
			if wd.terrain[i] == Defs.T.PEAK and wd.comp[i] == wd.main_land:
				mt = i
				break
		if mt >= 0:
			hero.position = Vector2(mt % Defs.W + 0.5, mt / Defs.W + 6.5) * CELL
		_zoom_target = 2.5
		await tree.create_timer(1.5).timeout
		Selftest.shot(self, "10_mountains")
		var coast := -1
		for b in wd.baronies:
			if b.type == "port":
				coast = b.id
				break
		if coast >= 0:
			hero.position = Vector2(wd.baronies[coast].x + 0.5, wd.baronies[coast].y + 2.5) * CELL
		_zoom_target = 1.8
		await tree.create_timer(1.5).timeout
		Selftest.shot(self, "11_coast")
		fog = saved_fog
		_fog_img = Image.create_from_data(Defs.W, Defs.H, false, Image.FORMAT_L8, fog)
		_fog_tex.update(_fog_img)
		markers.fog = fog
		hero.position = saved_pos
	save()
	var saved_cell := hero_cell()
	var ok_load := Game.load_game()
	var hc: Array = Game.state.get("hero_cell", [])
	Selftest.step("save_load", ok_load and hc.size() == 2 and Vector2(hc[0], hc[1]).distance_to(saved_cell) < 0.01 and Game.decode_fog().size() == Defs.W * Defs.H, "")
	Selftest.step("politics_saved", Game.state.get("politics") is Dictionary and Game.state.politics.P.realms.size() == wd.realms.size(), "")
	# світ живе: 90 днів симуляції
	var seq0 := int(pol.P.get("seq", 0))
	var tt := Time.get_ticks_msec()
	for i in 90:
		Game.state.minutes = float(Game.state.minutes) + 1440.0
		_tick_days()
	var wars_seen = pol.P.chronicle.filter(func(e): return e.type == "war").size()
	Selftest.step("world_lives", int(pol.P.day) >= 90 and int(pol.P.get("seq", 0)) > seq0 + 20, "день %d, подій +%d, воєнних %d, армій %d, %d мс" % [pol.P.day, int(pol.P.seq) - seq0, wars_seen, pol.P.armies.size(), Time.get_ticks_msec() - tt])
	await tree.create_timer(1.0).timeout
	Selftest.shot(self, "12_news")
	hud.open_kingdoms()
	await tree.create_timer(0.8).timeout
	Selftest.shot(self, "13_kingdoms")
	hud.open_chronicle(1)
	await tree.create_timer(0.8).timeout
	Selftest.shot(self, "14_chronicle_wars")
	hud.close_overlay()
	# підземелля: бот б'ється сам
	var hcv := hero_cell()
	var dsel: Dictionary = {}
	var dd := INF
	for dg in wd.dungeons:
		var dist := Vector2(dg.x, dg.y).distance_to(hcv)
		if dist < dd and not dg.final and dg.type != "hellgate":
			dd = dist
			dsel = dg
	var pl := Player.ensure(Game.state)
	pl.lvl = maxi(int(pl.lvl), int(dsel.level))
	pl.hp = Player.max_hp(pl)
	pl.potions = 6
	enter_dungeon(dungeon_info(dsel))
	await tree.create_timer(4.0).timeout
	Selftest.shot(dungeon, "17_dungeon_fight")
	Selftest.step("audio_dungeon", Audio.track in ["dark", "boss"], Audio.track)
	await tree.create_timer(8.0).timeout
	Selftest.shot(dungeon, "18_dungeon_later")
	if dungeon != null:
		dungeon.leave(false)
	while dungeon != null:
		await tree.process_frame
	var pl2 := Player.ensure(Game.state)
	var atk0 := Player.atk(pl2)
	Player.give_item(pl2, Items.make(str(pl2.cls), int(pl2.lvl), 3, "weapon"))
	Player.equip(pl2, pl2.bag.size() - 1)
	Selftest.step("gear", Player.atk(pl2) > atk0 and pl2.gear.weapon is Dictionary, "%s: атака %d → %d, предметів з підземелля: %d" % [pl2.cls, int(atk0), int(Player.atk(pl2)), last_dungeon.get("items", []).size()])
	hud.open_inventory()
	await tree.create_timer(0.6).timeout
	Selftest.shot(self, "21_inventory")
	hud.close_overlay()
	# v0.16: книга навичок — 6 навичок, 4 слоти, перепризначення
	var sk_all: Array = Player.cls(pl2).skills
	var before: Array = Classes.slots(pl2).duplicate()
	Classes.assign(pl2, 3, str(sk_all[5].id))
	var after: Array = Classes.slots(pl2)
	hud.open_skills()
	await tree.create_timer(0.5).timeout
	Selftest.shot(self, "21b_skills")
	hud.close_overlay()
	Selftest.step("skill_slots", sk_all.size() == 6 and after[3] == sk_all[5].id and after.size() == 5, "%s → %s" % [before, after])
	Classes.assign(pl2, 3, str(before[3]))
	# v0.25: прокачка, наставник, стаміна, ранги гільдії, нове вікно спорядження
	var lv0 := int(pl2.lvl)
	pl2.lvl = maxi(lv0, 24)
	Progress.ensure(pl2)
	var a0 := Player.atk(pl2)
	var fr0 := Progress.free_pts(pl2)
	Progress.add(pl2, "str", 10)
	var a1 := Player.atk(pl2)
	pl2.gold = int(pl2.gold) + 5000
	var le := Progress.learn(pl2, "m_shockwave")
	var has_m := not Classes.skill_of(pl2, "m_shockwave").is_empty()
	var st0 := Progress.stamina(pl2)
	Progress.run_tick(pl2, 1.0, false)
	Selftest.step("v25_progress", fr0 == (int(pl2.lvl) - 1) * Progress.PER_LVL and a1 > a0 and le == "" and has_m and Progress.stamina(pl2) < st0,
		"очок %d, атака %d → %d, наставник: «%s», стаміна %d → %d, %s" % [fr0, int(a0), int(a1), le, int(st0), int(Progress.stamina(pl2)), Guild.rank_line(Guild.state())])
	hud._inv_slot = "weapon"
	Player.give_item(pl2, Items.make(str(pl2.cls), int(pl2.lvl), 2, "helmet"))
	Player.give_item(pl2, Items.make(str(pl2.cls), int(pl2.lvl), 4, "weapon"))
	hud._inv_sel = pl2.bag.size() - 1
	hud.open_inventory()
	await tree.create_timer(0.6).timeout
	Selftest.shot(self, "21c_inventory_slot")
	hud._inv_slot = ""
	hud._inv_sel = -1
	hud.open_mentor({})
	await tree.create_timer(0.6).timeout
	Selftest.shot(self, "21d_mentor")
	hud.close_overlay()
	# v0.26: числа в озвучці, балачки супутників і Люмі
	var spk := Voice.speakable("Ранг S: 21 хвилина, +60% і 3/5")
	var lt := Chatter.lumi("levelup")
	var g26 = pl2.get("gender", "m")
	pl2.gender = "m"
	var had: Array = Bonds.st().party.duplicate()
	Bonds.st().party = ["ariel", "miu"]
	var cl := Chatter.next_lines(pl2, {"night": true, "weather": "rain", "mood": "forest"})
	Bonds.st().party = had
	pl2.gender = g26
	Selftest.step("v26_chatter", spk == "Ранг ес: двадцять одна хвилина, плюс шістдесят відсотків і три з п'яти" and lt != "" and not cl.is_empty(), "«%s» · Люмі: %s · %s" % [spk, lt, cl])
	hud.speech([{"who": "Люмі", "icon": "🌸", "gender": "f", "text": lt}] + cl)
	await tree.create_timer(0.6).timeout
	Selftest.shot(self, "21e_speech")
	hud._sp_q.clear()
	hud._sp_t = 0.01
	# v0.27: бестіарій, фестивалі, Люмі для чату, глядач-супутник, стосунки, слиз Бульк, НГ+
	var bmsg := Bestiary.kill(pl2, "slime")
	for i in 30:
		Bestiary.kill(pl2, "bat")
	var fest := Fun.festival(float((3 * 30 + 6) * 1440 + 600))
	var fres := Fun.fest_reward(fest, 0.9)
	var la := Fun.lumi_answer("люмі, чи переможу я дракона?")
	var vj := Fun.viewer_join("TestViewer")
	var vally := Fun.viewer_ally(100.0)
	Game.state.viewer_ally = {}
	var g27 = pl2.get("gender", "m")
	pl2.gender = "m"
	var had2: Array = Bonds.st().party.duplicate()
	Bonds.st().party = ["ariel", "bulk"]
	Fun.add_pair("ariel", "bulk", 35.0)
	var syn := Fun.synergy()
	var bulk := Bonds.L("bulk")
	Bonds.st().party = had2
	pl2.gender = g27
	var backup: Dictionary = Game.state
	Fun.rebirth()
	var ng_ok: bool = Fun.ng() == 1 and int(Game.state.player.lvl) == 1 and Game.state.player.get("bestiary", {}).has("bat")
	Game.state = backup
	Game.world = wd
	Selftest.step("v27_fun", bmsg != "" and Bestiary.count(pl2, "bat") >= 30 and Bestiary.dmg_mul(pl2, "bat") > 1.0 and str(fest.get("id", "")) == "kupala" and fres.size() >= 2 and la != "" and not vally.is_empty() and syn > 0.0 and str(bulk.get("name", "")) == "Бульк" and ng_ok,
		"бестіарій: %s · свято: %s %s · Люмі: %s · %s · злагода +%d%% · НГ+: %s" % [bmsg, fest.get("name", ""), fres, la, vj, int(syn * 100), ng_ok])
	hud.open_bestiary()
	await tree.create_timer(0.6).timeout
	Selftest.shot(self, "21f_bestiary")
	hud.close_overlay()
	await _selftest_v28(tree, pl2)
	await _selftest_v29(tree, pl2)
	await _selftest_v30(tree, pl2)
	await _selftest_v31(tree, pl2)
	await _selftest_v32(tree, pl2)
	await _selftest_v34(tree, pl2)
	await _selftest_v35(tree, pl2)
	await _selftest_v36(tree, pl2)
	await _selftest_v37(tree, pl2)
	await _selftest_v38(tree, pl2)
	await _selftest_v39(tree, pl2)
	await _selftest_v40(tree, pl2)
	await _selftest_v41(tree, pl2)
	Progress.respec(pl2)
	pl2.lvl = lv0
	pl2.learned = []
	Classes.clear_cache()
	# v0.18: 17 класів, дерево класу (гілка → майстер → вознесіння), Майстер на всі руки
	var types := ["arc", "nova", "projectile", "fan", "aoe_at", "meteor", "cloud", "heal", "shield", "buff", "blink", "charge"]
	var bad: Array = []
	for ck in Classes.all():
		var CI: Dictionary = Classes.info(ck)
		var pool: Array = CI.skills.duplicate()
		for B in Classes.tree(ck).get("branches", []):
			pool.append_array(B.skills)
			for M in B.masters:
				pool.append_array(M.skills)
		if Classes.tree(ck).has("ascend"):
			pool.append(Classes.tree(ck).ascend.skill)
		for S in pool:
			if not (S.type in types) or not S.has("mp") or not S.has("cd"):
				bad.append("%s:%s" % [ck, S.id])
	var tcls: Dictionary = pl2.duplicate(true)
	tcls.cls = "paladin"
	tcls.class_path = {"branch": "", "master": "", "asc": false}
	tcls.lvl = 80
	var hp0 := Player.max_hp(tcls)
	var B0: Dictionary = Classes.tree("paladin").branches[1]
	var ok_cls_path := Classes.choose_branch(tcls, str(B0.id)) and Classes.choose_master(tcls, str(B0.masters[0].id)) and Classes.ascend(tcls)
	var T3 := Classes.tier(tcls)
	var tjack: Dictionary = pl2.duplicate(true)
	tjack.cls = "jack"
	tjack.lvl = 10
	tjack.jack_skills = []
	var jid: String = Classes.jack_pool(tjack)[0].id
	var jr := Classes.jack_learn(tjack, jid)
	var has_j: bool = not Classes.skill_of(tjack, jid).is_empty()
	Selftest.step("class_tree", Classes.all().size() == 17 and bad.is_empty() and ok_cls_path and T3.tier == 3 and Player.cls(tcls).skills.size() == 11 and Player.max_hp(tcls) > hp0 and jr == "learned" and has_j and Classes.jack_cap(tjack) == 4,
		"класів %d, погані навички %s, шлях %s → %s, ❤ %d → %d, джек: %s %s" % [Classes.all().size(), bad, ok_cls_path, T3.title, int(hp0), int(Player.max_hp(tcls)), jr, jid])
	var lvl0 := int(pl2.lvl)
	pl2.lvl = maxi(lvl0, Classes.BRANCH_LVL)
	hud.open_class_path()
	await tree.create_timer(0.5).timeout
	Selftest.shot(self, "21d_class_tree")
	hud.close_overlay()
	pl2.lvl = lvl0
	if str(pl2.cls) == "jack":
		hud.open_jack()
		await tree.create_timer(0.4).timeout
		Selftest.shot(self, "21e_jack")
		hud.close_overlay()
	# v0.19: пітомці й артефакти
	pl2.gold = int(pl2.gold) + 2000
	var perr := Pets.buy(pl2, "turtle")
	var pal := Pets.ally(pl2, Player.atk(pl2))
	var guard := Origin.mul(pl2, "guard")
	var pup := false
	for i in 20:
		pup = Pets.add_xp(pl2, 1) or pup
	var amap := Artifacts.map_for(wd)
	var tr0 := Origin.mul(pl2, "travel")
	var art_given := Artifacts.give(pl2, "art_compass")
	var tr1 := Origin.mul(pl2, "travel")
	Selftest.step("pets_artifacts", perr == "" and Pets.active(pl2) == "turtle" and not pal.is_empty() and guard > 0.05 and pup and amap.size() >= 10 and art_given and tr1 > tr0,
		"пітомець %s рів. %d, захист %.2f, артефактів у підземеллях %d, подорожі %.2f → %.2f" % [Pets.active(pl2), Pets.lvl(pl2, "turtle"), guard, amap.size(), tr0, tr1])
	hud.open_pet_shop(wd.baronies[0])
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "21f_pet_shop")
	hud.open_artifacts()
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "21g_artifacts")
	hud.open_inventory()
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "21h_inventory_pet")
	hud.close_overlay()
	# v0.21: військо, битва з армією, каравани
	pl2.gold = int(pl2.gold) + 6000
	var v21_herr := Army.hire(pl2, "militia", 30)
	var v21_herr2 := Army.hire(pl2, "archers" if int(pl2.lvl) >= 5 else "militia", 10)
	hud.open_barracks(wd.baronies[0])
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "21i_barracks")
	var v21_foe: Dictionary = pol._new_army(int(wd.baronies[0].owner), 300.0, int(wd.baronies[0].id), "Тестова орда", {"horde": true})
	var v21_hostile_ok := Army.hostile(pol, v21_foe)
	hud.open_army_battle(v21_foe)
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "21j_army_battle")
	hud.close_overlay()
	var v21_arng := RandomNumberGenerator.new()
	v21_arng.seed = 3
	var v21_ares := Army.attack(pl2, pol, v21_foe, v21_arng)
	var v21_gone: bool = not pol.P.armies.has(v21_foe) or float(v21_foe.size) < 300.0
	pol.P.armies.erase(v21_foe)
	var v21_day0 := int(pol.P.day)
	var v21_dests := Caravans.destinations(wd, wd.baronies[0])
	var v21_cerr: String = Caravans.send(pol, wd.baronies[0], v21_dests[0].b, 500, v21_day0) if not v21_dests.is_empty() else "немає міст"
	hud.open_caravans(wd.baronies[0])
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "21k_caravans")
	hud.close_overlay()
	var v21_g_before := int(pl2.gold)
	var v21_crng := RandomNumberGenerator.new()
	v21_crng.seed = 11
	var v21_cmsgs := Caravans.daily(wd, v21_day0 + 99, v21_crng)
	Selftest.step("army_caravans", v21_herr == "" and v21_herr2 == "" and Army.count() > 0 and v21_hostile_ok and v21_gone and v21_cerr == "" and v21_cmsgs.size() == 1 and Caravans.st().list.is_empty(),
		"військо %d (сила %d), бій: %s, вбито %d, каравани: %s, золото %d → %d" % [Army.count(), int(Army.power(pl2)), "перемога" if v21_ares.win else "поразка", int(v21_ares.killed), v21_cmsgs, v21_g_before, int(pl2.gold)])
	# v0.22: професії — рибалка, трави, кулінарія, ювелірство
	var fsp := ""
	var fcell := Vector2i(-1, -1)
	for yy in range(5, Defs.H - 5, 3):
		for xx in range(5, Defs.W - 5, 3):
			if Crafts.spot(wd, Vector2i(xx, yy)) == "fish" and wd.walkable(Vector2i(xx, yy)):
				fcell = Vector2i(xx, yy)
				break
		if fcell.x >= 0:
			break
	if fcell.x >= 0:
		await hud.gather("fish", fcell)
		await hud.gather("herb", fcell + Vector2i(40, 40))
	var fish_n := 0
	for fk in Crafts.bag(pl2, "fish"):
		fish_n += int(pl2.fish[fk])
	Crafts.bag(pl2, "fish")["crucian"] = int(Crafts.bag(pl2, "fish").get("crucian", 0)) + 2
	Estate.herbs(pl2)["healroot"] = int(Estate.herbs(pl2).get("healroot", 0)) + 1
	var cook_txt := Crafts.cook(pl2, "fish_soup", 0.75)
	var fkey: String = Crafts.bag(pl2, "food").keys()[0] if not Crafts.bag(pl2, "food").is_empty() else ""
	Crafts.eat(pl2, fkey)
	var hp_meal := Crafts.bonus(pl2, "hp")
	Player.add_ore(pl2, "silver", 3)
	var bag0: int = pl2.bag.size()
	var jew_txt := Crafts.craft_jewel(pl2, "silver_ring", 0.9)
	var mg := MiniGame.new()
	mg.setup("keys", {"title": "Юшка з карася", "icon": "🍲", "hint": "Тест", "n": 6})
	hud._show_overlay(mg, 0.55)
	await tree.create_timer(0.5).timeout
	Selftest.shot(self, "21l_minigame_cook")
	var mg2 := MiniGame.new()
	mg2.setup("timing", {"title": "Клює!", "icon": "🎣", "hint": "Тест", "zone": 0.2})
	hud._show_overlay(mg2, 0.55)
	await tree.create_timer(0.5).timeout
	Selftest.shot(self, "21m_minigame_fish")
	hud.open_kitchen(wd.baronies[0])
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "21n_kitchen")
	hud.close_overlay()
	pl2.meal = ""
	Selftest.step("professions", fcell.x >= 0 and fish_n > 0 and hp_meal > 0.0 and pl2.bag.size() == bag0 + 1 and Estate.prof_lvl("fishing") >= 1,
		"клітинка %s, риби %d, трави %s, страва: %s (❤ +%d%%), прикраса: %s" % [fcell, fish_n, Estate.herbs(pl2), cook_txt, int(hp_meal * 100), jew_txt])
	# v0.23: навігація — мітки, трекер, вежа, картограф, карета
	var v23_hc0 := Vector2i(hero_cell())
	var v23_pin_txt := Nav.toggle_pin(v23_hc0 + Vector2i(10, 4))
	var v23_trk := Nav.tracker_text(wd, hero_cell())
	var v23_fog0 := 0
	for v23_fv in fog:
		if v23_fv > 0:
			v23_fog0 += 1
	var v23_nb: Dictionary = {}
	for v23_bb in wd.baronies:
		if v23_bb.type in ["city", "capital", "fortress"] and Vector2(v23_bb.x, v23_bb.y).distance_to(Vector2(v23_hc0)) < 80:
			v23_nb = v23_bb
			break
	var v23_tw_err := Nav.climb_tower(self, v23_nb) if not v23_nb.is_empty() else "немає міста"
	pl2.gold = int(pl2.gold) + 3000
	var v23_map_err := Nav.buy_map(self, int(wd.baronies[0].owner))
	var v23_fog1 := 0
	for v23_fv in fog:
		if v23_fv > 0:
			v23_fog1 += 1
	open_world_map_for_test()
	await tree.create_timer(0.6).timeout
	Selftest.shot(self, "21o_worldmap_pins")
	hud.close_overlay()
	var v23_croutes := Nav.coach_routes(self, wd.baronies[0])
	hud.open_coach(wd.baronies[0])
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "21p_coach")
	hud.close_overlay()
	Selftest.step("navigation", v23_pin_txt.begins_with("📍 Мітку поставлено") and v23_trk != "" and v23_tw_err == "" and v23_map_err == "" and v23_fog1 > v23_fog0 + 200,
		"%s · трекер: «%s» · туман %d → %d · карета: %d маршрутів" % [v23_pin_txt, v23_trk, v23_fog0, v23_fog1, v23_croutes.size()])
	# v0.24: складність, чіт-меню, 8 слотів спорядження, 5 клавіш навичок, арт рас
	var v24_d0 := Difficulty.key()
	Difficulty.set_key("hard")
	var v24_hard := Difficulty.mul("hp") > 1.2
	Difficulty.set_key(v24_d0)
	var v24_slots_ok := true
	for v24_sl in Items.SLOTS:
		var v24_it := Items.make(str(pl2.cls), int(pl2.lvl), 2, v24_sl)
		v24_slots_ok = v24_slots_ok and Items.power(v24_it) > 0.0 and pl2.gear.has(v24_sl)
	var v24_art := 0
	for v24_rk in Origin.RACES:
		if Origin.hero_art(true, true, v24_rk).contains("/races/"):
			v24_art += 1
	hud.open_cheats()
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "21q_cheats")
	hud.close_overlay()
	hud.open_inventory()
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "21r_inventory_8slots")
	hud.close_overlay()
	hud.open_skills()
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "21s_skillbook_slots")
	hud.close_overlay()
	Selftest.step("options_v24", v24_hard and v24_slots_ok and v24_art >= 8 and Classes.slots(pl2).size() == 5,
		"складність ок: %s, слотів спорядження %d, арт рас: %d, клавіші: %s" % [v24_hard, Items.SLOTS.size(), v24_art, Classes.KEYS])
	# v0.17: дзвінок богині
	var call := Goddess.make_call(pl2)
	hud.open_goddess_call(call)
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "21c_goddess_call")
	var gans := Goddess.answer(pl2, call.opts[0], false)
	hud.close_overlay()
	var mon_ok := true
	for k in DungeonGen.MONSTERS:
		mon_ok = mon_ok and ResourceLoader.exists("res://assets/art/monsters/%s.png" % k)
	Selftest.step("goddess_call", call.opts.size() >= 2 and Goddess.st().next > Goddess.today() and mon_ok, "%s → %s · монстрів %d" % [str(call.text).left(40), gans, DungeonGen.MONSTERS.size()])
	Selftest.step("dungeon_combat", float(last_dungeon.get("dmg_dealt", 0)) > 0, "%s: ворогів %d, шкоди %d, золота %d, помер: %s" % [dsel.name, last_dungeon.kills, int(last_dungeon.dmg_dealt), last_dungeon.gold, str(last_dungeon.died)])
	await tree.create_timer(0.6).timeout
	Selftest.shot(self, "19_after_dungeon")
	# шахта
	var msel: Dictionary = {}
	dd = INF
	for bb in wd.baronies:
		if bb.type == "mine":
			var dist := Vector2(bb.x, bb.y).distance_to(hcv)
			if dist < dd:
				dd = dist
				msel = bb
	if not msel.is_empty():
		var ore0 := Player.ore_value(pl)
		enter_dungeon(mine_info(msel))
		await tree.create_timer(1.0).timeout
		var vk: Array = dungeon.L.veins.keys()
		if not vk.is_empty():
			var vc: Vector2i = vk[0]
			for nb in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
				if dungeon._floor_at(vc + nb):
					dungeon.hero.position = (Vector2(vc + nb) + Vector2(0.5, 0.5)) * Dungeon.TILE
					break
			dungeon._update_vision()
			for i in 3:
				dungeon._mine_vein(vc)
		await tree.create_timer(1.0).timeout
		Selftest.shot(dungeon, "20_mine")
		dungeon.leave(false)
		while dungeon != null:
			await tree.process_frame
		Selftest.step("mining", Player.ore_value(pl) > ore0, "руда на %d 💰" % Player.ore_value(pl))
	# Глибини
	var g5 := DungeonGen.generate(11, {"kind": "depths", "dtype": "goblin", "floor": 5, "floors": 100, "level": 3})
	var g10 := DungeonGen.generate(12, {"kind": "depths", "dtype": "goblin", "floor": 10, "floors": 100, "level": 3})
	var g100 := DungeonGen.generate(13, {"kind": "depths", "dtype": "goblin", "floor": 100, "floors": 100, "level": 3})
	var gen_ok: bool = g5.sealed and not g5.boss and g5.stairs.x >= 0 and g5.spawns.any(func(sp): return sp.get("guard", false)) and g10.boss and g10.stairs.x >= 0 and g100.boss and g100.stairs.x < 0 and g100.spawns.size() < 40
	pl.cleared.append(int(dsel.id))
	hud.open_dungeon(dsel)
	await tree.create_timer(0.6).timeout
	Selftest.shot(self, "30_depths_entry")
	hud.close_overlay()
	pl.hp = Player.max_hp(pl)
	enter_dungeon(depths_info(dsel, 9))
	await tree.create_timer(1.0).timeout
	dungeon.bot = false
	var guard_e: Dictionary = {}
	for e in dungeon.enemies:
		if e.get("guard", false):
			guard_e = e
	if not guard_e.is_empty():
		dungeon.hero.position = guard_e.pos + Vector2(-Dungeon.TILE * 2.5, 0)
		dungeon.invuln = 99.0
		dungeon._update_vision()
	await tree.create_timer(0.8).timeout
	Selftest.shot(dungeon, "31_depths_guard")
	var sealed0: bool = dungeon.L.get("sealed", false)
	if not guard_e.is_empty():
		dungeon._damage_enemy(guard_e, 1e9, Vector2.ZERO)
	var sealed1: bool = dungeon.L.get("sealed", false)
	dungeon.hero.position = (Vector2(dungeon.L.stairs) + Vector2(0.5, 0.5)) * Dungeon.TILE
	dungeon.interact()
	await tree.create_timer(1.0).timeout
	var on10: bool = dungeon.floor_i == 10 and dungeon.L.boss
	dungeon.invuln = 99.0
	if dungeon.boss_ref != null:
		dungeon.hero.position = dungeon.boss_ref.pos + Vector2(-Dungeon.TILE * 3, 0)
		dungeon._update_vision()
	await tree.create_timer(0.8).timeout
	Selftest.shot(dungeon, "32_depths_boss")
	if dungeon.boss_ref != null:
		dungeon._damage_enemy(dungeon.boss_ref, 1e9, Vector2.ZERO)
	await tree.create_timer(0.5).timeout
	var best := int(dungeon.depths_state().best)
	dungeon.leave(false)
	while dungeon != null:
		await tree.process_frame
	Selftest.step("depths", gen_ok and sealed0 and not sealed1 and on10 and best == 10, "генерація %s, печатка %s→%s, рівень 10 з босом: %s, контрольна точка %d" % [str(gen_ok), str(sealed0), str(sealed1), str(on10), best])
	# легенди-супутники
	pl.gender = "f"
	Bonds.st().gender = "f"
	pl.lvl = maxi(int(pl.lvl), 10)
	var cand_f := Bonds.candidates("arrive", "capital")
	Guild.state().points = maxi(int(Guild.state().points), Guild.RANK_POINTS[2])
	# v0.39: героїні — лише супутники (і Бульк)
	var ariel_err := Bonds.join("ariel") if Bonds.meet("ariel", false) == "" else "?"
	Bonds.meet("bulk", true)
	Bonds.meet("theo", false)
	var j_err := Bonds.join("theo")
	if ariel_err == "" or cand_f.has("ariel"):
		j_err = "супутниця потрапила до героїні"
	var tk := Bonds.talk("theo")
	pl.gold = int(pl.gold) + 1000
	var gf := Bonds.gift("theo")
	Bonds.known("theo").bond = 100.0
	var atk_b := Player.atk(pl)
	var ch_lines := Bonds.complete_chapter("theo")
	var atk_a := Player.atk(pl)
	hud.open_legend_meet("nyx")
	await tree.create_timer(0.6).timeout
	Selftest.shot(self, "34_legend_meet")
	hud.close_overlay()
	Bonds.st().legends.erase("nyx")
	hud.open_hearts()
	await tree.create_timer(0.6).timeout
	Selftest.shot(self, "35_hearts")
	hud.close_overlay()
	pl.hp = Player.max_hp(pl)
	enter_dungeon(dungeon_info(dsel))
	await tree.create_timer(2.0).timeout
	var modal_al := hud.is_modal()
	if modal_al:
		print("SELFTEST: legends — у підземеллі відкрите вікно, закриваю")
		hud.close_overlay()
	var t_al := Time.get_ticks_msec() + 15000
	while dungeon != null and dungeon.ally_hits == 0 and Time.get_ticks_msec() < t_al:
		await tree.process_frame
	await tree.create_timer(0.8).timeout
	var n_al: int = dungeon.allies.filter(func(a): return not a.get("pet", false)).size() if dungeon != null else 0
	if dungeon != null:
		Selftest.shot(dungeon, "36_allies")
	var a_hits: int = dungeon.ally_hits if dungeon != null else 0
	if dungeon != null:
		dungeon.leave(false)
	while dungeon != null:
		await tree.process_frame
	Selftest.step("legends", cand_f.has("kael") and j_err == "" and float(tk.gain) == 3.0 and not gf.has("err") and not ch_lines.is_empty() and n_al == 2 and a_hits > 0, "кандидати %d, загін %s, розмова «%s», розділ: %s, атака %d → %d, атак союзників %d" % [cand_f.size(), Bonds.party(), tk.line, ch_lines, int(atk_b), int(atk_a), a_hits])
	Bonds.known("ariel").ch = 2
	pl.hp = Player.max_hp(pl)
	start_chapter_fight("ariel")
	await tree.create_timer(0.5).timeout
	if dungeon != null:
		dungeon.invuln = 9999.0
		dungeon.shield_t = 9999.0
	var t_ch := Time.get_ticks_msec() + 45000
	while dungeon != null and Time.get_ticks_msec() < t_ch:
		await tree.process_frame
	if dungeon != null:
		dungeon.leave(false)
		while dungeon != null:
			await tree.process_frame
	await tree.create_timer(0.6).timeout
	Selftest.shot(self, "37_chapter_done")
	hud.close_overlay()
	Selftest.step("legend_chapter", int(Bonds.known("ariel").ch) == 3 and int(Bonds.known("ariel").sig) == 2, "розділ %d, прийом %d, бій: ворогів %d" % [int(Bonds.known("ariel").ch), int(Bonds.known("ariel").sig), int(last_dungeon.kills)])
	# Колізей
	var capb: Dictionary = {}
	for bb in wd.baronies:
		if bb.type == "capital":
			capb = bb
			break
	pl.lvl = maxi(int(pl.lvl), 12)
	pl.gold = int(pl.gold) + 500
	hud.open_colosseum(capb)
	await tree.create_timer(0.6).timeout
	Selftest.shot(self, "38_colosseum")
	hud.close_overlay()
	var g_before := int(pl.gold)
	var cerr := start_cup("bronze", capb)
	var rounds_won := 0
	var shot_round := false
	var shot_arena := false
	var t_col := Time.get_ticks_msec() + 120000
	while not colos_run.is_empty() and Time.get_ticks_msec() < t_col:
		await tree.create_timer(0.4).timeout
		if dungeon != null:
			dungeon.invuln = 9999.0
			dungeon.shield_t = 9999.0
			if not shot_arena:
				await tree.create_timer(1.0).timeout
				if dungeon != null:
					Selftest.shot(dungeon, "39_arena")
				shot_arena = true
			while dungeon != null and Time.get_ticks_msec() < t_col:
				await tree.process_frame
			rounds_won += 1
		elif not colos_run.is_empty() and hud.is_modal():
			if not shot_round:
				Selftest.shot(self, "40_colos_round")
				shot_round = true
			hud.close_overlay()
			colos_fight()
	await tree.create_timer(1.0).timeout
	Selftest.shot(town if town != null else self, "41_cup_won")
	var titles: Array = Colosseum.st().titles
	if town != null:
		town.leave()
		await tree.process_frame
	var brng := RandomNumberGenerator.new()
	brng.seed = 3
	var gbet := int(pl.gold)
	var bres := Colosseum.bet(Colosseum.bet_match(brng), 0, 50, brng)
	Selftest.step("colosseum", cerr == "" and titles.has("Новачок арени") and rounds_won >= 3 and int(pl.gold) != gbet and not bres.has("err") and Colosseum.can_enter("bronze") != "", "раундів %d, титули %s, золото %d → %d, ставка: %s" % [rounds_won, titles, g_before, int(pl.gold), "виграш %d" % int(bres.gain) if bres.get("won", false) else "програш"])
	await tree.create_timer(0.8).timeout
	Selftest.shot(self, "33_after_depths")
	# стайня й гавань
	var plx := Player.ensure(Game.state)
	plx.gold = int(plx.gold) + 6000
	plx.lvl = maxi(int(plx.lvl), 15)
	var berr := Travel.buy_mount("horse")
	Selftest.step("stable", berr == "" and Travel.riding() and Travel.speed_mult(1.0) > 1.5 and Travel.speed_mult(0.3) < Travel.speed_mult(1.0), berr)
	var hb0: Dictionary = {}
	for bb in Travel.harbors(wd):
		if wd.comp[int(bb.y) * Defs.W + int(bb.x)] == wd.main_land:
			hb0 = bb
			break
	if not hb0.is_empty():
		hero.position = Vector2(hb0.x + 0.5, hb0.y + 3.5) * CELL
		_zoom_target = 3.0
		var tp := Vector2(hb0.x + 0.5, hb0.y + 3.5)
		for dx in range(1, 12):
			if wd.walkable(Vector2i(tp + Vector2(dx, 0))):
				go_to_cell(Vector2i(tp + Vector2(dx, 0)))
		await tree.create_timer(1.2).timeout
		Selftest.shot(self, "22_riding")
		_path.clear()
		hud.open_stable(hb0)
		await tree.create_timer(0.6).timeout
		Selftest.shot(self, "23_stable")
		hud.open_harbor(hb0)
		await tree.create_timer(0.6).timeout
		Selftest.shot(self, "24_harbor")
		var rts := Travel.routes(wd, hb0)
		var dest: Dictionary = {}
		for r in rts:
			if r.other:
				dest = r.b
				break
		if dest.is_empty() and not rts.is_empty():
			dest = rts[0].b
		var g0 := int(plx.gold)
		var m0 := float(Game.state.minutes)
		var serr := sail_to(hb0, dest) if not dest.is_empty() else "немає маршрутів"
		var t_end2 := Time.get_ticks_msec() + 5000
		while town == null and Time.get_ticks_msec() < t_end2:
			await tree.process_frame
		await tree.create_timer(1.0).timeout
		Selftest.step("voyage", serr == "" and hero_cell().distance_to(Vector2(dest.x, dest.y)) < 4.0 and float(Game.state.minutes) > m0 + 600.0 and town != null, "%s → %s, маршрутів %d, золото %d → %d %s" % [hb0.name, dest.get("name", "-"), rts.size(), g0, int(plx.gold), serr])
		Selftest.shot(town if town != null else self, "25_after_voyage")
		if town != null:
			town.leave()
		await tree.process_frame
		# v0.20: верф і абордаж
		plx.gold = int(plx.gold) + 5000
		var ship_err := Travel.buy_ship()
		var upg_err := Travel.upgrade("cannons")
		hud.open_shipyard(dest if not dest.is_empty() else hb0)
		await tree.create_timer(0.4).timeout
		Selftest.shot(self, "25b_shipyard")
		hud.close_overlay()
		plx.hp = Player.max_hp(plx)
		plx.potions = 8
		var srng := RandomNumberGenerator.new()
		srng.seed = 5
		var pf := Travel.pirate_fight(false, srng)
		start_ambush(pf, Travel.pirate_loot(false))
		await tree.create_timer(0.8).timeout
		var n_pir: int = dungeon.enemies.size() if dungeon != null else -1
		var wounded: bool = dungeon != null and dungeon.enemies.any(func(e): return float(e.hp) < float(e.max))
		if dungeon != null:
			Selftest.shot(dungeon, "25c_boarding")
		var t_sea := Time.get_ticks_msec() + 45000
		while dungeon != null and Time.get_ticks_msec() < t_sea:
			await tree.process_frame
		if dungeon != null:
			dungeon.leave(false)
			while dungeon != null:
				await tree.process_frame
		Selftest.step("sea_battle", ship_err == "" and upg_err == "" and n_pir >= 4 and wounded and int(last_dungeon.kills) > 0, "корабель «%s», піратів %d, поранені залпом: %s, переможено %d, перемога: %s" % [Travel.ship().get("name", "-"), n_pir, wounded, int(last_dungeon.kills), str(last_dungeon.cleared)])
		# погода: зима сніжить, дощ на мапі
		var snowy := 0
		for dday in range(270, 360):
			Game.state.weather = {"kind": "clear", "day": dday - 1}
			Weather.roll(dday)
			if Weather.kind() in ["snow", "blizzard"]:
				snowy += 1
		Game.state.weather = {"kind": "storm", "day": Game.day_of(Game.state.minutes)}
		var crit_w := Origin.mul(plx, "crit")
		Game.state.weather = {"kind": "rain", "day": Game.day_of(Game.state.minutes)}
		hud.set_clock(Game.time_text(Game.state.minutes))
		await tree.create_timer(0.8).timeout
		Selftest.shot(self, "25d_weather_rain")
		Game.state.weather = {"kind": "snow", "day": Game.day_of(Game.state.minutes)}
		await tree.create_timer(0.8).timeout
		Selftest.shot(self, "25e_weather_snow")
		Selftest.step("weather", snowy > 30 and crit_w > Origin.mul(plx, "crit") - 0.06 and Weather.bonus(plx, "travel") < 0.0, "зимових днів зі снігом %d/90, тепер: %s" % [snowy, Weather.tag()])
	# події з вибором, засідка, чат Twitch
	var erng := RandomNumberGenerator.new()
	erng.seed = 7
	var chest_ev: Dictionary = EventsData.STORY.filter(func(e): return e.id == "chest_road")[0]
	var r_pass := Events.choose(chest_ev, 2, erng)
	var lines_pass := Events.apply(r_pass.fx, erng)
	hud.open_event(Events.pick("road", erng))
	await tree.create_timer(0.6).timeout
	Selftest.shot(self, "26_event")
	hud.close_overlay()
	Twitch.connected = true
	hud.open_event(chest_ev)
	Twitch.handle_chat("Глядач1", "!1")
	Twitch.handle_chat("Глядач2", "2")
	Twitch.handle_chat("Глядач3", "!2")
	await tree.create_timer(0.6).timeout
	Selftest.shot(self, "27_event_vote")
	var vc := Twitch.vote_counts()
	hud.close_overlay()
	await tree.process_frame
	Twitch.connected = false
	var plt := Player.ensure(Game.state)
	plt.hp = 10.0
	Game.settings.twitch_cmds = true
	Twitch.handle_line("@badge-info=;display-name=Мірачка;color=#FF0000 :miracka!miracka@miracka.tmi.twitch.tv PRIVMSG #mi_miracle :!лікуй")
	Twitch.handle_line(":viewer42!viewer42@viewer42.tmi.twitch.tv PRIVMSG #mi_miracle :!герой")
	var has_vh: bool = pol.P.heroes.any(func(h): return str(h.name) == "viewer42")
	Selftest.step("twitch", float(plt.hp) > 10.0 and has_vh and vc.size() == 3 and int(vc[1]) == 2 and int(vc[0]) == 1, "❤ %d, герой-глядач: %s, голоси %s" % [int(plt.hp), str(has_vh), vc])
	var toll: Dictionary = EventsData.STORY.filter(func(e): return e.id == "goblin_toll")[0]
	var r_fight := Events.choose(toll, 1, erng)
	Selftest.step("event", not lines_pass.is_empty() and r_fight.fx.has("fight"), "%s → %s" % [r_pass.text, lines_pass])
	plt.hp = Player.max_hp(plt)
	plt.potions = 6
	var fxr: Dictionary = r_fight.fx.duplicate()
	fxr.erase("fight")
	start_ambush(r_fight.fx.fight, fxr)
	await tree.create_timer(0.7).timeout
	var n_en: int = dungeon.enemies.size() if dungeon != null else -1
	if dungeon != null:
		Selftest.shot(dungeon, "28_ambush")
	var t_amb := Time.get_ticks_msec() + 40000
	while dungeon != null and Time.get_ticks_msec() < t_amb:
		await tree.process_frame
	if dungeon != null:
		dungeon.leave(false)
		while dungeon != null:
			await tree.process_frame
	Selftest.step("ambush", n_en >= 2 and n_en <= 4 and int(last_dungeon.kills) > 0, "ворогів %d, переможено %d, перемога: %s" % [n_en, int(last_dungeon.kills), str(last_dungeon.cleared)])
	await tree.create_timer(0.8).timeout
	Selftest.shot(self, "29_after_ambush")
	# клан
	var plc := Player.ensure(Game.state)
	plc.lvl = maxi(int(plc.lvl), 12)
	plc.gold = int(plc.gold) + 9000
	var gsc := Guild.state()
	gsc.points = maxi(int(gsc.points), 40)
	var cap_b: Dictionary = {}
	for bb in wd.baronies:
		if bb.type == "capital":
			cap_b = bb
			break
	hud.open_clan(cap_b)
	await tree.create_timer(0.5).timeout
	Selftest.shot(self, "42_clan_found")
	hud.close_overlay()
	var pc0 := Bonds.party_cap()
	var ferr := Clan.found("Котячі Лапки", "🐱", "Мяу — до кінця!", int(cap_b.id))
	Clan.deposit(4000)
	var cands := Clan.candidates()
	var rerr := Clan.recruit(cands[0].id)
	Clan.recruit(cands[1].id)
	var ids: Array = Clan.st().members.map(func(m): return m.id)
	var con0: Dictionary = Clan.contracts()[0]
	var serr := Clan.send(con0.uid, ids)
	var bank0 := int(Clan.st().bank)
	var crng := RandomNumberGenerator.new()
	crng.seed = 7
	Clan.st().missions[0].chance = 1.0
	var res_lines := Clan.resolve(Clan.today() + 30, crng)
	Clan.add_xp(Clan.xp_need(1) + Clan.xp_need(2) + 5)
	var again_err := Clan.send(con0.uid, ids)
	var uerr := Clan.upgrade("barracks")
	var lvl_c := Clan.lvl()
	hud.open_clan(cap_b, "contracts")
	await tree.create_timer(0.5).timeout
	Selftest.shot(self, "43_clan_contracts")
	hud.open_clan(cap_b, "main")
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "44_clan_main")
	hud.close_overlay()
	plc.hp = Player.max_hp(plc)
	var werr := start_clan_war("boars")
	await tree.create_timer(1.0).timeout
	if dungeon != null:
		Selftest.shot(dungeon, "45_clan_war")
	var t_war := Time.get_ticks_msec() + 60000
	while dungeon != null and Time.get_ticks_msec() < t_war:
		dungeon.invuln = 9999.0
		dungeon.shield_t = 9999.0
		await tree.process_frame
	if dungeon != null:
		dungeon.leave(false)
		while dungeon != null:
			await tree.process_frame
	hud.close_overlay()
	var won_war := int(Clan.st().rep.get("boars", 0)) == 1
	Selftest.step("clan", ferr == "" and rerr == "" and serr == "" and int(Clan.st().bank) > bank0 and not res_lines.is_empty() and again_err != "" and uerr == "" and lvl_c >= 3 and Bonds.party_cap() == pc0 + 1 and werr == "" and won_war and Clan.war_left() > 0,
		"%s · рівень %d · загін %d → %d · %s · війна: %s" % [ferr, lvl_c, pc0, Bonds.party_cap(), res_lines, "перемога" if won_war else "поразка/ні"])
	await tree.create_timer(0.6).timeout
	Selftest.shot(self, "46_after_clan_war")
	# лорди
	var lds := Lords.at(wd, pol, cap_b)
	var king: Dictionary = lds[0]
	var baron: Dictionary = lds[lds.size() - 1]
	hud.open_settlement(cap_b)
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "47_court")
	var talk_l := Lords.talk(baron, wd)
	var gres := Lords.gift(baron, 200)
	var hq := Lords.make_quest(baron, wd, pol)
	var aerr := Lords.accept(baron, hq)
	var lq: Dictionary = Lords.active()[0] if not Lords.active().is_empty() else {}
	lq.type = "hunt"
	lq.target = "slime"
	lq.need = 2
	Guild.event("kill", "slime")
	Guild.event("kill", "slime")
	var tl := Lords.turn_in(baron)
	Lords.add_rel(king.key, 80)
	var dq := Lords.make_quest(king, wd, pol)
	dq.merge({"type": "duel", "target": "Сер Ягідка", "name": "👑 Честь роду: поєдинок — Сер Ягідка", "desc": "Мій чемпіон Сер Ягідка нудьгує.", "lvl": int(plc.lvl), "need": 1, "have": 0}, true)
	Lords.st().q.erase(king.key)
	var derr := Lords.accept(king, dq)
	hud.open_lord(cap_b, king.key, "Тестова репліка короля.")
	await tree.create_timer(0.5).timeout
	Selftest.shot(self, "48_lord")
	hud.close_overlay()
	plc.hp = Player.max_hp(plc)
	start_lord_duel(Lords.active()[0], cap_b)
	await tree.create_timer(1.0).timeout
	var t_du := Time.get_ticks_msec() + 60000
	var t_help := Time.get_ticks_msec() + 20000
	while dungeon != null and Time.get_ticks_msec() < t_du:
		dungeon.invuln = 9999.0
		dungeon.shield_t = 9999.0
		# склад супутників залежить від статі героя (v0.39) — якщо загін слабкий, герой сам добиває чемпіона
		if Time.get_ticks_msec() > t_help and not dungeon.enemies.is_empty() and Engine.get_process_frames() % 20 == 0:
			var en: Dictionary = dungeon.enemies[0]
			dungeon._damage_enemy(en, maxf(30.0, float(en.get("max", 100)) * 0.08), Vector2.ZERO)
		await tree.process_frame
	await tree.create_timer(1.0).timeout
	hud.close_overlay()
	var duel_ok := Lords.ready(Lords.active()[0])
	var tl2 := Lords.turn_in(king)
	Lords.st().done = maxi(int(Lords.st().done), 3)
	var kres := Lords.knight(king)
	Selftest.step("lords", lds.size() >= 2 and king.kind == "king" and talk_l != "" and not gres.has("err") and aerr == "" and not tl.is_empty() and derr == "" and duel_ok and not tl2.is_empty() and not kres.is_empty(),
		"двір: %s · доручення: %s · поєдинок: %s · лицарство: %s" % [lds.map(func(x): return Lords.full(x)), tl, str(duel_ok), kres])
	# родина
	Bonds.known("ariel").bond = 100.0
	plc.gold = int(plc.gold) + 1000
	var f_hp0 := Player.max_hp(plc)
	var f_atk0 := Player.atk(plc)
	var f_mp0 := Player.max_mp(plc)
	var f_crit0 := Player.crit(plc)
	var f_perr := Family.propose("ariel")
	var perk_ok := Player.max_hp(plc) > f_hp0 or Player.atk(plc) > f_atk0 or Player.max_mp(plc) > f_mp0 or Player.crit(plc) > f_crit0 or Family.gold_mul() > 1.0
	var lm_err := Family.can_marry_lord(king)
	var frng := RandomNumberGenerator.new()
	frng.seed = 3
	Family.born(Family.today(), frng)
	Family.born(Family.today(), frng)
	Family.st().kids[0].born = Family.today() - Family.HEIR_AGE * Family.DAYS_PER_YEAR
	hud.open_family()
	await tree.create_timer(0.5).timeout
	Selftest.shot(self, "49_family")
	hud.close_overlay()
	var f_name0 := str(Game.state.hero_name)
	var f_lvl0 := int(plc.lvl)
	var young_err := Family.can_heir(1)
	var f_heir := Family.take_heir(0)
	Selftest.step("family", f_perr == "" and perk_ok and lm_err != "" and young_err != "" and not f_heir.is_empty() and str(Game.state.hero_name) != f_name0 and int(plc.lvl) < f_lvl0 and not Family.married() and Family.st().dynasty.size() == 1,
		"%s · %s → %s, рівень %d → %d · %s" % [f_perr, f_name0, str(Game.state.hero_name), f_lvl0, int(plc.lvl), f_heir])
	plc.lvl = f_lvl0
	if town != null:
		town.leave()
		await tree.process_frame
	if OS.get_environment("ISEKAY_REVEALALL") == "1":
		reveal_all()
		var busiest: Dictionary = {}
		if not pol.P.armies.is_empty():
			busiest = wd.baronies[int(pol.P.armies[0].node)]
		for a in pol.P.armies:
			if not pol.is_demon(int(a.realm)) and not a.patrol:
				busiest = wd.baronies[int(a.node)]
				break
		if not busiest.is_empty():
			hero.position = Vector2(busiest.x + 0.5, busiest.y + 4.0) * CELL
		Game.state.minutes = float(Game.state.minutes) - fmod(float(Game.state.minutes), 1440.0) + 12 * 60
		_zoom_target = 0.9
		await tree.create_timer(1.5).timeout
		Selftest.shot(self, "15_armies")
		_realm_target = 1.0
		_zoom_target = 0.32
		await tree.create_timer(1.5).timeout
		Selftest.shot(self, "16_realms_after_90_days")
	Selftest.finish(tree)


## Пунктир запланованого шляху і мітка цілі.
class PathLayer extends Node2D:
	var world

	func _draw() -> void:
		var p: Array = world._path
		if p.is_empty():
			return
		var cell: float = world.CELL
		var t := Time.get_ticks_msec() / 1000.0
		var z: float = world.cam.zoom.x
		for i in range(0, p.size(), 2):
			var pt := (Vector2(p[i]) + Vector2(0.5, 0.5)) * cell
			draw_circle(pt, 2.2 / z * 1.6, Color(1, 0.9, 0.55, 0.85))
		var last := (Vector2(p[p.size() - 1]) + Vector2(0.5, 0.5)) * cell
		draw_arc(last, cell * (0.6 + 0.15 * sin(t * 5.0)), 0, TAU, 32, Color(1, 0.85, 0.4), 2.5 / z * 1.5, true)


## v0.28: стихії, порівняння речей, вкладки, сюжет, прохання, зграї, освітлення, легіон.
func _selftest_v28(tree: SceneTree, pl: Dictionary) -> void:
	var el_ok: bool = Elements.mul("fire", "spider")[0] > 1.5 and Elements.mul("fire", "salamander")[0] < 1.0 and Elements.of_skill({"id": "t_archmage_inferno", "name": "Пекло"}) == "fire" and Elements.of_skill({"id": "paladin_holy_strike", "name": "Святий удар"}) == "holy"
	var it_a := {"name": "А", "slot": "weapon", "rarity": 1, "lvl": 5, "atk": 20.0, "def": 0.0, "hp": 0.0, "mp": 0.0, "crit": 0.0, "speed": 0.0}
	var it_b := {"name": "Б", "slot": "weapon", "rarity": 1, "lvl": 5, "atk": 8.0, "def": 3.0, "hp": 0.0, "mp": 0.0, "crit": 0.0, "speed": 0.0}
	var cmp := Items.compare(it_a, it_b)
	var tip := Items.tooltip(it_a, it_b)
	hud.open_inventory()
	await tree.create_timer(0.3).timeout
	var tab0: String = hud._hero_tab
	hud._cycle_tab(1)
	await tree.create_timer(0.4).timeout
	var tab1: String = hud._hero_tab
	Selftest.shot(self, "28a_hero_tabs")
	hud._cycle_tab(1)
	await tree.create_timer(0.4).timeout
	var tab2: String = hud._hero_tab
	Selftest.shot(self, "28b_quests_empty")
	hud.close_overlay()
	Selftest.step("v28_ui", el_ok and cmp == "атака +12 · захист −3" and tip.contains("Проти") and tab0 == "inv" and tab1 == "skills" and tab2 == "quests",
		"стихії %s · «%s» · вкладки %s → %s → %s" % [el_ok, cmp, tab0, tab1, tab2])
	# сюжет
	Game.state.erase("saga")
	var lv0 := int(pl.lvl)
	pl.lvl = maxi(lv0, 20)
	var C0 := Saga.pending(pl)
	hud.open_saga_call(C0)
	await tree.create_timer(0.5).timeout
	Selftest.shot(self, "28c_saga_call")
	hud.close_overlay()
	saga_accept()
	var bt: Array = wd.baronies.filter(func(b): return not Defs.SETTLEMENT[b.type].services.is_empty())
	Saga.note("town", {"id": int(bt[0].id)})
	Saga.note("town", {"id": int(bt[0].id)})
	var one_town := Saga.value(C0.goals[0], pl)
	Saga.note("town", {"id": int(bt[1].id)})
	for k in 8:
		Saga.note("kill", {"kind": "goblin"})
	var r1 := Saga.ready(pl)
	var done1 := Saga.complete(pl)
	# швидко до Печаті
	for ci in Saga.CHAPTERS.size():
		if Saga.CHAPTERS[ci].id == "seal":
			Saga.st().ch = ci
	var C3 := Saga.pending(pl)
	saga_accept()
	var shards: Array = Saga.st().shards
	var goals := Nav.goals(wd)
	var has_main: bool = goals.any(func(g): return g.get("main", false))
	var sr := Saga.on_dungeon_cleared(int(shards[0]), false) if shards.size() == 3 else {}
	var attack := Saga.take_lord_attack()
	# прохання містян
	var town_b: Dictionary = bt[0]
	var board := Saga.board(wd, town_b, pl)
	var hunt: Array = board.filter(func(q): return q.kind == "hunt")
	var side_ok := true
	if not hunt.is_empty():
		Saga.take_side(hunt[0])
		for k in int(hunt[0].need):
			Saga.note("kill", {"kind": str(hunt[0].target)})
		side_ok = int(Saga.st().side_done) == 1
	else:
		side_ok = not board.is_empty()
	if not board.is_empty() and board.filter(func(q): return q.kind != "hunt").size() > 0:
		Saga.take_side(board.filter(func(q): return q.kind != "hunt")[0])
	hud.open_quests()
	await tree.create_timer(0.5).timeout
	Selftest.shot(self, "28d_quests")
	hud.close_overlay()
	hud.open_requests(town_b)
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "28e_requests")
	hud.close_overlay()
	hud.open_saga_shard(1, str(sr.get("lord", "…")))
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "28f_shard")
	hud.close_overlay()
	Selftest.step("v28_saga", not C0.is_empty() and one_town == 1 and r1 and str(done1.get("reward", "")) != "" and str(C3.get("id", "")) == "seal" and shards.size() == 3 and int(sr.get("shard", 0)) == 1 and attack == "shadow" and has_main and side_ok,
		"розділ «%s» → «%s» · осколки %s · напад: %s · ціль на трекері: %s · прохання: %s (%d на дошці)" % [C0.get("title", ""), C3.get("title", ""), shards, attack, has_main, side_ok, board.size()])
	# легіон Малдраґора й зграї на мапі
	var lg := Saga.spawn_legion(pol, wd, hero_cell(), "Чорний Легіон Малдраґора")
	Roamers.st().list = []
	Roamers.refill(wd, hero_cell())
	var rn := Roamers.list().size()
	var near_r: Dictionary = Roamers.list()[0] if rn > 0 else {}
	var hr := Roamers.send_hunters(wd, hero_cell(), int(pl.lvl))
	if not near_r.is_empty():
		near_r.x = hero_cell().x + 2.0
		near_r.y = hero_cell().y + 0.5
	hr.x = hero_cell().x - 2.0
	hr.y = hero_cell().y
	var z0 := _zoom_target
	_zoom_target = 3.0
	cam.zoom = Vector2.ONE * 3.0
	var hcc := Vector2i(hero_cell())
	reveal_cells([hcc.y * Defs.W + hcc.x + 2, hcc.y * Defs.W + hcc.x - 2], 255)
	await tree.create_timer(0.8).timeout
	Selftest.shot(self, "28g_roamers")
	var m0 := float(Game.state.minutes)
	Game.state.minutes = floorf(m0 / 1440.0) * 1440.0 + 23 * 60.0
	_zoom_target = 1.2
	cam.zoom = Vector2.ONE * 1.2
	await tree.create_timer(0.8).timeout
	Selftest.shot(self, "28h_night_lights")
	Game.state.minutes = floorf(m0 / 1440.0) * 1440.0 + 13 * 60.0
	await tree.create_timer(0.5).timeout
	Selftest.shot(self, "28i_cloud_shadows")
	Game.state.minutes = m0
	_zoom_target = z0
	if not lg.is_empty():
		hud.open_army_battle(lg)
		await tree.create_timer(0.4).timeout
		Selftest.shot(self, "28j_legion")
		hud.close_overlay()
	# справжній бій з генералом легіону (бот)
	var leg_ok := false
	if not lg.is_empty():
		pl.hp = Player.max_hp(pl)
		start_ambush(Saga.legion_fight(pl, lg), {"saga_legion": int(lg.id)})
		await tree.create_timer(0.8).timeout
		if dungeon != null:
			Selftest.shot(dungeon, "28k_legion_general")
		var t_end := Time.get_ticks_msec() + 45000
		while dungeon != null and Time.get_ticks_msec() < t_end:
			await tree.process_frame
		if dungeon != null:
			dungeon.leave(false)
			while dungeon != null:
				await tree.process_frame
		leg_ok = true
	Selftest.step("v28_map", rn > 0 and not hr.is_empty() and not lg.is_empty() and lg.get("saga", false) and leg_ok and lights != null,
		"зграй %d · мисливці: %s · легіон: %s · бій з генералом: %s (перемога %s) · комбо-ударів %d · ідеальних перекатів %d" % [rn, hr.get("name", "-"), lg.get("name", "-"), leg_ok, str(last_dungeon.get("cleared", false)), combo_total, perfect_total])
	Selftest.step("v28_combat", combo_total > 0, "третіх ударів комбо: %d, ідеальних перекатів: %d, ударів по слабкості (останній бій): %d" % [combo_total, perfect_total, int(last_dungeon.get("weak", 0))])
	Game.state.erase("saga")
	Roamers.st().list = []
	pl.lvl = lv0


## v0.29: музика автора інколи, вікна в підземеллі, поле бою за місцевістю, дім-локація, сумка й рюкзаки,
## 50+ розділів сюжету, родини правителів і політичні шлюби, час іде сам.
func _selftest_v29(tree: SceneTree, pl: Dictionary) -> void:
	# сумка
	var bm0 := Player.bag_max(pl)
	var old_bp = pl.gear.get("backpack")
	pl.gear.backpack = Items.backpack(2, int(pl.lvl))
	var bm1 := Player.bag_max(pl)
	var drops_bp := 0
	for i in 400:
		if str(Items.make("swordsman", 5).slot) == "backpack":
			drops_bp += 1
	# поле бою за місцевістю + вікно героя прямо в бою
	var bi := field_biome(Vector2i(hero_cell()))
	pl.hp = Player.max_hp(pl)
	start_ambush({"key": "wolf", "name": "Вовча зграя", "n": 3}, {})
	await tree.create_timer(0.9).timeout
	var field_ok: bool = dungeon != null and dungeon.L.has("field")
	if dungeon != null:
		Selftest.shot(dungeon, "29a_field_" + bi)
	hud.open_inventory()
	await tree.create_timer(0.4).timeout
	var dlg_ok: bool = hud.is_modal() and tree.paused
	if dungeon != null:
		Selftest.shot(dungeon, "29b_inventory_in_battle")
	hud.close_overlay()
	var t_end := Time.get_ticks_msec() + 40000
	while dungeon != null and Time.get_ticks_msec() < t_end:
		await tree.process_frame
	if dungeon != null:
		dungeon.leave(false)
		while dungeon != null:
			await tree.process_frame
	# інші біоми — генерація поля
	var biomes_ok := true
	for b2 in ["forest", "desert", "snow", "town", "swamp", "steppe", "mountain", "beach"]:
		var L2 := DungeonGen.generate(77, {"kind": "dungeon", "dtype": "goblin", "floor": 1, "floors": 1, "level": 5, "ambush": {"n": 3, "boss_kind": "wolf", "field": b2}})
		biomes_ok = biomes_ok and str(L2.get("field", "")) == b2 and L2.spawns.size() >= 1
	# дім як локація
	var tb: Dictionary = wd.baronies.filter(func(b): return Defs.SETTLEMENT[b.type].services.has("Маєтки"))[0]
	var had_house := not Estate.house().is_empty()
	if not had_house:
		Game.state.house = {"barony": int(tb.id), "lvl": 2, "annex": ["workshop", "lab"], "plots": [], "stash": [], "slept": -1}
	var hb: Dictionary = Domain.home_pseudo(wd)
	enter_place(hb, "home")
	await tree.create_timer(0.8).timeout
	var home_ok: bool = town != null and town.mode == "home" and town.buildings.size() >= 3
	Selftest.shot(town if town != null else self, "29c_home")
	var land_ok := true
	if not Estate.land().is_empty():
		enter_own(Estate.land())
		await tree.create_timer(0.8).timeout
		land_ok = town != null and town.mode == "land"
		Selftest.shot(town if town != null else self, "29d_land")
	if town != null:
		town.done = true
		town.queue_free()
		town = null
		visible = true
		_lab_cl.visible = true
		set_process(true)
		hud.set_town_mode(false)
		cam.make_current()
	if not had_house:
		Game.state.erase("house")
	if old_bp is Dictionary:
		pl.gear.backpack = old_bp
	else:
		pl.gear.backpack = null
	# сюжет 50+
	var types_ok := true
	for C in Saga.CHAPTERS:
		for g in C.goals:
			Saga.value(g, pl)
			types_ok = types_ok and Saga.hint(g, pl) != ""
	Selftest.step("v29_battle_home_bag", field_ok and dlg_ok and biomes_ok and home_ok and land_ok and bm1 == bm0 + 12 and drops_bp > 0 and drops_bp < 40,
		"поле «%s»: %s · вікно в бою: %s · біоми: %s · дім: %s · землі: %s · сумка %d → %d з рюкзаком · рюкзаків у луті %d/400" % [bi, field_ok, dlg_ok, biomes_ok, home_ok, land_ok, bm0, bm1, drops_bp])
	# живий світ: родини правителів, шлюби, двір
	var fam_n := 0
	var kids_n := 0
	for S in pol.P.realms:
		if S.dead or pol.is_demon(S.id):
			continue
		var f := pol.family(S.id)
		if not f.spouse.is_empty():
			fam_n += 1
		kids_n += f.kids.size()
	var d0 := int(pol.P.day)
	for k in 200:
		pol.tick(d0 + 1 + k)
	var wed := 0
	var births := 0
	for e in pol.P.chronicle:
		var tx := str(e.get("text", "")) if e is Dictionary else str(e)
		if tx.contains("Політичний шлюб") or tx.contains("одружується") or tx.contains("бере за чоловіка"):
			wed += 1
		if tx.contains("поповнення"):
			births += 1
	Game.state.day_ticked = int(pol.P.day)
	Game.state.minutes = float(pol.P.day) * 1440.0 + 12 * 60.0
	hud.open_kingdoms()
	await tree.create_timer(0.5).timeout
	Selftest.shot(self, "29e_kingdom_family")
	hud.close_overlay()
	Selftest.step("v29_world", fam_n > 0 and kids_n > 0 and Saga.CHAPTERS.size() >= 50 and types_ok,
		"подружжя у %d правителів, дітей %d · за 200 днів: шлюбів %d, народжень %d · розділів сюжету %d · підказки для всіх цілей: %s" % [fam_n, kids_n, wed, births, Saga.CHAPTERS.size(), types_ok])


## v0.30: аватар «Бога», сім Великих підземель, городина, інтер'єр дому, нове місто.
func _selftest_v30(tree: SceneTree, pl: Dictionary) -> void:
	var god_prev := Origin.hero_art(true, true, "god", true)
	var god_real := Origin.hero_art(true, true, "god")
	var gids := Great.ids()
	var tb: Dictionary = wd.baronies.filter(func(b): return Defs.SETTLEMENT[b.type].services.has("Таверна"))[0]
	var rum := Great.rumor(wd, pol, tb, pl)
	var arts_ok := true
	for did in gids:
		arts_ok = arts_ok and not Great.art(int(did)).is_empty() and wd.dungeons[int(did)].has("great")
	var crops_ok: bool = Estate.CROPS.has("wheat") and not Estate.CROPS.moonflower.get("wild", false) and Crafts.MEALS.has("lumi_borscht")
	# інтер'єр дому
	var had_house := not Estate.house().is_empty()
	if not had_house:
		Game.state.house = {"barony": int(tb.id), "lvl": 3, "annex": ["library", "workshop", "lab"], "plots": [{"crop": "wheat", "day": 0}, {"crop": "pumpkin", "day": 0}], "stash": [], "slept": -1}
	var hb: Dictionary = Domain.home_pseudo(wd)
	enter_place(hb, "interior")
	await tree.create_timer(0.8).timeout
	var int_ok: bool = town != null and town.mode == "interior" and town.buildings.any(func(x): return x.name == "Ліжко")
	Selftest.shot(town if town != null else self, "30a_house_interior")
	enter_place(hb, "home")
	await tree.create_timer(0.8).timeout
	Selftest.shot(town if town != null else self, "30b_home_yard")
	var big: Array = wd.baronies.filter(func(b): return b.type == "capital")
	enter_place(big[0] if not big.is_empty() else hb, "town")
	await tree.create_timer(0.8).timeout
	var town_ok: bool = town != null and town.walled and town.props.size() > 4
	Selftest.shot(town if town != null else self, "30c_capital")
	if town != null:
		town.done = true
		town.queue_free()
		town = null
		visible = true
		_lab_cl.visible = true
		set_process(true)
		hud.set_town_mode(false)
		cam.make_current()
	if not had_house:
		Game.state.erase("house")
	Selftest.step("v30_content", god_prev.contains("god_") and god_real.contains("goblin") and gids.size() == 7 and rum != "" and arts_ok and crops_ok and int_ok and town_ok,
		"аватар бога: %s → %s · Великих підземель %d · плітка: «%s» · городина: %s · інтер'єр: %s · столиця з мурами: %s" % [god_prev.get_file(), god_real.get_file(), gids.size(), rum, crops_ok, int_ok, town_ok])


## v0.31: прибудови з дією, бібліотека, робочий стіл, усі ремесла в домі, продаж лише на ринку, прокрутка пітомців.
## v0.32: застрягання в домі, город, справжні поселення на мапі, титули, баронства, загони, мапа з наближенням.
func _selftest_v32(tree: SceneTree, pl: Dictionary) -> void:
	var tb: Dictionary = wd.baronies.filter(func(b): return Defs.SETTLEMENT[b.type].services.has("Ринок"))[0]
	var old_h = Game.state.get("house")
	Game.state.house = {"barony": int(tb.id), "lvl": 2, "annex": ["coop"], "plots": [], "stash": [], "slept": -1}
	enter_place(tb, "interior")
	await tree.create_timer(0.6).timeout
	var spawn_ok: bool = town != null and town._free(town.hero.position)
	enter_place(tb, "home")
	await tree.create_timer(0.6).timeout
	var garden_ok := false
	if town != null:
		for bd in town.buildings:
			if bd.name == "Город":
				garden_ok = town._walkable_tile(bd.rect.position + Vector2i(1, 1))
	if old_h is Dictionary:
		Game.state.house = old_h
	else:
		Game.state.erase("house")
	# поселення на мапі
	if Domain.towns().is_empty():
		Domain.found(wd, Vector2i(int(tb.x), int(tb.y)), true)
	var t0: Dictionary = Domain.towns()[0]
	var on_map: bool = wd.barony_at(Vector2i(int(t0.x), int(t0.y))).get("cell", -1) != int(t0.y) * Defs.W + int(t0.x) and wd.walkable(Vector2i(int(t0.x), int(t0.y)))
	enter_own(t0)
	await tree.create_timer(0.7).timeout
	var land_big: bool = town != null and town.mode == "land" and town.W >= 46
	Selftest.shot(town if town != null else self, "32a_own_land")
	enter_place(Domain.pseudo(wd, t0), "manor")
	await tree.create_timer(0.7).timeout
	var manor_names: Array = town.buildings.map(func(x): return x.name) if town != null else []
	var manor_ok: bool = manor_names.has("Стіл управителя") and manor_names.has("Ліжко") and town._free(town.hero.position)
	Selftest.shot(town if town != null else self, "32b_manor")
	if town != null:
		town.done = true
		town.queue_free()
		town = null
		visible = true
		_lab_cl.visible = true
		set_process(true)
		hud.set_town_mode(false)
		cam.make_current()
	# титули, баронства, нові поселення
	Domain.add_merit(1000)
	var g0 := Domain.grant_next(true)
	for i in 2:
		var near := Vector2i(int(t0.x) + 6 + i * 5, int(t0.y) + 3)
		Domain.found(wd, near, true)
	Domain.grant_next(true)
	var nb0: int = Domain.st().baronies.size()
	if Domain.towns().size() >= 3 and nb0 < 2:
		Domain.new_barony(Domain.towns()[Domain.towns().size() - 1])
	Domain.grant_next(true)
	var titles_ok: bool = g0 == "" and int(Domain.st().title) == 3 and Domain.st().baronies.size() >= 2 and not Domain.st().duchies.is_empty()
	for i in 5:
		Domain.daily(pol)
	# загін на допомогу державі, потім — повернути командування
	Army.st().troops["knights"] = 40
	var sd := maxi(0, Domain.side())
	var se := Domain.send_retinue(Vector2i(hero_cell()), "aid", sd)
	var band: Dictionary = Domain.st().bands[Domain.st().bands.size() - 1] if not Domain.st().bands.is_empty() else {}
	for i in 3:
		Domain.bands_day(pol)
	var cmd := Domain.take_command(band) if not band.is_empty() else ""
	var army_ok: bool = se == "" and not band.is_empty() and Army.count() > 0
	hud.open_domain("towns")
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "32c_domain")
	hud.open_domain("army")
	await tree.create_timer(0.3).timeout
	Selftest.shot(self, "32d_domain_army")
	hud.close_overlay()
	hud.open_world_map()
	await tree.create_timer(0.4).timeout
	var zoomed := false
	for n in (hud._overlay.find_children("*", "", true, false) if is_instance_valid(hud._overlay) else []):
		if n.has_method("center_on"):
			n.center_on(Vector2(float(t0.x), float(t0.y)), 6.0)
			zoomed = n.zoom > 5.0
	await tree.create_timer(0.3).timeout
	Selftest.shot(self, "32e_worldmap_zoom")
	hud.close_overlay()
	Army.st().troops = {}
	# v0.33: землі й дім — окремо від міст, на вільній ділянці королівства
	var oh = Game.state.get("house")
	Game.state.house = {"barony": int(tb.id), "lvl": 1, "annex": [], "plots": [], "stash": [], "slept": -1}
	var hc := Domain.home_cell()
	var apart := hc.x >= 0 and not Domain.near_city(wd, hc) and int(wd.barony_at(hc).get("owner", -1)) == int(tb.owner)
	for T in Domain.towns():
		if Domain.near_city(wd, Vector2i(int(T.x), int(T.y))):
			apart = false
	enter_place(Domain.home_pseudo(wd), "home")
	await tree.create_timer(0.6).timeout
	var home_map: bool = town != null and town.mode == "home" and town.b.has("own_home")
	Selftest.shot(town if town != null else self, "33a_home_apart")
	if town != null:
		town.leave()
	await tree.create_timer(0.3).timeout
	var back_map: bool = town == null
	if oh is Dictionary:
		Game.state.house = oh
	else:
		Game.state.erase("house")
	Selftest.step("v33_apart", apart and home_map and back_map, "дім %s, далеко від міст: %s · дім як локація: %s · вихід на мапу: %s" % [hc, apart, home_map, back_map])
	Selftest.step("v32_domain", spawn_ok and garden_ok and on_map and land_big and manor_ok and titles_ok and army_ok and zoomed,
		"появу вдома вільно: %s · город прохідний: %s · поселення на мапі: %s · землі великі: %s · садиба: %s · титул %s, баронств %d, герцогств %d · загін: %s / %s · мапа наближена: %s" % [spawn_ok, garden_ok, on_map, land_big, manor_names, Domain.title_name(), Domain.st().baronies.size(), Domain.st().duchies.size(), se, cmd, zoomed])


func _selftest_v31(tree: SceneTree, pl: Dictionary) -> void:
	var tb: Dictionary = wd.baronies.filter(func(b): return Defs.SETTLEMENT[b.type].services.has("Ринок"))[0]
	var had_house := not Estate.house().is_empty()
	var old_h = Game.state.get("house")
	Game.state.house = {"barony": int(tb.id), "lvl": 4, "annex": ["library", "coop", "apiary", "training", "kennel", "cellar", "workshop"], "plots": [], "stash": [], "slept": -1}
	var h := Estate.house()
	var migrated: bool = not h.annex.has("workshop")
	var g0 := int(pl.gold)
	var acts: Array = []
	for k in ["coop", "apiary", "training", "cellar"]:
		acts.append(Estate.annex_action(k))
	var again := Estate.annex_action("coop")
	var book := Estate.read_book("heroes")
	var book2 := Estate.read_book("cook")
	var acts_ok: bool = int(pl.gold) > g0 and again.contains("вже") and book.begins_with("📕") and book2.contains("вже")
	hud.open_office(tb, "house")
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "31a_office")
	hud.open_library(tb)
	await tree.create_timer(0.3).timeout
	Selftest.shot(self, "31b_library")
	hud.open_sell(tb)
	await tree.create_timer(0.3).timeout
	Selftest.shot(self, "31c_market_sell")
	hud.close_overlay()
	enter_place(tb, "interior")
	await tree.create_timer(0.7).timeout
	var names: Array = town.buildings.map(func(x): return x.name) if town != null else []
	Selftest.shot(town if town != null else self, "31d_interior")
	enter_place(tb, "home")
	await tree.create_timer(0.7).timeout
	var yard: Array = town.buildings.map(func(x): return x.name) if town != null else []
	Selftest.shot(town if town != null else self, "31e_yard")
	if town != null:
		town.done = true
		town.queue_free()
		town = null
		visible = true
		_lab_cl.visible = true
		set_process(true)
		hud.set_town_mode(false)
		cam.make_current()
	var unique := true
	for n in names:
		if yard.has(n):
			unique = false
	var crafts_in: bool = names.has("Верстак") and names.has("Ювелірний стіл") and names.has("Алхімічний стіл") and names.has("Кухонна піч") and names.has("Робочий стіл")
	var yard_ok: bool = not yard.has("Скриня") and not yard.has("Кухня") and yard.has("Курник") and yard.has("Город")
	var r0 := Guild.rank_i(Guild.state())
	if old_h is Dictionary:
		Game.state.house = old_h
	else:
		Game.state.erase("house")
	Selftest.step("v31_home", migrated and acts_ok and crafts_in and yard_ok and unique and r0 >= 0,
		"міграція: %s · дії: %s · книга: «%s» · у домі: %s · на подвір'ї: %s · без повторів: %s" % [migrated, acts, book, names, yard, unique])


## v0.34: будівлі з рівнями (міграція дублікатів), квартали земель, шахти й ліси, населення (народження, набір),
## військо від населення, посади з кандидатами, орден, гільдії, герої, двори держав ШІ; мапа володінь і статистика.
func _selftest_v34(tree: SceneTree, pl: Dictionary) -> void:
	var tb: Dictionary = wd.baronies.filter(func(b): return Defs.SETTLEMENT[b.type].services.has("Ринок"))[0]
	# міграція: ["farm", "farm", "tavern"] → {"farm": 2, "tavern": 1}
	var mt := {"bld": ["farm", "farm", "tavern"], "pop": 10}
	Domain._fill(mt)
	var mig_ok: bool = int(mt.lv.get("farm", 0)) == 2 and int(mt.lv.get("tavern", 0)) == 1 and mt.bld.count("farm") == 1
	if Domain.towns().is_empty():
		Domain.found(wd, Vector2i(int(tb.x) + 4, int(tb.y) + 3), true)
	var d := Domain.st()
	d.title = maxi(int(d.title), 2)
	var t0: Dictionary = Domain.towns()[0]
	Domain.set_cur(int(t0.id))
	t0.tier = maxi(int(t0.tier), 2)
	t0.pop = 120
	t0.food = 400
	t0.wood = 3000
	t0.stone = 3000
	pl.gold = int(pl.gold) + 60000
	var n0 := Domain.lots_used(t0)
	var e1 := Estate.build_land("tavern") if Domain.lvl(t0, "tavern") == 0 else ""
	var lv_t := Domain.lvl(t0, "tavern")
	var e2 := Estate.build_land("tavern")
	var up_ok: bool = e1 == "" and e2 == "" and Domain.lvl(t0, "tavern") == lv_t + 1 and Domain.lots_used(t0) <= n0 + 1
	for k in ["houses", "farm", "sawmill", "quarry", "market", "chapel", "smithy", "barracks", "granary", "walls", "guild_adv", "guild_thief", "guild_trade", "order_hall"]:
		Domain.set_lvl(t0, k, maxi(Domain.lvl(t0, k), 2))
	Domain.set_lvl(t0, "mine", 2)
	Domain.set_lvl(t0, "hunter", 1)
	Domain.set_lvl(t0, "fishery", 1)
	# посади: найняти сенешаля й маршала
	var c0n := Orgs.candidates("steward").size()
	var h1 := Orgs.hire("steward", 0)
	var h2 := Orgs.hire("marshal", 0)
	var court_ok: bool = c0n == 3 and h1 == "" and h2 == "" and Orgs.office_bonus("steward") > 0.0
	var fo := Orgs.found_order() if Orgs.ensure().order.is_empty() else ""
	var p0 := int(t0.pop)
	var births := 0
	for i in 40:
		Domain.daily(pol)
		births += int(t0.st.get("births", 0))
	for i in 3:
		Orgs._new_hero("order", 1000 + i)
	var levy := Domain.levy_cap(t0)
	var guild_ok: bool = not Orgs.guild("adv").is_empty() and int(Orgs.guild("trade").members) > 3 and Orgs.trade_bonus() > 0.0
	var ai_ok: bool = pol.P.get("orgs", {}).size() >= 1
	var pop_ok: bool = births > 0 and t0.has("m") and int(t0.m.get("days", 0)) > 0
	Selftest.step("v34_domain", mig_ok and up_ok and court_ok and fo == "" and pop_ok and levy > 5 and guild_ok and ai_ok and Orgs.ensure().heroes.size() >= 3,
		"міграція %s · рівні %s (%s/%s) · двір %s [%s|%s] · орден «%s» · жителів %d → %d, народилось %d · набір %d · гільдії %s · дворів ШІ %d · героїв %d" % [mig_ok, up_ok, e1, e2, court_ok, h1, h2, fo,
		p0, int(t0.pop), births, levy, guild_ok, pol.P.get("orgs", {}).size(), Orgs.ensure().heroes.size()])
	# сцени: землі з кварталами, подвір'я, дім усередині
	enter_own(t0)
	await tree.create_timer(0.8).timeout
	var zones_ok: bool = town != null and town.zones.size() == 5 and town.buildings.any(func(x): return x.get("kind", "") == "mine")
	var uniq := true
	if town != null:
		var seen := {}
		for bd in town.buildings:
			if seen.has(bd.name):
				uniq = false
			seen[bd.name] = true
	if town != null:
		town.cam.zoom = Vector2(0.62, 0.62)
		town.cam.position = Vector2(town.W, town.H) * town.TILE * 0.5
		town.cam.reset_smoothing()
	await tree.create_timer(0.4).timeout
	Selftest.shot(town if town != null else self, "34a_land_zones")
	if town != null:
		town.cam.zoom = Vector2(1.2, 1.2)
		town.cam.position = Vector2(town.W * 0.82, town.H * 0.45) * town.TILE
		town.cam.reset_smoothing()
	await tree.create_timer(0.4).timeout
	Selftest.shot(town if town != null else self, "34b_land_forest_mine")
	var old_h = Game.state.get("house")
	Game.state.house = {"barony": int(tb.id), "lvl": 3, "annex": ["coop", "apiary", "training", "kennel", "library"], "plots": [], "stash": [], "slept": -1}
	enter_place(tb, "home")
	await tree.create_timer(0.7).timeout
	var yard_ok: bool = town != null and town._free(town.hero.position) and town.buildings.any(func(x): return x.name == "Город")
	if town != null:
		town.cam.zoom = Vector2(0.85, 0.85)
		town.cam.position = Vector2(town.W, town.H) * town.TILE * 0.5
		town.cam.reset_smoothing()
	await tree.create_timer(0.4).timeout
	Selftest.shot(town if town != null else self, "34c_yard")
	enter_place(tb, "interior")
	await tree.create_timer(0.7).timeout
	var int_ok: bool = town != null and town._free(town.hero.position) and town.walls_in.size() == 4
	# усі меблі досяжні: від брами можна дійти до дверей кожного
	var reach := true
	if town != null:
		for bd in town.buildings:
			if not _town_reach(town, Vector2i(town.W / 2, town.H - 2), bd.door):
				reach = false
				print("[v34] недосяжно: ", bd.name)
		town.cam.zoom = Vector2(1.05, 1.05)
		town.cam.position = Vector2(town.W, town.H) * town.TILE * 0.5
		town.cam.reset_smoothing()
	await tree.create_timer(0.4).timeout
	Selftest.shot(town if town != null else self, "34d_interior")
	if old_h is Dictionary:
		Game.state.house = old_h
	else:
		Game.state.erase("house")
	if town != null:
		town.done = true
		town.queue_free()
		town = null
		visible = true
		_lab_cl.visible = true
		set_process(true)
		hud.set_town_mode(false)
		cam.make_current()
	hud.open_domain_map()
	await tree.create_timer(0.6).timeout
	Selftest.shot(self, "34e_domain_map")
	for tab in ["stats", "court", "orders", "heroes", "world"]:
		hud.open_domain(tab)
		await tree.create_timer(0.4).timeout
		Selftest.shot(self, "34f_" + tab)
	hud.open_office({}, "land")
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "34g_office")
	hud.close_overlay()
	Selftest.step("v34_scenes", zones_ok and uniq and yard_ok and int_ok and reach, "квартали %s · без дублікатів %s · подвір'я %s · кімнати %s · усе досяжне %s" % [zones_ok, uniq, yard_ok, int_ok, reach])


## Пошук шляху по клітинках сцени (для перевірки, що меблі й будівлі досяжні).
func _town_reach(t: Town, a: Vector2i, b: Vector2i) -> bool:
	var seen := {a: true}
	var q: Array = [a]
	while not q.is_empty():
		var c: Vector2i = q.pop_front()
		if c.distance_to(b) <= 1.0:
			return true
		for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + dd
			if not seen.has(n) and t._walkable_tile(n):
				seen[n] = true
				q.append(n)
	return false


## v0.35: сюжетна чи випадкова подія чекає — показати вікно з вибором, щойно герой на мапі й нічого не відкрито.
func _event_check() -> void:
	var pend: Array = Paths.st().pending
	if pend.is_empty() or Game.selftest:
		return
	if hud.is_modal() or dungeon != null or town != null:
		return
	hud.open_path_event(str(pend[0]))


## v0.35: шляхи (досвід, рівні, перки, навички), дипломатія, змови, торговий дім, контракт, претензії, сюжетні події,
## нагороди й вершини; вікно «Престол» з усіма розділами і вікно події.
func _selftest_v35(tree: SceneTree, pl: Dictionary) -> void:
	Ventures.bind(pol)
	var s := Paths.st()
	pl.gold = int(pl.gold) + 50000
	if Domain.towns().is_empty():
		var tb0: Dictionary = wd.baronies.filter(func(b): return Defs.SETTLEMENT[b.type].services.has("Ринок"))[0]
		Domain.found(wd, Vector2i(int(tb0.x) + 4, int(tb0.y) + 3), true)
	Domain.st().title = maxi(int(Domain.st().title), 2)
	# шляхи
	s.focus = "trade"
	Paths.gain("war", 300)
	Paths.gain("intrigue", 500)
	var lv_ok := Paths.level("war") >= 2
	var t1 := Paths.take("war", 0, 0)
	var t2 := Paths.take("war", 0, 2)  # має відмовити: спершу «Логістика»
	var t3 := Paths.take("war", 0, 1)
	Paths.take("intrigue", 0, 0)
	Paths.take("intrigue", 0, 1)
	Paths.take("intrigue", 0, 2)
	var perks_ok: bool = t1 == "" and t2 != "" and t3 == "" and Paths.bonus("army_cap") > 0.0 and Paths.skill("mar") > 4
	# дипломатія: держава, що не воює з сюзереном і не демони
	var tid := -1
	for S in pol.P.realms:
		var id := int(S.id)
		if not bool(S.dead) and not pol.is_demon(id) and id != Domain.side() and (Domain.side() < 0 or not pol.at_war(id, Domain.side())):
			tid = id
			break
	var g := Ventures.gift(tid)
	var op1 := Ventures.opinion(tid)
	Ventures.envoy(tid)
	Paths.st().opinion[str(tid)] = 75
	var tp := Ventures.trade_pact(tid)
	var dip_ok: bool = g == "" and op1 >= 10 and tp == ""
	# торговий дім
	var cities := Ventures.shop_cities(wd, Vector2i(hero_cell()))
	var bs := Ventures.buy_shop("brewery", cities[0])
	var bs2 := Ventures.buy_shop("smithy", cities[1 % cities.size()])
	# змови: компромат і претензія (форсуємо прогрес)
	var sc1 := Ventures.start_scheme("hook", tid)
	var sc2 := Ventures.start_scheme("claim", tid)
	for sc in s.schemes:
		sc.prog = float(sc.diff) - 0.1
	var ct := Ventures.sign_contract(pol, tid)
	var dc := Ventures.set_doctrine("cavalry")
	var g0 := int(pl.gold)
	for i in 3:
		for m in Paths.daily(pol):
			print("[v35] ", m)
	var trade_ok: bool = bs == "" and bs2 == "" and Paths.stat("trade_earned") > 0 and int(pl.gold) > g0
	var sch_ok: bool = sc1 == "" and Paths.stat("schemes_ok") + (1 if s.hooks.has(tid) else 0) >= 1
	# претензія: вимагати маєток (компромат або прихильність 75)
	var claim_res := "нема претензії"
	var n_towns := Domain.towns().size()
	if not s.claims.is_empty():
		claim_res = Ventures.press_claim(pol, int(s.claims[0]), false)
	var claim_ok: bool = claim_res == "" and Domain.towns().size() == n_towns + 1 or claim_res.contains("Титул") or claim_res == "нема претензії"
	# сюжет
	s.pending.clear()
	s.ev_day = -99
	var ev := PathsData.next_story(s)
	var story_ok: bool = str(ev.get("id", "")) == "trade_1"
	s.pending.append(str(ev.get("id", "")))
	hud.open_path_event(str(ev.get("id", "")))
	await tree.create_timer(0.5).timeout
	Selftest.shot(self, "35a_event")
	hud.close_overlay()
	var res := PathsData.choose(str(ev.get("id", "")), 0)
	story_ok = story_ok and int(s.story.get("trade", 0)) == 1 and res != ""
	var rnd := PathsData.random_event(s)
	var aw := Paths._check_awards()
	var award_ok: bool = s.awards.has("merchant_seal") and s.awards.has("first_blood") == (Paths.stat("battles") >= 1)
	Selftest.step("v35_paths", lv_ok and perks_ok and dip_ok and trade_ok and sch_ok and claim_ok and story_ok and award_ok and ct == "" and dc == "" and not rnd.is_empty(),
		"рівні %s · перки %s (%s/%s/%s) · дипломатія %s (%s, %d) · торгівля %s (%s/%s, %d💰) · змови %s · претензія «%s» · контракт «%s» · сюжет %s → %s · нагороди %s %s · вершина «%s» %d%%" % [
		lv_ok, perks_ok, t1, t2, t3, dip_ok, tp, op1, trade_ok, bs, bs2, Paths.stat("trade_earned"), sch_ok, claim_res, ct, story_ok, res, award_ok, aw, "merchant", int(Paths.peak_value("merchant") * 100)])
	for tab in ["char", "paths", "peaks", "diplo", "intrigue", "trade", "war", "awards", "story"]:
		if tab == "paths":
			ThroneUI.sel_path = "war"
		hud.open_throne(tab)
		await tree.create_timer(0.45).timeout
		Selftest.shot(self, "35b_" + tab)
	hud.close_overlay()
	Selftest.step("v35_ui", true, "Престол: 9 розділів")


## v0.36: плавання на власний острів (з гавані) і назад (з острова до найближчих гаваней).
func sail_island(from: Dictionary) -> String:
	if not Island.owned():
		return "Острова в тебе ще немає."
	var p := Player.ensure(Game.state)
	var fare := Island.fare_from(from)
	if int(p.gold) < fare:
		return "Квиток на острів — %d 💰." % fare
	p.gold = int(p.gold) - fare
	var days := Island.days_from(from)
	Game.state.minutes = float(Game.state.minutes) + days * 1440.0
	_land_at(Vector2(Island.landing(wd)) + Vector2(0.5, 1.6))
	hud.banner("🏝️ %s" % Island.name_of(), "Пливли %.1f дн.%s. Чайки вже чекають на пристані." % [days, " за %d 💰" % fare if fare > 0 else " власним кораблем"])
	return ""


func sail_from_island(to: Dictionary) -> String:
	var p := Player.ensure(Game.state)
	var land := Island.landing(wd)
	var fare := 0 if Travel.has_ship() else int(Travel.fare(Vector2(int(to.x) - land.x, int(to.y) - land.y).length(), true))
	if int(p.gold) < fare:
		return "Рибалки довезуть за %d 💰." % fare
	p.gold = int(p.gold) - fare
	var days := Travel.voyage_days(Vector2(int(to.x) - land.x, int(to.y) - land.y).length())
	Game.state.minutes = float(Game.state.minutes) + days * 1440.0
	_land_at(Vector2(int(to.x) + 0.5, int(to.y) + 2.6))
	hud.banner("⛵ %s" % to.name, "Пливли з острова %.1f дн." % days)
	return ""


func _land_at(start: Vector2) -> void:
	_path.clear()
	if town != null:
		town.leave()
	hud.close_overlay()
	if not wd.walkable(Vector2i(start)):
		var base := start
		for d in [Vector2(0, -1.0), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(1, 1), Vector2(-1, 1), Vector2(0, -2), Vector2(2, 0), Vector2(-2, 0)]:
			if wd.walkable(Vector2i(base + d)):
				start = base + d
				break
	hero.position = start * CELL
	cam.position = hero.position
	cam.reset_smoothing()
	_last_cell = Vector2i(-1, -1)
	_reveal(true)
	_update_location(true)
	_tick_days()
	hud.set_clock(Game.time_text(Game.state.minutes))
	hud.set_player(Player.short(Player.ensure(Game.state)))
	Audio.sfx("sail")



## v0.36: острів через подію → село, плавання, нові поселення й Острівне королівство; жива економіка (ціни, торгівля,
## каравани), нескінченні амбіції, панель швидких дій і нова торгова вкладка Престолу.
func _selftest_v36(tree: SceneTree, pl: Dictionary) -> void:
	Ventures.bind(pol)
	pl.gold = int(pl.gold) + 60000
	Selftest.shot(self, "36a_actionbar")
	# острів
	var isle_ok := Island.cx >= 0 and Island.on_island(wd, Vector2i(Island.cx, Island.cy))
	Paths.st().pending.append("r_island")
	var g_keep := int(pl.gold)
	pl.gold = 500
	var res := PathsData.choose("r_island", 0)
	var offer_ok := Island.offered() and not Island.owned()
	pl.gold = g_keep + Island.PRICE
	var buy_e := Island.buy(wd)
	var own_ok := offer_ok and buy_e == "" and Island.owned() and Island.towns(wd).size() == 1
	var hb: Dictionary = Travel.harbors(wd)[0]
	var se := sail_island(hb)
	await tree.create_timer(0.6).timeout
	var on_ok := Island.on_island(wd, Vector2i(hero_cell()))
	_zoom_target = 1.4
	await tree.create_timer(0.8).timeout
	Selftest.shot(self, "36b_island_map")
	var lc := Island.landing(wd)
	var e2 := ""
	for off in [Vector2i(4, 2), Vector2i(-4, 2), Vector2i(3, -3), Vector2i(-3, -3), Vector2i(5, 0), Vector2i(-5, 0)]:
		if Island.towns(wd).size() >= 3:
			break
		var n0 := Island.towns(wd).size()
		e2 = Domain.found(wd, lc + off, true)
		if Island.towns(wd).size() == n0:
			continue
	for t in Island.towns(wd):
		t.pop = 60
	if Island.towns(wd).is_empty():
		Selftest.step("v36_island_economy", false, "немає острівних поселень: купівля «%s», власник %s, офер %s, золото %d, e2 «%s», центр (%d,%d)" % [buy_e, Island.owned(), Island.offered(), int(pl.gold), e2, Island.cx, Island.cy])
		return
	var pk := Island.proclaim(wd)
	var king_ok: bool = pk == "" and bool(Island.st().get("king", false)) and int(Domain.st().title) >= 3
	var t0: Dictionary = Island.towns(wd)[0]
	enter_own(t0)
	await tree.create_timer(0.8).timeout
	Selftest.shot(town if town != null else self, "36c_island_village")
	if town != null:
		town.done = true
		town.queue_free()
		town = null
		visible = true
		_lab_cl.visible = true
		set_process(true)
		hud.set_town_mode(false)
		cam.make_current()
	hud.open_town_panel(t0)
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "36d_island_panel")
	hud.close_overlay()
	var back := sail_from_island(hb)
	await tree.create_timer(0.3).timeout
	# економіка
	for i in 4:
		Economy.daily(pol)
	var mk: Dictionary = {}
	var gk := ""
	for b0 in Economy.markets(wd).filter(func(b): return b.type in ["city", "capital", "town"]):
		for g in Economy.GOODS:
			if int(Economy.market(wd, b0)[g]) >= 20:
				mk = b0
				gk = g
				break
		if gk != "":
			break
	var p0 := Economy.price(wd, mk, gk)
	var eb := Economy.buy(wd, mk, gk, 10)
	var p1 := Economy.price(wd, mk, gk)
	var got := Economy.sell(wd, mk, gk, 10)
	var econ_ok: bool = p0 > 0 and eb == "" and got > 0 and Economy.st().m.size() > 50
	var cb := Economy.buy_caravan(wd, mk)
	var cv: Dictionary = Economy.st().cvs[0] if not Economy.st().cvs.is_empty() else {}
	Economy.caravans_day(pol)
	var started: bool = not cv.is_empty() and int(cv.to) >= 0
	if started:
		cv.eta = int(pol.P.day)
		Economy.caravans_day(pol)
	var cv_ok: bool = cb == "" and (not started or int(cv.trips) >= 1 or not Economy.st().cvs.has(cv))
	# амбіції — нескінченні рівні
	var t_before := Paths.amb_tier("islander")
	Paths._check_awards()
	var amb_ok: bool = Paths.amb_tier("islander") > t_before or Paths.peak_value("islander") > 0.5
	Selftest.step("v36_island_economy", isle_ok and own_ok and se == "" and on_ok and king_ok and back == "" and econ_ok and cv_ok and amb_ok,
		"острів (%d,%d) %s · подія «%s» · пливли «%s» · на острові %s · поселень %d («%s») · королівство «%s» %s · назад «%s» · ціна %d→%d, купівля «%s», продаж %d · караван «%s» рейс %s · амбіція %d→%d" % [
		Island.cx, Island.cy, isle_ok, res, se, on_ok, Island.towns(wd).size(), e2, pk, king_ok, back, p0, p1, eb, got, cb, started, t_before, Paths.amb_tier("islander")])
	for tab in ["market", "prices", "caravans", "shops"]:
		ThroneUI.sel_trade = tab
		hud.open_throne("trade")
		await tree.create_timer(0.45).timeout
		Selftest.shot(self, "36e_trade_" + tab)
	hud.open_throne("peaks")
	await tree.create_timer(0.45).timeout
	Selftest.shot(self, "36f_ambitions")
	hud.open_throne("char")
	await tree.create_timer(0.45).timeout
	Selftest.shot(self, "36g_char")
	hud.close_overlay()



## v0.37: двір і династія (гості, посади, освіта дітей), покроковий бій армій, 8 підземель острова,
## захоплення шахт і підземель, контракти власної гільдії.
func _selftest_v37(tree: SceneTree, pl: Dictionary) -> void:
	Ventures.bind(pol)
	pl.gold = int(pl.gold) + 80000
	var isle: Array = Holdings.isle_dungeons(wd)
	var isle_ok: bool = isle.size() == 2 and isle.all(func(d): return Island.on_island(wd, Vector2i(int(d.x), int(d.y))))
	if not Island.owned():
		Island.grant(wd)
	# захоплення: шахта й підземелля острова
	var mine_d: Dictionary = isle.filter(func(d): return Holdings.is_mine(d))[0] if isle.any(func(d): return Holdings.is_mine(d)) else isle[0]
	var dun_d: Dictionary = isle.filter(func(d): return not Holdings.is_mine(d))[0]
	var c0 := Holdings.capture(dun_d)  # має відмовити: не зачищено
	pl.cleared.append(int(mine_d.id))
	pl.cleared.append(int(dun_d.id))
	var c1 := Holdings.capture(mine_d)
	var c2 := Holdings.capture(dun_d)
	var tr0 := int(Domain.st().treasury)
	for i in 6:
		Holdings.daily(pol)
	var hold_ok: bool = c0 != "" and c1 == "" and c2 == "" and int(Domain.st().treasury) > tr0 and Holdings.held(int(mine_d.id)).get("mined", 0) > 0
	# своя гільдія: контракт на зачистку
	var t0: Dictionary = Domain.towns()[0]
	Domain.set_lvl(t0, "guild_adv", 2)
	Orgs.guild("adv").members = 30
	var n_cl: int = pl.cleared.size()
	var iss := Holdings.issue("clear")
	for ct in Holdings.st().contracts:
		ct.due = int(pol.P.day)
	var msgs := Holdings.daily(pol)
	var guild_ok: bool = iss == "" and Holdings.st().contracts.is_empty() and msgs.size() >= 1
	# двір: гості, запрошення, посада, освіта дитини, генерал
	Court.st().guest_day = -99
	var gs_n := Court.guests().size()
	var inv := Court.invite(0)
	var cid := int(Court.st().list[Court.st().list.size() - 1].id) if not Court.st().list.is_empty() else -1
	var ap := Court.appoint(cid, "steward")
	Family.st().kids.append({"name": "Тестовенко", "female": false, "born": int(Game.state.day_ticked) - 100, "talent": ["📚", "читає все"]})
	var kid: Dictionary = Family.st().kids[Family.st().kids.size() - 1]
	Court.set_focus(kid, "int")
	var inv2 := Court.invite(0) if not Court.guests().is_empty() else "нема"
	var cid2 := int(Court.st().list[Court.st().list.size() - 1].id)
	var tt := Court.set_tutor(kid, cid2)
	for i in 5:
		Court.daily(pol)
	var court_ok: bool = gs_n >= 2 and inv == "" and ap == "" and Orgs.ensure().offices.has("steward") and int(Court.edu(kid).xp) > 0 and tt == ""
	Selftest.step("v37_court_holds", isle_ok and hold_ok and guild_ok and court_ok,
		"острів: %d підземель %s · захоплення «%s»/«%s»/«%s» · скарбниця %d→%d · гільдія «%s» %s · гості %d, запрошення «%s», посада «%s», наставник «%s», освіта %d" % [
		isle.size(), isle_ok, c0, c1, c2, tr0, int(Domain.st().treasury), iss, msgs, gs_n, inv, ap, tt, int(Court.edu(kid).xp)])
	hud.open_throne("court")
	await tree.create_timer(0.45).timeout
	Selftest.shot(self, "37a_court")
	hud.open_throne("holds")
	await tree.create_timer(0.45).timeout
	Selftest.shot(self, "37b_holds")
	hud.open_dungeon(isle[0])
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "37c_isle_dungeon")
	hud.close_overlay()
	# покроковий бій
	var rid := -1
	for S in pol.P.realms:
		if not bool(S.dead) and not pol.is_demon(int(S.id)):
			rid = int(S.id)
			break
	Army.st().troops = {"militia": 60, "archers": 40, "knights": 20, "mages": 8}
	var a := {"id": 99999, "name": "Тестова армія", "realm": rid, "size": 2600.0, "morale": 1.0}
	hud.open_tactics(a)
	await tree.create_timer(0.6).timeout
	var tac: Tactics = null
	for ch in hud._overlay.get_children():
		if ch is Tactics:
			tac = ch
	if tac != null:
		tac.click(tac.units[0].pos)
		await tree.create_timer(0.3).timeout
	Selftest.shot(self, "37d_tactics")
	var units0: int = tac.units.size() if tac != null else 0
	var size0 := float(a.size)
	if tac != null:
		tac.auto_resolve()
	await tree.create_timer(0.5).timeout
	var tac_ok: bool = units0 >= 6 and float(a.size) < size0 and not hud.is_modal()
	Selftest.step("v37_tactics", tac_ok, "стеків %d · ворог %d → %d · вікно закрито %s" % [units0, int(size0), int(a.size), not hud.is_modal()])
	hud.close_overlay()



## v0.38: живі герої (гільдії, загони, квести), події Темряви, анімешні назви, вікна «Герої» й «Загрози».
func _selftest_v38(tree: SceneTree, _pl: Dictionary) -> void:
	var anime := 0
	for b in wd.baronies:
		for root in ["ґа", "мура", "яма", "сато", "-но-", "дзі", "сава", "міне", "ґава", "бара", "тані", "хама"]:
			if str(b.name).contains(root):
				anime += 1
				break
	var names_ok := anime > wd.baronies.size() / 2
	pol._dk_init()
	var d0 := int(pol.P.day)
	for k in ["next_king", "next_break", "next_dragon", "next_rift", "next_moon", "next_offensive"]:
		pol.P[k] = d0 + 1
	var seq0 := int(pol.P.get("seq", 0))
	for i in 60:
		pol.tick(d0 + 1 + i)
	var kings_out: bool = pol.P.kings.any(func(k): return int(k.army) >= 0 or not k.alive)
	var events_ok: bool = kings_out and pol.P.chronicle.any(func(e): return str(e.text).contains("ПРОРИВ")) and pol.P.chronicle.any(func(e): return str(e.text).contains("Древній дракон")) \
		and pol.P.chronicle.any(func(e): return str(e.text).contains("Кривавий місяць")) and pol.P.chronicle.any(func(e): return str(e.text).contains("ВЕЛИКИЙ НАСТУП"))
	var alive: Array = pol.P.heroes.filter(func(h): return h.alive)
	var guilded := alive.filter(func(h): return int(h.get("guild", -1)) >= 0).size()
	var partied := alive.filter(func(h): return int(h.get("lead", -1)) >= 0).size()
	var quests := 0
	for h in pol.P.heroes:
		quests += int(h.get("quests", 0))
	var heroes_ok := alive.size() >= 26 and guilded >= alive.size() / 3 and quests > 0
	Selftest.step("v38_living_world", names_ok and events_ok and heroes_ok,
		"анімешних назв %d/%d · героїв %d (у гільдіях %d, у загонах %d, квестів %d) · розломів %d · подій +%d" % [anime, wd.baronies.size(), alive.size(), guilded, partied, quests, pol.P.rifts.size(), int(pol.P.seq) - seq0])
	hud.open_heroes()
	await tree.create_timer(0.45).timeout
	Selftest.shot(self, "38a_heroes")
	hud.open_heroes("party")
	await tree.create_timer(0.35).timeout
	Selftest.shot(self, "38b_parties")
	hud.open_threats()
	await tree.create_timer(0.45).timeout
	Selftest.shot(self, "38c_threats")
	hud.close_overlay()
	var a0: Array = pol.P.armies.filter(func(a): return pol.is_demon(int(a.realm)))
	if not a0.is_empty():
		Nav.follow("army", int(a0[0].id))
	var fg := Nav.follow_goal(wd)
	Selftest.step("v38_follow", a0.is_empty() or not fg.is_empty(), str(fg.get("name", "—")))
	_update_near()
	armies_layer.queue_redraw()
	await tree.create_timer(0.3).timeout
	Selftest.shot(self, "38d_map")
	Game.state.erase("nav_follow")



# ---------------------------------------------------------------- v0.39: вільне плавання на власному кораблі

var sailing := false
var _sea_d := 0.0


func _walk_ok(c: Vector2i) -> bool:
	if sailing:
		return wd.in_bounds(c) and not Defs.is_land(wd.terrain_at(c))
	return wd.walkable(c)


## Найближча вода біля порту — туди ставимо корабель.
func _water_near(c: Vector2i, r: int = 5) -> Vector2:
	var best := Vector2(-1, -1)
	var bd := 1e9
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var q := c + Vector2i(dx, dy)
			if wd.in_bounds(q) and not Defs.is_land(wd.terrain_at(q)):
				var d := Vector2(dx, dy).length()
				if d < bd:
					bd = d
					best = Vector2(q) + Vector2(0.5, 0.5)
	return best


## Клітинка суші поруч з кораблем (для висадки) або (-1,-1).
func _land_spot() -> Vector2i:
	var c := Vector2i(hero_cell())
	var best := Vector2i(-1, -1)
	var bd := 9.0
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var q := c + Vector2i(dx, dy)
			if wd.walkable(q):
				var d := Vector2(dx, dy).length()
				if d < bd:
					bd = d
					best = q
	return best


func set_sail(from: Dictionary) -> String:
	if not Travel.has_ship():
		return "Спершу потрібен власний корабель (Верф)."
	var w := _water_near(Vector2i(int(from.x), int(from.y)))
	if w.x < 0:
		return "Тут немає води, де пришвартувати корабель."
	_path.clear()
	if town != null:
		town.leave()
	hud.close_overlay()
	sailing = true
	Game.state.sailing = true
	if Travel.riding():
		Travel.toggle_ride()
	hero.position = w * CELL
	hero.boat = true
	cam.position = hero.position
	cam.reset_smoothing()
	_last_cell = Vector2i(-1, -1)
	_reveal(true)
	_update_location(true)
	Audio.sfx("sail")
	hud.banner("⛵ Вільне плавання", "«%s» піднімає вітрила! WASD або клік — куди пливти, E біля берега — зійти." % Travel.ship().name)
	return ""


func try_land() -> String:
	var q := _land_spot()
	if q.x < 0:
		return "Довкола лише хвилі. Підпливи ближче до берега."
	sailing = false
	Game.state.sailing = false
	hero.boat = false
	_path.clear()
	hero.position = (Vector2(q) + Vector2(0.5, 0.5)) * CELL
	_last_cell = Vector2i(-1, -1)
	_reveal(true)
	_update_location(true)
	Audio.sfx("door")
	hud.toast("⚓ Ти зійшов(ла) на берег. Корабель чекатиме в найближчій гавані.", Color("#bfe6ff"))
	return ""


## Пригоди в морі: щодесятка клітинок — шанс піратів чи знахідки.
func _sea_tick(dist: float) -> void:
	_sea_d += dist
	if _sea_d < 18.0:
		return
	_sea_d = 0.0
	Travel.st().voyages = int(Travel.st().get("voyages", 0)) + 1
	if Game.selftest or hud.is_modal():
		return
	var r := randf()
	var p := Player.ensure(Game.state)
	if r < 0.07 and int(p.lvl) >= 3:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var ghost := randf() < 0.25
		_path.clear()
		hero.moving = false
		Audio.sfx("cannon")
		hud.banner("🏴‍☠️ Абордаж!", "%s! Захищай палубу." % ("Корабель-привид" if ghost else "Пірати"))
		start_ambush(Travel.pirate_fight(ghost, rng), Travel.pirate_loot(ghost))
	elif r < 0.15:
		var g := randi_range(20, 120)
		p.gold = int(p.gold) + g
		hud.toast("🌊 У воді плаває пляшка з запискою й %d 💰. Записка: «Допоможіть, я застряг в ісекаї». Знайомо." % g, Color("#bfe6ff"))



## v0.39: острів за 100к (квест), більший острів з 1 підземеллям і шахтою, супутники протилежної статі,
## вільне плавання, знахідки авантюристів — на склад найближчого поселення.
func _selftest_v39(tree: SceneTree, pl: Dictionary) -> void:
	# супутники
	var g := str(Bonds.st().gender)
	var bad: Array = []
	for id in Bonds.all_ids():
		if Bonds.allowed(id) and id != "bulk" and str(Bonds.L(id).get("gender", "f")) == g:
			bad.append(id)
	var comp_ok: bool = bad.is_empty() and Bonds.allowed("bulk")
	# острів: розмір і підземелля
	var isle_cells := 0
	if Island.comp_id >= 0:
		isle_cells = int(wd.comp_sizes[Island.comp_id])
	var isle: Array = Holdings.isle_dungeons(wd)
	var mines := isle.filter(func(d): return Holdings.is_mine(d)).size()
	var isle_ok: bool = isle_cells >= 500 and isle.size() == 2 and mines == 1
	# склад: знахідки йдуть у найближче поселення
	if Domain.towns().is_empty():
		Domain.found(wd, Vector2i(hero_cell()), true)
	var tw: Dictionary = Domain.towns()[0] if not Domain.towns().is_empty() else {}
	var wh0: int = Domain.warehouse(tw).size() if not tw.is_empty() else 0
	var dg: Dictionary = {}
	for d in wd.dungeons:
		if not Holdings.is_mine(d) and not d.final and str(d.type) != "hellgate" and not bool(d.get("isle", false)):
			dg = d
			break
	if not pl.cleared.has(int(dg.id)):
		pl.cleared.append(int(dg.id))
	pl.gold = int(pl.gold) + 5000
	Holdings.capture(dg)
	var hd := Holdings.held(int(dg.id))
	hd.lvl = 5
	Holdings.st().auto_sell = false
	for i in 60:
		Holdings.daily(pol)
		hd.lost_day = -1
	var wh1: int = Domain.warehouse(Domain.nearest_town(Vector2i(int(dg.x), int(dg.y)))).size() if not tw.is_empty() else 0
	var store_ok: bool = Domain.store_cap(tw, "food") >= 1000000 and wh1 > 0 and Holdings.st().loot.is_empty()
	# вільне плавання
	var had_ship := Travel.has_ship()
	if not had_ship:
		pl.gold = int(pl.gold) + Travel.SHIP_COST
		Travel.buy_ship()
	var hb: Dictionary = Travel.harbors(wd)[0]
	var se := set_sail(hb)
	await tree.create_timer(0.4).timeout
	var at_sea := sailing and not Defs.is_land(wd.terrain_at(Vector2i(hero_cell())))
	var p0 := hero_cell()
	var tgt := Vector2i(p0)
	for k in range(2, 12):
		for d in [Vector2i(k, 0), Vector2i(-k, 0), Vector2i(0, k), Vector2i(0, -k)]:
			if _walk_ok(Vector2i(p0) + d) and tgt == Vector2i(p0):
				tgt = Vector2i(p0) + d
	_path = [tgt]
	await tree.create_timer(1.6).timeout
	var moved := hero_cell().distance_to(p0) > 0.8
	Selftest.shot(self, "39a_sailing")
	# доплисти до берега й зійти
	var land_e := "немає берега"
	for k in 200:
		if _land_spot().x >= 0:
			land_e = try_land()
			break
		var dir := (Vector2(hb.x, hb.y) - hero_cell()).normalized()
		var np := hero.position + dir * CELL * 0.5
		if _walk_ok(Vector2i(np / CELL)):
			hero.position = np
		else:
			break
	var landed := not sailing and wd.walkable(Vector2i(hero_cell()))
	_update_near()
	Selftest.step("v39_island_ship_store", comp_ok and isle_ok and store_ok and se == "" and at_sea and moved and land_e == "" and landed,
		"супутники ок %s (погані %s) · острів %d кл., підземель %d (шахт %d) · склад %d → %d · море «%s» %s, рух %s, висадка «%s» %s" % [comp_ok, bad, isle_cells, isle.size(), mines, wh0, wh1, se, at_sea, moved, land_e, landed])
	hud.open_throne("holds")
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "39b_warehouses")
	hud.close_overlay()
	if not had_ship:
		Travel.st().erase("ship")



## v0.40: квести гільдії за рангами (на F — збір), довший ріст, складніші бої, гумор.
func _selftest_v40(tree: SceneTree, pl: Dictionary) -> void:
	var g := Guild.state()
	var pts0 := int(g.points)
	var keep_active: Array = g.active.duplicate(true)
	g.registered = true
	g.points = 0
	g.active = []
	g.boards = {}
	var hb: Dictionary = wd.baronies[wd.start_barony]
	var bf: Array = Guild.board(wd, hb)
	var gathers := bf.filter(func(q): return q.type == "gather" and Guild.can_take(q)).size()
	var f_clear := bf.filter(func(q): return q.type == "clear" and Guild.can_take(q)).size()
	# здати збір трав
	var q: Dictionary = bf.filter(func(x): return x.type == "gather")[0]
	Guild.accept(q)
	var parts := str(q.target).split(":")
	match parts[0]:
		"herb":
			Estate.herbs(pl)[parts[1]] = int(Estate.herbs(pl).get(parts[1], 0)) + int(q.need)
		"fish":
			if not (pl.get("fish") is Dictionary):
				pl.fish = {}
			pl.fish[parts[1]] = int(pl.fish.get(parts[1], 0)) + int(q.need)
		"ore":
			pl.ore[parts[1]] = int(pl.ore.get(parts[1], 0)) + int(q.need)
	var rdy := Guild.ready(g.active[0])
	var have0 := Guild.have_of(q)
	var txt := Guild.turn_in(0)
	var turn_ok := rdy and txt != "" and Guild.have_of(q) == have0 - int(q.need)
	var slow_ok := Guild.RANK_POINTS[1] >= 100 and Guild.rank_i(g) == 0
	var mig := Guild._migrate_points(80) == Guild.RANK_POINTS[2]
	var hard_ok := Difficulty.mul("hp") >= 1.6 * float(Difficulty.cur().hp) - 0.01
	g.points = 0
	g.boards = {}
	hud.open_guild(hb)
	await tree.create_timer(0.5).timeout
	Selftest.shot(self, "40a_guild_f_rank")
	hud.close_overlay()
	g.points = maxi(pts0, Guild.RANK_POINTS[2])
	g.active = keep_active
	g.boards = {}
	Selftest.step("v40_guild_ranks_hard", gathers >= 3 and f_clear == 0 and turn_ok and slow_ok and mig and hard_ok,
		"F-збір %d, F-зачисток %d · здано «%s» · ранги %s · міграція 80 → %d · складність hp ×%.2f" % [gathers, f_clear, txt, str(Guild.RANK_POINTS), Guild._migrate_points(80), Difficulty.mul("hp")])



## v0.41: зграї під квести на полювання, «Розшукується», гнізда, легендарні SS/SSS.
func _selftest_v41(tree: SceneTree, pl: Dictionary) -> void:
	var g := Guild.state()
	var keep_pts := int(g.points)
	var keep_active: Array = g.active.duplicate(true)
	g.registered = true
	g.active = []
	g.boards = {}
	g.points = Guild.RANK_POINTS[1]
	var hb: Dictionary = wd.baronies[wd.start_barony]
	var bd: Array = Guild.board(wd, hb)
	var bounty: Array = bd.filter(func(q): return q.has("bounty") and Guild.can_take(q))
	var nest: Array = bd.filter(func(q): return str(q.name).begins_with("🪺"))
	var q: Dictionary = bounty[0] if not bounty.is_empty() else bd.filter(func(x): return x.type == "hunt")[0]
	Guild.accept(q)
	var aq: Dictionary = g.active[0]
	var pk := Roamers.pack_of(aq)
	var pack_ok := not pk.is_empty() and str(pk.kind) == str(aq.target) and Vector2(float(pk.x), float(pk.y)).distance_to(Vector2(hb.x, hb.y)) < 22.0
	var goal_ok := Nav.goals(wd).any(func(x): return str(x.name).contains("зграя на мапі"))
	# бій зі зграєю: лише потрібні монстри
	var info := Events.ambush_info(Roamers.fight(pk), wd)
	var gen := DungeonGen.generate(7, {"level": 5, "dtype": info.dtype, "ambush": info.ambush, "floors": 1})
	var pure_ok: bool = not gen.spawns.is_empty() and gen.spawns.all(func(sp): return str(sp.kind) == str(aq.target))
	# виконали — зграя зникає
	aq.have = int(aq.need)
	Roamers.sync_quests(wd)
	var gone_ok := Roamers.pack_of(aq).is_empty()
	# легендарні ранги
	g.points = Guild.RANK_POINTS[7]
	g.boards = {}
	var bl: Array = Guild.board(wd, hb)
	var ss := bl.filter(func(x): return int(x.get("rank", 0)) == 7).size()
	var sss := bl.filter(func(x): return int(x.get("rank", 0)) == 8).size()
	var ranks_ok: bool = Guild.RANKS.size() == 9 and Guild.rank_name(g) == "SS" and ss >= 1 and sss >= 1
	g.boards = {}
	g.points = Guild.RANK_POINTS[1]
	g.active = []
	Guild.accept(q)
	Roamers.refill(wd, hero_cell())
	var pk2 := Roamers.pack_of(g.active[0])
	if not pk2.is_empty():
		cam.position = Vector2(float(pk2.x), float(pk2.y)) * CELL
		hero.position = (Vector2(float(pk2.x), float(pk2.y)) + Vector2(-4, 0)) * CELL
		armies_layer.queue_redraw()
	await tree.create_timer(0.5).timeout
	Selftest.shot(self, "41a_quest_pack")
	hud.open_guild(hb)
	await tree.create_timer(0.4).timeout
	Selftest.shot(self, "41b_board")
	hud.close_overlay()
	g.active = keep_active
	g.points = maxi(keep_pts, Guild.RANK_POINTS[2])
	g.boards = {}
	Roamers.sync_quests(wd)
	Selftest.step("v41_quest_packs_legend", pack_ok and goal_ok and pure_ok and gone_ok and ranks_ok and not nest.is_empty(),
		"зграя %s «%s» (%s) · у трекері %s · чистий бій %s (%d ворогів) · зникла %s · SS %d, SSS %d, ранг %s · розшукується %d, гнізд %d" % [pack_ok, pk.get("name", "—"), pk.get("kind", "—"), goal_ok, pure_ok, gen.spawns.size(), gone_ok, ss, sss, Guild.rank_name(g), bounty.size(), nest.size()])
