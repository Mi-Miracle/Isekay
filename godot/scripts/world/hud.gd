## Інтерфейс поверх мапи: картка місця, годинник, міні-мапа, підказки, банери регіонів,
## мапа світу (M), пауза (Esc), вікна поселень і підземель, екран генерації світу.
class_name Hud
extends CanvasLayer

var world  # world.gd
var _root: Control
var _loading: Control
var _load_bar: ProgressBar
var _load_text: Label
var _loc_title: Label
var _loc_sub: Label
var _loc_info: Label
var _clock: Label
var _fps: Label
var _prompt: Label
var _tracker: Label
var _sel_slot := 0
var _banner: VBoxContainer
var _banner_title: Label
var _banner_sub: Label
var _toasts: VBoxContainer
var minimap: TextureRect
var _mini_marks: Control
var _overlay: Control
var map_mat: ShaderMaterial
var _hints: Label
var _stam: ProgressBar
var _speech: PanelContainer
var _sp_icon: Label
var _sp_name: Label
var _sp_text: Label
var _sp_q: Array = []
var _sp_t := 0.0
var _stam_fill: StyleBoxFlat
var _inv_slot := ""      # вибраний слот у вікні спорядження (фільтр сумки)
var _inv_sel := -1       # вибрана річ у сумці
var _pstat: Label
var _quests: Label
var _town_mode := false
var _news: PanelContainer
var _news_box: VBoxContainer


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = Game.theme
	add_child(_root)
	_build_hud()
	_build_actionbar()
	_build_loading()


# ---------------------------------------------------------------- loading

func _build_loading() -> void:
	_loading = ColorRect.new()
	(_loading as ColorRect).color = Color("#140d26")
	_loading.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_loading)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.position = Vector2(-360, -110)
	v.custom_minimum_size = Vector2(720, 0)
	v.add_theme_constant_override("separation", 16)
	_loading.add_child(v)
	var t := Game.make_label("Створюємо Дивосвіт", 52, Color("#fff3fa"), 14, Game.title_font)
	t.add_theme_color_override("font_outline_color", Color("#7a1e5c"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	_load_bar = ProgressBar.new()
	_load_bar.custom_minimum_size = Vector2(720, 26)
	_load_bar.max_value = 1.0
	_load_bar.show_percentage = false
	v.add_child(_load_bar)
	_load_text = Game.make_label("…", 22, Color("#ffd6ec"), 6)
	_load_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_load_text)
	var g := Game.make_label(Defs.GODDESS_LINES.pick_random(), 18, Color(1, 0.95, 0.8, 0.8), 4)
	g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(g)


func set_loading(frac: float, text: String) -> void:
	if _loading:
		_load_bar.value = frac
		_load_text.text = text


func hide_loading() -> void:
	if _loading:
		var tw := create_tween()
		tw.tween_property(_loading, "modulate:a", 0.0, 0.6)
		tw.tween_callback(_loading.queue_free)
		_loading = null


# ---------------------------------------------------------------- hud

func _panel(pos_preset: int) -> PanelContainer:
	var p := PanelContainer.new()
	p.set_anchors_preset(pos_preset)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(p)
	return p


func _build_hud() -> void:
	var card := _panel(Control.PRESET_TOP_LEFT)
	card.position = Vector2(16, 16)
	card.custom_minimum_size = Vector2(380, 0)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 2)
	card.add_child(cv)
	_loc_title = Game.make_label("", 26, Game.C_GOLD, 6)
	_loc_sub = Game.make_label("", 17, Color("#ffd6ec"), 4)
	_loc_info = Game.make_label("", 16, Color(1, 1, 1, 0.85), 4)
	for l in [_loc_title, _loc_sub, _loc_info]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 344
		cv.add_child(l)

	var clock := _panel(Control.PRESET_TOP_RIGHT)
	clock.custom_minimum_size = Vector2(400, 0)
	_place(clock, 1.0, 0.0, Vector2(-16 - 400, 16), Vector2(400, 40))
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override("separation", 0)
	clock.add_child(cvb)
	_clock = Game.make_label("", 20, Color.WHITE, 4)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cvb.add_child(_clock)
	_pstat = Game.make_label("", 16, Color("#ffe6f2"), 3)
	_pstat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cvb.add_child(_pstat)
	_stam = ProgressBar.new()
	_stam.custom_minimum_size = Vector2(360, 10)
	_stam.show_percentage = false
	_stam.max_value = 1.0
	_stam.step = 0.001
	_stam.tooltip_text = "⚡ Стаміна: Shift — біг. Відновлюється, коли йдеш кроком чи стоїш."
	var sbg := StyleBoxFlat.new()
	sbg.bg_color = Color(0, 0, 0, 0.45)
	sbg.set_corner_radius_all(4)
	var sfg := StyleBoxFlat.new()
	sfg.bg_color = Color("#7dffb0")
	sfg.set_corner_radius_all(4)
	_stam.add_theme_stylebox_override("background", sbg)
	_stam.add_theme_stylebox_override("fill", sfg)
	_stam_fill = sfg
	var srow := HBoxContainer.new()
	srow.alignment = BoxContainer.ALIGNMENT_CENTER
	srow.add_child(Game.make_label("⚡", 14, Color("#7dffb0"), 2))
	srow.add_child(_stam)
	cvb.add_child(srow)

	_fps = Game.make_label("", 14, Color(1, 1, 1, 0.7), 3)
	_root.add_child(_fps)
	_place(_fps, 1.0, 0.0, Vector2(-120, 70), Vector2(100, 24))

	# міні-мапа
	var mm := _panel(Control.PRESET_BOTTOM_RIGHT)
	mm.custom_minimum_size = Vector2(300, 214)
	_place(mm, 1.0, 1.0, Vector2(-16 - 336, -16 - 230), Vector2(336, 230))
	minimap = TextureRect.new()
	minimap.custom_minimum_size = Vector2(300, 206)
	minimap.stretch_mode = TextureRect.STRETCH_SCALE
	minimap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	minimap.mouse_filter = Control.MOUSE_FILTER_STOP
	minimap.tooltip_text = "Клік — відкрити мапу світу (M)"
	minimap.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			open_world_map())
	mm.add_child(minimap)
	_mini_marks = MiniMarks.new()
	_mini_marks.hud = self
	_mini_marks.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mini_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.add_child(_mini_marks)

	_tracker = Game.make_label("", 17, Color("#ffe27a"), 4)
	_tracker.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(_tracker)
	_place(_tracker, 1.0, 0.0, Vector2(-16 - 900, 104), Vector2(900, 28))

	_prompt = Game.make_label("", 24, Color.WHITE, 8)
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.position = Vector2(-500, -150)
	_prompt.size = Vector2(1000, 40)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_prompt)

	_hints = Game.make_label("WASD — рух · Shift — біг · ЛКМ — іти сюди · E — дія · I — спорядження · B — навички · H — дім · L — землі · U — серця · F — родина · C — клан · M — мапа (ПКМ — мітка) · N — до цілі · V — інша ціль · G — рибалка/трави · Tab — держави · K — королівства · J — хроніка · X — верхи · T — чекати день · F5 — зберегти · F10 — чіти · Esc — меню", 15, Color(1, 1, 1, 0.75), 4)
	_hints.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_hints.position = Vector2(18, -34)
	_hints.visible = false   # підказки керування — у меню паузи («⌨️ Керування»)
	_root.add_child(_hints)

	_news = PanelContainer.new()
	_news.mouse_filter = Control.MOUSE_FILTER_STOP
	_news.tooltip_text = "J — уся хроніка"
	_news.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			open_chronicle())
	_root.add_child(_news)
	_place(_news, 0.0, 1.0, Vector2(16, -64 - 150), Vector2(560, 150))
	_news.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_news_box = VBoxContainer.new()
	_news_box.add_theme_constant_override("separation", 2)
	_news.add_child(_news_box)
	_news.visible = false

	_quests = Game.make_label("", 15, Color("#ffe6a8"), 4)
	_quests.position = Vector2(20, 140)
	_quests.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_quests)

	_banner = VBoxContainer.new()
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.position = Vector2(-600, 150)
	_banner.custom_minimum_size = Vector2(1200, 0)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.modulate.a = 0.0
	_root.add_child(_banner)
	_banner_title = Game.make_label("", 50, Color("#fff3fa"), 14, Game.title_font)
	_banner_title.add_theme_color_override("font_outline_color", Color("#5b1747"))
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub = Game.make_label("", 21, Color("#ffe6a8"), 6)
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner.add_child(_banner_title)
	_banner.add_child(_banner_sub)

	# бульбашка реплік супутників і Люмі (не блокує гру)
	_speech = PanelContainer.new()
	_speech.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color(0.09, 0.05, 0.14, 0.9)
	ssb.border_color = Color("#ffd6ec")
	ssb.set_border_width_all(2)
	ssb.set_corner_radius_all(16)
	ssb.content_margin_left = 16
	ssb.content_margin_right = 18
	ssb.content_margin_top = 10
	ssb.content_margin_bottom = 12
	_speech.add_theme_stylebox_override("panel", ssb)
	_root.add_child(_speech)
	_place(_speech, 0.5, 1.0, Vector2(-430, -350), Vector2(860, 90))
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 14)
	_speech.add_child(sh)
	_sp_icon = Game.make_label("", 44, Color.WHITE, 2)
	_sp_icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sh.add_child(_sp_icon)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 2)
	sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh.add_child(sv)
	_sp_name = Game.make_label("", 17, Game.C_GOLD, 3)
	_sp_text = Game.make_label("", 19, Color.WHITE, 3)
	_sp_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sp_text.custom_minimum_size.x = 740
	sv.add_child(_sp_name)
	sv.add_child(_sp_text)
	_speech.visible = false
	_speech.modulate.a = 0.0

	_toasts = VBoxContainer.new()
	_toasts.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_toasts.position = Vector2(16, 200)
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_toasts)


## Прив'язка до кута/краю екрана з явними відступами.
func _place(c: Control, ax: float, ay: float, pos: Vector2, sz: Vector2) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = pos.x
	c.offset_top = pos.y
	c.offset_right = pos.x + sz.x
	c.offset_bottom = pos.y + sz.y


func set_location(title: String, sub: String, info: String) -> void:
	_loc_title.text = title
	_loc_sub.text = sub
	_loc_info.text = info


func set_town_mode(on: bool) -> void:
	_town_mode = on
	_news.visible = not on and _news_box.get_child_count() > 0
	_hints.text = "WASD — рух · ЛКМ — іти сюди · E — увійти / поговорити · I — спорядження · H — дім · L — землі · U — серця · F — родина · C — клан · Esc або брама — вийти" if on else "WASD — рух · Shift — біг · ЛКМ — іти сюди · E — дія · I — спорядження · B — навички · H — дім · L — землі · U — серця · F — родина · C — клан · M — мапа · Tab — держави · K — королівства · J — хроніка · T — чекати день · F5 — зберегти · Esc — меню"


func update_news(entries: Array) -> void:
	for c in _news_box.get_children():
		c.queue_free()
	_news.visible = not entries.is_empty()
	var head := Game.make_label("📜 Хроніка Дивосвіту  (J)", 15, Game.C_GOLD, 3)
	_news_box.add_child(head)
	for e in entries:
		var l := Game.make_label("День %d · %s" % [int(e.day) + 1, e.text], 14, world._news_color(e.type), 3)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 524
		l.max_lines_visible = 2
		_news_box.add_child(l)


## Смужка стаміни (0..1); tired — видихся, біг недоступний, поки не відновиться 30%.
func set_stamina(frac: float, tired: bool) -> void:
	if _stam == null:
		return
	_stam.value = frac
	_stam_fill.bg_color = Color("#ff8a7a") if tired else (Color("#ffd36e") if frac < 0.35 else Color("#7dffb0"))


func set_player(text: String) -> void:
	_pstat.text = text


func set_clock(text: String) -> void:
	_clock.text = text + Weather.tag() + (" · 🌕🩸" if world != null and world.pol != null and world.pol.blood_moon() else "")


func set_tracker(text: String) -> void:
	if _tracker != null:
		_tracker.text = text


func set_prompt(text: String) -> void:
	_prompt.text = text


func banner(title: String, sub: String) -> void:
	_banner_title.text = title
	_banner_sub.text = sub
	var tw := create_tween()
	tw.tween_property(_banner, "modulate:a", 1.0, 0.6)
	tw.tween_interval(2.8)
	tw.tween_property(_banner, "modulate:a", 0.0, 1.0)
	_banner.visible = true


func toast(text: String, col: Color = Color.WHITE, duration: float = 3.5) -> void:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Game.make_label(text, 17, col, 4)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 470
	p.add_child(l)
	_toasts.add_child(p)
	while _toasts.get_child_count() > 4:
		_toasts.get_child(0).free()
	var tw := p.create_tween()
	tw.tween_interval(duration)
	tw.tween_property(p, "modulate:a", 0.0, 0.8)
	tw.tween_callback(p.queue_free)


## Репліка (або діалог) у бульбашці внизу: [{who, icon, gender, text}]. Кожна ще й озвучується.
func speech(lines: Array) -> void:
	_sp_q.append_array(lines)
	if _sp_t <= 0.0:
		_next_speech()


func _next_speech() -> void:
	if _sp_q.is_empty():
		_sp_t = 0.0
		var tw := create_tween()
		tw.tween_property(_speech, "modulate:a", 0.0, 0.4)
		tw.tween_callback(func(): _speech.visible = _sp_t > 0.0)
		return
	var L: Dictionary = _sp_q.pop_front()
	var lumi := str(L.who) in ["Люмі", "Богиня Люмі"]
	if L.get("quiet", false):
		_sp_icon.text = str(L.get("icon", "💬"))
		_sp_name.text = "Стосунки в загоні"
		_sp_text.text = str(L.text)
		_speech.visible = true
		_sp_t = 2.5
		return
	_sp_icon.text = str(L.get("icon", "💬"))
	_sp_name.text = str(L.who)
	_sp_name.add_theme_color_override("font_color", Color("#ffb3dd") if lumi else Game.C_GOLD)
	(_speech.get_theme_stylebox("panel") as StyleBoxFlat).border_color = Color("#ff9ad5") if lumi else Color("#ffe6a8")
	_sp_text.text = str(L.text)
	_speech.visible = true
	create_tween().tween_property(_speech, "modulate:a", 1.0, 0.25)
	_sp_t = clampf(str(L.text).length() / 13.0, 3.5, 9.0)
	Voice.say(str(L.who), str(L.text), str(L.get("gender", "")))


func _process(_d: float) -> void:
	if _sp_t > 0.0 and not is_modal():
		_sp_t -= _d
		if _sp_t <= 0.0:
			_next_speech()
	# банер і бульбашка не просвічують поверх відкритих вікон
	_banner.visible = not is_modal()
	if is_modal():
		_speech.visible = false
	elif _sp_t > 0.0 and not _speech.visible:
		_speech.visible = true
	_fps.visible = bool(Game.settings.show_fps)
	if _fps.visible:
		_fps.text = "FPS %d" % Engine.get_frames_per_second()
	if _mini_marks:
		_mini_marks.queue_redraw()
	if _quests:
		_quests.text = Guild.tracker_text()
		_quests.position.y = 140 if _loc_info.text.count("\n") == 0 else 160


# ---------------------------------------------------------------- вікно героя з вкладками (v0.28)
## Спорядження, навички, квести, бестіарій, серця, клан — одне вікно; Q/E або Tab гортають вкладки.
const HERO_TABS := [["inv", "🎒 Спорядження", "I"], ["skills", "📖 Навички", "B"], ["quests", "📜 Квести", "Q"], ["bestiary", "🐉 Бестіарій", "O"], ["hearts", "💞 Серця", "U"], ["clan", "🏰 Клан", "C"]]
var _hero_tab := ""
var _pending_tab := ""


## Смуга вкладок угорі вікна. Викликати одразу після _vbox_panel.
func _tab_strip(v: VBoxContainer, id: String) -> void:
	_pending_tab = id
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	v.add_child(row)
	v.move_child(row, 0)
	row.add_child(Game.make_label("Q ◀", 15, Color(1, 1, 1, 0.5), 2))
	for t in HERO_TABS:
		var b := Button.new()
		b.text = "%s (%s)" % [t[1], t[2]]
		b.toggle_mode = true
		b.button_pressed = t[0] == id
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 15)
		if t[0] == id:
			b.add_theme_color_override("font_color", Game.C_GOLD)
			b.add_theme_color_override("font_pressed_color", Game.C_GOLD)
		var tid: String = t[0]
		b.pressed.connect(func(): open_hero_tab(tid))
		row.add_child(b)
	row.add_child(Game.make_label("▶ E", 15, Color(1, 1, 1, 0.5), 2))


func open_hero_tab(id: String) -> void:
	match id:
		"inv":
			open_inventory()
		"skills":
			open_skills()
		"quests":
			open_quests()
		"bestiary":
			open_bestiary()
		"hearts":
			open_hearts()
		"clan":
			open_clan()


func _cycle_tab(step: int) -> void:
	var ids: Array = HERO_TABS.map(func(t): return t[0])
	var i := ids.find(_hero_tab)
	if i < 0:
		return
	open_hero_tab(ids[(i + step + ids.size()) % ids.size()])
	Audio.sfx("click", -8.0)


func _input(event: InputEvent) -> void:
	if _hero_tab == "" or not is_modal() or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var step := 0
	match event.keycode:
		KEY_Q:
			step = -1
		KEY_E:
			step = 1
		KEY_TAB:
			step = -1 if event.shift_pressed else 1
	if step != 0:
		get_viewport().set_input_as_handled()
		_cycle_tab.call_deferred(step)


func is_modal() -> bool:
	return is_instance_valid(_overlay)


func _unhandled_input(event: InputEvent) -> void:
	if is_modal() and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close_overlay()


# ---------------------------------------------------------------- overlays

var _dlg_cl: CanvasLayer
var _dlg_root: Control


## Куди класти вікно: у підземеллі HUD схований, тож вікна йдуть в окремий шар поверх рівня.
func _overlay_parent() -> Control:
	if world == null or world.dungeon == null:
		return _root
	if not is_instance_valid(_dlg_cl):
		_dlg_cl = CanvasLayer.new()
		_dlg_cl.layer = 60
		_dlg_cl.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child(_dlg_cl)
		_dlg_root = Control.new()
		_dlg_root.set_anchors_preset(Control.PRESET_FULL_RECT)
		_dlg_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dlg_root.theme = Game.theme
		_dlg_cl.add_child(_dlg_root)
	return _dlg_root


func _show_overlay(content: Control, dim: float = 0.55, center: bool = true) -> void:
	close_overlay()
	_hero_tab = _pending_tab
	_pending_tab = ""
	_overlay = ColorRect.new()
	(_overlay as ColorRect).color = Color(0.04, 0.02, 0.08, dim)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_parent().add_child(_overlay)
	if center:
		var cc := CenterContainer.new()
		cc.set_anchors_preset(Control.PRESET_FULL_RECT)
		_overlay.add_child(cc)
		cc.add_child(content)
	else:
		_overlay.add_child(content)
	get_tree().paused = true
	Audio.sfx("open", -6.0)


var _music_back := ""


## Окрема музика, поки відкрите це вікно (таверна, дім); після закриття повертається попередня.
func _overlay_music(name: String) -> void:
	if _music_back == "":
		_music_back = Audio.track
	Audio.music(name)


func _restore_music() -> void:
	if _music_back != "" and not is_instance_valid(_overlay):
		Audio.music(_music_back)
		_music_back = ""


func close_overlay() -> void:
	if is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null
	_hero_tab = ""
	if _music_back != "":
		_restore_music.call_deferred()
	get_tree().paused = false


func _vbox_panel(title: String, width: float = 560) -> Array:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(width, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var t := Game.make_label(title, 36, Game.C_GOLD, 8, Game.title_font)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	return [p, v]


func _button(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	# «Закрити/Вийти/Назад» у колонці — акуратна кнопка по центру, а не смуга на все вікно
	if parent is VBoxContainer and text in ["Закрити", "Вийти", "Назад", "Готово", "Продовжити"]:
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.custom_minimum_size = Vector2(280, 0)
	parent.add_child(b)
	return b


func open_pause() -> void:
	var pv := _vbox_panel("Пауза", 440)
	var v: VBoxContainer = pv[1]
	var first := _button(v, "Продовжити", close_overlay)
	_button(v, "Зберегти гру", func():
		world.save()
		close_overlay())
	_button(v, "Налаштування", func():
		var sp := SettingsPanel.new()
		sp.closed.connect(open_pause)
		_show_overlay(sp))
	_button(v, "Мапа світу", open_world_map)
	_button(v, "⌨️ Керування", open_controls)
	_button(v, "📖 Бестіарій (O)", open_bestiary)
	var pl := Player.ensure(Game.state)
	var ngb := _button(v, "🔁 Переродження — Нова гра+ %d" % (Fun.ng() + 1), open_rebirth)
	ngb.disabled = int(pl.lvl) < Fun.NG_MIN_LVL
	if ngb.disabled:
		ngb.tooltip_text = "Доступно з %d рівня" % Fun.NG_MIN_LVL
	_button(v, "Зберегти й вийти в меню", func():
		world.save()
		close_overlay()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	var cr := Game.make_label(Game.CREDIT, 15, Color(1, 1, 1, 0.6))
	cr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cr)
	_show_overlay(pv[0])
	first.grab_focus.call_deferred()


## Бестіарій: сторінки монстрів, лічильники, знання й трофеї.
func open_bestiary() -> void:
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("📖 Бестіарій Дивосвіту", 1400)
	var v: VBoxContainer = pv[1]
	_tab_strip(v, "bestiary")
	var open_n := Bestiary.book(p).size()
	_info(v, "Сторінок: %d/%d · трофеїв: %d (+%d%% атаки) · %d вбивств — знання (+3%% шкоди), %d — трофей" % [open_n, Bestiary.PAGES.size(), Bestiary.trophies(p), Bestiary.trophies(p), Bestiary.KNOW, Bestiary.TROPHY], 17, Game.C_GOLD)
	var lst := _scroll_list(v, 560)
	for k in Bestiary.PAGES:
		var Pg: Dictionary = Bestiary.PAGES[k]
		var n := Bestiary.count(p, k)
		var nm: String = DungeonGen.MONSTERS[k].name
		if n == 0:
			continue
		var tag := "🏆 %s" % Pg.trophy if n >= Bestiary.TROPHY else ("🧠 знання" if n >= Bestiary.KNOW else "до знань: %d" % (Bestiary.KNOW - n))
		_info(lst, "%s %s — вбито %d · %s" % [Pg.icon, nm, n, tag], 18, Game.C_GOLD if n >= Bestiary.TROPHY else Color.WHITE)
		var el := Elements.describe(k) if n >= 3 else "Слабкості відкриються після 3 перемог."
		_info(lst, "%s\n%s\n🌸 Люмі: «%s»" % [Pg.desc, el, Pg.lumi], 15, Color("#ffd6ec"))
	if open_n < Bestiary.PAGES.size():
		_info(lst, "❔ Ще %d сторінок порожні. Люмі: «Там буде щось страшне. Або миле. Або обидва.»" % (Bestiary.PAGES.size() - open_n), 16, Color(1, 1, 1, 0.45))
	var c := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.5)
	c.grab_focus.call_deferred()


## Фестиваль: раз на день — мінігра з призами (і святковий головний убір, якщо постараєшся).
func open_festival(b: Dictionary) -> void:
	var F := Fun.festival()
	if F.is_empty():
		open_tavern(b)
		return
	var pv := _vbox_panel("%s %s" % [F.icon, F.name], 820)
	var v: VBoxContainer = pv[1]
	_info(v, "🌸 Люмі: «%s»" % F.lumi, 17, Color("#ffd6ec"))
	_info(v, "Мінігра раз на день: золото, зілля, досвід, а за гарний результат — святковий «%s»." % F.prize, 16, Color.WHITE)
	var played := Fun.fest_played_today()
	var h := _row(v)
	_small_btn(h, "🎪 Грати!" if not played else "Сьогодні вже грав(ла) — приходь завтра", func():
		var sc: float = await play_minigame(str(F.game), {"title": F.name, "icon": F.icon, "hint": F.hint, "n": 7})
		var res := Fun.fest_reward(F, sc)
		toast("%s %s: %s" % [F.icon, F.name, " · ".join(PackedStringArray(res))], Game.C_GOLD, 6.0)
		Audio.sfx("quest")
		open_festival(b), played)
	_small_btn(h, "Назад", func(): open_tavern(b))
	var c := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.45)
	c.grab_focus.call_deferred()


## Нова гра+: підтвердження переродження.
func open_rebirth() -> void:
	var n := Fun.ng() + 1
	var pv := _vbox_panel("🔁 Переродження — Нова гра+ %d" % n, 820)
	var v: VBoxContainer = pv[1]
	_info(v, "🌸 Люмі: «Хочеш почати спочатку? Новий світ, нові королівства, рівень один… але я тебе пам'ятатиму. І ти станеш сильнішим.»", 17, Color("#ffd6ec"))
	_info(v, "Лишиться: ім'я, раса, клас, благословення, легенди й серця, бестіарій, прийоми наставника, святкові призи і ¼ золота.\nЗникне: рівень, спорядження, дім, землі, гільдія, клан — світ буде новим.", 16, Color.WHITE)
	_info(v, "Бонус НГ+%d: +%d%% досвіду, +%d%% атаки, +%d%% золота назавжди." % [n, n * 10, n * 5, n * 5], 18, Game.C_GOLD)
	var h := _row(v)
	_small_btn(h, "🔁 Переродитися!", func():
		world.save()
		Fun.rebirth()
		close_overlay()
		get_tree().change_scene_to_file("res://scenes/world.tscn"))
	_small_btn(h, "Ще ні", open_pause)
	_show_overlay(pv[0], 0.6)


func open_controls() -> void:
	var pv := _vbox_panel("⌨️ Керування", 760)
	var v: VBoxContainer = pv[1]
	for line in [
		"WASD — іти в будь-який бік · Shift — біг (витрачає ⚡ стаміну)",
		"ЛКМ по мапі — герой сам прокладе шлях дорогами · Esc — зупинитись / меню",
		"E — увійти / дія · I — герой і спорядження · B — книга навичок",
		"M — мапа світу (ПКМ — мітка) · N — до цілі · V — інша ціль · Tab — держави",
		"K — королівства · J — хроніка · H — дім · L — землі · U — серця · F — родина · C — клан",
		"G — рибалка / трави · X — верхи · T — чекати день · O — бестіарій · F5 — зберегти · F10 — чіти",
		"У бою: ЛКМ/Пробіл — удар · Shift — ривок · Q F V G ПКМ — навички",
	]:
		_info(v, line, 17, Color.WHITE)
	var c := _button(v, "Назад", open_pause)
	_show_overlay(pv[0])
	c.grab_focus.call_deferred()


func open_settlement(b: Dictionary) -> void:
	var wd: WorldData = world.wd
	var R: Dictionary = wd.realms[b.owner]
	var pv := _vbox_panel(b.name, 620)
	var v: VBoxContainer = pv[1]
	var kind: String = Defs.SETTLEMENT[b.type].name
	var info := "%s · %s\nНебезпека околиць: %d · Розвиток: %d/10 · Укріплення: %d" % [kind, R.full_name, b.danger, b.dev, b.fort]
	if b.duchy >= 0:
		info += "\nГерцогство %s · Графство %s" % [wd.duchies[b.duchy].name, wd.counties[b.county].name]
	var l := Game.make_label(info, 19, Color.WHITE, 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	var pol: Politics = world.pol
	var rl := Game.make_label("Правитель: %s" % pol.ruler_full(R.id), 18, Game.C_GOLD, 4)
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(rl)
	if int(b.occ) >= 0:
		var oc := Game.make_label("🏴 Місто окуповане: %s" % (wd.realms[b.occ].full_name if not pol.is_demon(int(b.occ)) else "сили Темряви"), 18, Color("#ff9a9a"), 4)
		oc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(oc)
	var motto := Game.make_label("«%s»" % R.motto, 18, Color("#ffd6ec"), 4)
	motto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	motto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(motto)
	var here_heroes: Array = pol.P.heroes.filter(func(h): return h.alive and int(h.node) == b.id and h.path.is_empty())
	for hh in here_heroes.slice(0, 3):
		var hl := Game.make_label("%s %s (рів. %d, %s): «%s»" % ["🌟" if hh.rival else "⭐", hh.name, int(hh.lvl), Defs.HERO_CLASSES.get(hh.cls, "герой"), Heroes.line(hh)], 17, Color("#ff8fd0") if hh.rival else Color("#ffe27a"), 3)
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hl.custom_minimum_size.x = 580
		v.add_child(hl)
	var services: Array = Defs.SETTLEMENT[b.type].services
	_trade_row(v, b, services)
	var lords := Lords.at(wd, pol, b)
	if not lords.is_empty():
		var lt := Game.make_label("👑 При дворі:", 18, Game.C_GOLD, 4)
		lt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(lt)
		var lf := _row(v)
		for ld in lords:
			var mark := ""
			for q in Lords.active():
				if q.lord == ld.key:
					mark = " ✅" if Lords.ready(q) else " 📜"
			_small_btn(lf, "%s · %d%s" % [Lords.full(ld), Lords.rel(ld), mark], func(): open_lord(b, ld.key))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	var rest := _button(h, "Відпочити до ранку", func():
		world.rest_until_morning()
		close_overlay())
	_button(h, "Про державу", func(): open_kingdoms(R.id))
	if b.type != "hellfort":
		_button(h, "📜 Землі", func(): open_land_office(b))
	if b.type in ["capital", "city", "town", "fortress"]:
		_button(h, "⚔️ Казарма", func(): open_barracks(b))
	if b.type in ["capital", "city", "town", "fortress", "port"]:
		var hn := _row(v)
		if b.type in ["capital", "city", "fortress"]:
			_small_btn(hn, "🗼 Сторожова вежа%s" % (" ✅" if int(b.id) in Nav.st().towers else ""), func():
				var te := Nav.climb_tower(world, b)
				if not _err(te):
					Audio.sfx("door")
					toast("🗼 З вежі видно все на %d клітинок довкола! Вітер, голуби й трохи страху висоти." % Nav.TOWER_R, Game.C_GOLD, 5.0)
					open_settlement(b))
		var rid := int(b.owner)
		_small_btn(hn, "🗺️ Картограф: мапа «%s» — %d 💰%s" % [wd.realms[rid].name, Nav.map_cost(wd, rid), " ✅" if rid in Nav.st().maps else ""], func():
			if not _err(Nav.buy_map(world, rid)):
				Audio.sfx("buy")
				toast("🗺️ Мапа держави відкрита! Картограф чесно попередив: «Дракони не намальовані — вони рухаються».", Game.C_GOLD, 6.0)
				open_settlement(b))
		_small_btn(hn, "🐎 Карета", func(): open_coach(b))
	_button(h, "Зберегти", func():
		world.save()
		toast("Гру збережено ✨", Game.C_GOLD))
	_button(h, "Вийти", close_overlay)
	_show_overlay(pv[0], 0.35)
	rest.grab_focus.call_deferred()


func open_dungeon(d: Dictionary) -> void:
	var pv := _vbox_panel(d.name, 600)
	var v: VBoxContainer = pv[1]
	var txt := "Рівень небезпеки: %d · Поверхів: %d" % [d.level, d.floors]
	if d.landmark >= 0:
		txt += "\n" + world.wd.landmarks[d.landmark].desc
	if d.final:
		txt += "\nТут сидить сам Володар Демонів. Він знає, що ти прийдеш. Він уже заварив чай."
	var l := Game.make_label(txt, 19, Color.WHITE, 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	var p := Player.ensure(Game.state)
	var warn := ""
	if int(d.level) > int(p.lvl) + 4:
		warn = "⚠️ Ти рівня %d. Люмі натякає, що тут тебе з'їдять. Але вибір твій." % int(p.lvl)
	elif p.cleared.has(int(d.id)):
		warn = "✅ Ти вже зачищав це місце. Монстри, втім, повернулися — вони завжди повертаються."
	else:
		warn = "Твій рівень: %d. Зілля: %d. Удачі!" % [int(p.lvl), int(p.potions)]
	var art := Artifacts.in_dungeon(world.wd, int(d.id))
	if art != "":
		warn += "\n🔮 Тут відчувається древній артефакт. %s" % ("Він уже твій: %s %s." % [Artifacts.get_art(art).icon, Artifacts.get_art(art).name] if art in Artifacts.owned(p) else "Здолай боса — і він твій.")
	var wl := Game.make_label(warn, 17, Color("#ffd6ec"))
	wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(wl)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	var b := _button(h, "⚔️ Увійти", func(): world.enter_dungeon(world.dungeon_info(d)))
	_button(h, "Не сьогодні", close_overlay)
	# Глибини: 100 рівнів — лише у семи Великих підземеллях (і там, де вже є прогрес зі старих версій)
	var has_dp: bool = p.get("depths", {}).has(str(int(d.id)))
	if Great.is_great(int(d.id)):
		var MA := Great.art(int(d.id))
		_info(v, "%s Велике підземелля! Одне з семи. %s\nНа сотому рівні — міфічний артефакт %s %s: %s" % [Great.of(int(d.id)).icon, Great.of(int(d.id)).rumor, MA.icon, MA.name, MA.desc], 16, Game.C_GOLD)
	if bool(d.get("isle", false)):
		_info(v, "🏝️ Підземелля твого острова: під ним — Глибини на 100 рівнів.", 16, Color("#9ad8ff"))
	var hl := Holdings.held(int(d.id))
	if not d.final and d.type != "hellgate":
		if not hl.is_empty():
			_info(v, "🏴 Під твоїм контролем · рівень %d · охорона %d · дохід %d 💰%s" % [int(hl.lvl), int(hl.guards), int(hl.earned), " · ⚠️ монстри відбили — зачисти знову!" if int(hl.lost_day) >= 0 else ""], 16, Game.C_GOLD)
		else:
			var hrow := HBoxContainer.new()
			hrow.alignment = BoxContainer.ALIGNMENT_CENTER
			v.add_child(hrow)
			var cc := Holdings.capture_cost(d)
			_button(hrow, "🏴 Захопити %s (%s)" % ["шахту" if Holdings.is_mine(d) else "підземелля", "%d 💰" % cc if cc > 0 else "безкоштовно"], func():
				if not _err(Holdings.capture(d)):
					toast("🏴 «%s» тепер твоє! %s" % [d.name, "Руда йде на ринок, золото — у скарбницю." if Holdings.is_mine(d) else "Авантюристи вже нишпорять поверхами."], Game.C_GOLD, 6.0)
					open_dungeon(d))
	if not d.final and d.type != "hellgate" and (Great.is_great(int(d.id)) or has_dp or bool(d.get("isle", false))):
		var dp: Dictionary = p.get("depths", {}).get(str(int(d.id)), {"best": 0, "max": 0})
		if p.cleared.has(int(d.id)):
			_info(v, "🕳️ Під підземеллям — Глибини: 100 рівнів, туман, на кожному Вартовий запечатує сходи, кожен 10-й рівень — бос і контрольна точка. Найглибше: %d · контрольна точка: %d." % [int(dp.max), int(dp.best)], 16, Color("#c9a7ff"))
			var h2 := HBoxContainer.new()
			h2.alignment = BoxContainer.ALIGNMENT_CENTER
			h2.add_theme_constant_override("separation", 10)
			v.add_child(h2)
			_button(h2, "🕳️ Глибини з 1 рівня", func(): world.enter_dungeon(world.depths_info(d, 1)))
			if int(dp.best) > 0 and int(dp.best) < 100:
				_button(h2, "🏁 З рівня %d" % (int(dp.best) + 1), func(): world.enter_dungeon(world.depths_info(d, int(dp.best) + 1)))
		else:
			_info(v, "🕳️ Кажуть, під цим місцем є Глибини. Зачисти підземелля — і прохід відкриється.", 15, Color(1, 1, 1, 0.55))
	_show_overlay(pv[0], 0.35)
	b.grab_focus.call_deferred()


func open_world_map() -> void:
	var wm := WorldMapView.new()
	wm.hud = self
	wm.set_anchors_preset(Control.PRESET_FULL_RECT)
	_show_overlay(wm, 0.85, false)


## Позначки на міні-мапі: герой, рамка видимої області, ціль походу.
class MiniMarks extends Control:
	var hud: Hud

	func _draw() -> void:
		if hud == null or hud.world == null or hud.world.wd == null:
			return
		var k := size / Vector2(Defs.W, Defs.H)
		var hc: Vector2 = hud.world.hero_cell()
		var vr: Rect2 = hud.world.view_cells()
		draw_rect(Rect2(vr.position * k, vr.size * k), Color(1, 1, 1, 0.6), false, 1.0)
		var tgt = hud.world.path_target()
		if tgt != null:
			draw_line(hc * k, tgt * k, Color(1, 0.85, 0.4, 0.6), 1.0)
			draw_circle(tgt * k, 3, Color(1, 0.85, 0.4))
		var t := Time.get_ticks_msec() / 1000.0
		for T in Domain.towns():
			draw_circle(Vector2(float(T.x) + 0.5, float(T.y) + 0.5) * k, 3.5, Color("#e05a9a"))
		var hh := Domain.home_cell()
		if hh.x >= 0:
			draw_rect(Rect2(Vector2(hh) * k - Vector2(3, 3), Vector2(6, 6)), Color("#ff8fc8"))
		draw_circle(hc * k, 5 + sin(t * 4.0), Color(1, 0.45, 0.75, 0.5))
		draw_circle(hc * k, 3, Color.WHITE)


## Велика мапа світу (M): розвідані землі, назви столиць, герой, твій дім і поселення.
## v0.32: наближення коліщатком (до курсора) і +/−, перетягування ЛКМ, H — до дому, 0 — уся мапа.
class WorldMapView extends Control:
	var hud: Hud
	var _clip: Control
	var _tex: TextureRect
	var _marks: Control
	var _info: Label
	var zoom := 1.0
	var off := Vector2.ZERO
	var _drag := false
	var _press := Vector2.ZERO
	var _press_on := false

	func _ready() -> void:
		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.offset_left = 40
		v.offset_right = -40
		v.offset_top = 24
		v.offset_bottom = -24
		add_child(v)
		var t := Game.make_label("Мапа Дивосвіту", 40, Game.C_GOLD, 10, Game.title_font)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
		_clip = Control.new()
		_clip.clip_contents = true
		_clip.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_clip.mouse_filter = Control.MOUSE_FILTER_STOP
		_clip.gui_input.connect(_on_input)
		_clip.resized.connect(_layout)
		v.add_child(_clip)
		_tex = TextureRect.new()
		_tex.texture = hud.minimap.texture
		_tex.material = hud.minimap.material
		_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_tex.stretch_mode = TextureRect.STRETCH_SCALE
		_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_clip.add_child(_tex)
		_marks = Control.new()
		_marks.set_anchors_preset(Control.PRESET_FULL_RECT)
		_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_marks.draw.connect(_draw_marks)
		_tex.add_child(_marks)
		_info = Game.make_label("Коліщатко / +− — наближення · тягни ЛКМ — рух · ЛКМ — прокласти шлях · ПКМ — мітка 📍 · H — мій дім · 0 — уся мапа · Tab — держави · M / Esc — закрити", 16, Color(1, 1, 1, 0.8), 4)
		_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(_info)
		_layout.call_deferred()

	func _base() -> Vector2:
		var cs := _clip.size
		var r := float(Defs.W) / Defs.H
		return Vector2(cs.x, cs.x / r) if cs.x / r <= cs.y else Vector2(cs.y * r, cs.y)

	func _layout() -> void:
		var sz := _base() * zoom
		var cs := _clip.size
		# якщо мапа менша за вікно — по центру; інакше не даємо виїхати за край
		off.x = (cs.x - sz.x) / 2.0 if sz.x <= cs.x else clampf(off.x, cs.x - sz.x, 0.0)
		off.y = (cs.y - sz.y) / 2.0 if sz.y <= cs.y else clampf(off.y, cs.y - sz.y, 0.0)
		_tex.position = off
		_tex.size = sz

	func _k() -> Vector2:
		return _tex.size / Vector2(Defs.W, Defs.H)

	func _cell_at(lp: Vector2) -> Vector2i:
		return Vector2i((lp - _tex.position) / _k())

	func zoom_at(lp: Vector2, f: float) -> void:
		var nz := clampf(zoom * f, 1.0, 12.0)
		var mp := (lp - _tex.position) / _k()
		zoom = nz
		var k2 := _base() * zoom / Vector2(Defs.W, Defs.H)
		off = lp - mp * k2
		_layout()

	func center_on(c: Vector2, z := -1.0) -> void:
		if z > 0:
			zoom = z
		var k2 := _base() * zoom / Vector2(Defs.W, Defs.H)
		off = _clip.size / 2.0 - c * k2
		_layout()

	func _process(_d: float) -> void:
		_marks.queue_redraw()

	func _on_input(e: InputEvent) -> void:
		if e is InputEventMouseMotion:
			if _press_on and (e.position - _press).length() > 6.0:
				_drag = true
			if _drag:
				off += e.relative
				_layout()
			else:
				_info.text = hud.world.describe_cell(_cell_at(e.position))
			return
		if e is InputEventMouseButton:
			if e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
				zoom_at(e.position, 1.2)
			elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				zoom_at(e.position, 1.0 / 1.2)
			elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
				hud.toast(Nav.toggle_pin(_cell_at(e.position)), Game.C_ACCENT2)
			elif e.button_index == MOUSE_BUTTON_LEFT:
				if e.pressed:
					_press = e.position
					_press_on = true
					_drag = false
				else:
					_press_on = false
					if _drag:
						_drag = false
						return
					var c := _cell_at(e.position)
					if hud.world.town != null or hud.world.dungeon != null:
						hud.toast("Шлях прокладають з мапи світу — спершу вийди назовні.", Color(1, 1, 1, 0.8))
					elif hud.world.go_to_cell(c):
						hud.close_overlay()
						hud.toast("Шлях прокладено. Вперед!", Game.C_ACCENT2)
					else:
						hud.toast("Туди пішки не дійти (поки що).", Color("#ffb3b3"))

	func _unhandled_input(e: InputEvent) -> void:
		if e is InputEventKey and e.pressed:
			match e.keycode:
				KEY_M, KEY_ESCAPE:
					if not e.echo:
						get_viewport().set_input_as_handled()
						hud.close_overlay()
				KEY_TAB:
					if not e.echo:
						get_viewport().set_input_as_handled()
						hud.world.toggle_realms()
				KEY_EQUAL, KEY_KP_ADD:
					get_viewport().set_input_as_handled()
					zoom_at(_clip.size / 2.0, 1.25)
				KEY_MINUS, KEY_KP_SUBTRACT:
					get_viewport().set_input_as_handled()
					zoom_at(_clip.size / 2.0, 0.8)
				KEY_0, KEY_KP_0:
					get_viewport().set_input_as_handled()
					zoom = 1.0
					_layout()
				KEY_H:
					get_viewport().set_input_as_handled()
					var hc = _home_cell()
					if hc != null:
						center_on(hc, maxf(zoom, 4.0))
					else:
						hud.toast("Дому й земель ще немає.", Color(1, 1, 1, 0.8))
				KEY_LEFT, KEY_A:
					get_viewport().set_input_as_handled()
					off.x += 60
					_layout()
				KEY_RIGHT, KEY_D:
					get_viewport().set_input_as_handled()
					off.x -= 60
					_layout()
				KEY_UP, KEY_W:
					get_viewport().set_input_as_handled()
					off.y += 60
					_layout()
				KEY_DOWN, KEY_S:
					get_viewport().set_input_as_handled()
					off.y -= 60
					_layout()

	func _home_cell():
		var hh := Domain.home_cell()
		if hh.x >= 0:
			return Vector2(hh) + Vector2(0.5, 0.5)
		var ts := Domain.towns()
		if not ts.is_empty():
			return Vector2(float(ts[0].x) + 0.5, float(ts[0].y) + 0.5)
		return null

	func _draw_marks() -> void:
		var wd: WorldData = hud.world.wd
		var k := _tex.size / Vector2(Defs.W, Defs.H)
		var font := Game.ui_font
		var fog: PackedByteArray = hud.world.fog
		for b in wd.baronies:
			if fog[b.cell] == 0:
				continue
			var p := Vector2(b.x + 0.5, b.y + 0.5) * k
			if b.type == "capital":
				_marks.draw_circle(p, 5, Color("#ffd36e"))
				_marks.draw_circle(p, 3, Color("#7a1e5c"))
				var txt: String = wd.realms[b.owner].name
				_marks.draw_string_outline(font, p + Vector2(7, 5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0.1, 0.03, 0.15))
				_marks.draw_string(font, p + Vector2(7, 5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
			elif b.type == "city":
				_marks.draw_circle(p, 3, Color.WHITE)
				if zoom >= 2.0:
					_marks.draw_string_outline(font, p + Vector2(5, 4), str(b.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, Color(0.1, 0.03, 0.15))
					_marks.draw_string(font, p + Vector2(5, 4), str(b.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
			else:
				_marks.draw_circle(p, 1.6 * minf(2.0, sqrt(zoom)), Color(1, 1, 1, 0.7))
				if zoom >= 4.0:
					_marks.draw_string_outline(font, p + Vector2(4, 4), str(b.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color(0.1, 0.03, 0.15))
					_marks.draw_string(font, p + Vector2(4, 4), str(b.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.85))
		var hc: Vector2 = hud.world.hero_cell() * k
		var t := Time.get_ticks_msec() / 1000.0
		_marks.draw_circle(hc, 9 + 2 * sin(t * 4.0), Color(1, 0.45, 0.75, 0.45))
		_marks.draw_circle(hc, 5, Color.WHITE)
		var tgt = hud.world.path_target()
		if tgt != null:
			_marks.draw_circle(tgt * k, 4, Color(1, 0.85, 0.4))
		for pin in Nav.st().pins:
			var pp := (Vector2(float(pin[0]), float(pin[1])) + Vector2(0.5, 0.5)) * k
			_marks.draw_line(pp, pp + Vector2(0, -16), Color.WHITE, 2.0)
			_marks.draw_colored_polygon(PackedVector2Array([pp + Vector2(0, -16), pp + Vector2(11, -12), pp + Vector2(0, -8)]), Color("#ff6a9a"))
			_marks.draw_string_outline(font, pp + Vector2(6, 4), str(pin[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, Color(0.1, 0.03, 0.15))
			_marks.draw_string(font, pp + Vector2(6, 4), str(pin[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#ffd6ec"))
		var tg := Nav.tracked(wd)
		if not tg.is_empty() and Vector2i(tg.cell).x >= 0:
			var gp := (Vector2(tg.cell) + Vector2(0.5, 0.5)) * k
			_marks.draw_arc(gp, 9 + 2 * sin(t * 5.0), 0, TAU, 24, Color("#ffe27a"), 2.5)
		# v0.32: дім, власні поселення й загони
		var own: Array = []
		var hh := Domain.home_cell()
		if hh.x >= 0:
			own.append([Vector2(hh) + Vector2(0.5, 0.5), "🏠 Мій дім", Color("#ff8fc8")])
		for T in Domain.towns():
			own.append([Vector2(float(T.x) + 0.5, float(T.y) + 0.5), "🏰 %s" % T.name, Color("#ffc4e1")])
		for o in own:
			var op: Vector2 = o[0] * k
			_marks.draw_circle(op, 10 + 2 * sin(t * 3.0), Color(1, 0.4, 0.7, 0.35))
			_marks.draw_circle(op, 6, Color("#e05a9a"))
			_marks.draw_circle(op, 3, Color.WHITE)
			_marks.draw_string_outline(font, op + Vector2(9, -6), o[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0.1, 0.03, 0.15))
			_marks.draw_string(font, op + Vector2(9, -6), o[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, o[2])
		for bd in Domain.st().bands:
			var bp := Vector2(float(bd.x), float(bd.y)) * k
			_marks.draw_line(bp, bp + Vector2(0, -14), Color.WHITE, 2.0)
			_marks.draw_colored_polygon(PackedVector2Array([bp + Vector2(0, -14), bp + Vector2(10, -11), bp + Vector2(0, -8)]), Color("#e05a9a"))
			if zoom >= 2.0:
				_marks.draw_string_outline(font, bp + Vector2(6, 4), "⚑ " + str(bd.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color(0.1, 0.03, 0.15))
				_marks.draw_string(font, bp + Vector2(6, 4), "⚑ " + str(bd.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#ffc4e1"))


# ---------------------------------------------------------------- chronicle & kingdoms

const CHRON_FILTERS := [["Усе", []], ["Війни", ["war", "battle", "siege", "peace"]], ["Дипломатія", ["diplomacy"]], ["Династії", ["dynasty"]], ["Герої", ["hero"]], ["Економіка", ["economy"]], ["Лиха", ["disaster"]]]


func open_chronicle(filter_i: int = 0) -> void:
	var pv := _vbox_panel("Хроніка Дивосвіту", 980)
	var v: VBoxContainer = pv[1]
	var fl := HBoxContainer.new()
	fl.add_theme_constant_override("separation", 6)
	fl.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(fl)
	for i in CHRON_FILTERS.size():
		var b := Button.new()
		b.text = CHRON_FILTERS[i][0]
		b.add_theme_font_size_override("font_size", 16)
		b.disabled = i == filter_i
		b.pressed.connect(open_chronicle.bind(i))
		fl.add_child(b)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(940, 560)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var lst := VBoxContainer.new()
	lst.add_theme_constant_override("separation", 6)
	sc.add_child(lst)
	var types: Array = CHRON_FILTERS[filter_i][1]
	var n := 0
	for e in world.pol.P.chronicle:
		if not types.is_empty() and not (e.type in types):
			continue
		var l := Game.make_label("День %d · %s" % [int(e.day) + 1, e.text], 17, world._news_color(e.type), 3)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 900
		lst.add_child(l)
		n += 1
		if n >= 200:
			break
	if n == 0:
		lst.add_child(Game.make_label("Поки що тихо. Підозріло тихо.", 18, Color(1, 1, 1, 0.6)))
	var close := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0])
	close.grab_focus.call_deferred()


func open_kingdoms(select: int = -1) -> void:
	var pol: Politics = world.pol
	var wd: WorldData = world.wd
	var alive: Array = pol.P.realms.filter(func(r): return not r.dead)
	alive.sort_custom(func(a, b): return (0.0 if pol.is_demon(a.id) else pol.realm_power(a.id)) > (0.0 if pol.is_demon(b.id) else pol.realm_power(b.id)))
	if select < 0:
		var here := wd.barony_at(Vector2i(world.hero_cell()))
		select = int(here.owner) if not here.is_empty() else alive[0].id
	var pv := _vbox_panel("Королівства Дивосвіту", 1180)
	var v: VBoxContainer = pv[1]
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	v.add_child(hb)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(400, 600)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hb.add_child(sc)
	var lst := VBoxContainer.new()
	lst.add_theme_constant_override("separation", 4)
	sc.add_child(lst)
	for r in alive:
		var R: Dictionary = wd.realms[r.id]
		var b := Button.new()
		var war_mark := " ⚔️" if not pol.wars_of(r.id).is_empty() else ""
		b.text = "%s%s" % [R.full_name, war_mark]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_color_override("font_color", R.color.lightened(0.35))
		b.disabled = r.id == select
		b.pressed.connect(open_kingdoms.bind(r.id))
		b.custom_minimum_size.x = 380
		lst.add_child(b)
	var det := VBoxContainer.new()
	det.custom_minimum_size = Vector2(720, 0)
	det.add_theme_constant_override("separation", 6)
	hb.add_child(det)
	_realm_details(det, select)
	var close := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0])
	close.grab_focus.call_deferred()


func _realm_details(det: VBoxContainer, id: int) -> void:
	var pol: Politics = world.pol
	var wd: WorldData = world.wd
	var R: Dictionary = wd.realms[id]
	var S: Dictionary = pol.st(id)
	var add := func(text: String, size: int = 18, col: Color = Color.WHITE) -> void:
		var l := Game.make_label(text, size, col, 3)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 700
		det.add_child(l)
	add.call(R.full_name, 30, R.color.lightened(0.4))
	add.call("«%s»" % R.motto, 17, Color("#ffd6ec"))
	if S.dead:
		add.call("☠️ Цієї держави більше немає.", 20, Color("#ff9a9a"))
		return
	var traits := ", ".join(PackedStringArray(S.ruler.traits.map(func(t): return Politics.TRAITS[t].name)))
	add.call("👑 %s · %d років · %s%s" % [pol.ruler_full(id), int(S.ruler.age), traits, " · регентство" if S.ruler.get("regent", false) else ""], 19, Game.C_GOLD)
	var fam := pol.family(id)
	var ftxt := ""
	if not fam.spouse.is_empty():
		var sf := int(fam.spouse.get("from", -1))
		ftxt = "💍 %s %s%s" % ["Королева" if fam.spouse.female else "Король-консорт", fam.spouse.name, (" (з %s)" % pol.rname(sf)) if sf >= 0 and sf < pol.P.realms.size() else ""]
	else:
		ftxt = "💍 неодружений" if not fam.female else "💍 неодружена"
	if not fam.kids.is_empty():
		ftxt += " · Діти: " + ", ".join(PackedStringArray(fam.kids.map(func(k): return "%s %s (%d%s)" % ["👧" if k.female else "👦", k.name, int(k.age), (", шлюб з " + pol.rname(int(k.wed))) if int(k.get("wed", -1)) >= 0 and int(k.wed) != id else ""])))
	add.call(ftxt, 16, Color("#ffd6ec"))
	var own := pol.owned(id)
	var army := 0.0
	for a in pol.P.armies:
		if int(a.realm) == id:
			army += float(a.size)
	var focus: String = {"build": "будівництво", "trade": "торгівля", "army": "військо", "war": "війна"}.get(S.focus, S.focus)
	add.call("Народ: %s · Земель: %d · Казна: %s (%s/день) · Курс: %s" % [R.race, own.size(), Politics.fmt(S.gold), ("+" if float(S.income) >= 0 else "") + str(S.income), focus])
	add.call("Резерв: %s / %s · У полі: %s · Стабільність: %d · Втома від війни: %d · Перемог: %d, поразок: %d" % [Politics.fmt(S.manpower), Politics.fmt(S.max_manpower), Politics.fmt(army), int(S.stability), int(S.exhaustion), int(S.wins), int(S.losses)])
	if int(R.liege) >= 0:
		add.call("Васал: %s (ставлення до сюзерена %d)" % [pol.rname(int(R.liege)), int(pol.relation(id, int(R.liege)))], 18, Color("#d9c8ff"))
	var vass := wd.realms.filter(func(r): return int(r.liege) == id and not pol.st(r.id).dead)
	if not vass.is_empty():
		add.call("Васали: " + ", ".join(PackedStringArray(vass.map(func(r): return r.name))), 18, Color("#d9c8ff"))
	if not S.alliances.is_empty():
		add.call("🤝 Союзники: " + ", ".join(PackedStringArray(S.alliances.map(func(a): return pol.rname(a)))), 18, Color("#a8f0c0"))
	for w in pol.wars_of(id):
		var mine: bool = w.attackers.has(id)
		var enemy: Array = w.defenders if mine else w.attackers
		var sc := float(w.score) * (1 if mine else -1)
		add.call("⚔️ «%s» проти %s · рахунок %+d · з дня %d" % [w.name, ", ".join(PackedStringArray(enemy.map(func(e): return pol.rname(e)))), int(sc), int(w.start) + 1], 18, Color("#ff9a9a"))
	if pol.demon_threat(id):
		add.call("😈 Землям загрожує Темрява!", 18, Color("#ff7a7a"))
	var rels: Array = []
	for o in pol.P.realms:
		if o.id != id and not o.dead and not pol.is_demon(o.id):
			rels.append([o.id, pol.relation(id, o.id)])
	rels.sort_custom(func(a, b): return a[1] > b[1])
	if rels.size() >= 3:
		add.call("💚 Друзі: " + ", ".join(PackedStringArray(rels.slice(0, 3).map(func(x): return "%s (%+d)" % [wd.realms[x[0]].name, int(x[1])]))), 17, Color("#a8f0c0"))
		var bad := rels.slice(rels.size() - 3)
		bad.reverse()
		add.call("💢 Вороги: " + ", ".join(PackedStringArray(bad.map(func(x): return "%s (%+d)" % [wd.realms[x[0]].name, int(x[1])]))), 17, Color("#ff9a9a"))
	var news: Array = pol.P.chronicle.filter(func(e): return e.realms.has(id)).slice(0, 5)
	if not news.is_empty():
		add.call("Останні події:", 18, Game.C_GOLD)
		for e in news:
			add.call("День %d · %s" % [int(e.day) + 1, e.text], 15, Color(1, 1, 1, 0.8))


## Торгівля в поселенні: зілля, ефір, продаж руди, вхід у шахту.
func _trade_row(v: VBoxContainer, b: Dictionary, services: Array) -> void:
	var p := Player.ensure(Game.state)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var info := Game.make_label("", 16, Color(1, 1, 1, 0.85))
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var refresh := func(): info.text = Player.summary(p) + (" · руда на %d 💰" % Player.ore_value(p) if Player.ore_value(p) > 0 else "")
	refresh.call()
	var shop: bool = services.has("Крамниця") or services.has("Алхімік") or services.has("Таверна")
	if shop:
		var bp := Button.new()
		bp.text = "🧪 Зілля — 25 💰"
		bp.add_theme_font_size_override("font_size", 17)
		bp.pressed.connect(func():
			if int(p.gold) >= 25:
				p.gold = int(p.gold) - 25
				p.potions = int(p.potions) + 1
				refresh.call()
			else:
				toast("Не вистачає золота. Продавець співчутливо кашляє.", Color("#ffb3b3")))
		row.add_child(bp)
	if services.has("Алхімік") or services.has("Магічна лавка"):
		var be := Button.new()
		be.text = "💧 Ефір — 40 💰"
		be.add_theme_font_size_override("font_size", 17)
		be.pressed.connect(func():
			if int(p.gold) >= 40:
				p.gold = int(p.gold) - 40
				p.ethers = int(p.ethers) + 1
				refresh.call()
			else:
				toast("Не вистачає золота.", Color("#ffb3b3")))
		row.add_child(be)
	if services.has("Ринок") or services.has("Кузня") or services.has("Крамниця"):
		var bo := Button.new()
		bo.text = "⛏️ Продати руду"
		bo.add_theme_font_size_override("font_size", 17)
		bo.pressed.connect(func():
			var got := Player.sell_ore(p)
			if got > 0:
				toast("Руду продано за %d 💰. Ковалі задоволені." % got, Game.C_GOLD)
			else:
				toast("Руди немає. Ковалі розчаровані.", Color(1, 1, 1, 0.7))
			refresh.call())
		row.add_child(bo)
	if services.has("Кузня"):
		var bs := Button.new()
		bs.text = "⚒️ Кузня"
		bs.add_theme_font_size_override("font_size", 17)
		bs.pressed.connect(func(): open_smith(b))
		row.add_child(bs)
	var bi := Button.new()
	bi.text = "🎒 Спорядження"
	bi.add_theme_font_size_override("font_size", 17)
	bi.pressed.connect(func(): open_inventory(b))
	row.add_child(bi)
	if b.type == "mine":
		var bm := Button.new()
		bm.text = "⛏️ Спуститися в шахту"
		bm.add_theme_font_size_override("font_size", 17)
		bm.pressed.connect(func(): world.enter_dungeon(world.mine_info(b)))
		row.add_child(bm)
	v.add_child(info)


# ---------------------------------------------------------------- спорядження

func _item_label(it, size: int = 17) -> Label:
	if not (it is Dictionary):
		return Game.make_label("— порожньо —", size, Color(1, 1, 1, 0.45), 3)
	var l := Game.make_label("%s\n%s" % [it.name, Items.describe(it)], size, Items.RARITY[int(it.rarity)].col, 3)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## Вікно героя: профіль і прокачка, лялька спорядження з аватаром, сумка. town — де можна продавати.
## Клік на слот — у сумці лишаються речі для цього слоту; клік на річ — деталі й «Вдягти».
func open_inventory(town: Dictionary = {}) -> void:
	var p := Player.ensure(Game.state)
	Progress.ensure(p)
	var pv := _vbox_panel("Герой і спорядження", 1400)
	var v: VBoxContainer = pv[1]
	if town.is_empty():
		_tab_strip(v, "inv")
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	v.add_child(hb)
	hb.add_child(_profile_col(p, func(): open_inventory(town)))
	hb.add_child(VSeparator.new())
	hb.add_child(_doll_col(p, town))
	hb.add_child(VSeparator.new())
	hb.add_child(_bag_col(p, town))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	if not town.is_empty():
		_button(h, "Назад", func(): _back(town))
	var close := _button(h, "Закрити", func():
		_inv_slot = ""
		_inv_sel = -1
		close_overlay())
	_show_overlay(pv[0])
	close.grab_focus.call_deferred()


## Колонка профілю: клас, рівень, ранг гільдії, характеристики, очки прокачки.
func _profile_col(p: Dictionary, reopen: Callable) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(380, 0)
	col.add_theme_constant_override("separation", 5)
	var T := Classes.tier(p)
	col.add_child(Game.make_label("%s %s" % [T.icon, T.title], 22, Game.C_GOLD, 4))
	col.add_child(Game.make_label("%s · %s · рівень %d" % [Origin.race(p).get("name", ""), "героїня" if Origin.female(p) else "герой", int(p.lvl)], 16, Color("#ffd6ec"), 3))
	var xb := ProgressBar.new()
	xb.custom_minimum_size = Vector2(360, 16)
	xb.max_value = Player.xp_need(int(p.lvl))
	xb.value = int(p.xp)
	xb.show_percentage = false
	xb.tooltip_text = "Досвід: %d / %d" % [int(p.xp), Player.xp_need(int(p.lvl))]
	col.add_child(xb)
	col.add_child(Game.make_label("Досвід %d / %d" % [int(p.xp), Player.xp_need(int(p.lvl))], 13, Color(1, 1, 1, 0.6), 2))
	var g := Guild.state()
	var gl := Game.make_label(Guild.rank_line(g), 16, Guild.rank_color(Guild.rank_i(g)), 3)
	gl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gl.custom_minimum_size.x = 370
	col.add_child(gl)
	col.add_child(HSeparator.new())
	for row in [
		["❤ Здоров'я", "%d / %d" % [int(p.hp), int(Player.max_hp(p))]],
		["✦ Мана", "%d / %d" % [int(p.mp), int(Player.max_mp(p))]],
		["⚔️ Атака", str(int(Player.atk(p)))],
		["🛡️ Захист", str(int(Player.def(p)))],
		["🎯 Крит", "%d%%" % int(round(Player.crit(p) * 100))],
		["⚡ Стаміна", "%d / %d" % [int(Progress.stamina(p)), int(Progress.stamina_max(p))]],
		["💰 Золото", str(int(p.gold))],
	]:
		var r := HBoxContainer.new()
		var a := Game.make_label(row[0], 16, Color(1, 1, 1, 0.75), 2)
		a.custom_minimum_size.x = 170
		r.add_child(a)
		r.add_child(Game.make_label(row[1], 16, Color.WHITE, 2))
		col.add_child(r)
	col.add_child(HSeparator.new())
	var fr := Progress.free_pts(p)
	col.add_child(Game.make_label("⭐ Очки характеристик: %d" % fr, 18, Game.C_GOLD if fr > 0 else Color(1, 1, 1, 0.7), 3))
	for k in Progress.STATS:
		var S: Dictionary = Progress.STAT[k]
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 6)
		r.tooltip_text = S.desc
		var nl := Game.make_label("%s %s" % [S.icon, S.name], 16, Color.WHITE, 2)
		nl.custom_minimum_size.x = 190
		nl.tooltip_text = S.desc
		nl.mouse_filter = Control.MOUSE_FILTER_PASS
		r.add_child(nl)
		var vl := Game.make_label(str(Progress.val(p, k)), 17, Game.C_ACCENT2, 2)
		vl.custom_minimum_size.x = 40
		r.add_child(vl)
		var pb := Button.new()
		pb.text = "+1"
		pb.disabled = fr <= 0
		pb.tooltip_text = S.desc
		pb.pressed.connect(func():
			Progress.add(p, k, 1)
			reopen.call())
		r.add_child(pb)
		var p5 := Button.new()
		p5.text = "+5"
		p5.disabled = fr < 5
		p5.pressed.connect(func():
			Progress.add(p, k, 5)
			reopen.call())
		r.add_child(p5)
		col.add_child(r)
	col.add_child(Game.make_label("+%d очки за кожен рівень. Скинути й натренувати більше — у Наставника в місті." % Progress.PER_LVL, 13, Color(1, 1, 1, 0.5), 2))
	return col


## Лялька: аватар героя, ліворуч і праворуч — слоти. Клік на слот — фільтр сумки.
func _doll_col(p: Dictionary, town: Dictionary) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.add_child(Game.make_label("Спорядження · клікни на слот", 18, Color(1, 1, 1, 0.7), 3))
	var doll := HBoxContainer.new()
	doll.add_theme_constant_override("separation", 10)
	col.add_child(doll)
	var left := VBoxContainer.new()
	var right := VBoxContainer.new()
	for c in [left, right]:
		c.add_theme_constant_override("separation", 8)
	doll.add_child(left)
	var av := TextureRect.new()
	av.custom_minimum_size = Vector2(230, 380)
	av.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	av.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var ap := Origin.hero_art(Origin.female(p), true, str(p.get("race", "human")))
	if ResourceLoader.exists(ap):
		av.texture = load(ap)
	doll.add_child(av)
	doll.add_child(right)
	for slot in Items.SLOTS:
		var it = p.gear.get(slot)
		var sb := Button.new()
		sb.toggle_mode = true
		sb.button_pressed = _inv_slot == slot
		sb.custom_minimum_size = Vector2(190, 86)
		sb.clip_text = true
		sb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sb.add_theme_font_size_override("font_size", 14)
		sb.text = "%s %s\n%s" % [Items.SLOT_ICON[slot], Items.SLOT_NAME[slot], str(it.name) if it is Dictionary else "— порожньо —"]
		if it is Dictionary:
			var rc: Color = Items.RARITY[int(it.rarity)].col
			sb.add_theme_color_override("font_color", rc)
			sb.add_theme_color_override("font_pressed_color", rc)
			sb.tooltip_text = "%s\n%s" % [it.name, Items.describe(it)]
		else:
			sb.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
		var n: int = p.bag.filter(func(x): return str(x.slot) == slot).size()
		if n > 0:
			sb.text += "  · у сумці %d" % n
		sb.pressed.connect(func():
			_inv_slot = "" if _inv_slot == slot else slot
			_inv_sel = -1
			open_inventory(town))
		(left if ["helmet", "armor", "gloves", "boots"].has(slot) else right).add_child(sb)
	var A := Artifacts.worn(p)
	var pid := Pets.active(p)
	var info := Game.make_label("🔮 %s · 🐾 %s" % [("%s %s" % [A.icon, A.name]) if not A.is_empty() else "без артефакту", ("%s %s" % [Pets.info(pid).icon, Pets.info(pid).name]) if pid != "" else "без пітомця"], 15, Color(1, 1, 1, 0.7), 2)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size.x = 600
	col.add_child(info)
	var rr := HBoxContainer.new()
	rr.add_theme_constant_override("separation", 6)
	col.add_child(rr)
	_small_btn(rr, "📖 Навички (B)", open_skills)
	_small_btn(rr, "🔮 Артефакти", open_artifacts)
	_small_btn(rr, "🐾 Пітомці", open_pets)
	_small_btn(rr, "⚔️ Військо (%d)" % Army.count(), func(): open_barracks({}))
	return col


## Сумка: сітка речей; вибрана річ — деталі, порівняння з одягненим, дії.
func _bag_col(p: Dictionary, town: Dictionary) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(400, 0)
	col.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	col.add_child(head)
	var bl := Game.make_label("🎒 Сумка %d/%d%s" % [p.bag.size(), Player.bag_max(p), (" · %s" % Items.SLOT_NAME[_inv_slot]) if _inv_slot != "" else ""], 18, Color(1, 1, 1, 0.7), 3)
	bl.tooltip_text = "Місткість: " + Player.bag_parts(p)
	bl.mouse_filter = Control.MOUSE_FILTER_STOP
	head.add_child(bl)
	if _inv_slot != "":
		_small_btn(head, "Усе", func():
			_inv_slot = ""
			_inv_sel = -1
			open_inventory(town))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(400, 330)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	sc.add_child(grid)
	var shown := 0
	for i in p.bag.size():
		var it: Dictionary = p.bag[i]
		if _inv_slot != "" and str(it.slot) != _inv_slot:
			continue
		shown += 1
		var diff := Items.power(it) - Items.power(p.gear.get(it.slot))
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = i == _inv_sel
		b.custom_minimum_size = Vector2(126, 74)
		b.clip_text = true
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 13)
		b.text = "%s %s\n%s" % [Items.SLOT_ICON[it.slot], "▲" if diff > 0 else ("▼" if diff < 0 else "="), it.name]
		var rc: Color = Items.RARITY[int(it.rarity)].col
		b.add_theme_color_override("font_color", rc)
		b.add_theme_color_override("font_pressed_color", rc)
		b.tooltip_text = Items.tooltip(it, p.gear.get(it.slot))
		b.pressed.connect(func():
			_inv_sel = i
			open_inventory(town))
		grid.add_child(b)
	if shown == 0:
		col.add_child(Game.make_label("Порожньо. Підземелля чекають!" if _inv_slot == "" else "Для цього слоту в сумці нічого немає.", 16, Color(1, 1, 1, 0.5), 2))
	col.add_child(HSeparator.new())
	# деталі
	if _inv_sel >= 0 and _inv_sel < p.bag.size():
		var it: Dictionary = p.bag[_inv_sel]
		col.add_child(_item_label(it, 16))
		var cur = p.gear.get(it.slot)
		var diff := Items.power(it) - Items.power(cur)
		col.add_child(Game.make_label("Зараз: %s · %s" % [str(cur.name) if cur is Dictionary else "нічого", ("краще ▲" if diff > 0 else ("гірше ▼" if diff < 0 else "так само ="))], 15, Color("#7dff9a") if diff > 0 else Color(1, 1, 1, 0.65), 2))
		var cmp := Items.compare(it, cur)
		if cmp != "":
			col.add_child(Game.make_label(cmp, 15, Color("#ffe6b3"), 2))
		var ar := HBoxContainer.new()
		ar.add_theme_constant_override("separation", 6)
		col.add_child(ar)
		var idx := _inv_sel
		_small_btn(ar, "✅ Вдягти", func():
			Player.equip(p, idx)
			_inv_sel = -1
			Audio.sfx("buy", -6.0)
			open_inventory(town))
		col.add_child(Game.make_label("Продати речі можна лише на ринку (міста, столиці, порти).", 13, Color(1, 1, 1, 0.45), 2))
	elif _inv_slot != "" and p.gear.get(_inv_slot) is Dictionary:
		var cur: Dictionary = p.gear[_inv_slot]
		col.add_child(Game.make_label("Одягнено:", 15, Color(1, 1, 1, 0.6), 2))
		col.add_child(_item_label(cur, 16))
		var ar := HBoxContainer.new()
		col.add_child(ar)
		var sl := _inv_slot
		_small_btn(ar, "⬇ Зняти в сумку", func():
			if not Player.unequip(p, sl):
				toast("Сумка повна!", Color("#ffb3b3"))
			open_inventory(town))
	else:
		col.add_child(Game.make_label("Клікни на річ, щоб побачити деталі, або на слот ляльки — щоб показати лише речі для нього.", 14, Color(1, 1, 1, 0.5), 2))
	for l in col.get_children():
		if l is Label:
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 396
	return col


# ---------------------------------------------------------------- наставник

const MENTOR_LINES := [
	"Ще один герой з іншого світу? Добре. Спершу — віджимання. Потім — сенс життя.",
	"Твій меч тримаєш, як ложку. Ну, принаймні з ентузіазмом.",
	"Я навчив сотню героїв. Дев'яносто вісім досі живі. Хороша статистика!",
	"Люмі просила бути з тобою м'якшим. Я відмовив.",
]


func open_mentor(b: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	Progress.ensure(p)
	var pv := _vbox_panel("🎓 Наставник", 1080)
	var v: VBoxContainer = pv[1]
	var line: String = MENTOR_LINES[(int(Game.state.get("day_ticked", 0)) + int(b.get("id", 0))) % MENTOR_LINES.size()]
	_info(v, "«%s»" % line, 17, Color("#ffd6ec"))
	Voice.say("Наставник", line, "m")
	_info(v, "⭐ Вільні очки: %d · вкладено: %d · натреновано: %d/%d · 💰 %d" % [Progress.free_pts(p), Progress.spent(p), int(p.trained), Progress.train_cap(p), int(p.gold)], 18, Game.C_GOLD)
	var r := _row(v)
	_small_btn(r, "💪 Тренування: +1 очко (%d 💰)" % Progress.train_cost(p), func():
		var e := Progress.train(p)
		if e != "":
			toast(e, Color("#ffb3b3"))
		else:
			toast("💪 Наставник ганяв тебе до заходу сонця. +1 очко характеристик!", Game.C_GOLD)
			Audio.sfx("levelup")
		open_mentor(b), int(p.trained) >= Progress.train_cap(p))
	_small_btn(r, "🔄 Скинути очки (%d 💰)" % Progress.respec_cost(p), func():
		var e := Progress.respec(p)
		if e != "":
			toast(e, Color("#ffb3b3"))
		else:
			toast("🔄 Очки повернуто. Розподіли їх наново у вікні героя (I).", Game.C_ACCENT2)
		open_mentor(b))
	_small_btn(r, "🧍 Герой (I)", func(): open_inventory(b))
	_small_btn(r, "📖 Книга навичок", open_skills)
	_info(v, "Прийоми наставника — для будь-якого класу. Вивчене з'являється в книзі навичок (🎓), звідти клади на клавіші.", 15, Color(1, 1, 1, 0.6))
	var lst := _scroll_list(v, 470)
	for S in Progress.SKILLS:
		var has := str(S.id) in Progress.learned(p)
		var lock := int(p.lvl) < int(S.lvl)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		lst.add_child(row)
		var l := Game.make_label("%s%s — %s\n✦ %d · перезарядка %.0f с · з %d рівня" % ["✅ " if has else ("🔒 " if lock else "🎓 "), S.name, S.desc, int(S.mp), float(S.cd), int(S.lvl)], 15, Game.C_GOLD if has else (Color(1, 1, 1, 0.5) if lock else Color.WHITE), 2)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 820
		row.add_child(l)
		var id := str(S.id)
		_small_btn(row, "Вивчено" if has else "Вивчити %d 💰" % int(S.gold), func():
			var e := Progress.learn(p, id)
			if e != "":
				toast(e, Color("#ffb3b3"))
			else:
				toast("🎓 Новий прийом: «%s»! Поклади його на клавішу в книзі навичок (B)." % S.name, Game.C_GOLD, 5.0)
				Audio.sfx("magic")
			open_mentor(b), has or lock or int(p.gold) < int(S.gold))
	var c := _button(v, "Вийти", func(): _back(b))
	_show_overlay(pv[0], 0.4)
	c.grab_focus.call_deferred()


## Кузня: асортимент оновлюється щодня, залежить від поселення й рівня героя.
func open_smith(b: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	var day := int(Game.state.get("day_ticked", 0))
	var key := "%d:%d" % [int(b.id), day]
	if not Game.state.has("smith") or Game.state.smith.get("key", "") != key:
		var stock: Array = []
		seed(int(b.id) * 7919 + day * 131)
		for i in 4:
			var lvl := maxi(1, int(p.lvl) + randi_range(-1, 2))
			stock.append(Items.make(str(p.cls), lvl, mini(3, Items.roll_rarity(0.03 * int(b.dev))), Items.GEAR[(i * 3 + day) % Items.GEAR.size()]))
		randomize()
		Game.state.smith = {"key": key, "stock": stock}
	var stock: Array = Game.state.smith.stock
	var pv := _vbox_panel("Кузня · %s" % b.name, 900)
	var v: VBoxContainer = pv[1]
	var joke := Game.make_label("Коваль витирає руки об фартух: «Найкраща сталь у королівстві. Ну, у баронстві. Ну, на цій вулиці.»", 16, Color("#ffd6ec"))
	joke.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(joke)
	v.add_child(Game.make_label("💰 %d" % int(p.gold), 18, Game.C_GOLD, 3))
	_small_btn(_row(v), "💍 Ювелірний стіл (прикраси з руди)", func(): open_jeweler(b))
	if stock.is_empty():
		v.add_child(Game.make_label("Усе розкупили. Приходь завтра.", 17, Color(1, 1, 1, 0.6)))
	for i in stock.size():
		var it: Dictionary = stock[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		v.add_child(row)
		var l := _item_label(it, 16)
		l.custom_minimum_size.x = 600
		row.add_child(l)
		var diff := Items.power(it) - Items.power(p.gear[it.slot])
		l.tooltip_text = Items.tooltip(it, p.gear[it.slot])
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		var bb := Button.new()
		bb.tooltip_text = l.tooltip_text
		bb.text = "Купити %d💰 %s" % [int(it.price), "▲" if diff > 0 else ""]
		bb.add_theme_font_size_override("font_size", 15)
		bb.disabled = int(p.gold) < int(it.price)
		bb.pressed.connect(func():
			if Player.give_item(p, it):
				p.gold = int(p.gold) - int(it.price)
				stock.remove_at(i)
				toast("Куплено: %s" % it.name, Items.RARITY[int(it.rarity)].col)
				open_smith(b)
			else:
				toast("Торба повна!", Color("#ffb3b3")))
		row.add_child(bb)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	_button(h, "🎒 Спорядження", func(): open_inventory(b))
	_button(h, "Назад", func(): _back(b))
	_show_overlay(pv[0])


# ---------------------------------------------------------------- заклади міста

func open_service(b: Dictionary, name: String) -> void:
	if b.has("own") and not Estate.land().is_empty():
		for k in Estate.LAND_BUILD:
			if Estate.LAND_BUILD[k].name == name:
				open_land_bld(b, k)
				return
	match name:
		"Гільдія":
			open_guild(b)
		"Таверна":
			open_tavern(b)
		"Храм":
			open_temple(b)
		"Кузня":
			open_smith(b)
		"Крамниця", "Алхімік", "Магічна лавка":
			open_shop(b, name)
		"Ринок":
			open_market(b)
		"Двір", "Ратуша", "Староста":
			open_settlement(b)
		"Шахта":
			world.enter_dungeon(world.mine_info(b))
		"Мій дім", "Дім":
			open_house(b)
		"Город":
			open_garden(b)
		"Робочий стіл":
			open_office(b, "house")
		"Контора":
			open_office(b, "land")
		"Бібліотека", "Оранжерея", "Погріб", "Курник", "Пасіка", "Тренувальний двір", "Вольєр":
			for ak in Estate.ANNEXES:
				if Estate.ANNEXES[ak].name == name:
					open_annex(b, ak)
		"Ювелірний стіл":
			open_jeweler(b)
		"Мої землі", "Садиба":
			open_land(b)
		"Скриня":
			open_stash(b)
		"Ліжко":
			world.rest_until_morning()
			if world.town != null and world.town.mode == "manor":
				var ps := Player.ensure(Game.state)
				ps.hp = Player.max_hp(ps)
				ps.mp = Player.max_mp(ps)
				toast("Ти виспався(лась) у панському ліжку. Слуги шепочуть: «Хай спить, вчора загони водив(ла)».", Color("#c9e4ff"), 5.0)
			else:
				toast(Estate.sleep_home(), Color("#c9e4ff"), 5.0)
			set_player(Player.short(Player.ensure(Game.state)))
		"Стіл управителя":
			open_domain("towns")
		"Трон":
			open_domain("title")
		"Мапа володінь":
			open_world_map()
		"Скарбниця":
			var g := Domain.collect([int(Estate.land().get("id", -1))]) + Domain.collect_treasury()
			toast("💰 Скарбник висипав на стіл %d монет. Пересчитав двічі. Каже, одна фальшива — мабуть, Люмі." % g, Game.C_GOLD, 5.0)
			set_player(Player.short(Player.ensure(Game.state)))
		"Камін":
			var pp := Player.ensure(Game.state)
			pp.hp = minf(Player.max_hp(pp), float(pp.hp) + Player.max_hp(pp) * 0.25)
			toast("🔥 Ти грієшся біля каміна. Тепло, затишно, +25% ❤. Десь у Демонії Малдраґору холодно й заздрісно.", Color("#ffd6a0"), 5.0)
		"Шафа":
			open_inventory()
		"Кухонна піч":
			open_kitchen(b)
		"Верстак":
			open_workshop(b)
		"Алхімічний стіл":
			open_lab(b)
		"Колиска":
			open_family()

		"Алхімічна лабораторія":
			open_lab(b)
		"Кухня":
			open_kitchen(b)
		"Ферма", "Лісопильня", "Каменоломня", "Корчма", "Торжок", "Каплиця Люмі", "Казарма", "Рибальня", "Рудня", "Комора", "Мури":
			var LB: Dictionary = {}
			for k in Estate.LAND_BUILD:
				if Estate.LAND_BUILD[k].name == name:
					LB = Estate.LAND_BUILD[k]
			if name == "Рудня" and not Estate.land().is_empty():
				toast(Domain.take_ore(Estate.land()), Game.C_GOLD, 5.0)
				return
			_simple_panel("%s %s" % [LB.get("icon", ""), name], "%s\nКерувати всім — у Садибі (стіл управителя), будувати — у Конторі." % LB.get("desc", ""), b)
		"Маєтки":
			open_estate_agent(b)
		"Стайня":
			open_stable(b)
		"Колізей":
			open_colosseum(b)
		"Гавань":
			open_harbor(b)
		"Наставник":
			open_mentor(b)
		_:
			var jokes := {
				"Наставник": "Наставник дивиться на тебе і зітхає: «Нові прийоми — в наступному оновленні. Поки що тренуй терпіння.»",
				"Арена": "На арені сьогодні вихідний. Гладіатори грають у карти.",
			}
			_simple_panel(name, jokes.get(name, "Тут поки зачинено."), b)


func _back(b: Dictionary) -> void:
	if _town_mode:
		close_overlay()
	else:
		open_settlement(b)


func _simple_panel(title: String, text: String, b: Dictionary) -> void:
	var pv := _vbox_panel(title, 620)
	var v: VBoxContainer = pv[1]
	var l := Game.make_label(text, 18, Color.WHITE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 580
	v.add_child(l)
	var c := _button(v, "Вийти", close_overlay)
	_show_overlay(pv[0], 0.35)
	c.grab_focus.call_deferred()


## Реєстрація в гільдії: анкета, магічний кристал статусу, картка авантюриста.
func open_guild_register(b: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("📋 Реєстрація авантюриста", 980)
	var v: VBoxContainer = pv[1]
	_info(v, "Реєстраторка в окулярах дістає товстезну книгу: «Новенький? Заповнюємо анкету. Ім'я, клас, і поклади руку на кристал — він покаже твій статус. Внесок — %d 💰. Ні, знижки для переродженців немає.»" % Guild.REG_FEE, 17, Color("#ffd6ec"))
	var row := _row(v)
	_info(row, "Ім'я в картці:", 17).custom_minimum_size.x = 200
	var le := LineEdit.new()
	le.text = str(Game.state.get("hero_name", "Герой"))
	le.custom_minimum_size = Vector2(360, 40)
	le.max_length = 24
	row.add_child(le)
	var C := Player.cls(p)
	var res := Label.new()
	var box := VBoxContainer.new()
	v.add_child(box)
	var go := _button(v, "✋ Покласти руку на кристал (−%d 💰)" % Guild.REG_FEE, func(): pass)
	go.pressed.connect(func():
		var err := Guild.register(le.text.strip_edges() if le.text.strip_edges() != "" else str(Game.state.get("hero_name", "Герой")))
		if err != "":
			toast(err, Color("#ffb3b3"))
			return
		Audio.sfx("magic")
		go.queue_free()
		for c in box.get_children():
			c.queue_free()
		var card: Dictionary = Guild.state().card
		var mana := int(Player.max_mp(p))
		var jokes := {"god_goblin": "Божественність: ПОМИЛКА 404. Гоблінськість: 100%", "truck": "Удача з вантажівками: SSS", "lumi": "Улюблениця богині: так (кристал почервонів)", "jack": "Майстер на всі руки (і на жодну конкретно)"}
		var extra := ""
		for k in jokes:
			if p.get(k, false) or str(p.get("bless", "")) == k:
				extra = "\n✨ " + jokes[k]
		var tag: String = ["Кристал засвітився рожевим. Реєстраторка присвиснула.", "Кристал тріснув. «Нічого, у нас їх багато», — бреше реєстраторка.", "Кристал показав «≈ норм». Найчесніший кристал у світі.", "Кристал заграв фанфари. Він так робить раз на сто років. Або коли п'яний."].pick_random()
		_info(box, "🔮 %s" % tag, 17, Color("#c9a7ff"))
		_info(box, "🪪 КАРТКА АВАНТЮРИСТА № %d\nІм'я: %s · Клас: %s %s · Раса: %s · Рівень: %d\n❤ %d · ✦ %d · ⚔ %d · 🛡 %d · Ранг: F — Новачок%s" % [int(card.no), card.name, C.icon, C.name, Origin.RACES.get(str(p.get("race", "human")), {}).get("name", "людина"), int(p.lvl), int(Player.max_hp(p)), mana, int(Player.atk(p)), int(Player.def(p)), extra], 18, Game.C_GOLD)
		_info(box, "Реєстраторка: «Вітаю в гільдії! Завдання — на дошці, ранг росте від очок. І не вмирай, будь ласка: папери на поховання ще довші.»", 16, Color("#ffd6ec"))
		Saga.note("guild_reg")
		var nb := _button(box, "До дошки завдань 📋", func(): open_guild(b))
		nb.grab_focus())
	_button(v, "Пізніше", func(): _back(b))
	_show_overlay(pv[0], 0.4)
	go.grab_focus.call_deferred()


func open_guild(b: Dictionary) -> void:
	if not Guild.registered():
		open_guild_register(b)
		return
	var g := Guild.state()
	var wd: WorldData = world.wd
	var pv := _vbox_panel("Гільдія авантюристів", 1000)
	var v: VBoxContainer = pv[1]
	var ri := Guild.rank_i(g)
	var nxt := "" if ri >= Guild.RANKS.size() - 1 else " · до рангу %s: %d очок" % [Guild.RANKS[ri + 1], Guild.RANK_POINTS[ri + 1] - int(g.points)]
	var head := Game.make_label("Твій ранг: %s — %s · очок: %d%s · виконано завдань: %d · бонус нагород +%d%%" % [Guild.rank_name(g), Guild.RANK_TITLES[ri], int(g.points), nxt, int(g.done), int(round(ri * Guild.RANK_REWARD * 100))], 18, Guild.rank_color(ri), 4)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	var clerk := Game.make_label("Реєстраторка поправляє окуляри: «Нове завдання? Чи знову скаржитесь, що слизи липкі?»", 16, Color("#ffd6ec"))
	clerk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clerk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(clerk)
	# активні
	if not g.active.is_empty():
		v.add_child(Game.make_label("Твої завдання (здати можна в будь-якій гільдії):", 17, Color(1, 1, 1, 0.7), 3))
		for i in g.active.size():
			var q: Dictionary = g.active[i]
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			v.add_child(row)
			var have := Guild.have_of(q)
			var l := Game.make_label("%s (%d/%d) — %d 💰, %d досв." % [q.name, mini(have, int(q.need)), int(q.need), int(q.gold), int(q.xp)], 17, Color("#7dff9a") if Guild.ready(q) else Color.WHITE, 3)
			l.custom_minimum_size.x = 720
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row.add_child(l)
			var bt := Button.new()
			bt.text = "Здати" if Guild.ready(q) else "Відмовитись"
			bt.add_theme_font_size_override("font_size", 16)
			bt.pressed.connect(func():
				if Guild.ready(q):
					var txt := Guild.turn_in(i)
					toast("📋 %s: %s" % [q.name, txt], Game.C_GOLD, 6.0)
					toast("🧾 Реєстраторка: «%s»" % Guild.QUIPS.pick_random(), Color("#ffd6ec"), 5.0)
					Audio.sfx("quest")
				else:
					g.active.remove_at(i)
				open_guild(b))
			row.add_child(bt)
	v.add_child(Game.make_label("Дошка завдань (оновлюється щотижня):", 17, Color(1, 1, 1, 0.7), 3))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(960, 330)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var lst := VBoxContainer.new()
	lst.add_theme_constant_override("separation", 8)
	sc.add_child(lst)
	for q in Guild.board(wd, b):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		lst.add_child(row)
		var warn := " ⚠️" if int(q.lvl) > int(Player.ensure(Game.state).lvl) + 3 else ""
		var locked := not Guild.can_take(q)
		var rk := Guild.need_rank(q)
		var l := Game.make_label("%s%s%s — %d 💰, %d досв., %d очок\n%s" % ["🔒 " if locked else "", q.name, warn, int(q.gold), int(q.xp), int(q.pts), ("Потрібен ранг %s (%s)" % [Guild.RANKS[rk], Guild.RANK_TITLES[rk]]) if locked else q.desc], 16, Color(1, 1, 1, 0.5) if locked else (Guild.rank_color(rk) if rk > 0 else Color.WHITE), 3)
		l.custom_minimum_size.x = 720
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(l)
		var bt := Button.new()
		var active := Guild.is_active(q)
		bt.text = "Взято" if active else "Взяти"
		bt.disabled = active or g.active.size() >= Guild.MAX_ACTIVE or locked
		if locked:
			bt.text = "🔒 %s" % Guild.RANKS[rk]
		bt.add_theme_font_size_override("font_size", 16)
		bt.pressed.connect(func():
			if Guild.accept(q):
				toast("📋 Нове завдання: %s" % q.name, Game.C_ACCENT2)
				if q.type == "hunt":
					toast("❗ Зграя-ціль уже чекає біля міста (золоте коло на мапі). N — прокласти шлях.", Game.C_GOLD, 6.0)
			open_guild(b))
		row.add_child(bt)
	var gb := _row(v)
	_small_btn(gb, ("🏯 Клан «%s»" % Clan.st().name) if Clan.has() else "🏯 Заснувати клан (%d 💰)" % Clan.COST, func(): open_clan(b))
	var c := _button(v, "Вийти", close_overlay)
	_show_overlay(pv[0], 0.35)
	c.grab_focus.call_deferred()


func _rumors(b: Dictionary) -> Array:
	var wd: WorldData = world.wd
	var pol: Politics = world.pol
	var out: Array = []
	var p := Player.ensure(Game.state)
	var bv := Vector2(b.x, b.y)
	var dgs := wd.dungeons.filter(func(d): return not d.final and not p.cleared.has(int(d.id)) and wd.comp[d.cell] == b.land)
	dgs.sort_custom(func(x, y): return Vector2(x.x, x.y).distance_to(bv) < Vector2(y.x, y.y).distance_to(bv))
	if not dgs.is_empty():
		var d: Dictionary = dgs[0]
		var dir := Vector2(d.x, d.y) - bv
		var side := "на північ" if absf(dir.y) > absf(dir.x) and dir.y < 0 else ("на південь" if absf(dir.y) > absf(dir.x) else ("на схід" if dir.x > 0 else "на захід"))
		out.append("«Кажуть, %s звідси є «%s». Небезпека — десь %d. Мій кузен пішов туди і повернувся без штанів.»" % [side, d.name, int(d.level)])
	var wars: Array = pol.P.wars
	if not wars.is_empty():
		var w: Dictionary = wars.pick_random()
		out.append("«Чув? Іде «%s». %s проти %s. Ціни на мечі злетіли.»" % [w.name, pol.rname(int(w.leader_a)), pol.rname(int(w.leader_d))])
	# про Великі підземелля пліткують завжди
	var gr := Great.rumor(wd, pol, b, p)
	if gr != "":
		out.push_front(gr)
	var heroes: Array = pol.P.heroes.filter(func(h): return h.alive)
	if not heroes.is_empty():
		var h: Dictionary = heroes.pick_random()
		out.append("«%s нещодавно був у %s. Рівень %d! А я досі рівень «пиво».»" % [h.name, wd.baronies[h.node].name, int(h.lvl)])
	out.append(["«Богиня Люмі колись замовила тут суп і не заплатила. Ми досі чекаємо.»", "«Якщо побачиш вантажівку — не стій на дорозі. Просто порада.»", "«У Демонії, кажуть, теж є таверни. Але пиво там гаряче.»"].pick_random())
	return out


func open_tavern(b: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("Таверна «%s»" % ["Сонний Дракон", "Веселий Гоблін", "Три Пиріжки", "Кульгавий Грифон", "Ісекайник"][int(b.id) % 5], 820)
	var v: VBoxContainer = pv[1]
	var host := Game.make_label("Корчмар протирає кухоль уже двадцяту хвилину: «Чого бажаєте? Окрім пригод — пригоди тут не наливають.»", 17, Color("#ffd6ec"))
	host.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.custom_minimum_size.x = 780
	v.add_child(host)
	v.add_child(Game.make_label("Чутки:", 17, Game.C_GOLD, 3))
	for r in _rumors(b):
		var l := Game.make_label("• " + r, 16, Color.WHITE, 2)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 780
		v.add_child(l)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	_button(h, "🍳 Кухня", func(): open_kitchen(b))
	var rq := _button(h, "📜 Прохання містян", func(): open_requests(b))
	rq.add_theme_color_override("font_color", Game.C_GOLD)
	var F := Fun.festival()
	if not F.is_empty():
		var fb := _button(h, "%s %s!" % [F.icon, F.name], func(): open_festival(b))
		fb.add_theme_color_override("font_color", Game.C_GOLD)
	_button(h, "🛏️ Переночувати — 10 💰", func():
		if int(p.gold) < 10:
			toast("Грошей нема. Корчмар пропонує стайню. Безкоштовно. З конем.", Color("#ffb3b3"))
			return
		p.gold = int(p.gold) - 10
		world.rest_until_morning()
		close_overlay())
	_button(h, "🍻 Пригостити всіх — 30 💰", func():
		if int(p.gold) < 30:
			toast("На всіх не вистачить. На себе — теж.", Color("#ffb3b3"))
			return
		p.gold = int(p.gold) - 30
		var g := Guild.state()
		g.points = int(g.points) + 1
		toast("Таверна співає пісню на твою честь! (+1 очко гільдії, -30 💰, +100 до слави)", Game.C_GOLD, 5.0)
		open_tavern(b))
	var c := _button(h, "Вийти", close_overlay)
	_show_overlay(pv[0], 0.35)
	_overlay_music("tavern")
	c.grab_focus.call_deferred()


func open_temple(b: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("Храм Люмі", 700)
	var v: VBoxContainer = pv[1]
	var l := Game.make_label("Статуя богині Люмі підозріло схожа на неї саму в найкращий день. Жриця усміхається: «Богиня бачить усе. Навіть твою інвентарну торбу.»", 17, Color("#fff6b0"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 660
	v.add_child(l)
	if p.get("blessed", false):
		v.add_child(Game.make_label("✨ На тобі благословення: +25% шкоди в наступному підземеллі.", 17, Game.C_GOLD, 3))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	_button(h, "💖 Зцілення (безкоштовно)", func():
		p.hp = Player.max_hp(p)
		p.mp = Player.max_mp(p)
		toast("Рани затяглися. Люмі шепоче: «Обережніше, будь ласка».", Color("#7dff9a")))
	_button(h, "✨ Благословення — 30 💰", func():
		if int(p.gold) < 30:
			toast("Люмі приймає і молитви, але благословення — за пожертву.", Color("#ffb3b3"))
			return
		p.gold = int(p.gold) - 30
		p.blessed = true
		toast("✨ Благословення Люмі: +25% шкоди в наступному підземеллі!", Game.C_GOLD, 5.0)
		open_temple(b))
	var c := _button(h, "Вийти", close_overlay)
	_show_overlay(pv[0], 0.35)
	c.grab_focus.call_deferred()


func open_shop(b: Dictionary, name: String) -> void:
	var pv := _vbox_panel(name, 760)
	var v: VBoxContainer = pv[1]
	var l := Game.make_label({"Крамниця": "Продавчиня: «Усе потрібне для пригод! І трохи непотрібного — для настрою.»", "Алхімік": "Алхімік у паленій мантії: «Зілля свіжі! Ну, свіжіші за минулотижневі.»", "Магічна лавка": "Чарівниця: «Ефір, кристали, загадкові сяйливі штуки. Не облизувати.»"}.get(name, ""), 17, Color("#ffd6ec"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 720
	v.add_child(l)
	_trade_row(v, b, [name, "Крамниця"] if name != "Магічна лавка" else [name])
	if name == "Крамниця":
		_backpack_row(v, b, name)
	var c := _button(v, "Вийти", close_overlay)
	_show_overlay(pv[0], 0.35)
	c.grab_focus.call_deferred()


## Рюкзаки в крамниці: більші — у великих містах.
func _backpack_row(v: VBoxContainer, b: Dictionary, name: String) -> void:
	var p := Player.ensure(Game.state)
	var top := {"village": 1, "mine": 1, "fortress": 2, "town": 2, "port": 3, "city": 3, "capital": 4}.get(str(b.type), 1) as int
	_info(v, "🎒 Рюкзаки (сумка зараз %d місць: %s)" % [Player.bag_max(p), Player.bag_parts(p)], 16, Game.C_GOLD)
	var row := _row(v)
	var cur = p.gear.get("backpack")
	for t in top + 1:
		var B: Array = Items.BACKPACKS[t]
		var it := Items.backpack(t, int(p.lvl))
		var has: bool = cur is Dictionary and str(cur.name) == str(B[0])
		var bt := _small_btn(row, "%s +%d · %d 💰" % [B[0], int(B[1]), int(B[2])], func():
			if int(p.gold) < int(B[2]):
				toast("Не вистачає золота.", Color("#ffb3b3"))
				return
			p.gold = int(p.gold) - int(B[2])
			var old = p.gear.get("backpack")
			p.gear.backpack = it
			if old is Dictionary:
				p.bag.append(old)
			Audio.sfx("buy", -6.0)
			toast("🎒 %s — тепер у сумці %d місць!" % [B[0], Player.bag_max(p)], Game.C_GOLD)
			open_shop(b, name), has or int(p.gold) < int(B[2]))
		bt.tooltip_text = Items.tooltip(it, cur)


## Скупщик на ринку: продаж речей із сумки (лише тут).
func open_sell(b: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("💰 Скупщик · ринок %s" % b.name, 980)
	var v: VBoxContainer = pv[1]
	_info(v, "Скупщик примружується: «Беру все. Плачу чесно — 40%% ціни. Ну, майже чесно.» · 💰 %d · сумка %d/%d" % [int(p.gold), p.bag.size(), Player.bag_max(p)], 16, Color("#ffd6ec"))
	var lst := _scroll_list(v, 470)
	if p.bag.is_empty():
		_left(lst, "Сумка порожня. Скупщик сумно зітхає.", 16, Color(1, 1, 1, 0.55))
	for i in p.bag.size():
		var it: Dictionary = p.bag[i]
		var r := _row(lst)
		var l := _item_label(it, 15)
		l.custom_minimum_size.x = 700
		l.tooltip_text = Items.tooltip(it, p.gear.get(it.slot))
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		r.add_child(l)
		var idx: int = i
		_small_btn(r, "Продати %d 💰" % int(int(it.price) * 0.4), func():
			Player.sell(p, idx)
			Audio.sfx("coin")
			open_sell(b))
	var r2 := _row(v)
	var junk: Array = p.bag.filter(func(x): return int(x.rarity) == 0 and Items.power(x) <= Items.power(p.gear.get(x.slot)))
	_small_btn(r2, "🗑️ Продати весь мотлох (%d)" % junk.size(), func():
		var g0 := int(p.gold)
		for k in range(p.bag.size() - 1, -1, -1):
			var x: Dictionary = p.bag[k]
			if int(x.rarity) == 0 and Items.power(x) <= Items.power(p.gear.get(x.slot)):
				Player.sell(p, k)
		toast("Мотлох продано: +%d 💰" % (int(p.gold) - g0), Game.C_GOLD)
		open_sell(b), junk.is_empty())
	_small_btn(r2, "Назад", func(): open_market(b))
	var c := _small_btn(r2, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.4)
	c.grab_focus.call_deferred()


func open_market(b: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("Ринок", 760)
	var v: VBoxContainer = pv[1]
	var l := Game.make_label("Гамір, запах спецій і крик «Свіжа риба! Учорашня, але свіжа!». Тут купують руду й речі.", 17, Color("#ffd6ec"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 720
	v.add_child(l)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	_button(h, "🐫 Каравани (%d/%d)" % [Caravans.st().list.size(), Caravans.MAX_ACTIVE], func(): open_caravans(b))
	_button(h, "🐟 Продати рибу (%d 💰)" % Crafts.fish_value(p), func():
		var fv := Crafts.sell_fish(p)
		Audio.sfx("coin")
		toast("🐟 Риба продана за %d 💰. Торговка понюхала й кивнула." % fv, Game.C_GOLD)
		open_market(b))
	_button(h, "⛏️ Продати руду (%d 💰)" % Player.ore_value(p), func():
		var got := Player.sell_ore(p)
		toast("Руду продано за %d 💰." % got if got > 0 else "Руди немає.", Game.C_GOLD)
		open_market(b))
	_button(h, "🌿 Продати трави (%d 💰)" % Estate.herb_value(p), func():
		var hv := Estate.sell_herbs(p)
		toast("🌿 Трави й городину продано за %d 💰." % hv if hv > 0 else "Трав немає.", Game.C_GOLD)
		open_market(b))
	_button(h, "🎒 Продати речі", func(): open_sell(b))
	var c := _button(h, "Вийти", close_overlay)
	_show_overlay(pv[0], 0.35)
	c.grab_focus.call_deferred()


# ---------------------------------------------------------------- дім, ремесло, землі

func _row(v: Control) -> HFlowContainer:
	var r := HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 8)
	r.add_theme_constant_override("v_separation", 8)
	r.alignment = FlowContainer.ALIGNMENT_CENTER
	v.add_child(r)
	return r


func _small_btn(parent: Control, text: String, cb: Callable, disabled := false) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 16)
	b.disabled = disabled
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _info(v: Control, text: String, size := 17, col := Color.WHITE) -> Label:
	var l := Game.make_label(text, size, col, 3)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 860
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	return l


func _err(msg: String) -> bool:
	if msg != "":
		Audio.sfx("error")
		toast(msg, Color("#ffb3b3"))
		return true
	return false


# ---------------------------------------------------------------- Колізей

func open_colosseum(b: Dictionary) -> void:
	var s := Colosseum.st()
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("🏟️ Колізей · %s" % b.name, 980)
	var v: VBoxContainer = pv[1]
	_info(v, "Розпорядник у золотому плащі: «Пісок, кров, слава! Ну, переважно пісок.»", 17, Color("#ffe6b3"))
	var tt := Colosseum.best_title()
	_info(v, "💰 %d · Рів. %d · Кубків здобуто: %d%s" % [int(p.gold), int(p.lvl), int(s.wins), (" · Титул: «%s»" % tt) if tt != "" else ""], 16, Game.C_GOLD)
	_info(v, "Між раундами відновлюється 40% ❤ і ✦. Поразка не вбиває — просто вибуваєш без призу. Легенди із загону б'ються поруч.", 15, Color(1, 1, 1, 0.6))
	for c in Colosseum.CUPS:
		var err := Colosseum.can_enter(c.key)
		var r := _row(v)
		_small_btn(r, "%s %s — %d раунд(и) · з %d рів. · внесок %d 💰 → приз %d 💰" % [c.icon, c.name, c.lvl_add.size(), int(c.min_lvl), int(c.fee), int(c.prize)], func():
			if not _err(world.start_cup(c.key, b)):
				pass, err != "")
		if err != "" and int(p.lvl) >= int(c.min_lvl):
			_info(v, err, 14, Color(1, 1, 1, 0.5))
	var br := _row(v)
	_small_btn(br, "🎰 Ставки на бої гладіаторів", func(): open_bets(b))
	var c2 := _button(v, "Вийти", close_overlay)
	_show_overlay(pv[0], 0.4)
	c2.grab_focus.call_deferred()


## Між раундами: хто наступний, продовжити чи здатися.
func open_colos_round() -> void:
	var run: Dictionary = world.colos_run
	if run.is_empty():
		return
	var c := Colosseum.cup(run.cup)
	var f := Colosseum.foe(run)
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("%s Раунд %d/%d" % [c.icon, int(run.round) + 1, Colosseum.rounds(run)], 820)
	var v: VBoxContainer = pv[1]
	_info(v, "Натовп реве! Ти переміг і трохи віддихався (+40% ❤ і ✦).", 17, Color("#ffe6b3"))
	_info(v, "Наступний суперник: %s %s%s" % [f.icon, f.name, " — ФІНАЛ!" if int(run.round) == Colosseum.rounds(run) - 1 else ""], 22, Game.C_GOLD)
	_info(v, "«%s»" % f.line, 18, Color("#ffd6ec"))
	_info(v, "❤ %d/%d · ✦ %d · 🧪 %d" % [int(p.hp), int(Player.max_hp(p)), int(p.mp), int(p.potions)], 16, Color.WHITE)
	var h := _row(v)
	var go := _small_btn(h, "⚔️ На арену!", func():
		close_overlay()
		world.colos_fight())
	_small_btn(h, "🏳️ Здатися (без призу)", world.colos_give_up)
	_show_overlay(pv[0], 0.5)
	go.grab_focus.call_deferred()


## Ставки: два гладіатори, коефіцієнти, до 3 ставок на день.
func open_bets(b: Dictionary, m: Dictionary = {}) -> void:
	if m.is_empty():
		m = Colosseum.bet_match()
	var s := Colosseum.st()
	var p := Player.ensure(Game.state)
	var left := Colosseum.BETS_PER_DAY - (int(s.bets) if int(s.bet_day) == Colosseum.today() else 0)
	var pv := _vbox_panel("🎰 Ставки", 900)
	var v: VBoxContainer = pv[1]
	_info(v, "Букмекер-гоблін шепоче: «Чесна гра! Майже. Ну, чесніша, ніж у тітки Глашки.»", 16, Color("#ffe6b3"))
	_info(v, "💰 %d · ставок сьогодні лишилось: %d" % [int(p.gold), left], 16, Game.C_GOLD)
	var sides := [[m.a, float(m.pa)], [m.b, 1.0 - float(m.pa)]]
	for i in 2:
		var g: Dictionary = sides[i][0]
		var ch: float = sides[i][1]
		_info(v, "%s %s — шанс %d%%, виплата ×%.2f · «%s»" % [g.icon, g.name, int(ch * 100), Colosseum.payout(ch), g.line], 17, Color.WHITE)
		var r := _row(v)
		for amt in Colosseum.BETS:
			_small_btn(r, "%d 💰 на %s" % [amt, g.name.split(" ")[0]], func():
				var res := Colosseum.bet(m, i, amt)
				if _err(str(res.get("err", ""))):
					return
				if res.won:
					toast("🎉 Переміг %s %s! Ти виграв %d 💰." % [res.winner.icon, res.winner.name, int(res.gain)], Game.C_GOLD, 5.0)
					Audio.sfx("quest")
				else:
					toast("😩 Переміг %s %s. Твої %d 💰 пішли на корм левам." % [res.winner.icon, res.winner.name, amt], Color("#ffb3b3"), 5.0)
				open_bets(b), left <= 0 or int(p.gold) < amt)
	var h := _row(v)
	_small_btn(h, "🔄 Інша пара", func(): open_bets(b))
	var c := _small_btn(h, "Назад", func(): open_colosseum(b))
	_show_overlay(pv[0], 0.4)
	c.grab_focus.call_deferred()


# ---------------------------------------------------------------- легенди-супутники

func _legend_head(v: VBoxContainer, id: String) -> void:
	var X := Bonds.L(id)
	_info(v, "%s %s — %s" % [X.icon, X.name, X.title], 22, Game.C_GOLD)
	_info(v, "%s · %s" % [X.type, Bonds.role_name(id)], 16, Color("#ffd6ec"))


## Сцена зустрічі з легендою: вступ і вибір — піти разом чи пізніше.
func open_legend_meet(id: String) -> void:
	var X := Bonds.L(id)
	var pv := _vbox_panel("✨ Нова зустріч!", 900)
	var v: VBoxContainer = pv[1]
	_legend_head(v, id)
	Voice.stop()
	for line in X.intro:
		var who := str(line.who)
		Voice.say_more(who, str(line.text), str(X.gender) if who == str(X.name) else "")
		_info(v, ("%s: %s" % [who, line.text]) if who != "Оповідач" else str(line.text), 17, Color.WHITE if who != "Оповідач" else Color(1, 1, 1, 0.7))
	_info(v, X.bio, 15, Color(1, 1, 1, 0.55))
	var h := _row(v)
	var b := _small_btn(h, "🤝 Іти разом", func():
		var err := Bonds.meet(id, true)
		if err != "":
			toast("%s %s: «Тоді потім!» (%s) — U, щоб змінити загін." % [X.icon, X.name, err], Color("#ffd6ec"), 5.0)
		else:
			toast("%s %s приєдналася до загону! U — серця й загін." % [X.icon, X.name] if X.gender == "f" else "%s %s приєднався до загону! U — серця й загін." % [X.icon, X.name], Game.C_GOLD, 5.0)
		Audio.sfx("quest")
		close_overlay())
	_small_btn(h, "Може, пізніше", func():
		Bonds.meet(id, false)
		toast("%s %s: «Знайдеш мене, коли захочеш.» (U — серця)" % [X.icon, X.name], Color("#ffd6ec"), 4.0)
		close_overlay())
	_show_overlay(pv[0], 0.6)
	Audio.sfx("magic")
	b.grab_focus.call_deferred()


## «Серця» (U): знайомі легенди, загін, розмови, подарунки, розділи історії.
func open_hearts() -> void:
	var s := Bonds.st()
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("💞 Серця й загін", 1400)
	var v: VBoxContainer = pv[1]
	_tab_strip(v, "hearts")
	_info(v, "Загін: %d/%d · 💰 %d · Ти: %s" % [s.party.size(), Bonds.party_cap(), int(p.gold), "героїня" if s.gender == "f" else "герой"], 17, Game.C_GOLD)
	var top := _row(v)
	_small_btn(top, "🏡 Родина (F)", open_family)
	var P: Array = Bonds.party()
	if P.size() >= 2:
		var rel: Array = []
		for i in P.size():
			for j in range(i + 1, P.size()):
				var pv2 := Fun.pair(str(P[i]), str(P[j]))
				rel.append("%s & %s — %s (%d)" % [Bonds.L(str(P[i])).name, Bonds.L(str(P[j])).name, Fun.pair_name(pv2), int(pv2)])
		var syn := Fun.synergy()
		_info(v, "💞 Стосунки: %s · злагода: %s%d%% атаки" % [" · ".join(PackedStringArray(rel)), "+" if syn >= 0 else "", int(round(syn * 100))], 15, Color("#ffd6ec"))
	var vw := Fun.viewer()
	if not vw.is_empty():
		_info(v, "📡 Глядач у загоні до завтра: %s %s" % [Fun.VIEWER_ROLES[vw.role].icon, vw.name], 15, Color("#c9a7ff"))
	var met: Array = s.legends.keys()
	if met.is_empty():
		_info(v, "Ти ще ні з ким не познайомився. Легенди трапляються в містах, після перемог і в шахтах — тримай очі відкритими!", 17, Color(1, 1, 1, 0.75))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1000, mini(520, 132 * met.size()))
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	v.add_child(sc)
	for id in met:
		var X := Bonds.L(id)
		var k := Bonds.known(id)
		var t := Bonds.tier(float(k.bond))
		var hearts := "❤".repeat(t + 1) + "🤍".repeat(3 - t)
		var head := "%s %s — %s · %s · %s %d/100 (%s) · розділ %d/%d%s" % [X.icon, X.name, X.title, Bonds.role_name(id), hearts, int(k.bond), Bonds.TIER_NAMES[t], int(k.ch), X.chapters.size(), " · ⚔️ у загоні" if Bonds.in_party(id) else ""]
		var hl := Game.make_label(head, 17, Color.WHITE if Bonds.in_party(id) else Color(1, 1, 1, 0.8), 3)
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hl.custom_minimum_size.x = 960
		list.add_child(hl)
		var sig_l := Game.make_label("Фірмовий прийом: %s %s%s · %s" % [X.sig.icon, X.sig.name, " (посилено)" if int(k.sig) >= 2 else "", X.type], 14, Color(1, 1, 1, 0.5))
		list.add_child(sig_l)
		var r := HFlowContainer.new()
		r.add_theme_constant_override("h_separation", 8)
		list.add_child(r)
		if Bonds.in_party(id):
			_small_btn(r, "Відпустити з загону", func():
				Bonds.leave(id)
				open_hearts())
		else:
			_small_btn(r, "У загін", func():
				_err(Bonds.join(id))
				open_hearts())
		_small_btn(r, "💬 Поговорити", func():
			var res := Bonds.talk(id)
			Voice.say(str(X.name), str(res.line), str(X.gender))
			toast("%s %s: «%s»%s" % [X.icon, X.name, res.line, " (+%d ❤)" % int(res.gain) if float(res.gain) > 0 else ""], Color("#ffd6ec"), 6.0)
			if res.has("jealous"):
				toast("😤 %s: «%s»" % [res.jealous.name, res.jealous.text], Color("#ffb3b3"), 6.0)
			open_hearts())
		_small_btn(r, "🎁 Подарунок (%d 💰)" % Bonds.gift_cost(id), func():
			var g := Bonds.gift(id)
			if not _err(str(g.get("err", ""))):
				toast("%s %s %s (+%d ❤)" % [X.icon, X.name, "сяє від щастя: «Звідки ти знав?!»" if g.liked else "ніяково дякує.", int(g.gain)], Color("#ffd6ec"))
			open_hearts())
		var ch := Bonds.next_chapter(id)
		if not ch.is_empty():
			var rdy := Bonds.chapter_ready(id)
			_small_btn(r, ("📖 Розділ «%s»" % ch.title) if rdy else ("📖 «%s» — з %d ❤" % [ch.title, int(ch.bond)]), func(): open_chapter(id), not rdy)
		if not Family.married() and t >= 2:
			var perr := Family.can_propose(id)
			_small_btn(r, "💍 Освідчитися (%d 💰)" % Family.WEDDING_LEGEND if perr == "" else "💍 %s" % perr.trim_suffix("."), func():
				if not _err(Family.propose(id)):
					Audio.sfx("levelup")
					banner("ВЕСІЛЛЯ! 💒", "%s %s каже «так»! Таверна гуляє, Люмі плаче в хусточку. F — родина." % [X.icon, X.name])
					open_hearts(), perr != "")
		elif Family.st().spouse.get("legend", "") == id:
			_info(list, "💍 Твоє подружжя", 15, Color("#ffc6e6"))
	var c := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.5)
	c.grab_focus.call_deferred()


## Розділ історії легенди. З босом — бій-засідка; без — одразу нагорода.
func open_chapter(id: String) -> void:
	var X := Bonds.L(id)
	var ch := Bonds.next_chapter(id)
	if ch.is_empty():
		return
	var pv := _vbox_panel("📖 %s · %s" % [X.name, ch.title], 900)
	var v: VBoxContainer = pv[1]
	var texts: Array = ch.text
	var boss: bool = ch.has("boss")
	# з босом — показуємо зав'язку, а розв'язку після перемоги
	for i in (1 if boss else texts.size()):
		_info(v, texts[i], 18, Color.WHITE)
	if boss:
		_info(v, "⚔️ %s чекає!" % ch.boss.name, 18, Color("#ffb3b3"))
		var b := _button(v, "⚔️ До бою разом із %s" % X.name, func(): world.start_chapter_fight(id))
		_show_overlay(pv[0], 0.55)
		b.grab_focus.call_deferred()
		return
	var lines := Bonds.complete_chapter(id)
	_info(v, "🎁 " + " · ".join(PackedStringArray(lines)), 17, Game.C_GOLD)
	Audio.sfx("quest")
	var c := _button(v, "❤ Далі", open_hearts)
	_show_overlay(pv[0], 0.55)
	c.grab_focus.call_deferred()


## Після перемоги над босом розділу — розв'язка й нагорода.
func open_chapter_done(id: String, ch: Dictionary, lines: Array) -> void:
	var X := Bonds.L(id)
	var pv := _vbox_panel("📖 %s · %s" % [X.name, ch.title], 900)
	var v: VBoxContainer = pv[1]
	for i in range(1, ch.text.size()):
		_info(v, ch.text[i], 18, Color.WHITE)
	_info(v, "🎁 " + " · ".join(PackedStringArray(lines)), 17, Game.C_GOLD)
	var c := _button(v, "❤ Далі", close_overlay)
	_show_overlay(pv[0], 0.55)
	c.grab_focus.call_deferred()


# ---------------------------------------------------------------- події з вибором

## Подія з вибором. Якщо підключено Twitch і ввімкнено голосування — чат обирає !1/!2/!3, але стример може клікнути сам.
func open_event(ev: Dictionary) -> void:
	var pv := _vbox_panel("%s %s" % [ev.icon, ev.title], 860)
	var v: VBoxContainer = pv[1]
	_info(v, ev.text, 19, Color("#ffe6f4"))
	var decided := [false]
	var pick := func(i: int):
		if decided[0]:
			return
		decided[0] = true
		if Twitch.vote_active:
			Twitch.end_vote()
		_event_result(ev, i)
	var btns: Array = []
	for i in ev.opts.size():
		var o: Dictionary = ev.opts[i]
		var b := _button(v, "%d. %s" % [i + 1, o.label], pick.bind(i))
		btns.append(b)
	if Twitch.start_vote(ev.opts.size()):
		var secs := int(Game.settings.get("twitch_vote_secs", 25))
		var lbl := _info(v, "", 18, Color("#c9a7ff"))
		var left := [secs]
		var upd := func():
			var c := Twitch.vote_counts()
			var parts: Array = []
			for i in c.size():
				parts.append("!%d — %d" % [i + 1, int(c[i])])
			lbl.text = "📡 Чат голосує (%d с): %s" % [left[0], "   ".join(PackedStringArray(parts))]
		upd.call()
		var on_vote := func(_c): if is_instance_valid(lbl): upd.call()
		Twitch.vote_changed.connect(on_vote)
		lbl.tree_exiting.connect(func():
			if Twitch.vote_changed.is_connected(on_vote):
				Twitch.vote_changed.disconnect(on_vote)
			if not decided[0] and Twitch.vote_active:
				Twitch.end_vote())
		var tm := Timer.new()
		tm.process_mode = Node.PROCESS_MODE_ALWAYS
		tm.wait_time = 1.0
		v.add_child(tm)
		tm.timeout.connect(func():
			left[0] -= 1
			if decided[0]:
				tm.stop()
				return
			if left[0] > 0:
				upd.call()
				return
			tm.stop()
			var w := Twitch.end_vote()
			if w < 0:
				lbl.text = "📡 Чат мовчить. Обирай сам!"
			else:
				var lv: String = Chatter.LUMI.vote.pick_random()
				lbl.text = "📡 Чат обрав: %d. %s\n🌸 Люмі: «%s»" % [w + 1, ev.opts[w].label, lv]
				Voice.say("Люмі", lv, "f")
				Audio.sfx("quest")
				get_tree().create_timer(1.2, true).timeout.connect(func(): pick.call(w)))
		tm.start()
	_show_overlay(pv[0], 0.5)
	Audio.sfx("magic")
	if not btns.is_empty():
		btns[0].grab_focus.call_deferred()


func _event_result(ev: Dictionary, i: int) -> void:
	var res := Events.choose(ev, i)
	var fx: Dictionary = res.fx.duplicate()
	var fight = fx.get("fight")
	fx.erase("fight")
	var pv := _vbox_panel("%s %s" % [ev.icon, ev.opts[i].label], 820)
	var v: VBoxContainer = pv[1]
	_info(v, res.text, 19, Color.WHITE)
	if fight is Dictionary:
		_info(v, "⚔️ Бій! Переможеш — нагорода твоя.", 17, Color("#ffb3b3"))
		var b := _button(v, "⚔️ До бою!", func(): world.start_ambush(fight, fx))
		_show_overlay(pv[0], 0.5)
		b.grab_focus.call_deferred()
		return
	var lines := Events.apply(fx)
	if not lines.is_empty():
		_info(v, " · ".join(PackedStringArray(lines)), 17, Game.C_GOLD)
	var c := _button(v, "Далі", close_overlay)
	_show_overlay(pv[0], 0.5)
	c.grab_focus.call_deferred()


func open_stable(b: Dictionary) -> void:
	var t := Travel.st()
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("Стайня · %s" % b.name, 940)
	var v: VBoxContainer = pv[1]
	_info(v, "Конюх жує соломинку: «Верхи — вдвічі швидше. Пішки — вдвічі романтичніше. Обирай.»", 17, Color("#ffe6b3"))
	_info(v, "💰 %d · На мапі: X — сісти верхи / злізти. Дорогою тварини мчать, у лісі й горах повільніші." % int(p.gold), 16, Game.C_GOLD)
	var rz := _row(v)
	_small_btn(rz, "🐾 Зоокрамниця поруч (пітомці)", func(): open_pet_shop(b))
	for id in Travel.MOUNTS:
		var M: Dictionary = Travel.MOUNTS[id]
		var own: bool = t.mounts.has(id)
		var cur: bool = own and str(t.mount) == id
		var head := "%s %s — швидкість ×%.2f (бездоріжжя ×%.2f)" % [M.icon, M.name, float(M.speed), float(M.rough)]
		if M.has("lvl"):
			head += " · від %d рівня" % int(M.lvl)
		_info(v, head + ("  ✅ зараз твій" if cur else ""), 17, Color.WHITE if own else Color(1, 1, 1, 0.9))
		_info(v, M.desc, 15, Color(1, 1, 1, 0.65))
		var r := _row(v)
		if not own:
			_small_btn(r, "Купити за %d 💰" % int(M.cost), func():
				if not _err(Travel.buy_mount(id)):
					toast("%s Тепер у тебе є %s! Ти вже верхи (X — злізти)." % [M.icon, M.name], Game.C_GOLD, 5.0)
					Audio.sfx("horse")
					open_stable(b), int(p.gold) < int(M.cost) or int(p.lvl) < int(M.get("lvl", 1)))
		elif not cur:
			_small_btn(r, "Осідлати", func():
				Travel.choose_mount(id)
				toast("%s Осідлано: %s." % [M.icon, M.name], Color("#ffe6b3"))
				open_stable(b))
	var c := _button(v, "Вийти", close_overlay)
	_show_overlay(pv[0], 0.35)
	c.grab_focus.call_deferred()


func open_harbor(b: Dictionary) -> void:
	var wd: WorldData = world.wd
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("Гавань · %s" % b.name, 980)
	var v: VBoxContainer = pv[1]
	if not Travel.is_harbor(wd, b):
		_info(v, "Кораблів тут немає. Тільки чайки, і ті пішки.", 17)
	else:
		_info(v, "Капітан у капелюсі з папугою: «Квиток туди — платиш. Назад — теж платиш. Кракен — безкоштовно.»", 17, Color("#bfe6ff"))
		_info(v, "💰 %d · Час у морі минає, як і на суші. По дорозі можуть статися пригоди — і пірати." % int(p.gold), 16, Game.C_GOLD)
		var S := Travel.ship()
		var ry := _row(v)
		if S.is_empty():
			_small_btn(ry, "⚓ Верф: купити власний корабель — %d 💰 (плавання без квитків)" % Travel.SHIP_COST, func(): open_shipyard(b), int(p.gold) < Travel.SHIP_COST)
		else:
			_small_btn(ry, "⚓ Верф: «%s» (корпус %d · гармати %d · вітрила %d)" % [S.name, int(S.hull), int(S.cannons), int(S.sails)], func(): open_shipyard(b))
		if not S.is_empty():
			var rs := _row(v)
			_small_btn(rs, "⛵ Вийти в море на «%s» — плисти куди завгодно (WASD/клік, E біля берега — зійти)" % S.name, func():
				_err(world.set_sail(b)))
			_info(v, "Зі своїм кораблем ти сам(а) кермуєш: острови, чужі береги, бухти без портів — усе твоє. Квитки — для пасажирів.", 15, Color(1, 1, 1, 0.6))
		_island_offer_row(v, b)
		if Island.owned() and S.is_empty():
			var fi := Island.fare_from(b)
			_small_btn(_row(v), "🏝️ Пасажиром на свій острів «%s» — %.1f дн. · %d 💰" % [Island.name_of(), Island.days_from(b), fi], func():
				_err(world.sail_island(b)), int(p.gold) < fi)
		var routes := Travel.routes(wd, b) if S.is_empty() else []
		if routes.is_empty() and S.is_empty():
			_info(v, "Жодного іншого порту в Дивосвіті. Підозріло.", 16, Color("#ffb3b3"))
		for r in routes:
			var to: Dictionary = r.b
			var known: bool = world.fog[int(to.y) * Defs.W + int(to.x)] > 0
			var nm: String = to.name if known else "невідомий порт"
			var where: String = wd.realms[to.owner].full_name if known else "на %s" % r.dir
			var own := Travel.has_ship()
			var dd := float(r.days) * (1.0 - 0.15 * int(S.get("sails", 0))) if own else float(r.days)
			var line := "⛵ %s (%s)%s — %.1f дн. · %s" % [nm, where, " · 🏝️ інший берег" if r.other else "", dd, "свій корабель" if own else "%d 💰" % int(r.fare)]
			var row := _row(v)
			_small_btn(row, line, func():
				_err(world.sail_to(b, to)), not own and int(p.gold) < int(r.fare))
	var c := _button(v, "Вийти", close_overlay)
	_show_overlay(pv[0], 0.35)
	c.grab_focus.call_deferred()


## Верф: купити корабель і покращити корпус, гармати й вітрила.
func open_shipyard(b: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("⚓ Верф · %s" % b.name, 940)
	var v: VBoxContainer = pv[1]
	_info(v, "Майстер верфі стукає по дошці: «Дуб! Смола! Жодної дірки… майже.» · 💰 %d" % int(p.gold), 17, Color("#bfe6ff"))
	var S := Travel.ship()
	if S.is_empty():
		_info(v, "Власний корабель: плаваєш без квитків, швидше з вітрилами, а пірати… трапляються частіше. Бо в тебе є що грабувати.", 16)
		var r := _row(v)
		_small_btn(r, "Купити корабель — %d 💰" % Travel.SHIP_COST, func():
			if not _err(Travel.buy_ship()):
				Audio.sfx("horn")
				toast("⛵ Твій корабель — «%s»! Капітан(ка) %s на борту." % [Travel.ship().name, Game.state.hero_name], Game.C_GOLD, 6.0)
				open_shipyard(b), int(p.gold) < Travel.SHIP_COST)
	else:
		_info(v, "⛵ «%s» · відбито абордажів: %d" % [S.name, int(S.get("won", 0))], 19, Game.C_GOLD)
		for part in Travel.SHIP_PARTS:
			var P: Dictionary = Travel.SHIP_PARTS[part]
			var lv := int(S.get(part, 0))
			var c := Travel.part_cost(part)
			_info(v, "%s %s — рівень %d/3 · %s" % [P.icon, P.name, lv, P.desc], 16)
			var r := _row(v)
			_small_btn(r, "Покращити — %d 💰" % c if c > 0 else "Максимум ✅", func():
				if not _err(Travel.upgrade(part)):
					Audio.sfx("mine")
					open_shipyard(b), c < 0 or int(p.gold) < c)
	var rr := _row(v)
	_small_btn(rr, "⚓ Назад до гавані", func(): open_harbor(b))
	var cl := _button(v, "Вийти", close_overlay)
	_show_overlay(pv[0], 0.35)
	cl.grab_focus.call_deferred()


func open_estate_agent(b: Dictionary) -> void:
	var h := Estate.house()
	var pv := _vbox_panel("Маєтки · агент з нерухомості", 900)
	var v: VBoxContainer = pv[1]
	_info(v, "Агент у капелюсі з пір'ям: «Будинок мрії! Вид на площу, сусіди майже не співають уночі.»", 17, Color("#ffd6ec"))
	if h.is_empty():
		var H0: Dictionary = Estate.HOUSE_LEVELS[0]
		_info(v, "%s у королівстві %s — %d 💰. %s Дім стоїть окремо на тихій вільній ділянці (не в місті) — його буде видно на мапі 🏠." % [H0.name, world.wd.realms[int(b.owner)].name, int(H0.cost), H0.desc])
		_info(v, "Вдома: сон відновлює сили, город, скриня, прибудови (бібліотека, майстерня, лабораторія…).", 16, Color(1, 1, 1, 0.7))
		var r := _row(v)
		_small_btn(r, "🏠 Купити дім тут", func():
			if not _err(Estate.buy_house(b)):
				var hc := Domain.home_cell()
				world.reveal_cells([hc.y * Defs.W + hc.x], 255)
				toast("🏠 Вітаємо з новосіллям! Твій дім — на мапі 🏠 (M → H). Підійди й натисни E." , Game.C_GOLD, 6.0)
				close_overlay())
	else:
		var hb: Dictionary = world.wd.baronies[int(h.barony)]
		_info(v, "Твій дім (%s) стоїть окремо неподалік %s — на мапі 🏠. Огляд — клавіша H." % [Estate.HOUSE_LEVELS[int(h.lvl)].name, hb.name])
	var c := _button(v, "Вийти", close_overlay)
	_show_overlay(pv[0], 0.35)
	c.grab_focus.call_deferred()


## Дім (H): лише огляд — що росте, що збудовано, що можна зробити сьогодні. Усе робиться на місці:
## город — на подвір'ї, будівництво — за робочим столом у домі, ремесла — за столами в домі.
func open_house(b: Dictionary) -> void:
	var h := Estate.house()
	if h.is_empty():
		toast("У тебе ще немає дому. Купи в «Маєтках» будь-якого містечка.", Color(1, 1, 1, 0.8))
		return
	var p := Player.ensure(Game.state)
	var HL: Dictionary = Estate.HOUSE_LEVELS[int(h.lvl)]
	var hb: Dictionary = world.wd.baronies[int(h.barony)]
	var pv := _vbox_panel("🏠 %s неподалік %s" % [HL.name, hb.name], 940)
	var v: VBoxContainer = pv[1]
	_info(v, HL.desc, 16, Color("#ffd6ec"))
	_info(v, "💰 %d · Трави: %s · Ремесла: %s" % [int(p.gold), _herbs_text(p), _prof_text()], 16, Game.C_GOLD)
	_info(v, "🌱 Город (%d/%d): %s" % [h.plots.size(), Estate.plots_cap(), _plots_text(h)], 17)
	var an: Array = h.annex.map(func(k): return "%s %s" % [Estate.ANNEXES[k].icon, Estate.ANNEXES[k].name])
	_info(v, "🏗️ Прибудови на подвір'ї (%d/%d): %s" % [h.annex.size(), int(HL.annex), ", ".join(PackedStringArray(an)) if not an.is_empty() else "немає"], 17)
	var ready: Array = []
	for k in h.annex:
		if k in ["cellar", "coop", "training", "kennel", "library"] and not Estate.done_today(k):
			ready.append(Estate.ANNEXES[k].icon)
		elif k == "apiary" and not Estate.done_today("apiary", false, 2):
			ready.append("🐝")
	if not ready.is_empty():
		_info(v, "✨ Сьогодні чекають на тебе: %s" % " ".join(PackedStringArray(ready)), 17, Color("#9dffb0"))
	_info(v, "Як усе влаштовано: у домі — ліжко, камін, шафа, скриня, піч, верстак, ювелірний і алхімічний столи та 🗄️ робочий стіл (будівництво). На подвір'ї — город і прибудови.", 15, Color(1, 1, 1, 0.6))
	var c := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.4)
	_overlay_music("home")
	c.grab_focus.call_deferred()


func _plots_text(h: Dictionary) -> String:
	var plots_txt: Array = []
	for pl in h.plots:
		var C: Dictionary = Estate.CROPS[pl.crop]
		var left := Estate.grow_days(pl.crop) - (Estate.today() - int(pl.day))
		plots_txt.append("%s %s%s" % [C.icon, C.name, " — достигло!" if left <= 0 else " — ще %.1f дн." % left])
	return ", ".join(PackedStringArray(plots_txt)) if not plots_txt.is_empty() else "порожньо"


## Город на подвір'ї: посадити будь-яку культуру, зібрати врожай.
func open_garden(b: Dictionary) -> void:
	var h := Estate.house()
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("🌱 Город · фермерство %d" % Estate.prof_lvl("farming"), 980)
	var v: VBoxContainer = pv[1]
	_info(v, "Грядки (%d/%d): %s" % [h.plots.size(), Estate.plots_cap(), _plots_text(h)], 17)
	_info(v, "💰 %d · Зібрано: %s" % [int(p.gold), _herbs_text(p)], 16, Game.C_GOLD)
	var r := _row(v)
	for k in Estate.CROPS:
		var C: Dictionary = Estate.CROPS[k]
		var bt := _small_btn(r, "%s %s (%d💰, %d дн.)" % [C.icon, C.name, int(C.seed), int(Estate.grow_days(k))], func():
			if not _err(Estate.plant(k)):
				open_garden(b), Estate.prof_lvl("farming") < int(C.lvl))
		if Estate.prof_lvl("farming") < int(C.lvl):
			bt.tooltip_text = "Потрібне фермерство %d рівня" % int(C.lvl)
	var r2 := _row(v)
	_small_btn(r2, "🧺 Зібрати врожай", func():
		toast(Estate.harvest(), Color("#7dff9a"), 5.0)
		open_garden(b))
	_small_btn(r2, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.4)


## Робочий стіл (у домі) / Контора (у землях): тут і лише тут — будівництво й розширення.
func open_office(b: Dictionary, kind: String = "house") -> void:
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("🗄️ %s" % ("Робочий стіл — будівництво дому" if kind == "house" else "Контора — будівництво земель"), 1000)
	var v: VBoxContainer = pv[1]
	_info(v, "Креслення, рахунки, печатка й чорнильниця, яку ти вже двічі перекинув(ла). 💰 %d" % int(p.gold), 16, Color("#ffd6ec"))
	if kind == "house":
		var h := Estate.house()
		var HL: Dictionary = Estate.HOUSE_LEVELS[int(h.lvl)]
		_info(v, "🏠 %s · прибудов %d/%d · скриня %d місць · грядок %d" % [HL.name, h.annex.size(), int(HL.annex), Estate.stash_cap(), Estate.plots_cap()], 17, Game.C_GOLD)
		if int(h.lvl) < Estate.HOUSE_LEVELS.size() - 1:
			var NX: Dictionary = Estate.HOUSE_LEVELS[int(h.lvl) + 1]
			var r0 := _row(v)
			_small_btn(r0, "⬆️ Розширити до «%s» (%d💰): +грядки, +скриня, +місце для прибудови" % [NX.name, int(NX.cost)], func():
				if not _err(Estate.upgrade_house()):
					toast("🏠 Тепер у тебе %s! Зайди надвір — подивись." % NX.name, Game.C_GOLD, 5.0)
					open_office(b, kind))
		_info(v, "Прибудови на подвір'ї:", 17)
		for k in Estate.ANNEXES:
			var A: Dictionary = Estate.ANNEXES[k]
			var has: bool = h.annex.has(k)
			var r := _row(v)
			_info(r, "%s %s — %s" % [A.icon, A.name, A.desc], 15, Color(1, 1, 1, 0.55) if has else Color.WHITE).custom_minimum_size.x = 720
			_small_btn(r, "✅ Є" if has else "Збудувати %d💰" % int(A.cost), func():
				if not _err(Estate.build_annex(k)):
					toast("Збудовано: %s %s!" % [A.icon, A.name], Game.C_GOLD)
					open_office(b, kind), has)
	else:
		var L := Estate.land()
		if L.is_empty():
			_info(v, "Земель ще немає.", 17)
		else:
			var T: Dictionary = Estate.LAND_TIERS[int(L.tier)]
			_info(v, "🏰 %s «%s» · ремісничих ділянок %d/%d · рівень будівель до %d · 🪵 %d · 🪨 %d · 💰 %d (у казні %d)" % [T.name, L.name, Domain.lots_used(L), int(T.lots), Estate.max_lvl(L), int(L.wood), int(L.stone), int(p.gold), int(L.gold)], 17, Game.C_GOLD)
			_info(v, "Кожна будівля — одна: її не дублюють, а підіймають рівень. Житло, поля, ліс, копальні й мури ділянок не займають.", 14, Color(1, 1, 1, 0.65))
			var ol := _scroll_list(v, 420)
			for z in Estate.ZONES:
				_left(ol, Estate.ZONES[z], 18, Color("#ffd6ec"))
				for k in Estate.LAND_BUILD:
					var B: Dictionary = Estate.LAND_BUILD[k]
					if str(B.zone) != z:
						continue
					var cur := Domain.lvl(L, k)
					var cost := Estate.build_cost(k, cur)
					var r := _row(ol)
					_info(r, "%s %s %s — %s" % [B.icon, B.name, ("★".repeat(cur) + " (рів. %d)" % cur) if cur > 0 else "", B.desc], 15, Color.WHITE if cur > 0 else Color(1, 1, 1, 0.8)).custom_minimum_size.x = 620
					var full := cur >= Estate.max_lvl(L)
					_small_btn(r, ("✅ Найвищий" if full else ("⬆️ Рів. %d: " % (cur + 1) if cur > 0 else "🏗️ ") + "%d💰%s%s" % [int(cost.gold), " %d🪵" % int(cost.wood) if int(cost.wood) > 0 else "", " %d🪨" % int(cost.stone) if int(cost.stone) > 0 else ""]), func():
						if not _err(Estate.build_land(k)):
							toast("%s %s — тепер рівень %d!" % [B.icon, B.name, Domain.lvl(Estate.land(), k)], Game.C_GOLD)
							open_office(b, kind), full)
			if int(L.tier) < Estate.LAND_TIERS.size() - 1:
				var NX2: Dictionary = Estate.LAND_TIERS[int(L.tier) + 1]
				var r3 := _row(v)
				_small_btn(r3, "⬆️ До «%s» (%d💰, %d🪨, ранг %s)" % [NX2.name, int(NX2.cost), 20 * (int(L.tier) + 1), Guild.RANKS[int(NX2.rank)]], func():
					if not _err(Estate.upgrade_land()):
						toast("🏰 Твої землі тепер — %s!" % NX2.name, Game.C_GOLD, 6.0)
						open_office(b, kind))
	var c := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.4)
	c.grab_focus.call_deferred()


## Бібліотека: раз на день — одна книга.
func open_library(b: Dictionary) -> void:
	var pv := _vbox_panel("📚 Бібліотека", 900)
	var v: VBoxContainer = pv[1]
	var read := Estate.done_today("library")
	_info(v, "Пахне пилом і пригодами. Читати можна одну книгу на день. %s" % ("Сьогодні вже прочитано — приходь завтра." if read else "Що сьогодні?"), 16, Color("#ffd6ec"))
	for id in Estate.BOOKS:
		var B: Dictionary = Estate.BOOKS[id]
		var r := _row(v)
		_info(r, "%s %s — %s" % [B.icon, B.name, B.desc], 16).custom_minimum_size.x = 640
		_small_btn(r, "📖 Читати", func():
			var res := Estate.read_book(id)
			if res == "🗺️ maps":
				var ds: Array = world.wd.dungeons.filter(func(d): return not d.get("final", false))
				var D: Dictionary = ds.pick_random()
				var cells: Array = []
				for dy in range(-6, 7):
					for dx in range(-6, 7):
						cells.append(clampi(int(D.y) + dy, 0, Defs.H - 1) * Defs.W + clampi(int(D.x) + dx, 0, Defs.W - 1))
				world.reveal_cells(cells, 255)
				res = "🗺️ На старій мапі позначено «%s». Туман навколо розвіявся." % D.name
			toast(res, Game.C_GOLD, 6.0)
			open_library(b), read)
	var c := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.4)
	c.grab_focus.call_deferred()


## Прибудова на подвір'ї: своя щоденна дія.
func open_annex(b: Dictionary, key: String) -> void:
	if key == "library":
		open_library(b)
		return
	var A: Dictionary = Estate.ANNEXES[key]
	var res := Estate.annex_action(key)
	_simple_panel("%s %s" % [A.icon, A.name], "%s\n\n%s" % [res, A.desc], b)
	set_player(Player.short(Player.ensure(Game.state)))


func _herbs_text(p: Dictionary) -> String:
	var hs := Estate.herbs(p)
	var parts: Array = []
	for k in hs:
		if int(hs[k]) > 0:
			parts.append("%s%d" % [Estate.CROPS[k].icon, int(hs[k])])
	return " ".join(PackedStringArray(parts)) if not parts.is_empty() else "немає"


func _prof_text() -> String:
	var pr := Estate.profs()
	var parts: Array = []
	for k in Estate.PROFS:
		parts.append("%s %d" % [Estate.PROFS[k], int(pr[k].lvl)])
	return ", ".join(PackedStringArray(parts))


func open_stash(b: Dictionary) -> void:
	var h := Estate.house()
	if h.is_empty() or (world.town != null and world.town.mode == "manor"):
		# v0.32: скриня в садибі власних земель
		# v0.39: склад поселення — безкінечний, туди ж авантюристи носять знахідки
		var d := Domain.st()
		var wt := Domain.warehouse(Domain.cur())
		if d.get("stash") is Array and not d.stash.is_empty():
			wt.append_array(d.stash)
			d.stash = []
		h = {"stash": wt, "manor": true}
	var cap: int = Domain.STORE_INF if h.has("manor") else Estate.stash_cap()
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel(("📦 Склад «%s» (%d речей, місця ∞)" % [Domain.cur().get("name", "поселення"), h.stash.size()]) if h.has("manor") else "Скриня (%d/%d)" % [h.stash.size(), cap], 900)
	var v: VBoxContainer = pv[1]
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	v.add_child(hb)
	for side in ["bag", "stash"]:
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(420, 420)
		hb.add_child(col)
		col.add_child(Game.make_label("Торба" if side == "bag" else ("Склад" if h.has("manor") else "Скриня"), 18, Game.C_GOLD, 3))
		var arr: Array = p.bag if side == "bag" else h.stash
		var sc := ScrollContainer.new()
		sc.custom_minimum_size = Vector2(420, 400)
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		col.add_child(sc)
		var lst := VBoxContainer.new()
		sc.add_child(lst)
		for i in arr.size():
			var it: Dictionary = arr[i]
			var bt := Button.new()
			bt.text = ("→ " if side == "bag" else "← ") + it.name
			bt.add_theme_color_override("font_color", Items.RARITY[int(it.rarity)].col)
			bt.add_theme_font_size_override("font_size", 15)
			bt.alignment = HORIZONTAL_ALIGNMENT_LEFT
			bt.tooltip_text = Items.tooltip(it, p.gear.get(it.slot)) if it.has("slot") else Items.describe(it)
			bt.pressed.connect(func():
				if side == "bag":
					if h.stash.size() < cap:
						h.stash.append(p.bag[i])
						p.bag.remove_at(i)
				elif p.bag.size() < Player.bag_max(p):
					p.bag.append(h.stash[i])
					h.stash.remove_at(i)
				open_stash(b))
			lst.add_child(bt)
	_button(v, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.4)


func open_workshop(b: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("Майстерня · ковальство %d" % Estate.prof_lvl("smith"), 900)
	var v: VBoxContainer = pv[1]
	_info(v, "Ковадло дзвенить, молот важкий, пальці — поки що всі десять. Кращий коваль — краща річ.", 16, Color("#ffd6ec"))
	for ore in Estate.FORGE:
		var F: Dictionary = Estate.FORGE[ore]
		var have := int(p.ore.get(ore, 0))
		var r := _row(v)
		var l := Game.make_label("%s: %d/%d → предмет ~%d рівня" % [Player.ORES[ore].name, have, int(F.need), maxi(int(F.lvl), int(p.lvl) - 2)], 16, Player.ORES[ore].color, 3)
		l.custom_minimum_size.x = 420
		r.add_child(l)
		var slots: Array = ["trinket", "amulet", "cloak"] if ore == "crystal" else ["weapon", "helmet", "armor", "gloves", "boots"]
		for sl in slots:
			var do_forge := func():
				var res := Estate.forge(ore, sl)
				if res.has("err"):
					_err(res.err)
				else:
					toast("🔨 Викувано: %s%s" % [res.item.name, (" · " + res.msg) if res.msg != "" else ""], Items.RARITY[int(res.item.rarity)].col, 5.0)
					open_workshop(b)
			_small_btn(r, "Кувати: %s" % Items.SLOT_NAME[sl], do_forge, have < int(F.need))
	_button(v, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.4)


func open_lab(b: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("Лабораторія · алхімія %d" % Estate.prof_lvl("alchemy"), 860)
	var v: VBoxContainer = pv[1]
	_info(v, "Колби булькають, щось димить фіолетовим. Брови поки на місці. Трави: %s" % _herbs_text(p), 16, Color("#ffd6ec"))
	for k in Estate.RECIPES:
		var R: Dictionary = Estate.RECIPES[k]
		var need: Array = []
		for h in R.need:
			need.append("%s %s×%d" % [Estate.CROPS[h].icon, Estate.CROPS[h].name, int(R.need[h])])
		var r := _row(v)
		var l := Game.make_label("%s ← %s%s" % [R.name, ", ".join(PackedStringArray(need)), "" if Estate.prof_lvl("alchemy") >= int(R.lvl) else " (алхімія %d)" % int(R.lvl)], 16, Color.WHITE, 3)
		l.custom_minimum_size.x = 600
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		r.add_child(l)
		var do_brew := func():
			toast("⚗️ " + Estate.brew(k), Color("#c9a7ff"))
			open_lab(b)
		_small_btn(r, "Зварити", do_brew, not Estate.can_brew(k))
	_button(v, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.4)


func open_land_office(b: Dictionary) -> void:
	var g := Guild.state()
	var T: Dictionary = Estate.LAND_TIERS[0]
	var pv := _vbox_panel("Земельна канцелярія", 860)
	var v: VBoxContainer = pv[1]
	_info(v, "Писар у трьох окулярах: «Землі корона дарує лише перевіреним авантюристам. І за мито, звісно. Мито — святе.»", 16, Color("#ffd6ec"))
	if Domain.towns().is_empty():
		_info(v, "%s поблизу %s: мито %d 💰, потрібен ранг гільдії %s (у тебе %s)." % [T.name, b.name, int(T.cost), Guild.RANKS[int(T.rank)], Guild.rank_name(g)])
		_info(v, "Ти отримаєш справжнє нове поселення на мапі поруч із цим містом: поля, рудні, податки, поселенці. Розвивай його від хутора до замку, а за заслуги — ставай бароном, герцогом і навіть королем!", 16, Color(1, 1, 1, 0.7))
		var r := _row(v)
		_small_btn(r, "📜 Отримати землю тут", func():
			if not _err(Estate.buy_land(b)):
				var nt := Domain.cur()
				world.reveal_cells([int(nt.y) * Defs.W + int(nt.x)], 255)
				toast("🏰 Тепер у тебе є власне поселення «%s»! Воно на мапі поруч — 🏰. Підійди й натисни E. (L — керувати)" % nt.name, Game.C_GOLD, 7.0)
				close_overlay())
	else:
		_info(v, "У тебе вже є володіння: %d поселень. Нові засновують у садибі (стіл управителя) — там, де стоїш на мапі." % Domain.towns().size())
		if Domain.side() >= 0:
			_info(v, "Сюзерен: %s. Заслуги ⭐ %d — проси титули в садибі." % [world.wd.realms[Domain.side()].full_name, int(Domain.st().merit)], 16, Game.C_GOLD)
	var c := _button(v, "Вийти", close_overlay)
	_show_overlay(pv[0], 0.35)
	c.grab_focus.call_deferred()


func open_land(b: Dictionary) -> void:
	if Domain.towns().is_empty():
		toast("Земель ще немає. Попроси в канцелярії при дворі (ранг гільдії D+).", Color(1, 1, 1, 0.8))
		return
	open_domain("towns")


## Чи герой зараз у поселенні t (щоб збирати казну й будувати на місці).
func _in_town(t: Dictionary) -> bool:
	return world.town != null and world.town.b.has("own") and int(world.town.b.own) == int(t.id)


# ---------------------------------------------------------------- володіння (v0.32)

const DOMAIN_TABS := [["towns", "🏘️ Поселення"], ["map", "🗺️ Мапа"], ["stats", "📊 Статистика"], ["court", "🏛️ Двір"], ["orders", "🗡️ Ордени й гільдії"], ["heroes", "🌟 Герої"],
	["army", "⚑ Військо"], ["title", "📜 Титул"], ["baronies", "🛡️ Баронства"], ["duchies", "👑 Герцогства"], ["world", "🌍 Світ"]]


## Загальне керування володіннями (L, Стіл управителя в садибі).
func open_domain(tab := "towns", sel := -1) -> void:
	var d := Domain.st()
	var p := Player.ensure(Game.state)
	var T := Domain.title()
	if tab == "map":
		open_domain_map()
		return
	var pv := _vbox_panel("%s %s %s — володіння" % [T.icon, Domain.title_name(), Game.state.get("hero_name", "")], 1040)
	var v: VBoxContainer = pv[1]
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	v.add_child(row)
	for tb in DOMAIN_TABS:
		if tb[0] == "baronies" and int(d.title) < 1:
			continue
		if tb[0] == "duchies" and int(d.title) < 3:
			continue
		var bt := Button.new()
		bt.text = tb[1]
		bt.toggle_mode = true
		bt.button_pressed = tb[0] == tab
		bt.focus_mode = Control.FOCUS_NONE
		bt.add_theme_font_size_override("font_size", 16)
		var tid: String = tb[0]
		bt.pressed.connect(func(): open_domain_map() if tid == "map" else open_domain(tid))
		row.add_child(bt)
	var liege := "—"
	var sd := Domain.side()
	if sd >= 0 and sd < world.wd.realms.size():
		liege = world.wd.realms[sd].full_name
	_info(v, "Поселень %d/%d · 👥 %d · заслуги ⭐ %d · %s: %s · 💰 %d · скарбниця %d" % [d.towns.size(), Domain.cap_towns(), Domain.total_pop(), int(d.merit),
		"союзник" if int(d.title) >= 3 else "сюзерен", liege, int(p.gold), int(d.treasury)], 16, Game.C_GOLD)
	var list := _scroll_list(v, 470)
	match tab:
		"towns":
			_domain_towns(list, sel)
		"title":
			_domain_title(list)
		"army":
			_domain_army(list)
		"baronies":
			_domain_baronies(list)
		"duchies":
			_domain_duchies(list)
		"stats":
			_domain_stats(list)
		"court":
			_domain_court(list)
		"orders":
			_domain_orders(list)
		"heroes":
			_domain_heroes(list)
		"world":
			_domain_world(list)
	_small_btn(_row(v), "👑 Престол (P) — шляхи, дипломатія, інтриги, торгівля, війна", func(): open_throne())
	var c := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.45)
	c.grab_focus.call_deferred()


func _domain_towns(list: VBoxContainer, sel: int) -> void:
	var d := Domain.st()
	if d.towns.is_empty():
		_info(list, "Земель ще немає. Попроси їх у земельній канцелярії при дворі будь-якого міста (ранг гільдії D+). Поселення з'явиться на мапі поруч.", 17)
		return
	var any_here := false
	for t in d.towns:
		var TT: Dictionary = Estate.LAND_TIERS[int(t.tier)]
		var B := Domain.barony_of(t)
		var here := _in_town(t)
		any_here = any_here or here
		var r := _row(list)
		var food_ico := "🍞" if int(t.food) > 20 else "⚠️🍞"
		_info(r, "%s🏰 %s «%s»%s · 👥 %d/%d · %s %d · 🪵 %d · 🪨 %d · ⛏️ %d · 💰 %d · 😊 %d%% · 🛡️ %d" % ["📍 " if here else "", TT.name, t.name,
			(" (%s)" % B.name) if not B.is_empty() else "", int(t.pop), int(TT.cap), food_ico, int(t.food), int(t.wood), int(t.stone), int(t.ore), int(t.gold), int(t.happy), int(t.garrison)],
			15, Game.C_GOLD if here else Color.WHITE).custom_minimum_size.x = 980
		var r2 := _row(list)
		var tid := int(t.id)
		_small_btn(r2, "🔎 Деталі", func(): open_town_panel(Domain.town(tid)))
		_small_btn(r2, "🧭 Шлях сюди", func():
			var tt := Domain.town(tid)
			if world.go_to_cell(Vector2i(int(tt.x), int(tt.y) + 1)) or world.go_to_cell(Vector2i(int(tt.x), int(tt.y))):
				close_overlay()
				toast("🧭 Шлях до «%s» прокладено." % tt.name, Game.C_ACCENT2)
			else:
				toast("Пішки туди не дійти.", Color("#ffb3b3")), world.town != null)
		# барон і вище — загальне керування: збір казни з будь-якого поселення, податки на відстані
		if int(d.title) >= 1 or here:
			_small_btn(r2, "💰 Забрати казну (%d)" % int(t.gold), func():
				toast("Забрано %d 💰." % Domain.collect([tid]), Game.C_GOLD)
				open_domain("towns"), int(t.gold) <= 0)
		for i in Domain.TAXES.size():
			_small_btn(r2, "Податки: %s" % Domain.TAXES[i].name, func():
				Domain.town(tid).tax = i
				open_domain("towns"), int(t.tax) == i)
	var rr := _row(list)
	if int(d.title) >= 1:
		var ids: Array = d.towns.map(func(x): return int(x.id))
		_small_btn(rr, "💰 Зібрати казну з усіх поселень", func():
			toast("👑 Скарбники об'їхали всі володіння: +%d 💰" % Domain.collect(ids), Game.C_GOLD, 5.0)
			open_domain("towns"))
	if int(d.treasury) > 0:
		_small_btn(rr, "🏦 Забрати скарбницю управителів (%d)" % int(d.treasury), func():
			toast("+%d 💰 зі скарбниці." % Domain.collect_treasury(), Game.C_GOLD)
			open_domain("towns"))
	# нове поселення — там, де стоїть герой на мапі
	if d.towns.size() < Domain.cap_towns():
		var cost: int = Domain.FOUND_COST[mini(d.towns.size(), Domain.FOUND_COST.size() - 1)]
		_info(list, "🏗️ Можна заснувати ще %d поселень. Нове з'явиться біля того місця на мапі, де ти стоїш (не ближче 3 клітинок до міст і підземель)." % (Domain.cap_towns() - d.towns.size()), 15, Color("#a8f0c0"))
		var r3 := _row(list)
		_small_btn(r3, "🏗️ Заснувати поселення тут (%d💰)" % cost, func():
			if not _err(Domain.found(world.wd, Vector2i(world.hero_cell()))):
				var nt := Domain.cur()
				toast("🏗️ Засновано «%s»! Дивись на мапі 🏰 — підійди й натисни E." % nt.name, Game.C_GOLD, 6.0)
				world.reveal_cells([int(nt.y) * Defs.W + int(nt.x)], 255)
				world.markers.queue_redraw()
				open_domain("towns"), world.town != null)
		if world.town != null:
			_info(list, "(Засновувати можна лише з мапи світу — вийди з поселення.)", 14, Color(1, 1, 1, 0.55))
	else:
		_info(list, "Більше поселень дозволить вищий титул — див. «📜 Титул і заслуги».", 15, Color(1, 1, 1, 0.6))


## v0.34: будівля власного поселення — рівень, що дає, підняти рівень; для рудні — забрати руду й спуститися в шахту.
func open_land_bld(b: Dictionary, key: String) -> void:
	var L := Estate.land()
	var B: Dictionary = Estate.LAND_BUILD[key]
	var cur := Domain.lvl(L, key)
	var pv := _vbox_panel("%s %s %s" % [B.icon, B.name, "★".repeat(cur)], 860)
	var v: VBoxContainer = pv[1]
	_info(v, "%s" % B.desc, 17, Color("#ffd6ec"))
	var st: Dictionary = L.get("st", {})
	_info(v, "Рівень %d/%d · робочих місць %d · працює людей %d%% · учора: 🍞 %+d · 🪵 %+d · 🪨 %+d · ⛏️ %+d · 💰 %+d" % [cur, Estate.max_lvl(L), int(B.get("jobs", 0)) * cur,
		int(Domain.staff_eff(L) * 100), int(st.get("food", 0)), int(st.get("wood", 0)), int(st.get("stone", 0)), int(st.get("ore", 0)), int(st.get("gold", 0))], 16, Game.C_GOLD)
	var r := _row(v)
	if cur < Estate.max_lvl(L):
		var c := Estate.build_cost(key, cur)
		_small_btn(r, "⬆️ Підняти до рівня %d (%d💰 %d🪵 %d🪨)" % [cur + 1, int(c.gold), int(c.wood), int(c.stone)], func():
			if not _err(Estate.build_land(key)):
				toast("%s %s — рівень %d!" % [B.icon, B.name, Domain.lvl(Estate.land(), key)], Game.C_GOLD)
				if world.town != null:
					world.enter_place.call_deferred(b, "land")
				close_overlay())
	match key:
		"mine":
			_small_btn(r, "⛏️ Забрати руду (%d)" % int(L.ore), func():
				toast(Domain.take_ore(Estate.land()), Game.C_GOLD, 5.0)
				open_land_bld(b, key))
			_small_btn(r, "🕳️ Спуститися в шахту", func():
				close_overlay()
				world.enter_dungeon(world.mine_info(b)))
		"houses":
			_info(v, "👥 %d/%d жителів · працездатних %d · робочих місць %d · за місяць: 👶 %d народилось, ✝️ %d померло, 🚶 %d прийшло, %d пішло" % [int(L.pop), Domain.cap_of(L), Domain.labour_of(L), Domain.jobs_of(L),
				int(L.m.get("births", 0)), int(L.m.get("deaths", 0)), int(L.m.get("arrived", 0)), int(L.m.get("left", 0))], 16)
			for w in Estate.SETTLER_WAYS:
				var W: Dictionary = Estate.SETTLER_WAYS[w]
				_small_btn(r, "%s (%d💰)" % [W.name, int(W.gold)], func():
					var msg := Estate.invite_settlers(w)
					toast(msg, Color("#a8f0c0") if msg.begins_with("Глашатаї") else Color("#ffb3b3"), 5.0)
					open_land_bld(b, key))
		"fishery":
			if Island.on_island(world.wd, Vector2i(int(L.x), int(L.y))):
				_island_block(v, L)
		"barracks", "walls":
			_info(v, "🛡️ Гарнізон %d / можна набрати %d (з населення %d)" % [int(L.garrison), Domain.levy_cap(L), int(L.pop)], 16)
		"guild_adv", "guild_thief", "guild_trade":
			var kind: String = {"guild_adv": "adv", "guild_thief": "thief", "guild_trade": "trade"}[key]
			var G := Orgs.guild(kind)
			if not G.is_empty():
				_info(v, "%s · членів %d · заробили %d 💰 у скарбницю" % [G.name, int(G.members), int(G.get("gold", 0))], 16)
		"order_hall":
			var O: Dictionary = Orgs.ensure().order
			_info(v, ("🗡️ %s · лицарів %d/%d" % [O.name, int(O.knights), Orgs.order_cap()]) if not O.is_empty() else "Ордену ще нема — заснуй у вікні володінь (L → 🗡️ Ордени й гільдії).", 16)
	var c2 := _button(v, "Вийти", close_overlay)
	_show_overlay(pv[0], 0.35)
	c2.grab_focus.call_deferred()


## Деталі одного поселення: місцевість, видобуток, будівлі з рівнями, населення й військо.
func open_town_panel(t: Dictionary) -> void:
	if t.is_empty():
		return
	Domain.set_cur(int(t.id))
	var TT: Dictionary = Estate.LAND_TIERS[int(t.tier)]
	var here := _in_town(t)
	var m := Domain.terrain_mix(world.wd, t)
	var pv := _vbox_panel("%s «%s»" % [TT.name, t.name], 980)
	var v: VBoxContainer = pv[1]
	_info(v, "%s Місцевість: %s. %s" % [TT.desc, Domain.mix_text(m), "" if here else "Будувати й кликати поселенців — на місці (Контора)."], 16, Color("#ffd6ec"))
	var st: Dictionary = t.get("st", {})
	_info(v, "👥 %d/%d (+%d в дорозі) · працездатних %d, робочих місць %d (%d%%) · 🛡️ гарнізон %d/%d · 😊 %d%% · податки: %s" % [int(t.pop), Domain.cap_of(t), int(t.incoming),
		Domain.labour_of(t), Domain.jobs_of(t), int(Domain.staff_eff(t) * 100), int(t.garrison), Domain.levy_cap(t), int(t.happy), Domain.TAXES[int(t.tax)].name], 16, Game.C_GOLD)
	_info(v, "Склади: 🍞 %d (%+d/день) · 🪵 %d (%+d) · 🪨 %d (%+d) · ⛏️ %d (%+d) · 💰 казна %d (%+d) · 📦 речей на складі %d (місця ∞)" % [int(t.food), int(st.get("food", 0)),
		int(t.wood), int(st.get("wood", 0)), int(t.stone), int(st.get("stone", 0)),
		int(t.ore), int(st.get("ore", 0)), int(t.gold), int(st.get("gold", 0)), Domain.warehouse(t).size()], 16)
	var by_zone := {}
	for k in t.get("lv", {}):
		if Estate.LAND_BUILD.has(k):
			var z: String = Estate.LAND_BUILD[k].zone
			if not by_zone.has(z):
				by_zone[z] = []
			by_zone[z].append("%s %s %d" % [Estate.LAND_BUILD[k].icon, Estate.LAND_BUILD[k].name, int(t.lv[k])])
	for z in Estate.ZONES:
		if by_zone.has(z):
			_info(v, "%s: %s" % [Estate.ZONES[z], ", ".join(PackedStringArray(by_zone[z]))], 15)
	var r := _row(v)
	_small_btn(r, "Наказ: %s" % Domain.FOCUS.get(str(t.focus), "—"), func():
		var ks: Array = Domain.FOCUS.keys()
		t.focus = ks[(ks.find(str(t.focus)) + 1) % ks.size()]
		open_town_panel(t))
	if here or int(Domain.st().title) >= 1:
		_small_btn(r, "💰 Забрати казну (%d)" % int(t.gold), func():
			toast("Забрано %d 💰." % Domain.collect([int(t.id)]), Game.C_GOLD)
			open_town_panel(t))
	if here:
		_small_btn(r, "⛏️ Забрати руду (%d)" % int(t.ore), func():
			toast(Domain.take_ore(t), Game.C_GOLD)
			open_town_panel(t))
		for w in Estate.SETTLER_WAYS:
			var W: Dictionary = Estate.SETTLER_WAYS[w]
			_small_btn(r, "%s (%d💰)" % [W.name, int(W.gold)], func():
				var msg := Estate.invite_settlers(w)
				toast(msg, Color("#a8f0c0") if msg.begins_with("Глашатаї рознесли") else Color("#ffb3b3"), 5.0)
				open_town_panel(t))
		_small_btn(r, "🗄️ Будівництво", func(): open_office({}, "land"))
	if bool(t.get("island", false)) or Island.on_island(world.wd, Vector2i(int(t.x), int(t.y))):
		_island_block(v, t)
	var r2 := _row(v)
	_small_btn(r2, "🗺️ Мапа володінь", func(): open_domain_map())
	_small_btn(r2, "⬅️ Усі володіння", func(): open_domain("towns"))
	_small_btn(r2, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.4)


## Окрема мапа володінь — твої поселення, баронства, герцогства й угіддя на справжній місцевості.
func open_domain_map() -> void:
	var pv := _vbox_panel("🗺️ Мапа володінь", 1020)
	var v: VBoxContainer = pv[1]
	var dm := DomainMap.new()
	dm.setup(world.wd, Vector2i(world.hero_cell()))
	dm.picked.connect(func(id): open_town_panel(Domain.town(id)))
	v.add_child(dm)
	var d := Domain.st()
	_info(v, "Поселень %d · баронств %d · герцогств %d · 👥 %d · 🛡️ загонів %d" % [d.towns.size(), d.baronies.size(), d.duchies.size(), Domain.total_pop(), d.bands.size()], 15, Game.C_GOLD)
	var r := _row(v)
	_small_btn(r, "📊 Статистика", func(): open_domain("stats"))
	_small_btn(r, "🏘️ Поселення", func(): open_domain("towns"))
	_small_btn(r, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.45)


func _domain_stats(list: VBoxContainer) -> void:
	var d := Domain.st()
	if d.towns.is_empty():
		_info(list, "Земель ще немає.", 17)
		return
	var tot := {}
	var mon := {}
	var stores := {"food": 0, "wood": 0, "stone": 0, "ore": 0, "gold": 0}
	var caps := {"food": 0, "wood": 0, "stone": 0, "ore": 0}
	var pop := 0
	var lab := 0
	var jobs := 0
	var gar := 0
	var levy := 0
	for t in d.towns:
		for k in t.get("st", {}):
			tot[k] = int(tot.get(k, 0)) + int(t.st[k])
		for k in t.get("m", {}):
			mon[k] = int(mon.get(k, 0)) + int(t.m[k])
		for k in stores:
			stores[k] += int(t.get(k, 0))
		for k in caps:
			caps[k] += Domain.store_cap(t, k)
		pop += int(t.pop)
		lab += Domain.labour_of(t)
		jobs += Domain.jobs_of(t)
		gar += int(t.garrison)
		levy += Domain.levy_cap(t)
	_left(list, "⛏️ Видобуток за день (усі поселення)", 19, Color("#ffd6ec"))
	_left(list, "🍞 їжа %+d · 🪵 дерево %+d · 🪨 камінь %+d · ⛏️ руда %+d · 💰 золото в казни %+d" % [int(tot.get("food", 0)), int(tot.get("wood", 0)), int(tot.get("stone", 0)), int(tot.get("ore", 0)), int(tot.get("gold", 0))], 16)
	_left(list, "📦 Склади", 19, Color("#ffd6ec"))
	_left(list, "🍞 %d · 🪵 %d · 🪨 %d · ⛏️ %d · місця на складах — ∞" % [stores.food, stores.wood, stores.stone, stores.ore], 16)
	_left(list, "🏦 Скарбниця", 19, Color("#ffd6ec"))
	var wages := Orgs.wages_total()
	_left(list, "Скарбниця %d 💰 · у казнах поселень %d 💰 · платня урядовцям −%d/день · утримання ордену −%d/день" % [int(d.treasury), stores.gold, wages, Orgs.order_knights() / 4], 16)
	_left(list, "👥 Населення", 19, Color("#ffd6ec"))
	_left(list, "Жителів %d (працездатних %d, робочих місць %d) · гарнізони %d/%d · у загонах %d" % [pop, lab, jobs, gar, levy, d.bands.reduce(func(a, b): return a + Domain.band_count(b), 0)], 16)
	_left(list, "За %d дн. цього місяця: 👶 %d народилось · ✝️ %d померло · 🚶 %d прийшло · 🏃 %d пішло · приріст %+d" % [int(mon.get("days", 0)) / maxi(1, d.towns.size()), int(mon.get("births", 0)), int(mon.get("deaths", 0)),
		int(mon.get("arrived", 0)), int(mon.get("left", 0)), int(mon.get("births", 0)) + int(mon.get("arrived", 0)) - int(mon.get("deaths", 0)) - int(mon.get("left", 0))], 16)
	_left(list, "По поселеннях", 19, Color("#ffd6ec"))
	for t in d.towns:
		var s0: Dictionary = t.get("st", {})
		_left(list, "%s «%s»: 👥 %d/%d · 🍞 %+d · 🪵 %+d · 🪨 %+d · ⛏️ %+d · 💰 %+d · 👶 %d за місяць · 🛡️ %d" % [Estate.LAND_TIERS[int(t.tier)].name, t.name, int(t.pop), Domain.cap_of(t),
			int(s0.get("food", 0)), int(s0.get("wood", 0)), int(s0.get("stone", 0)), int(s0.get("ore", 0)), int(s0.get("gold", 0)), int(t.get("m", {}).get("births", 0)), int(t.garrison)], 15)


func _domain_court(list: VBoxContainer) -> void:
	var d := Orgs.ensure()
	_info(list, "Посади двору: найми людей — і вони працюють, поки ти рубаєш драконів. Платня щодня зі скарбниці (або з казни поселень). Нові кандидати — раз на 14 днів.", 15, Color("#ffd6ec"))
	var open := Orgs.open_offices()
	for k in Orgs.OFFICES:
		var O: Dictionary = Orgs.OFFICES[k]
		if not open.has(k):
			_left(list, "%s %s — відкривається з титулом «%s»" % [O.icon, O.name, Domain.TITLES[int(O.title)].name], 15, Color(1, 1, 1, 0.45))
			continue
		var hold = d.offices.get(k)
		if hold is Dictionary:
			var r := _row(list)
			_info(r, "%s %s: %s · ✦%d · %s · %d💰/день · бонус +%d%% (%s)" % [O.icon, O.name, hold.name, int(hold.skill), Orgs.TRAITS[str(hold.trait)].name, Orgs.wage(hold), int(Orgs.office_bonus(k) * 100), O.desc], 15, Game.C_GOLD).custom_minimum_size.x = 800
			_small_btn(r, "Звільнити", func():
				Orgs.fire(k)
				open_domain("court"))
		else:
			_left(list, "%s %s — вакантна (%s). Кандидати:" % [O.icon, O.name, O.desc], 16, Color("#ffd6ec"))
			var cs := Orgs.candidates(k)
			for i in cs.size():
				var c: Dictionary = cs[i]
				var r2 := _row(list)
				_info(r2, "   %s, %d р. · майстерність ✦%d · %s · %d💰/день" % [c.name, int(c.age), int(c.skill), Orgs.TRAITS[str(c.trait)].name, Orgs.wage(c)], 15).custom_minimum_size.x = 760
				_small_btn(r2, "Найняти (%d💰)" % (Orgs.wage(c) * 5), func():
					if not _err(Orgs.hire(k, i)):
						toast("📜 %s — тепер %s." % [c.name, O.name], Game.C_GOLD)
						open_domain("court"))


func _domain_orders(list: VBoxContainer) -> void:
	var d := Orgs.ensure()
	_left(list, "🗡️ Лицарський орден", 19, Color("#ffd6ec"))
	if d.order.is_empty():
		_left(list, "Власний орден дає лицарів у дружину, героїв і заслуги. Засновує барон і вище: 2000 💰. Командорство ордену (будівля в поселенні) — більше лицарів.", 15)
		_small_btn(_row(list), "🗡️ Заснувати орден (2000💰)", func():
			if not _err(Orgs.found_order()):
				toast("🗡️ Засновано %s!" % Orgs.ensure().order.name, Game.C_GOLD, 5.0)
				open_domain("orders"))
	else:
		var O: Dictionary = d.order
		_left(list, "%s — «%s» · лицарів у командорстві %d/%d · утримання %d💰/день" % [O.name, O.motto, int(O.knights), Orgs.order_cap(), int(O.knights) / 4], 16, Game.C_GOLD)
		_small_btn(_row(list), "⚔️ Покликати лицарів у дружину", func():
			toast(Orgs.call_knights(), Game.C_GOLD, 5.0)
			open_domain("orders"))
	_left(list, "🏛️ Власні гільдії (будуються в поселеннях, у Конторі; потрібен титул барона)", 19, Color("#ffd6ec"))
	for kind in Orgs.GUILDS:
		var G0: Dictionary = Orgs.GUILDS[kind]
		var L := Orgs.guild_lvl(kind)
		if L <= 0:
			_left(list, "%s %s — ще нема. Збудуй «%s» у будь-якому поселенні." % [G0.icon, G0.name, Estate.LAND_BUILD[G0.bld].name], 15, Color(1, 1, 1, 0.55))
			continue
		var G := Orgs.guild(kind)
		var fx: String = {"adv": "б'ють монстрів довкола, бережуть від набігів, дають героїв", "thief": "тіньовий дохід, але жителі нервують", "trade": "+%d%% до золота всіх поселень" % int(Orgs.trade_bonus() * 100)}[kind]
		_left(list, "%s %s · рівень %d · членів %d/%d · у скарбницю вже %d 💰 · %s" % [G0.icon, G.name, L, int(G.members), 6 + 10 * L, int(G.get("gold", 0)), fx], 15, Game.C_GOLD)


func _domain_heroes(list: VBoxContainer) -> void:
	var d := Orgs.ensure()
	_info(list, "Герої з'являються в лавах твого ордену, гільдії авантюристів і загонів-переможців. Вільний герой стає капітаном нового загону (сильніший загін) або йде на подвиг по золото й славу. Місць для героїв: %d." % (Orgs.HERO_CAP + 2 * int(d.title)), 15, Color("#ffd6ec"))
	if d.heroes.is_empty():
		_left(list, "Героїв ще нема. Заснуй орден чи гільдію авантюристів — і чекай легенд.", 16, Color(1, 1, 1, 0.6))
	for h in d.heroes:
		var where := "вільний(а)"
		if int(h.band) >= 0:
			where = "капітан загону"
		elif int(h.away) >= 0:
			where = "у поході до %d дня" % int(h.away)
		var r := _row(list)
		_info(r, "🌟 %s · %s рів. %d · слава %d · подвигів %d · з «%s» · %s" % [h.name, Defs.HERO_CLASSES.get(h.cls, h.cls), int(h.lvl), int(h.fame), int(h.deeds), Orgs.org_name(str(h.org)), where], 15, Game.C_GOLD if int(h.band) >= 0 else Color.WHITE).custom_minimum_size.x = 800
		var hid := int(h.id)
		_small_btn(r, "🏆 На подвиг", func():
			if not _err(Orgs.send_quest(hid)):
				toast("%s вирушає на подвиг!" % Orgs.hero_of(hid).name, Game.C_GOLD)
				open_domain("heroes"), int(h.band) >= 0 or int(h.away) >= 0)


func _domain_world(list: VBoxContainer) -> void:
	_info(list, "Двори, гільдії й ордени держав Дивосвіту. Вони живуть самі: призначають урядовців, злодії крадуть зі скарбниць, купці багатіють, а з гільдій і орденів виходять нові герої.", 15, Color("#ffd6ec"))
	for s in world.pol.P.realms:
		if bool(s.get("dead", false)):
			continue
		var id := int(s.id)
		var R: Dictionary = world.wd.realms[id]
		var o := Orgs.realm(world.pol, id)
		_left(list, "%s · 💰 %s · стабільність %d%%" % [R.full_name, Politics.fmt(int(s.gold)), int(s.get("stability", 50))], 17, R.color.lightened(0.4))
		var offs: Array = []
		for k in ["steward", "treasurer", "marshal", "spymaster"]:
			if o.offices.has(k):
				offs.append("%s %s ✦%d" % [Orgs.OFFICES[k].icon, o.offices[k].name, int(o.offices[k].skill)])
		_left(list, "   Двір: " + ", ".join(PackedStringArray(offs)), 14)
		var gs: Array = o.guilds.map(func(g): return "%s %s (%s, сила %d)" % [Orgs.GUILDS[g.kind].icon, g.name, world.wd.baronies[int(g.city)].name, int(g.str)])
		if not gs.is_empty():
			_left(list, "   Гільдії: " + ", ".join(PackedStringArray(gs)), 14)
		if not o.order.is_empty():
			_left(list, "   🗡️ %s — %s, лицарів %d" % [o.order.name, o.order.master, int(o.order.knights)], 14)


func _domain_title(list: VBoxContainer) -> void:
	var d := Domain.st()
	_info(list, "Заслуги ⭐ %d. Їх дають: перемоги твоєї дружини й загонів над ворогами держави (+3…+8), доручення лордів (+4), квести гільдії (+1…+4), розширення поселень (+12…+24), нові поселення (+3)." % int(d.merit), 16, Color("#ffd6ec"))
	for i in Domain.TITLES.size():
		var TI: Dictionary = Domain.TITLES[i]
		var have: bool = int(d.title) >= i
		_info(list, "%s %s %s — %s Поселень до %d%s." % ["✅" if have else "▫️", TI.icon, TI.name, TI.desc, int(TI.towns), (", баронств до %d" % int(TI.baronies)) if int(TI.baronies) > 0 else ""],
			16, Game.C_GOLD if int(d.title) == i else (Color.WHITE if have else Color(1, 1, 1, 0.6)))
	if int(d.title) < Domain.TITLES.size() - 1:
		var NX: Dictionary = Domain.TITLES[int(d.title) + 1]
		var need := Domain.next_needs()
		_info(list, "Наступний титул — %s %s: %s" % [NX.icon, NX.name, "усе готово! 🎉" if need.is_empty() else "бракує: " + ", ".join(PackedStringArray(need))], 17, Color("#a8f0c0") if need.is_empty() else Color("#ffb3b3"))
		var r := _row(list)
		var label := "📜 Подати прохання сюзерену" if int(d.title) < 2 else "🌟 Проголосити власне королівство"
		_small_btn(r, label, func():
			var res := Domain.grant_next()
			if not _err(res):
				var nt := Domain.title()
				Audio.sfx("levelup")
				world.pol.log_event(int(world.pol.P.day), "📜 %s отримує титул «%s»!" % [Game.state.get("hero_name", "Герой"), Domain.title_name()], "dynasty", [maxi(0, Domain.side())])
				toast("%s Тепер ти — %s! %s" % [nt.icon, Domain.title_name(), nt.desc], Game.C_GOLD, 8.0)
				open_domain("title"), not need.is_empty())
	if int(d.title) >= 3:
		_info(list, "👑 Ти — незалежний монарх. Обери союзника: його вороги — твої вороги, загони воюють за нього.", 16)
		var r2 := _row(list)
		for R in world.wd.realms:
			if bool(R.get("is_demon", false)):
				continue
			var rid := int(R.id)
			_small_btn(r2, R.name, func():
				d.ally = rid
				open_domain("title"), int(d.ally) == rid)


func _domain_army(list: VBoxContainer) -> void:
	var d := Domain.st()
	var p := Player.ensure(Game.state)
	var sd := Domain.side()
	_info(list, "⚔️ Дружина з тобою: %d/%d воїнів (%s). Ти можеш вести її сам(а) — атакуй ворожі армії на мапі (E біля армії), — або відправити на допомогу державі: загін воюватиме сам. Підійди до свого загону на мапі, щоб забрати командування." % [Army.count(), Army.cap(p), Domain.band_text({"troops": Army.st().troops}) if Army.count() > 0 else "порожньо"], 16, Color("#ffd6ec"))
	var wars: Array = []
	if sd >= 0:
		for R in world.wd.realms:
			if int(R.id) != sd and world.pol.at_war(sd, int(R.id)):
				wars.append(R.name)
	_info(list, "Держава, за яку воюєш: %s · війни: %s" % [world.wd.realms[sd].full_name if sd >= 0 else "—", ", ".join(PackedStringArray(wars)) if not wars.is_empty() else "мир (загони б'ють демонів і орди)"], 16, Game.C_GOLD)
	var r := _row(list)
	if world.town == null:
		var targets: Array = []
		if sd >= 0:
			targets.append(sd)
		for rid in Lords.st().knight:
			if not targets.has(int(rid)):
				targets.append(int(rid))
		for rid in targets:
			var R: Dictionary = world.wd.realms[int(rid)]
			var rr := int(rid)
			_small_btn(r, "⚑ Відправити дружину на допомогу: %s" % R.name, func():
				if not _err(Domain.send_retinue(Vector2i(world.hero_cell()), "aid", rr)):
					toast("⚑ Дружина вирушила воювати за %s! Підійди до загону на мапі, щоб повернути командування." % R.name, Game.C_GOLD, 6.0)
					open_domain("army"), Army.count() <= 0)
		_small_btn(r, "⚑ Відправити на всі фронти (проти демонів і орд)", func():
			if not _err(Domain.send_retinue(Vector2i(world.hero_cell()), "aid", -1)):
				toast("⚑ Дружина пішла полювати на демонів і орди.", Game.C_GOLD, 5.0)
				open_domain("army"), Army.count() <= 0)
	else:
		_info(list, "(Відправити дружину можна з мапи світу.)", 14, Color(1, 1, 1, 0.55))
	for t in d.towns:
		var tt: Dictionary = t
		var r4 := _row(list)
		_info(r4, "🏰 %s: гарнізон %d" % [t.name, int(t.garrison)], 15).custom_minimum_size.x = 300
		_small_btn(r4, "⚑ Зібрати ополчення в загін", func():
			if not _err(Domain.raise_garrison(tt, sd)):
				toast("⚑ Ополчення «%s» вирушило в похід!" % tt.name, Game.C_GOLD)
				open_domain("army"), int(t.garrison) < 5)
		_small_btn(r4, "🏠 Дружину — стерегти поселення", func():
			if not _err(Domain.send_retinue(Vector2i(int(tt.x), int(tt.y)), "guard", sd, int(tt.id))):
				toast("🛡️ Дружина стереже «%s»." % tt.name, Game.C_GOLD)
				open_domain("army"), Army.count() <= 0)
	_info(list, "Твої загони:", 17, Game.C_GOLD)
	if d.bands.is_empty():
		_info(list, "Поки немає.", 15, Color(1, 1, 1, 0.6))
	for b in d.bands:
		var bb: Dictionary = b
		var mode_t := "стереже «%s»" % Domain.town(int(b.get("home", -1))).get("name", "?") if str(b.mode) == "guard" else ("воює за %s" % world.wd.realms[int(b.realm)].name if int(b.realm) >= 0 else "б'є демонів і орди")
		var r5 := _row(list)
		_info(r5, "⚑ «%s» — %d воїнів (%s), %s · перемог %d, поразок %d%s" % [b.name, Domain.band_count(b), Domain.band_text(b), mode_t, int(b.wins), int(b.losses), (" · " + str(b.last)) if str(b.get("last", "")) != "" else ""], 15).custom_minimum_size.x = 760
		_small_btn(r5, "🧭 До загону", func():
			if world.go_to_cell(Vector2i(int(bb.x), int(bb.y))):
				close_overlay()
				toast("🧭 Йдемо до загону «%s»." % bb.name, Game.C_ACCENT2), world.town != null)


## Свій загін на мапі: забрати командування або залишити воювати.
func open_band(b: Dictionary) -> void:
	var pv := _vbox_panel("⚑ Загін «%s»" % b.name, 820)
	var v: VBoxContainer = pv[1]
	var mode_t := "стереже поселення" if str(b.mode) == "guard" else ("воює за %s" % world.wd.realms[int(b.realm)].name if int(b.realm) >= 0 else "б'є демонів і орди")
	_info(v, "Капітан салютує: «Командире! Наказуйте!» — %d воїнів (%s), %s. Перемог %d, поразок %d. Сила %.0f." % [Domain.band_count(b), Domain.band_text(b), mode_t, int(b.wins), int(b.losses), Domain.band_power(b)], 17, Color("#ffd6ec"))
	var r := _row(v)
	_small_btn(r, "🎖️ Взяти командування", func():
		toast(Domain.take_command(b), Game.C_GOLD, 5.0)
		close_overlay())
	_small_btn(r, "⚔️ Воюйте далі самі", func():
		toast("«Слухаємось!» — загін повертається на фронт.", Game.C_ACCENT2)
		close_overlay())
	var sd := Domain.side()
	if sd >= 0 and int(b.realm) != sd:
		_small_btn(r, "⚑ Воювати за %s" % world.wd.realms[sd].name, func():
			b.realm = sd
			b.mode = "aid"
			close_overlay())
	_small_btn(r, "🏠 Розпустити по домівках", func():
		Domain.disband(b)
		toast("Воїни розійшлися по хатах. Ополченці — в гарнізон.", Color(1, 1, 1, 0.85))
		close_overlay())
	_show_overlay(pv[0], 0.4)


func _domain_baronies(list: VBoxContainer) -> void:
	var d := Domain.st()
	_info(list, "Баронство — до %d поселень. Барон керує всіма з маєтку: казна, податки, накази. Герцог призначає управителів (збирають 90%% казни в скарбницю, +10%% настрою) і засновує нові баронства." % Domain.BARONY_SIZE, 16, Color("#ffd6ec"))
	for B in d.baronies:
		var BB: Dictionary = B
		var names: Array = B.towns.map(func(id): return str(Domain.town(int(id)).get("name", "?")))
		var gold := 0
		for id in B.towns:
			gold += int(Domain.town(int(id)).get("gold", 0))
		_info(list, "🛡️ %s — столиця «%s» · поселення: %s · казна %d 💰 · управитель: %s · наказ: %s" % [B.name, Domain.town(int(B.seat)).get("name", "?"), ", ".join(PackedStringArray(names)), gold,
			B.steward if str(B.steward) != "" else "немає", Domain.FOCUS.get(str(B.get("focus", "none")), "—")], 16, Game.C_GOLD)
		var r := _row(list)
		_small_btn(r, "💰 Зібрати казну баронства", func():
			toast("+%d 💰 з баронства." % Domain.collect(BB.towns), Game.C_GOLD)
			open_domain("baronies"))
		_small_btn(r, "Наказ: %s" % Domain.FOCUS.get(str(B.get("focus", "none")), "—"), func():
			var ks: Array = Domain.FOCUS.keys()
			BB.focus = ks[(ks.find(str(BB.get("focus", "none"))) + 1) % ks.size()]
			open_domain("baronies"))
		if int(d.title) >= 2:
			_small_btn(r, "👤 Призначити управителя (800💰)", func():
				if not _err(Domain.appoint_steward(BB)):
					toast("👤 %s тепер управляє баронством «%s»." % [BB.steward, BB.name], Game.C_GOLD)
					open_domain("baronies"), str(B.steward) != "")
	if int(d.title) >= 2:
		_info(list, "Перенести поселення в інше баронство / зробити столицею нового:", 16)
		for t in d.towns:
			var tt: Dictionary = t
			var r2 := _row(list)
			var cur := Domain.barony_of(t)
			_info(r2, "🏰 %s (%s)" % [t.name, cur.get("name", "без баронства")], 15).custom_minimum_size.x = 340
			for B in d.baronies:
				if B == cur:
					continue
				var BB2: Dictionary = B
				_small_btn(r2, "→ %s" % B.name, func():
					if not _err(Domain.move_town(tt, BB2)):
						open_domain("baronies"))
			if d.baronies.size() < int(Domain.title().baronies) and int(cur.get("seat", -1)) != int(t.id):
				_small_btn(r2, "🛡️ Нове баронство з центром тут", func():
					var nb := Domain.new_barony(tt)
					toast("🛡️ Засновано «%s»!" % nb.name, Game.C_GOLD)
					open_domain("baronies"))


func _domain_duchies(list: VBoxContainer) -> void:
	var d := Domain.st()
	Domain._rebuild_duchies()
	_info(list, "Герцогство — до трьох баронств. Намісник герцогства щодня сам збирає казну всіх його баронств у королівську скарбницю.", 16, Color("#ffd6ec"))
	for D in d.duchies:
		var DD: Dictionary = D
		var names: Array = D.baronies.map(func(id): return str(Domain._barony(int(id)).get("name", "?")))
		_info(list, "👑 %s — %s · намісник: %s" % [D.name, ", ".join(PackedStringArray(names)), D.gov if str(D.get("gov", "")) != "" else "немає"], 16, Game.C_GOLD)
		var r := _row(list)
		_small_btn(r, "👤 Призначити намісника (3000💰)", func():
			if not _err(Domain.appoint_governor(DD)):
				for bid in DD.baronies:
					var BB: Dictionary = Domain._barony(int(bid))
					if str(BB.get("steward", "")) == "":
						BB.steward = "люди намісника"
				toast("👤 %s тепер править «%s»." % [DD.gov, DD.name], Game.C_GOLD)
				open_domain("duchies"), str(D.get("gov", "")) != "")


# ---------------------------------------------------------------- клан (C)

var _clan_pick: Dictionary = {}


func _scroll_list(v: Control, h: float) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(980, h)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	v.add_child(sc)
	return list


func _left(list: Control, text: String, size := 17, col := Color.WHITE) -> Label:
	var l := Game.make_label(text, size, col, 3)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 940
	list.add_child(l)
	return l


func _clan_finish(v: VBoxContainer, pv: Array) -> void:
	var c := _button(v, "Вийти", close_overlay)
	_show_overlay(pv[0], 0.4)
	c.grab_focus.call_deferred()


## Вікно клану. b — місто, де гравець зараз (для заснування), tab — вкладка.
func open_clan(b: Dictionary = {}, tab: String = "main") -> void:
	if not Clan.has():
		_open_clan_found(b)
		return
	var c := Clan.st()
	var pv := _vbox_panel("%s Клан «%s»" % [c.icon, c.name], 1400)
	var v: VBoxContainer = pv[1]
	if b.is_empty():
		_tab_strip(v, "clan")
	var need := Clan.xp_need(int(c.lvl))
	_info(v, "«%s» · рівень %d%s · 💰 у скарбниці %d · членів %d/%d · зала: %s" % [c.motto, int(c.lvl),
		" (%d/%d досв.)" % [int(c.xp), need] if int(c.lvl) < Clan.MAX_LVL else " (макс.)", int(c.bank), c.members.size(), Clan.member_cap(), world.wd.baronies[int(c.seat)].name], 17, Game.C_GOLD)
	var tabs := _row(v)
	for t in [["main", "🏯 Огляд"], ["hall", "🏛️ Зала"], ["members", "👥 Члени"], ["contracts", "📜 Контракти"], ["war", "⚔️ Війни"]]:
		var bt := _small_btn(tabs, t[1], func(): open_clan(b, t[0]))
		bt.disabled = t[0] == tab
	match tab:
		"hall":
			_clan_hall(v, b)
		"members":
			_clan_members(v, b)
		"contracts":
			_clan_contracts(v, b)
		"war":
			_clan_war(v, b)
		_:
			_clan_main(v, b)
	_clan_finish(v, pv)


func _open_clan_found(b: Dictionary) -> void:
	var pv := _vbox_panel("🏯 Заснувати клан", 1400)
	var v: VBoxContainer = pv[1]
	if b.is_empty():
		_tab_strip(v, "clan")
	var err := Clan.can_found()
	var in_guild: bool = not b.is_empty() and Defs.SETTLEMENT.get(b.get("type", ""), {}).get("services", []).has("Гільдія")
	_info(v, "Реєстраторка дістає товстезну книгу: «Клан — це скарбниця, зала, свої люди й вічні суперечки, хто миє посуд. Внесок — %d 💰. Потрібні %d рівень і ранг гільдії %s.»" % [Clan.COST, Clan.MIN_LVL, Guild.RANKS[Clan.MIN_RANK]], 17, Color("#ffd6ec"))
	for pk in Clan.PERKS:
		_info(v, "%s Рівень %d: %s" % [pk[1], pk[0], pk[2]], 15, Color(1, 1, 1, 0.75))
	if not in_guild:
		_info(v, "Заснувати клан можна в гільдії авантюристів будь-якого міста — там і буде зала клану.", 17, Color("#ffb3b3"))
	elif err != "":
		_info(v, err, 17, Color("#ffb3b3"))
	else:
		var name_e := LineEdit.new()
		name_e.placeholder_text = "Назва клану (2–28 літер)"
		name_e.max_length = 28
		name_e.custom_minimum_size = Vector2(520, 0)
		var motto_e := LineEdit.new()
		motto_e.placeholder_text = "Девіз (необов'язково): Разом — до кінця!"
		motto_e.max_length = 60
		motto_e.custom_minimum_size = Vector2(520, 0)
		var r0 := _row(v)
		r0.add_child(name_e)
		var r1 := _row(v)
		r1.add_child(motto_e)
		var icon_l := _info(v, "Герб: %s" % Clan.ICONS[0], 20, Game.C_GOLD)
		var pick := [Clan.ICONS[0]]
		var ri := _row(v)
		for ic in Clan.ICONS:
			_small_btn(ri, ic, func():
				pick[0] = ic
				icon_l.text = "Герб: %s" % ic)
		var r2 := _row(v)
		_small_btn(r2, "🏯 Заснувати (%d 💰)" % Clan.COST, func():
			if not _err(Clan.found(name_e.text, pick[0], motto_e.text, int(b.id))):
				Audio.sfx("levelup")
				banner("Засновано клан «%s» %s" % [Clan.st().name, Clan.st().icon], "Гільдії-суперниці нервово перевіряють свої рейтинги. C — вікно клану.")
				open_clan(b))
		name_e.grab_focus.call_deferred()
	var c := _button(v, "Назад", func(): open_guild(b) if in_guild else close_overlay())
	_show_overlay(pv[0], 0.4)
	if err != "" or not in_guild:
		c.grab_focus.call_deferred()


func _clan_main(v: VBoxContainer, b: Dictionary) -> void:
	var c := Clan.st()
	var l := int(c.lvl)
	var bon: Array = []
	if Clan.xp_mul() > 1.0:
		bon.append("+%d%% досвіду" % int(round((Clan.xp_mul() - 1.0) * 100)))
	if Clan.gold_mul() > 1.0:
		bon.append("+%d%% золота" % int(round((Clan.gold_mul() - 1.0) * 100)))
	bon.append("+5% слави")
	if Clan.party_bonus() > 0:
		bon.append("+%d до загону" % Clan.party_bonus())
	_info(v, "Діють бонуси: " + ", ".join(PackedStringArray(bon)), 17, Color("#a8f0c0"))
	var pl := ""
	for pk in Clan.PERKS:
		pl += "%s %s %d: %s\n" % ["✅" if l >= int(pk[0]) else "🔒", pk[1], pk[0], pk[2]]
	var list := _scroll_list(v, 190)
	_left(list, pl.strip_edges(), 15, Color(1, 1, 1, 0.85))
	var p := Player.ensure(Game.state)
	var r := _row(v)
	for n in [100, 500, 2000]:
		_small_btn(r, "➕ Покласти %d" % n, func():
			if not _err(Clan.deposit(n)):
				open_clan(b), int(p.gold) < n)
	_small_btn(r, "➕ Усе (%d)" % int(p.gold), func():
		if not _err(Clan.deposit(int(p.gold))):
			open_clan(b), int(p.gold) <= 0)
	for n in [100, 500]:
		_small_btn(r, "➖ Взяти %d" % n, func():
			if not _err(Clan.withdraw(n)):
				open_clan(b), int(c.bank) < n)
	if l >= 5:
		var pr := _row(v)
		var perr := Clan.portal_ready()
		_small_btn(pr, "🌀 Портал до зали клану" + ("" if perr == "" else " (завтра)"), func():
			_err(world.clan_portal()), perr != "")
	_info(v, "Хроніка клану:", 16, Color(1, 1, 1, 0.6))
	var lg := _scroll_list(v, 150)
	for e in c.log.slice(0, 14):
		_left(lg, "День %d · %s" % [int(e.d) + 1, e.t], 15, Color(1, 1, 1, 0.8))


func _clan_hall(v: VBoxContainer, b: Dictionary) -> void:
	var c := Clan.st()
	_info(v, "Будівлі розбудовуються за золото скарбниці. Рівень будівлі — не вищий за рівень клану.", 15, Color(1, 1, 1, 0.65))
	for k in Clan.HALL_ORDER:
		var H: Dictionary = Clan.HALL[k]
		var hl := Clan.hall_lvl(k)
		var cost := Clan.hall_cost(k)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		v.add_child(row)
		var lab := Game.make_label("%s %s — рів. %d/%d · %s" % [H.icon, H.name, hl, int(H.max), H.desc], 17, Color.WHITE, 3)
		lab.custom_minimum_size.x = 720
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(lab)
		var bt := _small_btn(row, "Макс." if cost < 0 else "⬆️ %d 💰" % cost, func():
			if not _err(Clan.upgrade(k)):
				Audio.sfx("quest")
				toast("%s %s → рівень %d" % [H.icon, H.name, Clan.hall_lvl(k)], Game.C_GOLD)
				open_clan(b, "hall"), cost < 0 or cost > int(c.bank) or hl >= int(c.lvl))


func _member_line(m: Dictionary) -> String:
	var R: Array = Clan.ROLES[m.role]
	return "%s %s — %s, рів. %d · %s" % [R[0], m.name, R[1], int(m.lvl), m.quirk]


func _clan_members(v: VBoxContainer, b: Dictionary) -> void:
	var c := Clan.st()
	var list := _scroll_list(v, 470)
	_left(list, "Члени клану (%d/%d):" % [c.members.size(), Clan.member_cap()], 18, Game.C_GOLD)
	if c.members.is_empty():
		_left(list, "Поки що тут тільки ти і відлуння. Найми когось нижче!", 16, Color(1, 1, 1, 0.7))
	for m in c.members:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		list.add_child(row)
		var busy := Clan.is_busy(m)
		var lab := Game.make_label(_member_line(m) + (" · 📜 на контракті до дня %d" % (int(m.busy) + 1) if busy else ""), 16, Color(1, 1, 1, 0.6) if busy else Color.WHITE, 3)
		lab.custom_minimum_size.x = 780
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(lab)
		_small_btn(row, "Вигнати", func():
			if not _err(Clan.dismiss(m.id)):
				open_clan(b, "members"), busy)
	_left(list, "Кандидати цього тижня (оновлюються щотижня, найм — зі скарбниці або з гаманця):", 18, Game.C_GOLD)
	var cands := Clan.candidates()
	if cands.is_empty():
		_left(list, "Усіх розібрали. Нові прийдуть наступного тижня.", 16, Color(1, 1, 1, 0.7))
	for x in cands:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		list.add_child(row)
		var lab := Game.make_label(_member_line(x), 16, Color.WHITE, 3)
		lab.custom_minimum_size.x = 780
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(lab)
		_small_btn(row, "🤝 %d 💰" % int(x.fee), func():
			if not _err(Clan.recruit(x.id)):
				Audio.sfx("coin")
				toast("🤝 %s вступає до клану!" % x.name, Game.C_GOLD)
				open_clan(b, "members"), c.members.size() >= Clan.member_cap())


func _clan_contracts(v: VBoxContainer, b: Dictionary) -> void:
	var c := Clan.st()
	var list := _scroll_list(v, 470)
	if not c.missions.is_empty():
		_left(list, "Загони в дорозі:", 18, Game.C_GOLD)
		for ms in c.missions:
			var names: Array = Clan.members_by_ids(ms.members).map(func(m): return m.name)
			_left(list, "%s «%s» — повернуться на день %d · шанс %d%% · %s" % [ms.icon, ms.name, int(ms.until) + 1, int(float(ms.chance) * 100), ", ".join(PackedStringArray(names))], 16, Color(1, 1, 1, 0.8))
	var free: Array = c.members.filter(func(m): return not Clan.is_busy(m))
	_left(list, "Вільні члени (обери, кого відправити):", 18, Game.C_GOLD)
	if free.is_empty():
		_left(list, "Вільних немає. Найми людей у вкладці «Члени» або дочекайся повернення загонів.", 16, Color(1, 1, 1, 0.7))
	var fr := HFlowContainer.new()
	fr.add_theme_constant_override("h_separation", 8)
	list.add_child(fr)
	for m in free:
		var cb := CheckBox.new()
		cb.text = "%s %s (%d)" % [Clan.ROLES[m.role][0], m.name, int(m.lvl)]
		cb.add_theme_font_size_override("font_size", 16)
		cb.button_pressed = _clan_pick.get(m.id, false)
		cb.toggled.connect(func(on):
			_clan_pick[m.id] = on
			open_clan(b, "contracts"))
		fr.add_child(cb)
	var ids: Array = free.filter(func(m): return _clan_pick.get(m.id, false)).map(func(m): return m.id)
	var team := Clan.members_by_ids(ids)
	_left(list, "Контракти тижня:", 18, Game.C_GOLD)
	for k in Clan.contracts():
		var taken := false
		for ms in c.missions:
			if ms.uid == k.uid:
				taken = true
		var fin := Clan.done(k.uid)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		list.add_child(row)
		var rew := "%d 💰, %d досв. клану" % [int(k.gold), int(k.xp)]
		if k.has("item"):
			rew += ", " + ("🧪" if k.item[0] == "potions" else "ефір" if k.item[0] == "ethers" else Player.ORES[k.item[0]].name) + " ×%d" % int(k.item[1])
		if k.has("fame"):
			rew += ", +%d ⭐" % int(k.fame)
		var ch := Clan.chance(k, team)
		var lab := Game.make_label("%s %s — складність %s · %d дн. · %s%s" % [k.icon, k.name, "★".repeat(int(k.diff)), int(k.days), rew,
			("" if team.is_empty() else " · шанс %d%%" % int(ch * 100))], 16, Color(1, 1, 1, 0.55) if taken or fin else Color.WHITE, 3)
		lab.custom_minimum_size.x = 780
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(lab)
		_small_btn(row, "✅ Виконано" if fin else "Виконується" if taken else "📜 Відправити", func():
			if not _err(Clan.send(k.uid, ids)):
				_clan_pick.clear()
				Audio.sfx("quest")
				toast("%s Загін вирушив: «%s»" % [k.icon, k.name], Game.C_ACCENT2)
				open_clan(b, "contracts"), taken or fin or team.is_empty())


func _clan_war(v: VBoxContainer, b: Dictionary) -> void:
	var c := Clan.st()
	var left := Clan.war_left()
	_info(v, "Виклич чемпіона гільдії-суперниці на «дружній» поєдинок. Перемога — золото в скарбницю, слава й досвід клану. Що більше перемог над гільдією, то сильніші її бійці. Перемог усього: %d." % int(c.wars), 16, Color("#ffd6ec"))
	if left > 0:
		_info(v, "Наступний виклик — через %d дн." % left, 17, Color("#ffb3b3"))
	for R in Clan.RIVALS:
		var rep := int(c.rep.get(R.id, 0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		v.add_child(row)
		var lab := Game.make_label("%s %s — перемог над ними: %d · «%s»" % [R.icon, R.name, rep, R.line], 17, Color.WHITE, 3)
		lab.custom_minimum_size.x = 780
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(lab)
		_small_btn(row, "⚔️ Виклик", func(): _err(world.start_clan_war(R.id)), left > 0)


# ---------------------------------------------------------------- лорди (Двір)

func open_lord(b: Dictionary, key: String, said: String = "") -> void:
	var l: Dictionary = {}
	for x in Lords.at(world.wd, world.pol, b):
		if x.key == key:
			l = x
	if l.is_empty():
		open_settlement(b)
		return
	var T: Array = Lords.trait_of(l)
	var r := Lords.rel(l)
	var pv := _vbox_panel(Lords.full(l), 960)
	var v: VBoxContainer = pv[1]
	_info(v, "%s · риса: %s — %s" % [l.domain, T[1], T[2]], 16, Color("#ffd6ec"))
	_info(v, "Ставлення: %d (%s)" % [r, Lords.rel_name(r)], 19, Game.C_GOLD)
	if said != "":
		_info(v, "«%s»" % said, 18, Color.WHITE)
		Voice.say(str(l.name), said, "f" if l.get("female", false) else "m")
	var p := Player.ensure(Game.state)
	var r1 := _row(v)
	_small_btn(r1, "💬 Поговорити", func(): open_lord(b, key, Lords.talk(l, world.wd)))
	for gold in [50, 200, 1000]:
		_small_btn(r1, "🎁 Подарунок %d 💰" % gold, func():
			var res := Lords.gift(l, gold)
			if not _err(res.get("err", "")):
				Audio.sfx("coin")
				open_lord(b, key, "Ох, яка щедрість! (ставлення +%d)" % int(res.gain) if Lords.trait_of(l)[0] != "greedy" else "*кусає монету* Справжнє! Ти мені подобаєшся. (ставлення +%d)" % int(res.gain)), int(p.gold) < gold)
	# доручення
	var mine: Dictionary = {}
	for q in Lords.active():
		if q.lord == key:
			mine = q
	if not mine.is_empty():
		var have := int(p.ore.get(mine.target, 0)) if mine.type == "ore" else int(mine.have)
		_info(v, "Твоє доручення: %s (%d/%d)\n%s" % [mine.name, mini(have, int(mine.need)), int(mine.need), mine.desc], 17, Color("#7dff9a") if Lords.ready(mine) else Color.WHITE)
		var r2 := _row(v)
		if Lords.ready(mine):
			_small_btn(r2, "✅ Доповісти", func():
				var lines := Lords.turn_in(l)
				Audio.sfx("quest")
				banner("Доручення виконано!", " · ".join(PackedStringArray(lines)))
				open_lord(b, key, "Чудова робота! Я знав, що на тебе можна покластися. Ну, майже знав."))
		elif mine.type == "duel":
			_small_btn(r2, "⚔️ На поєдинок!", func():
				close_overlay()
				world.start_lord_duel(mine, b))
		_small_btn(r2, "Відмовитись (−5 ставлення)", func():
			Lords.drop(Lords.active().find(mine))
			open_lord(b, key, "Хм. Розчарування — теж досвід. Для тебе."))
	else:
		var blk := Lords.quest_block(l)
		if blk != "":
			_info(v, blk, 16, Color(1, 1, 1, 0.65))
		else:
			var q := Lords.make_quest(l, world.wd, world.pol)
			if not q.is_empty():
				_info(v, "%s\n«%s»\nНагорода: %d 💰 · %d досв. · %d ⭐ · ставлення +%d" % [q.name, q.desc, int(q.gold), int(q.xp), int(q.pts), int(q.rel)], 17, Color.WHITE)
				var r3 := _row(v)
				_small_btn(r3, "📜 Взятися", func():
					if not _err(Lords.accept(l, q)):
						toast("👑 Нове доручення: %s" % q.name, Game.C_ACCENT2)
						open_lord(b, key, "Чудово. І пам'ятай: ти працюєш на мене, а не на того графа через дорогу."))
	if not Family.married():
		var merr := Family.can_marry_lord(l)
		var who := Family.lord_child_name(l, not Family.hero_female())
		var rm := _row(v)
		_small_btn(rm, ("💍 Просити руки: %s (%d 💰)" % [who, Family.lord_cost(l)]) if merr == "" else ("💍 %s — %s" % [who, merr.trim_suffix(".")]), func():
			if not _err(Family.marry_lord(l)):
				Audio.sfx("levelup")
				banner("Весілля року! 💒", "%s і %s. %s" % [Game.state.hero_name, Family.st().spouse.name, "Королівство святкує тиждень!" if l.kind == "king" else "Сусіди заздрять."])
				open_lord(b, key, "Бережи мою дитину! І приїжджайте на свята. Усі свята."), merr != "")
	if l.kind == "king":
		var kn := Lords.can_knight(l)
		if Lords.st().knight.has(int(l.realm)):
			_info(v, "🗡️ Ти — лицар цього королівства.", 17, Game.C_GOLD)
		else:
			var r4 := _row(v)
			_small_btn(r4, "🗡️ Просити лицарства" + ("" if kn == "" else " (%s)" % kn.trim_suffix(".")), func():
				var lines := Lords.knight(l)
				Audio.sfx("levelup")
				banner("Встань, лицарю!", " · ".join(PackedStringArray(lines)))
				open_lord(b, key, "Меч на плече, клятва на вустах... Тепер ти — наш лицар! Не загуби меч."), kn != "")
	var c := _button(v, "Назад", func(): open_settlement(b))
	_show_overlay(pv[0], 0.4)
	c.grab_focus.call_deferred()


# ---------------------------------------------------------------- родина (F)

func open_family() -> void:
	var f := Family.st()
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("🏡 Родина %s" % Game.state.hero_name, 960)
	var v: VBoxContainer = pv[1]
	if not Family.married():
		_info(v, "Ти поки сам(а). Люмі зітхає й гортає каталог наречених.", 18, Color("#ffd6ec"))
		_info(v, "Як одружитися:\n💞 з легендою-супутником — «Споріднені душі» (❤ 80+) і %d 💰 (кнопка «Освідчитися» в Серцях, U);\n👑 з сином чи донькою лорда — ставлення двору (барон 55+, граф 60+, герцог 65+, монарх 70+) і весілля при дворі." % Family.WEDDING_LEGEND, 16, Color.WHITE)
	else:
		var sp: Dictionary = f.spouse
		var B: Array = Family.BONUS[sp.kind]
		_info(v, "%s %s — %s, разом з дня %d" % [sp.icon, sp.name, "дружина" if sp.female else "чоловік", int(sp.day) + 1], 20, Game.C_GOLD)
		_info(v, "%s %s: %s" % [B[0], B[1], B[2]], 16, Color("#a8f0c0"))
		var r := _row(v)
		_small_btn(r, "💬 Поговорити", func():
			toast("%s %s: «%s»" % [sp.icon, sp.name.split(",")[0], Family.spouse_line()], Color("#ffd6ec"), 5.0))
	if not f.kids.is_empty():
		_info(v, "Діти:", 18, Game.C_GOLD)
		for i in f.kids.size():
			var k: Dictionary = f.kids[i]
			var a := Family.age(k)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			v.add_child(row)
			var lab := Game.make_label("%s %s — %d р. · %s %s" % ["👧" if k.female else "👦", k.name, a, k.talent[0], k.talent[1]], 17, Color.WHITE, 3)
			lab.custom_minimum_size.x = 640
			lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row.add_child(lab)
			var herr := Family.can_heir(i)
			_small_btn(row, "👑 Передати спадщину" if herr == "" else "👑 З %d років" % Family.HEIR_AGE, func():
				var lines := Family.take_heir(i)
				Audio.sfx("levelup")
				banner("Династія продовжується!", " · ".join(PackedStringArray(lines)))
				set_player(Player.short(p))
				open_family(), herr != "")
	elif Family.married():
		_info(v, "Дітей поки немає. Лелеки Дивосвіту працюють повільно, але чесно.", 16, Color(1, 1, 1, 0.65))
	if not f.dynasty.is_empty():
		var names: Array = f.dynasty.map(func(d): return "%s (рів. %d)" % [d.name, int(d.lvl)])
		_info(v, "📜 Предки династії: " + " → ".join(PackedStringArray(names)), 16, Color(1, 1, 1, 0.75))
	var c := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.45)
	c.grab_focus.call_deferred()


## Книга навичок: шлях класу, усі навички (з гілкою, майстром і вознесінням) і вибір клавіш Q / F / V / G.
func open_skills() -> void:
	var p := Player.ensure(Game.state)
	var C := Player.cls(p)
	var T := Classes.tier(p)
	var pv := _vbox_panel("📖 Книга навичок · %s %s" % [T.icon, T.title], 1400)
	var v: VBoxContainer = pv[1]
	_tab_strip(v, "skills")
	_info(v, "Шлях: %s  ·  %s" % [" → ".join(PackedStringArray(T.path)), T.tier_name], 17, Game.C_ACCENT2)
	var pend := Classes.pending(p)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 10)
	v.add_child(top)
	if pend != "":
		var lbl: String = {"branch": "🌟 Обрати клас ІІ!", "master": "🌟 Обрати клас ІІІ!", "ascend": "👼 Вознесіння!"}[pend]
		var bb := _small_btn(top, lbl, open_class_path)
		bb.add_theme_color_override("font_color", Game.C_GOLD)
	else:
		var nxt := ""
		if not Classes.tree(str(p.cls)).is_empty():
			if Classes.branch(p).is_empty():
				nxt = "Клас ІІ — з %d рівня" % Classes.BRANCH_LVL
			elif Classes.master(p).is_empty():
				nxt = "Клас ІІІ — з %d рівня" % Classes.MASTER_LVL
			elif not Classes.ascended(p):
				nxt = "Вознесіння — з %d рівня" % Classes.ASCEND_LVL
		if nxt != "":
			_small_btn(top, "🌳 Дерево класу (%s)" % nxt, open_class_path)
	if str(p.cls) == "jack":
		_small_btn(top, "🃏 Вчитися в інших класів (%d/%d)" % [Classes.jack_list(p).size(), Classes.jack_cap(p)], open_jack)
	var sl: Array = Classes.slots(p)
	_sel_slot = clampi(_sel_slot, 0, Classes.SLOTS - 1)
	_info(v, "① Обери клавішу  →  ② натисни на навичку нижче, і вона ляже на цю клавішу. Shift — ривок, ЛКМ/Пробіл — звичайний удар.", 16, Color("#ffe6b3"))
	var slots_row := HBoxContainer.new()
	slots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	slots_row.add_theme_constant_override("separation", 8)
	v.add_child(slots_row)
	for k in Classes.SLOTS:
		var S0 := Classes.skill_of(p, str(sl[k]))
		var sb := Button.new()
		sb.toggle_mode = true
		sb.button_pressed = k == _sel_slot
		sb.text = "%s\n%s" % [Classes.KEYS[k], S0.get("name", "— порожньо —")]
		sb.custom_minimum_size = Vector2(178, 64)
		sb.add_theme_font_size_override("font_size", 16)
		if k == _sel_slot:
			sb.add_theme_color_override("font_color", Game.C_GOLD)
			sb.add_theme_color_override("font_pressed_color", Game.C_GOLD)
		sb.pressed.connect(func():
			_sel_slot = k
			Audio.sfx("click")
			open_skills())
		slots_row.add_child(sb)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(960, 470)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	sc.add_child(list)
	for S in C.skills:
		var open: bool = int(p.lvl) >= int(S.lvl)
		var tag := ""
		if S.get("borrowed", "") != "":
			tag = "🃏 "
		elif str(S.id).begins_with("m_"):
			tag = "🎓 "
		elif str(S.id).begins_with("t_asc_"):
			tag = "👼 "
		elif str(S.id).begins_with("t_"):
			tag = "🌟 "
		var on_key := sl.find(str(S.id))
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(940, 58)
		b.add_theme_font_size_override("font_size", 16)
		b.text = "%s%s%s%s — %s\n✦ %d · перезарядка %.1f с%s" % ["[%s] " % Classes.KEYS[on_key] if on_key >= 0 else "", "" if open else "🔒 ", tag, S.name, S.desc, int(S.mp), float(S.cd), "" if open else " · відкриється на %d рівні" % int(S.lvl)]
		if on_key >= 0:
			b.add_theme_color_override("font_color", Game.C_GOLD)
		elif not open:
			b.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
		b.tooltip_text = "Покласти на %s" % Classes.KEYS[_sel_slot]
		b.pressed.connect(func():
			Classes.assign(p, _sel_slot, str(S.id))
			Audio.sfx("click")
			toast("«%s» тепер на %s" % [S.name, Classes.KEYS[_sel_slot]], Game.C_ACCENT2, 2.0)
			open_skills())
		list.add_child(b)
	var c := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.45)
	c.grab_focus.call_deferred()


## Дерево класу: гілки (клас ІІ), майстри (клас ІІІ) і вознесіння. Обирати можна, коли настав рівень.
func open_class_path() -> void:
	var p := Player.ensure(Game.state)
	var key := str(p.cls)
	var TR := Classes.tree(key)
	var pend := Classes.pending(p)
	var pv := _vbox_panel("🌳 Дерево класу · %s" % Classes.tier(p).title, 1100)
	var v: VBoxContainer = pv[1]
	var skl := func(arr: Array) -> String:
		return ", ".join(PackedStringArray(arr.map(func(x): return "%s (рів. %d)" % [x.name, int(x.lvl)])))
	var bon := func(b: Dictionary) -> String:
		var names := {"hp": "❤", "mp": "✦", "atk": "атака", "def": "захист", "crit": "крит"}
		var parts: Array = []
		for k in b:
			parts.append("%s +%d%%" % [names.get(k, k), int(round(float(b[k]) * 100))])
		return ", ".join(PackedStringArray(parts))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1060, 560)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	sc.add_child(list)
	var cur_b := Classes.branch(p)
	for B in TR.get("branches", []):
		if not cur_b.is_empty() and cur_b.id != B.id:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		list.add_child(row)
		var lab := Game.make_label("%s %s — %s\nБонус: %s · навички: %s" % [B.icon, B.name, B.desc, bon.call(B.bonus), skl.call(B.skills)], 17, Game.C_GOLD if cur_b.get("id", "") == B.id else Color.WHITE, 3)
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lab)
		if pend == "branch":
			_small_btn(row, "Обрати", func():
				if Classes.choose_branch(p, str(B.id)):
					Audio.sfx("levelup")
					toast("🌟 Новий клас: %s %s! Люмі ридає від гордості." % [B.icon, B.name], Game.C_GOLD, 5.0)
					open_class_path())
		for M in B.masters:
			var cur_m := Classes.master(p)
			if not cur_m.is_empty() and cur_m.id != M.id:
				continue
			var r2 := HBoxContainer.new()
			r2.add_theme_constant_override("separation", 10)
			list.add_child(r2)
			var l2 := Game.make_label("      ↳ %s %s — %s\n      Бонус: %s · навички: %s" % [M.icon, M.name, M.desc, bon.call(M.bonus), skl.call(M.skills)], 15, Game.C_GOLD if cur_m.get("id", "") == M.id else Color(1, 1, 1, 0.8), 3)
			l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r2.add_child(l2)
			if pend == "master" and cur_b.get("id", "") == B.id:
				_small_btn(r2, "Обрати", func():
					if Classes.choose_master(p, str(M.id)):
						Audio.sfx("levelup")
						toast("🌟 Клас ІІІ: %s %s! Тепер ти майже легенда." % [M.icon, M.name], Game.C_GOLD, 5.0)
						open_class_path())
	if TR.has("ascend"):
		var A: Dictionary = TR.ascend
		var r3 := HBoxContainer.new()
		r3.add_theme_constant_override("separation", 10)
		list.add_child(r3)
		var l3 := Game.make_label("👼 Вознесіння (рів. %d): %s %s — +12%% до всього. Навичка: %s — %s" % [Classes.ASCEND_LVL, A.icon, A.name, A.skill.name, A.skill.desc], 16, Game.C_GOLD if Classes.ascended(p) else Color(1, 1, 1, 0.8), 3)
		l3.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r3.add_child(l3)
		if pend == "ascend":
			_small_btn(r3, "Вознестися!", func():
				if Classes.ascend(p):
					Audio.sfx("levelup")
					toast("👼 ВОЗНЕСІННЯ! %s %s. Люмі просить автограф." % [A.icon, A.name], Game.C_GOLD, 6.0)
					open_class_path())
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 10)
	v.add_child(row2)
	_small_btn(row2, "📖 Книга навичок", open_skills)
	var c := _button(row2, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.45)
	c.grab_focus.call_deferred()


## Майстер на всі руки: позичає навички інших класів (2 + рівень/5).
func open_jack(filter := "") -> void:
	var p := Player.ensure(Game.state)
	var L := Classes.jack_list(p)
	var pv := _vbox_panel("🃏 Вчитися в інших класів · %d/%d" % [L.size(), Classes.jack_cap(p)], 1100)
	var v: VBoxContainer = pv[1]
	_info(v, "Обери клас-вчителя, а тоді навичку. Вивчене одразу з'являється в книзі навичок. Ще раз натиснеш — забудеш (місце звільниться).", 15, Color(1, 1, 1, 0.7))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	v.add_child(flow)
	if filter == "":
		filter = "swordsman"
	for k in Classes.all():
		if k == "jack":
			continue
		var CI: Dictionary = Classes.info(k)
		var b := _small_btn(flow, "%s %s" % [CI.icon, CI.name], func(): open_jack(k))
		if k == filter:
			b.add_theme_color_override("font_color", Game.C_GOLD)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1060, 420)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	for S in Classes.jack_pool(p):
		if S.borrowed != filter:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		list.add_child(row)
		var has: bool = S.id in L
		var open: bool = int(p.lvl) >= int(S.lvl)
		var lab := Game.make_label("%s%s — %s\n✦ %d · перезарядка %.1f с · рів. %d" % ["✅ " if has else "", S.name, S.desc, int(S.mp), float(S.cd), int(S.lvl)], 16, Game.C_GOLD if has else Color.WHITE if open else Color(1, 1, 1, 0.5), 3)
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lab)
		_small_btn(row, "Забути" if has else "Вивчити", func():
			var r := Classes.jack_learn(p, str(S.id))
			if r == "full":
				toast("Місць немає: %d/%d. Ще одне — кожні 5 рівнів." % [L.size(), Classes.jack_cap(p)], Color("#ff8a8a"))
				Audio.sfx("error")
			else:
				Audio.sfx("click")
			open_jack(filter), not open and not has)
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 10)
	v.add_child(row2)
	_small_btn(row2, "📖 Книга навичок", open_skills)
	var c := _button(row2, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.45)
	c.grab_focus.call_deferred()


## Пітомці героя: обрати, хто ходить у підземелля.
func open_pets() -> void:
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("🐾 Пітомці", 980)
	var v: VBoxContainer = pv[1]
	var own := Pets.owned(p)
	if own.is_empty():
		_info(v, "Пітомців поки немає. Зоокрамниця — біля стайні в містах. Люмі радить курку: «Найнебезпечніша істота Дивосвіту».", 17, Color(1, 1, 1, 0.75))
	else:
		var who: String = Pets.active(p) if Pets.active(p) != "" else str(own.keys()[0])
		_info(v, "Активний пітомець ходить з тобою в підземелля, б'ється й росте в рівнях (до %d). %s" % [Pets.MAX_LVL, Pets.PET_LINES[randi() % Pets.PET_LINES.size()] % Pets.info(who).name], 16, Color(1, 1, 1, 0.75))
	var plist := _scroll_list(v, 520)
	for id in own:
		var P := Pets.info(id)
		var S: Dictionary = own[id]
		var cur: bool = Pets.active(p) == id
		var r := _row(plist)
		var l := Game.make_label("%s %s — рів. %d (%d/%d) · %s · сила ×%.2f%s\n%s" % [P.icon, P.name, int(S.lvl), int(S.xp), Pets.xp_need(int(S.lvl)), Pets.ROLES[P.role].name, Pets.power(p, id), "  ✅ з тобою" if cur else "", P.desc], 16, Game.C_GOLD if cur else Color.WHITE, 3)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 760
		r.add_child(l)
		_small_btn(r, "Залишити вдома" if cur else "Взяти з собою", func():
			Pets.set_active(p, "" if cur else id)
			Audio.sfx("click")
			open_pets())
	var c := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.45)
	c.grab_focus.call_deferred()


## Зоокрамниця (при стайні): купити пітомця.
func open_pet_shop(b: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("🐾 Зоокрамниця · %s" % b.name, 1000)
	var v: VBoxContainer = pv[1]
	_info(v, "Продавчиня гладить капібару: «Усі щеплені, привчені й майже не кусаються. Мімік — під вашу відповідальність.» · 💰 %d" % int(p.gold), 16, Color("#ffe6b3"))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(960, 520)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	for id in Pets.PETS:
		var P: Dictionary = Pets.PETS[id]
		if P.get("boss_only", false):
			continue
		var has: bool = Pets.owned(p).has(id)
		var r := _row(list)
		var l := Game.make_label("%s %s — %d 💰 · %s\n%s" % [P.icon, P.name, int(P.price), Pets.ROLES[P.role].name, P.desc], 16, Color(1, 1, 1, 0.55) if has else Color.WHITE, 3)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 780
		r.add_child(l)
		_small_btn(r, "✅ Твій" if has else "Купити", func():
			if not _err(Pets.buy(p, id)):
				Audio.sfx("quest")
				toast("%s %s тепер з тобою! (I → 🐾 Пітомці)" % [P.icon, P.name], Game.C_GOLD, 5.0)
				open_pet_shop(b), has or int(p.gold) < int(P.price))
	var row2 := _row(v)
	_small_btn(row2, "🐾 Мої пітомці", open_pets)
	var c := _button(row2, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.45)
	c.grab_focus.call_deferred()


## Колекція артефактів: який носити (один).
func open_artifacts() -> void:
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("🔮 Артефакти · %d/%d" % [Artifacts.owned(p).size(), Artifacts.LIST.size()], 1000)
	var v: VBoxContainer = pv[1]
	_info(v, "14 унікальних артефактів сховано в найглибших підземеллях світу. Шукай позначку 🔮 в описі підземелля й здолай боса. Носити можна один.", 16, Color(1, 1, 1, 0.75))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(960, 520)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	for A in Artifacts.LIST:
		var has: bool = A.id in Artifacts.owned(p)
		var cur := str(p.get("artifact", "")) == str(A.id)
		var r := _row(list)
		var txt := "%s %s%s\n%s" % [A.icon, A.name, "  ✅ на тобі" if cur else "", A.desc] if has else "❔ ???\nДесь у глибинах світу. Люмі каже: «Тепло… тепліше… ой, це мій чай»."
		var l := Game.make_label(txt, 16, Game.C_GOLD if cur else (Color.WHITE if has else Color(1, 1, 1, 0.45)), 3)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 780
		r.add_child(l)
		if has:
			_small_btn(r, "Зняти" if cur else "Одягнути", func():
				Artifacts.wear(p, "" if cur else str(A.id))
				Audio.sfx("click")
				open_artifacts())
	var c := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.45)
	c.grab_focus.call_deferred()


## Казарма: найняти й розпустити військо. b = {} — лише перегляд (з інвентаря).
func open_barracks(b: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	var A := Army.st()
	var pv := _vbox_panel("⚔️ Казарма%s" % (" · %s" % b.name if not b.is_empty() else ""), 1000)
	var v: VBoxContainer = pv[1]
	_info(v, "Військо: %d/%d · сила %d (+ твоя %d) · утримання %d 💰/день · перемог %d, поразок %d · 💰 %d" % [Army.count(), Army.cap(p), int(Army.power(p)), int(Army.hero_power(p)), Army.upkeep(), int(A.wins), int(A.losses), int(p.gold)], 17, Game.C_GOLD)
	_info(v, "На мапі підійди до ворожої армії (демони, орди або вороги держави, де ти лицар) — «E — атакувати». Чим більше війська, тим менше ліміт… тобто тим більше слави.", 15, Color(1, 1, 1, 0.7))
	if b.is_empty():
		_info(v, "Наймати можна в казармі міст і фортець (Двір / Ратуша).", 15, Color("#ffd6ec"))
	for id in Army.TROOPS:
		var T: Dictionary = Army.TROOPS[id]
		var have := int(A.troops.get(id, 0))
		var r := _row(v)
		var l := Game.make_label("%s %s ×%d — сила %.1f · %d 💰 · утримання %.1f/день%s\n%s" % [T.icon, T.name, have, float(T.power), int(T.cost), float(T.upkeep), "" if int(p.lvl) >= int(T.lvl) else " · 🔒 з %d рівня" % int(T.lvl), T.desc], 16, Color.WHITE if int(p.lvl) >= int(T.lvl) else Color(1, 1, 1, 0.5), 3)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 600
		r.add_child(l)
		if not b.is_empty():
			for n in [1, 10]:
				_small_btn(r, "+%d" % n, func():
					if not _err(Army.hire(p, id, n)):
						Audio.sfx("buy")
						open_barracks(b), int(p.lvl) < int(T.lvl) or int(p.gold) < int(T.cost) * n)
		if have > 0:
			_small_btn(r, "−10", func():
				Army.dismiss(id, 10)
				Audio.sfx("click")
				open_barracks(b))
	var c := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.45)
	c.grab_focus.call_deferred()


## Битва з армією на мапі: шанси й рішення.
func open_army_battle(a: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	var pol: Politics = world.pol
	var demon := pol.is_demon(int(a.realm))
	var pv := _vbox_panel("⚔️ %s" % a.name, 900)
	var v: VBoxContainer = pv[1]
	var od := Army.odds(p, pol, a)
	var verdict := "Люмі: «Легкотня!»" if od > 1.6 else ("Люмі: «Шанси є. Тримай кулачки!»" if od > 1.0 else ("Люмі: «Ризиковано… дуже ризиковано»" if od > 0.7 else "Люмі: «Це самогубство. Я не дивлюся!» 🙈"))
	_info(v, "%s %s · воїнів: %s · %s" % ["😈" if demon else "🛡️", "Сили Темряви" if demon else pol.rname(int(a.realm)), Politics.fmt(int(a.size)), "орда" if a.get("horde", false) else "армія"], 18)
	_info(v, "Твоя сила: %d (військо %d + ти %d) проти %d · співвідношення ×%.2f" % [int(Army.power(p) + Army.hero_power(p)), int(Army.power(p)), int(Army.hero_power(p)), int(Army.enemy_power(pol, a)), od], 17, Game.C_GOLD)
	_info(v, verdict, 17, Color("#ffd6ec"))
	var h := _row(v)
	if a.get("saga", false):
		_info(v, "Це легіон самого Малдраґора. Його не здолати числом — треба вбити генерала в справжньому бою!", 17, Color("#ff9d9d"))
		var gb := _small_btn(h, "🗡️ Битися з генералом!", func():
			close_overlay()
			world.start_ambush(Saga.legion_fight(p, a), {"saga_legion": int(a.id)}))
		gb.add_theme_color_override("font_color", Game.C_GOLD)
	var tb := _small_btn(h, "🎯 Командувати боєм (покроково)", func(): open_tactics(a))
	tb.add_theme_color_override("font_color", Color("#9ad8ff"))
	_small_btn(h, "⚔️ Швидкий бій", func():
		var res := Army.attack(p, pol, a)
		Audio.sfx("cannon" if res.win else "hurt")
		close_overlay()
		if res.win:
			banner("Перемога!", "Полягло %s ворогів%s · +%d 💰 · +%d ⭐ · твої втрати: %d" % [Politics.fmt(res.killed), " — армію розбито вщент!" if res.destroyed else "", res.gold, res.fame, res.lost])
		else:
			banner("Поразка…", "Ти відступаєш з половиною ❤. Ворогів полягло %s, твоїх — %d. Люмі мовчки подає хустинку." % [Politics.fmt(res.killed), res.lost])
		world._update_near()
		world.armies_layer.queue_redraw())
	var c := _button(v, "Відступити", close_overlay)
	_show_overlay(pv[0], 0.45)
	c.grab_focus.call_deferred()


## Каравани: вкласти золото й відправити в інше місто.
func open_caravans(b: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	var pol: Politics = world.pol
	var S := Caravans.st()
	var pv := _vbox_panel("🐫 Каравани · %s" % b.name, 1000)
	var v: VBoxContainer = pv[1]
	_info(v, "Купець із верблюдом: «Товар туди — золото назад. Чим далі місто, тим більший прибуток. І тим більше розбійників.» · 💰 %d" % int(p.gold), 16, Color("#ffe6b3"))
	_info(v, "В дорозі: %d/%d · повернулося: %d · чистий прибуток: %d 💰. Охорона з твого війська зменшує ризик." % [S.list.size(), Caravans.MAX_ACTIVE, int(S.done), int(S.profit)], 16, Game.C_GOLD)
	var day := int(world.pol.P.day)
	for c in S.list:
		var to: Dictionary = world.wd.baronies[int(c.to)]
		_info(v, "🐫 %s → %s · %d 💰 · повернеться через %d дн." % [c.goods, to.name, int(c.gold), maxi(0, int(c.day0) + int(c.days) - day)], 15, Color(1, 1, 1, 0.75))
	for d in Caravans.destinations(world.wd, b):
		var to: Dictionary = d.b
		var r := _row(v)
		var rk := Caravans.risk(pol, b, to)
		var l := Game.make_label("%s (%s) · %d дн. туди й назад · прибуток ~%d%% · ризик %d%%" % [to.name, Defs.SETTLEMENT[to.type].name, Caravans.days_for(float(d.dist)) * 2, int(Caravans.margin(float(d.dist), to) * 100), int(rk * 100)], 16, Color.WHITE if rk < 0.25 else Color("#ffb3b3"), 3)
		l.custom_minimum_size.x = 560
		r.add_child(l)
		for g in Caravans.INVEST:
			_small_btn(r, "%d 💰" % g, func():
				if not _err(Caravans.send(pol, b, to, g, day)):
					Audio.sfx("coin")
					toast("🐫 Караван вирушив до %s з товаром на %d 💰!" % [to.name, g], Game.C_GOLD, 5.0)
					open_caravans(b), int(p.gold) < g or S.list.size() >= Caravans.MAX_ACTIVE)
	var c := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.45)
	c.grab_focus.call_deferred()


## Запустити мініігру й дочекатися результату (0..1). В автотесті — одразу 0.75.
func play_minigame(kind: String, opts: Dictionary) -> float:
	if Game.selftest:
		return 0.75
	var mg := MiniGame.new()
	mg.setup(kind, opts)
	_show_overlay(mg, 0.55)
	var score: float = await mg.finished
	await get_tree().create_timer(0.35).timeout
	close_overlay()
	return score


## Рибалка або збір трав на мапі (клавіша G).
func gather(kind: String, c: Vector2i) -> void:
	var p := Player.ensure(Game.state)
	var day := int(Game.state.get("day_ticked", 0))
	if Crafts.tries_left(c, day) <= 0:
		toast("Тут на сьогодні все: %s. Спробуй далі або завтра." % ("риба ображена" if kind == "fish" else "трави вищипані"), Color("#ffb3b3"))
		return
	Crafts.use_try(c, day)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	if kind == "fish":
		var fid := Crafts.roll_fish(Crafts.sea_near(world.wd, c), rng)
		var F: Dictionary = Crafts.FISH[fid]
		var lvl := Estate.prof_lvl("fishing")
		var sc := await play_minigame("timing", {"title": "Клює!", "icon": "🎣", "hint": "Щось велике… чи то чобіт? Тисни, коли поплавок у зеленій зоні. Рибальство %d" % lvl,
			"zone": float(F.zone) + 0.01 * lvl, "speed": float(F.speed), "need": 3, "col": Color("#6ab8ff")})
		toast(Crafts.catch_fish(p, fid, sc), Color("#bfe6ff"), 5.0)
	else:
		var hid := Crafts.roll_herb(world.wd.terrain_at(c), rng)
		var lvl := Estate.prof_lvl("herbalism")
		var sc := await play_minigame("timing", {"title": "Тягни обережно!", "icon": "🌿", "hint": "Корінець не любить поспіху. Травництво %d" % lvl,
			"zone": 0.24 + 0.01 * lvl, "speed": 0.9 + (0.5 if hid == "moonflower" else 0.0), "need": 2, "col": Color("#7dff9a")})
		toast(Crafts.pick_herb(p, hid, sc), Color("#c8ffb0"), 5.0)
	Game.state.minutes = float(Game.state.minutes) + 45.0


## Кухня (таверна чи дім): готувати страви й обрати, що з'їсти перед походом.
func open_kitchen(b: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("🍳 Кухня · кулінарія %d" % Estate.prof_lvl("cooking"), 1000)
	var v: VBoxContainer = pv[1]
	_info(v, "Кухар позичає тобі фартух: «Страва дає бонус на наступний похід у підземелля. Чим краще приготуєш — тим сильніше.»", 16, Color("#ffe6b3"))
	var fishes: Array = []
	for k in Crafts.bag(p, "fish"):
		fishes.append("%s×%d" % [Crafts.item_name(k), int(p.fish[k])])
	_info(v, "Риба: %s" % (", ".join(PackedStringArray(fishes)) if not fishes.is_empty() else "немає (G біля води)"), 15, Color(1, 1, 1, 0.75))
	var cur := Crafts.meal_info(str(p.get("meal", "")))
	if not cur.is_empty():
		_info(v, "Зараз у животі: %s %s %s — діє до кінця наступного походу." % [cur.icon, cur.name, "★".repeat(int(cur.stars))], 16, Game.C_GOLD)
	for id in Crafts.MEALS:
		var M: Dictionary = Crafts.MEALS[id]
		var e := Crafts.can_cook(p, id)
		var r := _row(v)
		var l := Game.make_label("%s %s (кулінарія %d) — %s\nПотрібно: %s" % [M.icon, M.name, int(M.lvl), M.desc, Crafts.need_text(M.need)], 15, Color.WHITE if e == "" else Color(1, 1, 1, 0.5), 3)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 760
		r.add_child(l)
		_small_btn(r, "Готувати", func():
			var sc := await play_minigame("keys", {"title": M.name, "icon": M.icon, "hint": "Нарізати, посолити, перевернути, не спалити!", "n": 5 + int(M.lvl) / 3, "window": 1.5 + Estate.prof_lvl("cooking") * 0.02, "col": Color("#ffb36e")})
			toast(Crafts.cook(p, id, sc), Game.C_GOLD, 5.0)
			open_kitchen(b), e != "")
	var food := Crafts.bag(p, "food")
	if not food.is_empty():
		_info(v, "🍽️ Твої страви (з'їсти перед походом):", 17, Game.C_GOLD)
		var rf := _row(v)
		for key in food:
			var M2 := Crafts.meal_info(key)
			if M2.is_empty():
				continue
			_small_btn(rf, "%s %s %s ×%d" % [M2.icon, M2.name, "★".repeat(int(M2.stars)), int(food[key])], func():
				Crafts.eat(p, key)
				Audio.sfx("potion")
				toast("😋 Смакота! Бонус діє до кінця наступного походу.", Game.C_GOLD)
				open_kitchen(b))
	var c := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.45)
	c.grab_focus.call_deferred()


## Ювелірний стіл: прикраси з руди й самоцвітів, огранювання — мінігра.
func open_jeweler(b: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("💍 Ювелірний стіл · ювелірство %d" % Estate.prof_lvl("jewel"), 1000)
	var v: VBoxContainer = pv[1]
	var ores: Array = []
	for k in p.ore:
		ores.append("%s×%d" % [Player.ORES[k].name, int(p.ore[k])])
	_info(v, "Руда: %s. Точніше огранювання — рідкісніша прикраса." % (", ".join(PackedStringArray(ores)) if not ores.is_empty() else "немає (шахти, підземелля)"), 15, Color(1, 1, 1, 0.75))
	for id in Crafts.JEWELS:
		var J: Dictionary = Crafts.JEWELS[id]
		var e := Crafts.can_jewel(p, id)
		var st: Array = []
		for k in J.stats:
			st.append("%s +%s" % [{"atk": "атака", "def": "захист", "hp": "❤", "mp": "✦", "crit": "крит"}[k], ("%d%%" % int(float(J.stats[k]) * 100)) if k == "crit" else str(int(J.stats[k]))])
		var r := _row(v)
		var l := Game.make_label("💍 %s (ювелірство %d) — %s\nПотрібно: %s" % [J.name, int(J.lvl), ", ".join(PackedStringArray(st)), Crafts.need_text(J.need)], 15, Color.WHITE if e == "" else Color(1, 1, 1, 0.5), 3)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 760
		r.add_child(l)
		_small_btn(r, "Виготовити", func():
			var sc := await play_minigame("timing", {"title": "Огранювання", "icon": "💎", "hint": "Один невірний рух — і це вже не діамант, а галька.", "zone": 0.12 + 0.006 * Estate.prof_lvl("jewel"), "speed": 1.5, "need": 3, "col": Color("#c98cff")})
			toast(Crafts.craft_jewel(p, id, sc), Game.C_GOLD, 5.0)
			open_jeweler(b), e != "")
	var c := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.45)
	c.grab_focus.call_deferred()


## Карета: швидка поїздка до відомих міст на тому ж материку.
func open_coach(b: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("🐎 Карета · %s" % b.name, 900)
	var v: VBoxContainer = pv[1]
	_info(v, "Візник смокче люльку: «Куди скажеш — туди й поїдемо. Якщо знаєш дорогу. Я — ні.» · 💰 %d" % int(p.gold), 16, Color("#ffe6b3"))
	var routes := Nav.coach_routes(world, b)
	if routes.is_empty():
		_info(v, "Відомих міст поруч немає. Спершу розвідай світ (або купи мапу в картографа).", 16, Color("#ffb3b3"))
	for r in routes:
		var to: Dictionary = r.b
		var row := _row(v)
		_small_btn(row, "%s (%s) — %.1f дн. · %d 💰" % [to.name, Defs.SETTLEMENT[to.type].name, float(r.days), int(r.cost)], func():
			_err(world.coach_to(b, to)), int(p.gold) < int(r.cost))
	var c := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.4)
	c.grab_focus.call_deferred()


## Чіт-меню (F10 або `): для тестів і веселих стрімів.
func open_cheats() -> void:
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("🎮 Чіт-меню", 980)
	var v: VBoxContainer = pv[1]
	_info(v, "Люмі закриває очі долонями: «Я нічого не бачила 🙈». · рів. %d · 💰 %d · складність: %s %s" % [int(p.lvl), int(p.gold), Difficulty.cur().icon, Difficulty.cur().name], 16, Color("#ffd6ec"))
	var done := func(msg: String) -> void:
		Audio.sfx("magic")
		toast("🎮 " + msg, Game.C_ACCENT, 3.0)
		set_player(Player.short(p))
		open_cheats()
	var r1 := _row(v)
	_small_btn(r1, "👀 Уся мапа", func():
		world.reveal_all()
		done.call("Люмі показала всю мапу"))
	_small_btn(r1, "⬆️ +5 рівнів", func():
		for i in 5:
			Player.add_xp(p, Player.xp_need(int(p.lvl)) - int(p.xp))
		done.call("Рівень %d!" % int(p.lvl)))
	_small_btn(r1, "⏫ +20 рівнів", func():
		for i in 20:
			Player.add_xp(p, Player.xp_need(int(p.lvl)) - int(p.xp))
		done.call("Рівень %d!" % int(p.lvl)))
	_small_btn(r1, "🎖️ Ранг гільдії +1", func():
		var g := Guild.state()
		g.registered = true
		var ri := Guild.rank_i(g)
		if ri < Guild.RANKS.size() - 1:
			g.points = maxi(int(g.points), Guild.RANK_POINTS[ri + 1])
			toast("🎖️ Ранг гільдії: %s — %s" % [Guild.RANKS[ri + 1], Guild.RANK_TITLES[ri + 1]], Game.C_GOLD)
		else:
			toast("Вже ранг S. Далі — тільки ранг «Люмі».", Game.C_GOLD)
		open_cheats())
	_small_btn(r1, "💰 +10 000", func():
		p.gold = int(p.gold) + 10000
		done.call("Податкова нічого не дізнається"))
	_small_btn(r1, "❤️ Повне здоров'я +10 🧪", func():
		p.hp = Player.max_hp(p)
		p.mp = Player.max_mp(p)
		p.potions = int(p.potions) + 10
		p.ethers = int(p.ethers) + 5
		done.call("Як новенький"))
	var r2 := _row(v)
	_small_btn(r2, "🛡️ Режим бога: %s" % ("УВІМК" if p.get("cheat_god", false) else "вимк"), func():
		p.cheat_god = not p.get("cheat_god", false)
		done.call("Режим бога " + ("увімкнено — вороги плачуть" if p.cheat_god else "вимкнено")))
	_small_btn(r2, "🎁 Легендарний комплект", func():
		for sl in Items.SLOTS:
			p.gear[sl] = Items.make(str(p.cls), int(p.lvl), 4, sl)
		done.call("Усе легендарне. Сяє так, що очі болять"))
	_small_btn(r2, "🎒 Ресурси для професій", func():
		for o in Player.ORES:
			Player.add_ore(p, o, 10)
		for h in Estate.CROPS:
			Estate.herbs(p)[h] = int(Estate.herbs(p).get(h, 0)) + 10
		for f in Crafts.FISH:
			Crafts.bag(p, "fish")[f] = int(Crafts.bag(p, "fish").get(f, 0)) + 3
		done.call("Руда, трави й риба — по кишенях"))
	_small_btn(r2, "🐾 Усі пітомці", func():
		for id in Pets.PETS:
			Pets.give(p, id)
		done.call("Зоопарк зібрано"))
	_small_btn(r2, "🔮 Усі артефакти", func():
		for A in Artifacts.LIST:
			Artifacts.give(p, A.id)
		done.call("Колекціонер року"))
	var r3 := _row(v)
	_small_btn(r3, "🌦️ Інша погода (%s)" % Weather.current().name, func():
		var ks: Array = Weather.KINDS.keys()
		Weather.st().kind = ks[(ks.find(Weather.kind()) + 1) % ks.size()]
		set_clock(Game.time_text(Game.state.minutes))
		done.call("Погода: " + Weather.current().name))
	_small_btn(r3, "⏩ +1 день", func():
		world.wait_day()
		done.call("Минув день"))
	_small_btn(r3, "🌳 Скинути шлях класу", func():
		p.class_path = {"branch": "", "master": "", "asc": false}
		Classes._cache.clear()
		done.call("Клас ІІ/ІІІ можна обрати заново (B)"))
	_small_btn(r3, "📞 Дзвінок Люмі", func():
		open_goddess_call(Goddess.make_call(p)))
	# v0.32: володіння — для тестування
	_info(v, "🏰 Володіння: %s · поселень %d · заслуги ⭐ %d · загонів %d" % [Domain.title_name(), Domain.towns().size(), int(Domain.st().merit), Domain.st().bands.size()], 15, Game.C_GOLD)
	var r4 := _row(v)
	_small_btn(r4, "🏰 Поселення тут", func():
		if world.town != null:
			_err("Вийди на мапу світу — поселення з'явиться поруч.")
			return
		var e := Domain.found(world.wd, Vector2i(world.hero_cell()), true)
		if not _err(e):
			var nt := Domain.cur()
			world.reveal_cells([int(nt.y) * Defs.W + int(nt.x)], 255)
			done.call("Засновано «%s» поруч 🏰" % nt.name))
	_small_btn(r4, "⭐ +100 заслуг", func():
		Domain.add_merit(100)
		done.call("Заслуги: %d" % int(Domain.st().merit)))
	_small_btn(r4, "👑 Наступний титул", func():
		if Domain.towns().is_empty():
			_err("Спершу «🏰 Поселення тут».")
			return
		var e := Domain.grant_next(true)
		if not _err(e):
			done.call("Тепер ти — %s %s" % [Domain.title().icon, Domain.title_name()]))
	_small_btn(r4, "🏗️ Поселенню: +щабель і ресурси", func():
		var L := Estate.land()
		if L.is_empty():
			_err("Поселень ще немає.")
			return
		L.tier = mini(int(L.tier) + 1, Estate.LAND_TIERS.size() - 1)
		L.wood = int(L.wood) + 300
		L.stone = int(L.stone) + 300
		L.food = int(L.food) + 200
		L.pop = maxi(int(L.pop), int(Estate.LAND_TIERS[int(L.tier)].cap) / 2)
		L.garrison = int(L.garrison) + 20
		done.call("«%s» тепер — %s" % [L.name, Estate.LAND_TIERS[int(L.tier)].name]))
	_small_btn(r4, "⚑ +60 лицарів у дружину", func():
		Army.st().troops["knights"] = int(Army.st().troops.get("knights", 0)) + 60
		done.call("Дружина: %d воїнів" % Army.count()))
	var c := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.45)
	c.grab_focus.call_deferred()


## Дзвінок богині Люмі: портрет, кумедне питання й відповіді з маленькими подарунками.
func open_goddess_call(t: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("📞 Дзвонить богиня Люмі", 1000)
	var v: VBoxContainer = pv[1]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var pic := TextureRect.new()
	pic.texture = load("res://assets/art/goddess.png")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(260, 320)
	row.add_child(pic)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var txt := Game.make_label("Люмі: «%s»" % t.text, 19, Color("#ffe6f4"), 3)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.custom_minimum_size.x = 680
	col.add_child(txt)
	var mood := Game.make_label(Goddess.mood_text(), 15, Color(1, 1, 1, 0.6), 2)
	col.add_child(mood)
	Voice.say("Богиня Люмі", str(t.text))
	Audio.sfx("goddess", -4.0, 0.0)
	var btns: Array = []
	for o in t.opts:
		var b := _button(col, str(o.label), func():
			for x in btns:
				x.queue_free()
			var res := Goddess.answer(p, o, t.get("gift", false))
			txt.text = "Люмі: «%s»" % o.text
			Voice.say("Богиня Люмі", str(o.text))
			mood.text = Goddess.mood_text()
			if not res.is_empty():
				_info(col, " · ".join(PackedStringArray(res)), 17, Game.C_GOLD)
			set_player(Player.short(p))
			var bye := _button(col, "Па-па, Люмі! 👋", func():
				Voice.stop()
				close_overlay())
			bye.grab_focus())
		btns.append(b)
	_show_overlay(pv[0], 0.5)
	(btns[0] as Button).grab_focus.call_deferred()


# ---------------------------------------------------------------- сюжет і прохання (v0.28)

func _goddess_box(v: VBoxContainer, text: String, title := "Люмі") -> VBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var pic := TextureRect.new()
	pic.texture = load("res://assets/art/goddess.png")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(230, 290)
	row.add_child(pic)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var txt := Game.make_label("%s: «%s»" % [title, text], 19, Color("#ffe6f4"), 3)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.custom_minimum_size.x = 640
	col.add_child(txt)
	return col


## Люмі дзвонить з новим розділом сюжету. Репліки — по одній, «Далі».
func open_saga_call(C: Dictionary) -> void:
	var pv := _vbox_panel("📞 Люмі: %s" % C.title, 960)
	var v: VBoxContainer = pv[1]
	var lines: Array = C.lumi
	var col := _goddess_box(v, str(lines[0]))
	var txt: Label = col.get_child(0)
	Voice.say("Богиня Люмі", str(lines[0]))
	Audio.sfx("goddess", -4.0, 0.0)
	var idx := [0]
	var goals := VBoxContainer.new()
	goals.visible = false
	col.add_child(goals)
	goals.add_child(Game.make_label("Нове завдання:", 17, Game.C_GOLD, 3))
	for g in C.goals:
		goals.add_child(Game.make_label("• " + str(g.text), 17, Color.WHITE, 2))
		var hl := Game.make_label("   💡 " + Saga.hint(g, Player.ensure(Game.state)), 15, Color(1, 1, 1, 0.65), 2)
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hl.custom_minimum_size.x = 620
		goals.add_child(hl)
	var nb := Button.new()
	nb.text = "Далі ▶" if lines.size() > 1 else "Зрозуміло! 📜"
	col.add_child(nb)
	nb.pressed.connect(func():
		idx[0] += 1
		if idx[0] < lines.size():
			txt.text = "Люмі: «%s»" % lines[idx[0]]
			Voice.say("Богиня Люмі", str(lines[idx[0]]))
			if idx[0] == lines.size() - 1:
				nb.text = "Зрозуміло! 📜"
				goals.visible = true
			return
		Voice.stop()
		world.saga_accept()
		close_overlay()
		banner(C.title, "Нове сюжетне завдання — Q: журнал квестів, N: шлях до цілі.")
		Audio.sfx("quest"))
	if lines.size() == 1:
		goals.visible = true
	_show_overlay(pv[0], 0.5)
	nb.grab_focus.call_deferred()


func open_saga_done(r: Dictionary) -> void:
	var pv := _vbox_panel("✨ %s — завершено!" % r.title, 960)
	var v: VBoxContainer = pv[1]
	var col := _goddess_box(v, str(r.text))
	Voice.say("Богиня Люмі", str(r.text))
	Audio.sfx("levelup")
	col.add_child(Game.make_label(str(r.reward), 18, Game.C_GOLD, 3))
	var nxt := Saga.chapter()
	if not nxt.is_empty():
		col.add_child(Game.make_label("Наступний розділ Люмі розповість з %d рівня." % int(nxt.lvl), 15, Color(1, 1, 1, 0.6), 2))
	var b := _button(col, "Дякую, Люмі! 💖", func():
		Voice.stop()
		close_overlay())
	set_player(Player.short(Player.ensure(Game.state)))
	_show_overlay(pv[0], 0.5)
	b.grab_focus.call_deferred()


## Знайдено Осколок Печаті — Малдраґор відповідає.
func open_saga_shard(n: int, lord: String) -> void:
	var pv := _vbox_panel("🔱 Осколок Печаті %d/3" % n, 900)
	var v: VBoxContainer = pv[1]
	_info(v, "У скрині боса холодно світиться уламок древньої Печаті. Він гуде, наче розлючений джміль. Десь далеко хтось гарчить.", 17, Color("#ffe6b3"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	var face := Game.make_label("👿", 96, Color.WHITE, 0)
	row.add_child(face)
	var said := Game.make_label("Володар Демонів Малдраґор: «%s»" % lord, 19, Color("#ff9d9d"), 3)
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	said.custom_minimum_size.x = 720
	row.add_child(said)
	Voice.say("Володар Демонів Малдраґор", lord)
	var c := _button(v, "Хай лише спробує 😤", func():
		Voice.stop()
		close_overlay())
	_show_overlay(pv[0], 0.6)
	c.grab_focus.call_deferred()


## Журнал квестів (Q): сюжет, прохання містян, завдання гільдії.
func open_quests() -> void:
	var p := Player.ensure(Game.state)
	var s := Saga.st()
	var pv := _vbox_panel("📜 Журнал квестів", 1400)
	var v: VBoxContainer = pv[1]
	_tab_strip(v, "quests")
	var lst := _scroll_list(v, 520)
	var C := Saga.chapter()
	if bool(s.done):
		_left(lst, "👑 Сюжет завершено! Малдраґора запечатано. Тепер Дивосвіт — твій: будуй землі, заводь родину, кошмар Глибин чекає.", 18, Game.C_GOLD)
	elif C.is_empty():
		pass
	elif int(s.given) != int(s.ch):
		_left(lst, "📜 %s" % C.title, 20, Game.C_GOLD)
		_left(lst, "Люмі зателефонує з цим розділом, коли досягнеш %d рівня (зараз %d)." % [int(C.lvl), int(p.lvl)], 16, Color(1, 1, 1, 0.65))
	else:
		_left(lst, "📜 %s" % C.title, 20, Game.C_GOLD)
		_left(lst, "Люмі: «%s»" % str(C.lumi[-1]), 15, Color("#ffd6ec"))
		var gi := 0
		for g in C.goals:
			var ok := Saga.goal_done(g, p)
			_left(lst, "%s %s — %d/%d" % ["✅" if ok else "⬜", g.text, mini(Saga.value(g, p), int(g.n)), int(g.n)], 17, Color("#7dff9a") if ok else Color.WHITE)
			if not ok:
				_left(lst, "   💡 " + Saga.hint(g, p), 15, Color(1, 1, 1, 0.65))
				var gidx := gi
				var tb := _small_btn(lst, "🎯 Вести сюди (N)", func():
					Nav.st().track = gidx
					close_overlay()
					toast("🎯 Ціль на трекері. N — прокласти шлях.", Game.C_ACCENT2))
				tb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			gi += 1
		if C.id == "seal":
			_left(lst, "🔱 Осколки: %d/3" % Saga.shards_got(), 17, Game.C_GOLD)
	if Island.offered():
		lst.add_child(HSeparator.new())
		_left(lst, "🏝️ Угода з капітаном Борщем: острів «%s» за %s 💰 (у тебе %s)" % [Island.name_of(), Politics.fmt(Island.PRICE), Politics.fmt(int(p.gold))], 18, Game.C_GOLD)
		_left(lst, "   💡 Принеси гроші в будь-яку гавань (вікно гавані в портовому місті). Угода не згорає — капітан чекає в таверні.", 15, Color(1, 1, 1, 0.65))
	lst.add_child(HSeparator.new())
	_left(lst, "🏘️ Прохання містян (%d/%d) — беруть у тавернах · виконано всього: %d" % [s.side.size(), Saga.SIDE_MAX, int(s.side_done)], 18, Game.C_GOLD)
	if s.side.is_empty():
		_left(lst, "Порожньо. Зазирни в таверну — там завжди комусь щось треба.", 15, Color(1, 1, 1, 0.55))
	for i in s.side.size():
		var q: Dictionary = s.side[i]
		_left(lst, "%s %s · 💰 %d · ✨ %d" % [q.icon, Saga.side_line(q), int(q.gold), int(q.xp)], 17)
		_left(lst, "   «%s»" % q.text, 15, Color("#ffd6ec"))
		var qi: int = i
		var db := _small_btn(lst, "✖ Відмовитися", func():
			Saga.drop_side(qi)
			open_quests())
		db.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	lst.add_child(HSeparator.new())
	var ga: Array = Guild.state().active
	_left(lst, "📋 Гільдія: %d активних" % ga.size(), 18, Game.C_GOLD)
	for q in ga:
		_left(lst, "• %s — %d/%d" % [q.name, mini(int(q.have), int(q.need)), int(q.need)], 16)
	lst.add_child(HSeparator.new())
	var past: Array = []
	for k in mini(int(s.ch), Saga.CHAPTERS.size()):
		past.append(Saga.CHAPTERS[k].title)
	if not past.is_empty():
		_left(lst, "Завершені розділи: " + " · ".join(PackedStringArray(past)), 15, Color(1, 1, 1, 0.55))
	var c := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.5)
	c.grab_focus.call_deferred()


## Прохання містян у таверні.
func open_requests(b: Dictionary) -> void:
	var p := Player.ensure(Game.state)
	var pv := _vbox_panel("📜 Прохання містян · %s" % b.name, 960)
	var v: VBoxContainer = pv[1]
	_info(v, "На дошці біля шинквасу — записки, приколоті виделками. Нові з'являються щотижня. Узяти можна %d одночасно (зараз %d)." % [Saga.SIDE_MAX, Saga.st().side.size()], 16, Color("#ffd6ec"))
	var bd := Saga.board(world.wd, b, p)
	if bd.is_empty():
		_info(v, "Сьогодні ніхто нічого не просить. Підозріло щасливе місто.", 16, Color(1, 1, 1, 0.6))
	for q in bd:
		_info(v, "%s %s: «%s»" % [q.icon, q.who, q.text], 17)
		var row := _row(v)
		_info(row, "Нагорода: %d 💰 · %d досвіду" % [int(q.gold), int(q.xp)], 15, Game.C_GOLD).custom_minimum_size.x = 360
		var qq: Dictionary = q
		var tb := _small_btn(row, "✅ Узятися" if not q.taken else "Уже взято", func():
			var err := Saga.take_side(qq)
			if err != "":
				toast(err, Color("#ffb3b3"))
				return
			toast("📜 Прохання прийнято! Q — журнал квестів.", Game.C_GOLD)
			open_requests(b), q.taken)
	var h := _row(v)
	_small_btn(h, "Назад", func(): open_tavern(b))
	var c := _small_btn(h, "Закрити", close_overlay)
	_show_overlay(pv[0], 0.4)
	c.grab_focus.call_deferred()


# ---------------------------------------------------------------- v0.35: Престол і події

## «Престол» (P): персонаж, шляхи, вершини, дипломатія, інтриги, торгівля, війна, нагороди, сюжети.
func open_throne(tab := "char") -> void:
	ThroneUI.open(self, tab)


## Подія з вибором (сюжетна чи випадкова).
func open_path_event(id: String) -> void:
	ThroneUI.open_event(self, id)



## v0.36: острів — відплисти до гаваней материка, проголосити Острівне королівство.
func _island_block(v: VBoxContainer, t: Dictionary) -> void:
	var st := Island.st()
	_info(v, "🏝️ «%s» — %s. Поселень на острові %d/%d (окремо від ліміту титулу)." % [Island.name_of(), "👑 Острівне королівство" if bool(st.get("king", false)) else "твій острів",
		Island.towns(world.wd).size(), Island.EXTRA_TOWNS], 16, Color("#9ad8ff"))
	if not bool(st.get("king", false)):
		var parts: Array = Island.kingdom_needs(world.wd).map(func(n): return "%s %d/%d" % [n[2], int(n[0]), int(n[1])])
		var r := _row(v)
		_small_btn(r, "👑 Проголосити Острівне королівство (%s)" % ", ".join(PackedStringArray(parts)), func():
			if not _err(Island.proclaim(world.wd)):
				toast("👑 Острівне королівство «%s» проголошено! Ти — король(ева) хвиль." % Island.name_of(), Game.C_GOLD, 7.0)
				open_town_panel(t))
	if Travel.has_ship():
		_small_btn(_row(v), "⛵ Вийти в море на «%s» (вільне плавання)" % Travel.ship().name, func(): _err(world.set_sail(t)))
		return
	var land := Island.landing(world.wd)
	var hs: Array = Travel.harbors(world.wd)
	hs.sort_custom(func(a, b): return Vector2(int(a.x) - land.x, int(a.y) - land.y).length() < Vector2(int(b.x) - land.x, int(b.y) - land.y).length())
	var r2 := _row(v)
	for h in hs.slice(0, 4):
		var hh: Dictionary = h
		_small_btn(r2, "⛵ До %s" % h.name, func(): _err(world.sail_from_island(hh)))



## v0.36: панель швидких дій угорі по центру — найважливіші вікна одним кліком (як у стратегіях).
var _actionbar: PanelContainer


func _build_actionbar() -> void:
	_actionbar = PanelContainer.new()
	_actionbar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_actionbar.position = Vector2(-380, 12)
	_actionbar.custom_minimum_size = Vector2(760, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#1f1838", 0.86)
	sb.border_color = Color("#ff9ecf", 0.7)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	_actionbar.add_theme_stylebox_override("panel", sb)
	_actionbar.theme = ThroneUI.theme()
	_root.add_child(_actionbar)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 6)
	_actionbar.add_child(h)
	for a in [["👑", "P", "Престол: шляхи, дипломатія, інтриги, війна, амбіції"], ["⚖️", "Y", "Торгівля: ринок, ціни, каравани, майстерні"], ["🏰", "L", "Володіння"],
			["🗺️", "M", "Мапа світу"], ["📜", "Q", "Квести й сюжет"], ["🎒", "I", "Герой і спорядження"], ["📖", "J", "Хроніка світу"],
			["🌟", "R", "Герої Дивосвіту: гільдії, загони, квести"], ["☠️", "Z", "Загрози Темряви: генерали, розломи, дракони, орди"]]:
		var b := Button.new()
		b.text = "%s %s" % [a[0], a[1]]
		b.tooltip_text = "%s (%s)" % [a[2], a[1]]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 16)
		var key: String = a[1]
		b.pressed.connect(func(): _quick(key))
		h.add_child(b)


func _quick(key: String) -> void:
	if is_modal():
		close_overlay()
	match key:
		"P":
			open_throne()
		"Y":
			ThroneUI.sel_trade = "market"
			open_throne("trade")
		"L":
			open_land({})
		"M":
			open_world_map()
		"Q":
			open_quests()
		"I":
			open_inventory()
		"J":
			open_chronicle()
		"R":
			open_heroes()
		"Z":
			open_threats()



## v0.37: покроковий бій армій — твоя дружина, герой і загони поблизу проти ворожої армії.
func open_tactics(a: Dictionary) -> void:
	close_overlay()
	var hc := Vector2(world.hero_cell())
	var near: Array = Domain.st().bands.filter(func(b): return Vector2(float(b.x), float(b.y)).distance_to(hc) < 10.0)
	var t := Tactics.new()
	t.setup(self, a, near)
	t.finished.connect(func(res):
		var p := Player.ensure(Game.state)
		var r := Army.resolve_tactical(p, world.pol, a, res)
		close_overlay()
		Audio.sfx("cannon" if r.win else "hurt")
		if r.win:
			banner("Перемога!", "Полягло %s ворогів%s · +%d 💰 · +%d ⭐ · твої втрати: %d" % [Politics.fmt(r.killed), " — армію розбито вщент!" if r.destroyed else "", r.gold, r.fame, r.lost])
		elif res.fled:
			banner("Відступ", "Ти вивів(ла) людей з поля бою. Втрати: %d. Наступного разу — інша тактика!" % r.lost)
		else:
			banner("Поразка…", "Ворогів полягло %s, твоїх — %d. Люмі мовчки подає хустинку." % [Politics.fmt(r.killed), r.lost])
		world._update_near()
		world.armies_layer.queue_redraw())
	_show_overlay(t, 0.0, false)



# ---------------------------------------------------------------- v0.38: герої світу й загрози Темряви

const HEROES_TABS := [["all", "⭐ Усі"], ["party", "🤝 Загони"], ["top", "🏆 Слава"], ["gone", "🕯️ Полеглі й на спокої"]]


func _pill_tabs(v: VBoxContainer, tabs: Array, cur: String, cb: Callable) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	v.add_child(row)
	for t in tabs:
		var b := Button.new()
		b.text = t[1]
		b.toggle_mode = true
		b.button_pressed = t[0] == cur
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 16)
		var id: String = t[0]
		b.pressed.connect(func(): cb.call(id))
		row.add_child(b)


func _card(parent: Control, accent: Color) -> VBoxContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#2a2148", 0.92)
	sb.border_color = Color(accent, 0.75)
	sb.border_width_left = 5
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 14
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	pc.add_theme_stylebox_override("panel", sb)
	parent.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	pc.add_child(v)
	return v


func _follow_btn(row: HBoxContainer, kind: String, id: int) -> void:
	var b := Button.new()
	b.text = "🎯 Стежити"
	b.tooltip_text = "Ціль з'явиться в трекері (N — прокласти шлях)"
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(func():
		Nav.follow(kind, id)
		toast("🎯 Стежимо! Ціль — у трекері, N — прокласти шлях.", Game.C_ACCENT2))
	row.add_child(b)


## Енциклопедія героїв (як у Bannerlord): хто де, у якій гільдії й загоні, що зараз робить.
func open_heroes(tab: String = "all") -> void:
	var pol: Politics = world.pol
	var pv := _vbox_panel("🌟 Герої Дивосвіту", 1060)
	var v: VBoxContainer = pv[1]
	pv[0].theme = ThroneUI.theme()
	var alive: Array = pol.P.heroes.filter(func(h): return h.alive)
	var parties := alive.filter(func(h): return int(h.get("lead", -1)) < 0 and not Heroes.members(pol, h).is_empty())
	var guilded := alive.filter(func(h): return int(h.get("guild", -1)) >= 0).size()
	v.add_child(Game.make_label("Живих героїв: %d · у гільдіях: %d · загонів: %d · S/A-ранг: %d" % [alive.size(), guilded, parties.size(),
		alive.filter(func(h): return int(h.get("rank", 0)) >= 5).size()], 17, Color("#ffd6ec"), 3))
	_pill_tabs(v, HEROES_TABS, tab, open_heroes)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1020, 540)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var lst := VBoxContainer.new()
	lst.add_theme_constant_override("separation", 6)
	lst.custom_minimum_size.x = 990
	sc.add_child(lst)
	var arr: Array
	match tab:
		"party":
			arr = parties
		"top":
			arr = alive.duplicate()
			arr.sort_custom(func(a, b): return int(a.fame) > int(b.fame))
			arr = arr.slice(0, 25)
		"gone":
			arr = pol.P.heroes.filter(func(h): return not h.alive)
		_:
			arr = alive.duplicate()
			arr.sort_custom(func(a, b): return int(a.lvl) > int(b.lvl))
	if arr.is_empty():
		lst.add_child(Game.make_label("Тут поки порожньо. Таверни чекають на нові легенди.", 18, Color(1, 1, 1, 0.6)))
	for h in arr:
		var col := Color("#ff8fd0") if h.rival else (Color("#ffd36e") if int(h.get("rank", 0)) >= 5 else Color("#9fd8ff"))
		var cv := _card(lst, col)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 10)
		cv.add_child(top)
		var nm := Game.make_label("%s%s — %s %s, рів. %d · ранг %s" % ["⚔️ " if h.rival else "", h.name, Defs.HERO_CLASSES.get(h.cls, "герой"),
			"♀" if h.female else "♂", int(h.lvl), Heroes.rank_name(h)], 18, col, 3)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(nm)
		if h.alive:
			_follow_btn(top, "hero", int(h.id))
		var lines: Array = []
		if h.alive:
			lines.append("📍 %s" % h.get("doing", "мандрує"))
		elif h.get("retired", false):
			lines.append("🌅 На заслуженому відпочинку")
		else:
			lines.append("🕯️ Загинув(ла) на %d-й день" % (int(h.died_day) + 1))
		var team: Array = Heroes.members(pol, h)
		var party_s := ""
		if not team.is_empty():
			party_s = " · 🤝 загін «%s»: %s" % [h.pname, ", ".join(team.map(func(x): return str(x.name)))]
		elif int(h.get("lead", -1)) >= 0:
			party_s = " · 🤝 у загоні"
		lines.append("📋 %s · 🎂 %d р. · 💰 %d · 🛡️ спорядження +%d%s" % [Heroes.guild_name(pol, h), int(h.get("age", 20)), int(h.get("gold", 0)), int(h.get("gear", 0)), party_s])
		var spouse_s := ""
		if int(h.get("spouse", -1)) >= 0:
			for x in pol.P.heroes:
				if int(x.id) == int(h.spouse):
					spouse_s = " · 💍 %s" % x.name
		lines.append("🌟 слава %d · 🗡️ підземель %d · 📜 квестів %d · ⚔️ ворогів %d%s" % [int(h.fame), int(h.cleared), int(h.get("quests", 0)), int(h.kills), spouse_s])
		for ln in lines:
			var l := Game.make_label(ln, 15, Color(1, 1, 1, 0.85), 2)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cv.add_child(l)
	var close := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0])
	close.grab_focus.call_deferred()


## Загрози Темряви (як «Загроза Хаосу» в Total War): генерали, дракони, розломи, орди, Кривавий місяць.
func open_threats() -> void:
	var pol: Politics = world.pol
	pol._dk_init()
	var wd: WorldData = world.wd
	var day := int(pol.P.day)
	var pv := _vbox_panel("☠️ Загрози Темряви", 1000)
	var v: VBoxContainer = pv[1]
	pv[0].theme = ThroneUI.theme()
	var dark: Array = pol.P.armies.filter(func(a): return pol.is_demon(int(a.realm)))
	var total := 0.0
	for a in dark:
		total += float(a.size)
	var lvl := clampi(int(total / 6000.0) + pol.P.rifts.size(), 0, 10)
	var bar := ProgressBar.new()
	bar.max_value = 10
	bar.value = lvl
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(900, 18)
	v.add_child(Game.make_label("Рівень загрози: %d/10 — %s · військ Темряви: %s%s" % [lvl, ["спокій", "тихо", "тривожно", "тривожно", "небезпечно", "небезпечно", "дуже небезпечно", "жах", "жах", "апокаліпсис", "Люмі ховається під стіл"][lvl],
		Politics.fmt(total), " · 🌕🩸 КРИВАВИЙ МІСЯЦЬ (ще %d дн.)" % (int(pol.P.moon_until) - day + 1) if pol.blood_moon() else ""], 18, Color("#ffb3c8"), 3))
	v.add_child(bar)
	if int(pol.P.next_offensive) - day <= 30:
		v.add_child(Game.make_label("🕵️ Шпигуни шепочуть: Малдраґор готує Великий наступ — десь за %d днів!" % maxi(1, int(pol.P.next_offensive) - day), 16, Color("#ffd36e"), 2))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(960, 520)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var lst := VBoxContainer.new()
	lst.add_theme_constant_override("separation", 6)
	lst.custom_minimum_size.x = 930
	sc.add_child(lst)
	lst.add_child(Game.make_label("👑 Четверо Небесних Королів", 20, Game.C_GOLD, 3))
	for k in pol.P.kings:
		var K: Array = Politics.HEAVENLY_KINGS[int(k.i)]
		var cv := _card(lst, Color("#ffd36e") if k.alive else Color(0.6, 0.6, 0.6))
		var row := HBoxContainer.new()
		cv.add_child(row)
		var st := "у поході!" if int(k.army) >= 0 else ("чекає наказу в Цитаделі" if k.alive else "повалений (воскресне на %d-й день)" % (int(k.back) + 1))
		var l := Game.make_label("%s %s — %s · %s" % [K[3], K[0], K[2], st], 17, Color.WHITE if k.alive else Color(1, 1, 1, 0.5), 2)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		if int(k.army) >= 0:
			_follow_btn(row, "army", int(k.army))
	lst.add_child(Game.make_label("🌀 Розломи Темряви", 20, Color("#d8a8ff"), 3))
	if pol.P.rifts.is_empty():
		lst.add_child(Game.make_label("Розломів немає. Небо чисте, птахи співають.", 16, Color(1, 1, 1, 0.6)))
	for rf in pol.P.rifts:
		var B: Dictionary = wd.baronies[int(rf.node)]
		var cv2 := _card(lst, Color("#b070ff"))
		var row2 := HBoxContainer.new()
		cv2.add_child(row2)
		var l2 := Game.make_label("Розлом біля %s (%s) · рів. %d · міцність %d · відкритий %d дн. — біси лізуть щодесять днів" % [B.name, pol.rname(int(B.owner)), int(rf.lvl), int(rf.hp), day - int(rf.born)], 16, Color.WHITE, 2)
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row2.add_child(l2)
		_follow_btn(row2, "rift", int(rf.id))
	lst.add_child(Game.make_label("🐉 Дракони, орди й легіони", 20, Color("#ffb37a"), 3))
	dark.sort_custom(func(a, b): return float(a.size) > float(b.size))
	if dark.is_empty():
		lst.add_child(Game.make_label("Жодного війська Темряви на мапі. Підозріло…", 16, Color(1, 1, 1, 0.6)))
	for a in dark.slice(0, 30):
		var B2: Dictionary = wd.baronies[int(a.node)]
		var acc := Color("#ff5a2a") if a.get("dragon", false) else (Color("#ffd36e") if a.get("elite", false) else (Color("#9a70d0") if a.horde else Color("#ff6a6a")))
		var cv3 := _card(lst, acc)
		var row3 := HBoxContainer.new()
		cv3.add_child(row3)
		var l3 := Game.make_label("%s · %s бійців · біля %s (%s)" % [a.name, Politics.fmt(float(a.size)), B2.name, pol.rname(int(B2.owner))], 16, Color.WHITE, 2)
		l3.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row3.add_child(l3)
		_follow_btn(row3, "army", int(a.id))
	var close := _button(v, "Закрити", close_overlay)
	_show_overlay(pv[0])
	close.grab_focus.call_deferred()


## v0.39: викуп острова в гавані (квест після події «Острів у тумані»).
func _island_offer_row(v: VBoxContainer, b: Dictionary) -> void:
	if not Island.offered():
		return
	var p := Player.ensure(Game.state)
	_small_btn(_row(v), "🏝️ Викупити острів «%s» у капітана Борща — %s 💰" % [Island.name_of(), Politics.fmt(Island.PRICE)], func():
		if not _err(Island.buy(world.wd)):
			Audio.sfx("horn")
			banner("🏝️ Острів твій!", "«%s» — велика суша з підземеллям і кришталевою шахтою. Пливи туди на своєму кораблі!" % Island.name_of())
			open_harbor(b), int(p.gold) < Island.PRICE)
