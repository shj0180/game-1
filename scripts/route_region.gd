extends Control
## 游戏路线 · 区域地图：区域地形图上用关卡节点串联本章节（scope），点击进入章节知识点地图。

const UIStyle := preload("res://scripts/ui_style.gd")
const SfxScript := preload("res://scripts/sfx.gd")
const GrammarData := preload("res://scripts/grammar_data.gd")
const RouteData := preload("res://scripts/route_data.gd")
const LearnData := preload("res://scripts/learn_data.gd")
const Selection := preload("res://scripts/selection.gd")
const RoutePin := preload("res://scripts/route_pin.gd")

const POS_2 := [Vector2(400, 392), Vector2(800, 332)]
const POS_3 := [Vector2(270, 410), Vector2(600, 320), Vector2(930, 410)]
const POS_5 := [Vector2(210, 468), Vector2(410, 340), Vector2(615, 456), Vector2(825, 340), Vector2(1010, 462)]

var sfx
var region_id := "infantry"
var region: Dictionary = {}
var origin := "game"
var _path_points: PackedVector2Array = PackedVector2Array()
var _pins: Array = []
var _scope_ids: Array = []

func _ready() -> void:
	theme = UIStyle.make_theme()
	sfx = SfxScript.new()
	add_child(sfx)
	origin = String(Selection.grammar_route_origin)
	region_id = String(Selection.grammar_route_region)
	region = RouteData.region_by_id(region_id)
	if region.is_empty():
		region_id = String(RouteData.regions()[0]["id"])
		region = RouteData.region_by_id(region_id)
		Selection.grammar_route_region = region_id
	_build_ui()

func _build_ui() -> void:
	var accent := Color(String(region.get("accent", "#c9b36a")))
	var scope_ids: Array = region.get("scopes", [])
	var n := scope_ids.size()
	var positions: Array = POS_2
	if n >= 5:
		positions = POS_5
	elif n == 3:
		positions = POS_3
	_path_points.clear()
	for i in n:
		_path_points.append(positions[i])
	var bg := TextureRect.new()
	bg.texture = load(String(region.get("bg", "res://data/sprites/route/region_infantry.jpg")))
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.size = Vector2(1200, 760)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	# 顶部/底部半透明压暗，保证文字可读且地图露出
	_add_scrim(Rect2(0, 0, 1200, 176), Color(0.015, 0.035, 0.03, 0.72), true)
	_add_scrim(Rect2(0, 620, 1200, 140), Color(0.015, 0.035, 0.03, 0.66), false)

	var crumb := Label.new()
	crumb.text = "%s / %s" % ["知识地图" if origin == "learn" else "游戏路线", RouteData.region_title(region)]
	crumb.position = Vector2(60, 14)
	crumb.add_theme_font_size_override("font_size", 13)
	crumb.add_theme_color_override("font_color", Color("#cfe0d0"))
	crumb.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	crumb.add_theme_constant_override("outline_size", 4)
	add_child(crumb)

	var title := Label.new()
	title.text = "%s · 章节地图" % RouteData.region_title(region)
	title.position = Vector2(60, 34)
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color("#f6f4e8"))
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	title.add_theme_constant_override("outline_size", 7)
	add_child(title)

	var sub := Label.new()
	sub.text = String(region.get("desc", ""))
	sub.position = Vector2(60, 80)
	sub.size = Vector2(880, 44)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color("#dfe8da"))
	sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	sub.add_theme_constant_override("outline_size", 4)
	add_child(sub)

	var back := Button.new()
	back.text = "返回知识地图" if origin == "learn" else "返回游戏路线"
	back.position = Vector2(40, 702)
	back.size = Vector2(150, 42)
	back.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(back, UIStyle.COL_PANEL_LIGHT, Color("#2c4a3a"), Color("#132019"), UIStyle.COL_TEXT, 15, 9)
	UIStyle.add_button_sfx(back, sfx)
	back.pressed.connect(_on_back_pressed)
	add_child(back)

	_scope_ids = scope_ids
	# 关卡节点
	for i in n:
		var sid := String(scope_ids[i])
		var sdata := GrammarData.scope_by_id(sid)
		var m := RouteData.scope_mastery(sid)
		var level := String(m.get("level", "new"))
		var col := LearnData.level_color(level)
		var prog := RouteData.scope_progress(sid)
		var pin: Control = RoutePin.new()
		pin.configure({
			"index": i, "number": i + 1, "title": String(sdata.get("title", sid)),
			"states": prog.get("states", []), "locked": false,
			"compact": false, "level_color": col,
		})
		pin.tooltip_text = "已掌握 %d/%d 题" % [int(prog.get("green", 0)), int(prog.get("total", 0))]
		add_child(pin)
		var c: Vector2 = positions[i]
		pin.position = c - pin.center_point()
		pin.clicked.connect(_on_scope_pressed.bind(sid))
		pin.mouse_entered.connect(pin.set_hovered.bind(true))
		pin.mouse_exited.connect(pin.set_hovered.bind(false))
		_pins.append(pin)
	
	# 信息条
	var total_nodes := 0
	var total_cleared := 0
	for sid in scope_ids:
		total_nodes += RouteData.scope_node_count(String(sid))
		total_cleared += RouteData.scope_cleared_count(String(sid))
	var m2 := RouteData.region_mastery(region_id)
	var unit := GrammarData.unit_by_id(String(region.get("unit", "")))
	var info := Label.new()
	info.position = Vector2(60, 126)
	info.add_theme_font_size_override("font_size", 14)
	info.add_theme_color_override("font_color", Color("#f0eedd"))
	info.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	info.add_theme_constant_override("outline_size", 5)
	info.text = "守关兵种：%s（%s · %s） · 章节 %d 个 · 知识点 %d 个 · 已通关 %d/%d · 掌握度 %d%%" % [
		String(unit.get("name", "")), String(unit.get("role", "")),
		"选择题" if String(unit.get("qtype", "choice")) == "choice" else "填空题",
		n, total_nodes, total_cleared, total_nodes, int(m2.get("score", 0))]
	add_child(info)

	# 图例 + 提示
	var strip := Panel.new()
	strip.position = Vector2(60, 620)
	strip.size = Vector2(1080, 74)
	strip.add_theme_stylebox_override("panel", UIStyle.flat(Color(0.03, 0.06, 0.05, 0.78), 12, Color(0.75, 0.65, 0.4, 0.35), 1))
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)
	var legend := HBoxContainer.new()
	legend.position = Vector2(24, 14)
	legend.add_theme_constant_override("separation", 14)
	strip.add_child(legend)
	var lt := Label.new()
	lt.text = "掌握等级："
	lt.add_theme_font_size_override("font_size", 13)
	lt.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	legend.add_child(lt)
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
	var tip := Label.new()
	tip.text = "点击章节关卡 → 进入章节知识点地图；每关全部题目答对≥6次且正确率≥90%变绿才通关，所有关卡都可自由选择。"
	tip.position = Vector2(24, 42)
	tip.add_theme_font_size_override("font_size", 13)
	tip.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	strip.add_child(tip)

func _add_scrim(rect: Rect2, col: Color, from_top: bool) -> void:
	var p := ColorRect.new()
	p.position = rect.position
	p.size = rect.size
	p.color = col
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	# 用多段渐变感的细条柔化边缘
	for i in 6:
		var t := float(i) / 6.0
		var bar := ColorRect.new()
		bar.color = Color(col.r, col.g, col.b, 0.0)
		if from_top:
			bar.position = Vector2(rect.position.x, rect.position.y + rect.size.y + i * 6.0)
			bar.size = Vector2(rect.size.x, 6.0)
			bar.color.a = col.a * (1.0 - t) * 0.55
		else:
			bar.position = Vector2(rect.position.x, rect.position.y - (i + 1) * 6.0)
			bar.size = Vector2(rect.size.x, 6.0)
			bar.color.a = col.a * (1.0 - t) * 0.55
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)

func _smooth(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := points.size()
	if n < 2:
		return out
	for i in n - 1:
		var p0: Vector2 = points[maxi(0, i - 1)]
		var p1: Vector2 = points[i]
		var p2: Vector2 = points[i + 1]
		var p3: Vector2 = points[mini(n - 1, i + 2)]
		var steps := 16
		for k in steps:
			var t := float(k) / float(steps)
			var t2 := t * t
			var t3 := t2 * t
			var q: Vector2 = 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
			out.append(q)
	out.append(points[n - 1])
	return out


func _on_scope_pressed(_index: int, sid: String) -> void:
	Selection.grammar_route_origin = origin
	Selection.grammar_route_region = region_id
	Selection.grammar_route_scope = sid
	Selection.grammar_route_level = ""
	get_tree().change_scene_to_file("res://scenes/route_scope.tscn")

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/learn_map.tscn" if origin == "learn" else "res://scenes/grammar_select.tscn")
