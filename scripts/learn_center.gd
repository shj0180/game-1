extends Control
## 学习中心：知识地图与错题库入口。

const UIStyle := preload("res://scripts/ui_style.gd")
const SfxScript := preload("res://scripts/sfx.gd")
const LearnData := preload("res://scripts/learn_data.gd")
const MENU_BG := preload("res://data/sprites/background_menu.svg")

var sfx

func _ready() -> void:
	theme = UIStyle.make_theme()
	sfx = SfxScript.new()
	add_child(sfx)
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
	dim.color = Color(0.02, 0.04, 0.07, 0.36)
	dim.size = Vector2(1200, 760)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var title := Label.new()
	title.text = "学习中心"
	title.position = Vector2(60, 24)
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	add_child(title)
	var subtitle := Label.new()
	subtitle.text = "学习数据自动记录：答过什么、错在哪里、掌握到什么程度"
	subtitle.position = Vector2(62, 70)
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	add_child(subtitle)

	var wrong_n := LearnData.wrong_count("all")
	var due_n := 0
	for rec in LearnData.wrong_records("all"):
		if int(rec.get("due_in", 0)) <= 0:
			due_n += 1
	var stat := Label.new()
	stat.text = "当前错题库 %d 条 · 到期可复习 %d 条" % [wrong_n, due_n]
	stat.position = Vector2(62, 100)
	stat.add_theme_font_size_override("font_size", 15)
	stat.add_theme_color_override("font_color", UIStyle.COL_ACCENT_DARK)
	add_child(stat)

	_make_entry(Rect2(70, 160, 500, 360), "KNOWLEDGE MAP", "知识地图",
		"按语法范围查看知识点掌握等级：\n未接触 → 初步了解 → 熟悉 → 精通\n\n掌握度由题目难度、答对/答错情况综合计算。",
		"查看知识地图", func(): _goto("res://scenes/learn_map.tscn"))
	_make_entry(Rect2(630, 160, 500, 360), "WRONG BOOK", "错题库",
		"自动收集做错的语法题和单词，记录知识点。\n按错误次数与时间安排下次复习：错得越多间隔越长，\n连续答对 3 次后移出错题库。",
		"打开错题库", func(): _goto("res://scenes/wrong_book.tscn"))

	var back := Button.new()
	back.text = "返回首页"
	back.position = Vector2(40, 700)
	back.size = Vector2(160, 44)
	back.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(back, UIStyle.COL_PANEL_LIGHT, Color("#2c4a3a"), Color("#132019"), UIStyle.COL_TEXT, 15, 9)
	UIStyle.add_button_sfx(back, sfx)
	back.pressed.connect(func(): _goto("res://scenes/main.tscn"))
	add_child(back)

func _make_entry(rect: Rect2, tag: String, title_text: String, desc: String, btn_text: String, cb: Callable) -> void:
	var card := PanelContainer.new()
	card.position = rect.position
	card.size = rect.size
	card.add_theme_stylebox_override("panel", UIStyle.flat(UIStyle.COL_PANEL, 18, UIStyle.COL_BORDER, 1))
	add_child(card)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 26)
	card.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	margin.add_child(vb)
	var tag_lbl := Label.new()
	tag_lbl.text = tag
	tag_lbl.add_theme_font_size_override("font_size", 14)
	tag_lbl.add_theme_color_override("font_color", UIStyle.COL_ACCENT_DARK)
	vb.add_child(tag_lbl)
	var title_lbl := Label.new()
	title_lbl.text = title_text
	title_lbl.add_theme_font_size_override("font_size", 32)
	title_lbl.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	vb.add_child(title_lbl)
	var desc_lbl := Label.new()
	desc_lbl.text = desc
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_lbl.add_theme_font_size_override("font_size", 17)
	desc_lbl.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	vb.add_child(desc_lbl)
	var btn := Button.new()
	btn.text = btn_text
	btn.custom_minimum_size = Vector2(0, 52)
	btn.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(btn, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 20, 11)
	UIStyle.add_button_sfx(btn, sfx)
	btn.pressed.connect(cb)
	vb.add_child(btn)

func _goto(path: String) -> void:
	get_tree().change_scene_to_file(path)
