extends Control
## 知识地图：与「游戏路线」共用同一套世界地图（5 区域 → 13 章节 → 48 个知识点关卡）。

const UIStyle := preload("res://scripts/ui_style.gd")
const SfxScript := preload("res://scripts/sfx.gd")
const RouteData := preload("res://scripts/route_data.gd")
const LearnData := preload("res://scripts/learn_data.gd")
const RouteWorldMapScript := preload("res://scripts/route_world_map.gd")
const Selection := preload("res://scripts/selection.gd")
const MENU_BG := preload("res://data/sprites/background_menu.svg")

var sfx

func _ready() -> void:
	theme = UIStyle.make_theme()
	sfx = SfxScript.new()
	add_child(sfx)
	Selection.grammar_route_origin = "learn"
	Selection.grammar_route_level = ""
	_build_ui()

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

	var title := Label.new()
	title.text = "知识地图"
	title.position = Vector2(60, 18)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	add_child(title)
	var subtitle := Label.new()
	subtitle.text = "总地图（区域）→ 区域页（章节）→ 章节页（知识点链路）｜颜色 = 掌握水平：未接触 → 初步了解 → 熟悉 → 精通"
	subtitle.position = Vector2(62, 60)
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	add_child(subtitle)

	var back := Button.new()
	back.text = "返回学习中心"
	back.position = Vector2(40, 712)
	back.size = Vector2(150, 38)
	back.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(back, UIStyle.COL_PANEL_LIGHT, Color("#2c4a3a"), Color("#132019"), UIStyle.COL_TEXT, 15, 9)
	UIStyle.add_button_sfx(back, sfx)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/learn_center.tscn"))
	add_child(back)

	# 统计：按路线知识点（48 个节点）聚合掌握度
	var totals := {"new": 0, "intro": 0, "familiar": 0, "mastered": 0}
	var total_nodes := 0
	var cleared_nodes := 0
	for r in RouteData.regions():
		var rid := String(r["id"])
		for sid in RouteData.scopes_in_region(rid):
			for n in RouteData.nodes_for_scope(String(sid)):
				total_nodes += 1
				var m := RouteData.node_mastery(String(sid), String(n["id"]))
				totals[String(m["level"])] = int(totals.get(String(m["level"]), 0)) + 1
				if LearnData.level_cleared(RouteData.node_key(String(sid), String(n["id"]))):
					cleared_nodes += 1

	var summary := Label.new()
	summary.position = Vector2(62, 86)
	summary.add_theme_font_size_override("font_size", 15)
	summary.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	summary.text = "5 大区域 · 13 章节 · %d 个知识点：精通 %d · 熟悉 %d · 初步了解 %d · 未接触 %d ｜ 已通关 %d / %d ｜ 错题 %d 条" % [
		total_nodes, totals["mastered"], totals["familiar"], totals["intro"], totals["new"],
		cleared_nodes, total_nodes, LearnData.wrong_count("grammar")]
	add_child(summary)

	var map_view = RouteWorldMapScript.new()
	map_view.position = Vector2(20, 104)
	add_child(map_view)
	map_view.setup(_on_region_selected)

	var legend := Panel.new()
	legend.position = Vector2(20, 666)
	legend.size = Vector2(1160, 44)
	legend.add_theme_stylebox_override("panel", UIStyle.flat(Color("#101d17"), 12, UIStyle.COL_BORDER, 1))
	legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(legend)

	var legend_items := [
		["new", "未接触"],
		["intro", "初步了解"],
		["familiar", "熟悉"],
		["mastered", "精通"],
	]
	var lx := 24.0
	for item in legend_items:
		var sw := Panel.new()
		sw.position = Vector2(lx, 14)
		sw.size = Vector2(16, 16)
		sw.add_theme_stylebox_override("panel", UIStyle.flat(LearnData.level_color(String(item[0])), 4))
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		legend.add_child(sw)
		var ll := Label.new()
		ll.text = String(item[1])
		ll.position = Vector2(lx + 24, 10)
		ll.add_theme_font_size_override("font_size", 14)
		ll.add_theme_color_override("font_color", UIStyle.COL_TEXT)
		legend.add_child(ll)
		lx += 130.0
	var legend_tip := Label.new()
	legend_tip.text = "点击主地图上的区域 → 区域章节地图 → 选择章节查看知识点关卡"
	legend_tip.position = Vector2(600, 12)
	legend_tip.add_theme_font_size_override("font_size", 12)
	legend_tip.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	legend.add_child(legend_tip)



func _on_region_selected(rid: String) -> void:
	Selection.grammar_route_origin = "learn"
	Selection.grammar_route_region = rid
	Selection.grammar_route_scope = ""
	Selection.grammar_route_level = ""
	get_tree().change_scene_to_file("res://scenes/route_region.tscn")
