extends Control
## 语法保卫入口（两页）：第 1 页游戏设置（种族/难度），第 2 页游戏路线（世界地图）。

const UIStyle := preload("res://scripts/ui_style.gd")
const SfxScript := preload("res://scripts/sfx.gd")
const GrammarData := preload("res://scripts/grammar_data.gd")
const Selection := preload("res://scripts/selection.gd")
const RouteData := preload("res://scripts/route_data.gd")
const RouteWorldMap := preload("res://scripts/route_world_map.gd")
const LearnData := preload("res://scripts/learn_data.gd")
const MENU_BG := preload("res://data/sprites/background_menu.svg")

const DIFFS := [
	{"id": "easy", "label": "简单", "desc": "题目较易 · 怪物较弱"},
	{"id": "normal", "label": "普通", "desc": "标准题目 · 标准怪物"},
	{"id": "hard", "label": "困难", "desc": "题目较难 · 怪物更强"},
]

var sfx
var page := 0
var page_game: Control
var page_route: Control
var title_label: Label
var subtitle_label: Label
var difficulty := "normal"
var difficulty_buttons: Dictionary = {}
var diff_desc_label: Label
var summary_game: Label
var map_view: Control
var route_hint_label: Label
var prev_btn: Button
var next_btn: Button

func _ready() -> void:
	theme = UIStyle.make_theme()
	sfx = SfxScript.new()
	add_child(sfx)
	difficulty = String(Selection.grammar_difficulty)
	if not difficulty in ["easy", "normal", "hard"]:
		difficulty = "normal"
	_build_ui()
	var start_page := 1 if int(Selection.grammar_select_page) == 1 else 0
	_set_page(start_page, false)

func _build_ui() -> void:
	var bg := TextureRect.new()
	bg.texture = MENU_BG
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = Vector2(1200, 760)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.07, 0.42)
	dim.size = Vector2(1200, 760)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	title_label = Label.new()
	title_label.position = Vector2(60, 16)
	title_label.add_theme_font_size_override("font_size", 30)
	title_label.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	add_child(title_label)

	subtitle_label = Label.new()
	subtitle_label.position = Vector2(60, 56)
	subtitle_label.add_theme_font_size_override("font_size", 15)
	subtitle_label.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	add_child(subtitle_label)

	page_game = Control.new()
	page_game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page_game.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page_game)

	page_route = Control.new()
	page_route.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page_route.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page_route)

	_build_game_page()
	_build_route_page()

func _add_section_label(parent: Control, text: String, y: float) -> Label:
	var l := Label.new()
	l.text = text
	l.position = Vector2(60, y)
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	parent.add_child(l)
	return l

func _build_game_page() -> void:
	_add_section_label(page_game, "种族", 96)
	for i in GrammarData.RACES.size():
		var race: Dictionary = GrammarData.RACES[i]
		var card := Panel.new()
		card.position = Vector2(60 + i * 282, 124)
		card.size = Vector2(270, 136)
		var available := bool(race.get("available", false))
		card.add_theme_stylebox_override("panel", UIStyle.flat(
			UIStyle.COL_PANEL_LIGHT if available else Color("#142019"),
			14,
			UIStyle.COL_ACCENT if available else UIStyle.COL_BORDER,
			2 if available else 1
		))
		card.modulate = Color(1, 1, 1, 1.0 if available else 0.48)
		page_game.add_child(card)
		var emblem := TextureRect.new()
		emblem.texture = load(String(race["emblem"]))
		emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		emblem.position = Vector2(16, 28)
		emblem.size = Vector2(74, 78)
		emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(emblem)
		var nm := Label.new()
		nm.text = String(race["name"])
		nm.position = Vector2(104, 20)
		nm.add_theme_font_size_override("font_size", 24)
		nm.add_theme_color_override("font_color", UIStyle.COL_TEXT if available else UIStyle.COL_MUTED)
		card.add_child(nm)
		var sub := Label.new()
		sub.text = ("已开放" if available else "敬请期待")
		sub.position = Vector2(104, 58)
		sub.add_theme_font_size_override("font_size", 13)
		sub.add_theme_color_override("font_color", UIStyle.COL_ACCENT if available else UIStyle.COL_MUTED)
		card.add_child(sub)
		var desc := Label.new()
		desc.text = String(race["desc"])
		if String(race.get("id", "")) == "human":
			desc.text = "步兵 · 弓手 · 牧师\n术士 · 咒术师"
		desc.position = Vector2(104, 84)
		desc.size = Vector2(160, 44)
		desc.add_theme_font_size_override("font_size", 12)
		desc.add_theme_color_override("font_color", UIStyle.COL_MUTED)
		card.add_child(desc)

	_add_section_label(page_game, "难度", 296)
	for i in DIFFS.size():
		var d: Dictionary = DIFFS[i]
		var btn := Button.new()
		btn.position = Vector2(140 + i * 120, 288)
		btn.size = Vector2(110, 48)
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = String(d["label"])
		btn.pressed.connect(_on_diff_pressed.bind(String(d["id"])))
		UIStyle.add_button_sfx(btn, sfx)
		page_game.add_child(btn)
		difficulty_buttons[String(d["id"])] = btn
	diff_desc_label = Label.new()
	diff_desc_label.position = Vector2(540, 300)
	diff_desc_label.add_theme_font_size_override("font_size", 15)
	diff_desc_label.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	page_game.add_child(diff_desc_label)

	var info := Panel.new()
	info.position = Vector2(60, 376)
	info.size = Vector2(1080, 180)
	info.add_theme_stylebox_override("panel", UIStyle.flat(UIStyle.COL_PANEL, 14, UIStyle.COL_BORDER, 1))
	page_game.add_child(info)

	var info_title := Label.new()
	info_title.text = "游戏设置"
	info_title.position = Vector2(30, 22)
	info_title.add_theme_font_size_override("font_size", 20)
	info_title.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
	info.add_child(info_title)
	var info_text := Label.new()
	info_text.text = "· 种族：目前开放人族，兽族 / 亡灵 / 暗夜精灵后续开放\n· 难度：简单 / 普通 / 困难，决定题目难度与怪物强度\n· 选好后点「下一步：游戏路线」，在总地图上选择区域，沿章节和知识点关卡一级级闯关"
	info_text.position = Vector2(30, 62)
	info_text.size = Vector2(1020, 100)
	info_text.add_theme_font_size_override("font_size", 16)
	info_text.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	info.add_child(info_text)

	summary_game = Label.new()
	summary_game.position = Vector2(60, 580)
	summary_game.size = Vector2(1080, 30)
	summary_game.add_theme_font_size_override("font_size", 15)
	summary_game.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	page_game.add_child(summary_game)

	var back := Button.new()
	back.text = "返回游戏选择"
	back.position = Vector2(60, 672)
	back.size = Vector2(190, 52)
	back.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(back, Color("#1f3a2d"), Color("#2c5541"), Color("#152820"), UIStyle.COL_TEXT, 19, 10)
	back.pressed.connect(_on_back_pressed)
	UIStyle.add_button_sfx(back, sfx)
	page_game.add_child(back)

	next_btn = Button.new()
	next_btn.text = "下一步：游戏路线"
	next_btn.position = Vector2(900, 672)
	next_btn.size = Vector2(240, 52)
	next_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(next_btn, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 21, 10)
	next_btn.pressed.connect(_on_next_pressed)
	UIStyle.add_button_sfx(next_btn, sfx)
	page_game.add_child(next_btn)

func _build_route_page() -> void:
	map_view = RouteWorldMap.new()
	page_route.add_child(map_view)
	map_view.position = Vector2(20, 82)
	map_view.setup(_on_region_chosen)

	route_hint_label = Label.new()
	route_hint_label.text = "点击主地图上的区域，进入该区域的章节地图"
	route_hint_label.position = Vector2(740, 62)
	route_hint_label.add_theme_font_size_override("font_size", 13)
	route_hint_label.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
	page_route.add_child(route_hint_label)

	# 掌握等级图例
	var legend := HBoxContainer.new()
	legend.position = Vector2(60, 648)
	legend.add_theme_constant_override("separation", 18)
	page_route.add_child(legend)
	var lg_title := Label.new()
	lg_title.text = "掌握等级："
	lg_title.add_theme_font_size_override("font_size", 13)
	lg_title.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	legend.add_child(lg_title)
	for item in [["未接触", "new"], ["初步了解", "intro"], ["熟悉", "familiar"], ["精通", "mastered"]]:
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(12, 12)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.add_theme_stylebox_override("panel", UIStyle.flat(LearnData.level_color(String(item[1])), 6))
		legend.add_child(dot)
		var lb := Label.new()
		lb.text = String(item[0])
		lb.add_theme_font_size_override("font_size", 13)
		lb.add_theme_color_override("font_color", UIStyle.COL_TEXT)
		legend.add_child(lb)

	var desc := Label.new()
	desc.position = Vector2(60, 674)
	desc.size = Vector2(1080, 24)
	desc.add_theme_font_size_override("font_size", 13)
	desc.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	desc.text = "总地图 → 区域（兵种领域）→ 章节（语法板块）→ 知识点关卡。点击主地图中的区域进入对应区域的学习内容，再选章节查看关卡链路。"
	page_route.add_child(desc)


	prev_btn = Button.new()
	prev_btn.text = "上一步：游戏设置"
	prev_btn.position = Vector2(60, 706)
	prev_btn.size = Vector2(200, 44)
	prev_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(prev_btn, Color("#1f3a2d"), Color("#2c5541"), Color("#152820"), UIStyle.COL_TEXT, 19, 10)
	prev_btn.pressed.connect(_on_prev_pressed)
	UIStyle.add_button_sfx(prev_btn, sfx)
	page_route.add_child(prev_btn)

	var free_btn := Button.new()
	free_btn.text = "自由守卫（全部范围）"
	free_btn.position = Vector2(940, 706)
	free_btn.size = Vector2(200, 44)
	free_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(free_btn, Color("#1f3a2d"), Color("#2c5541"), Color("#152820"), UIStyle.COL_TEXT, 18, 10)
	free_btn.pressed.connect(_on_free_guard_pressed)
	UIStyle.add_button_sfx(free_btn, sfx)
	page_route.add_child(free_btn)

func _set_page(p: int, animate: bool = true) -> void:
	page = 0 if p == 0 else 1
	Selection.grammar_select_page = page
	page_game.visible = page == 0
	page_route.visible = page == 1
	if page == 0:
		title_label.text = "语法保卫 · 游戏设置"
		subtitle_label.text = "第 1 / 2 步：选择种族与难度 · 种族目前开放人族，其他 3 个敬请期待"
		next_btn.text = "下一步：游戏路线"
	else:
		title_label.text = "语法保卫 · 游戏路线"
		var total_areas := 0
		for r in RouteData.regions():
			total_areas += RouteData.region_node_count(String(r["id"]))
		subtitle_label.text = "第 2 / 2 步：游戏路线 · 总地图（%d 大区域 · %d 章节 · %d 个知识点关卡 · 每关答对 20 题通关）" % [RouteData.regions().size(), GrammarData.scopes().size(), total_areas]
	_refresh()

func _save_selection() -> void:
	Selection.grammar_race = "human"
	Selection.grammar_difficulty = difficulty

func _refresh() -> void:
	for id in difficulty_buttons:
		var btn: Button = difficulty_buttons[id]
		var on: bool = String(id) == difficulty
		UIStyle.style_button(btn, UIStyle.COL_ACCENT if on else Color("#1a2a22"), Color("#b4f27d") if on else Color("#2c4a3a"), Color("#7cc24c") if on else Color("#122018"), Color("#10231b") if on else UIStyle.COL_TEXT, 17, 9)
		btn.disabled = false
	for d in DIFFS:
		if String(d["id"]) == difficulty:
			diff_desc_label.text = String(d["desc"])
	var diff_label := String(GrammarData.DIFFICULTY_LABELS.get(difficulty, difficulty))
	var diff_desc := ""
	for d in DIFFS:
		if String(d["id"]) == difficulty:
			diff_desc = String(d["desc"])
	if summary_game != null:
		summary_game.text = "当前游戏设置：种族 人族 · 难度 %s（%s）" % [diff_label, diff_desc]
	if map_view != null and map_view.has_method("refresh"):
		map_view.refresh()

func _on_diff_pressed(id: String) -> void:
	difficulty = id
	_save_selection()
	_refresh()

func _on_region_chosen(rid: String) -> void:
	_save_selection()
	Selection.grammar_route_origin = "game"
	Selection.grammar_route_region = rid
	Selection.grammar_route_scope = ""
	Selection.grammar_route_level = ""
	Selection.grammar_select_page = 1
	get_tree().change_scene_to_file("res://scenes/route_region.tscn")

func _on_chapter_chosen(sid: String) -> void:
	_save_selection()
	Selection.grammar_route_origin = "game"
	Selection.grammar_route_region = RouteData.region_id_for_scope(sid)
	Selection.grammar_route_scope = sid
	Selection.grammar_route_level = ""
	Selection.grammar_select_page = 1
	get_tree().change_scene_to_file("res://scenes/route_scope.tscn")

func _on_free_guard_pressed() -> void:
	_save_selection()
	Selection.grammar_route_origin = "game"
	Selection.grammar_route_region = ""
	Selection.grammar_route_scope = ""
	Selection.grammar_route_level = ""
	Selection.grammar_scopes = []
	Selection.grammar_select_page = 1
	get_tree().change_scene_to_file("res://scenes/grammar_battle.tscn")

func _on_next_pressed() -> void:
	_save_selection()
	_set_page(1)

func _on_prev_pressed() -> void:
	_save_selection()
	_set_page(0)

func _on_back_pressed() -> void:
	Selection.grammar_select_page = 0
	get_tree().change_scene_to_file("res://scenes/game_select.tscn")
