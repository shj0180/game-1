extends Control
## 首页：把「游戏」和「学习」分成两个入口，避免所有选择挤在一起。

const UIStyle := preload("res://scripts/ui_style.gd")
const SfxScript := preload("res://scripts/sfx.gd")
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
	title.text = "单词防线"
	title.position = Vector2(70, 50)
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	add_child(title)

	var subtitle := Label.new()
	subtitle.text = "选择要进入的入口：游戏 / 学习"
	subtitle.position = Vector2(72, 112)
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	add_child(subtitle)

	_make_entry(Rect2(70, 190, 500, 400), "PLAY", "开始游戏",
		"异形来袭 · 语法保卫\n选择玩法、难度与内容，开始一局战斗。",
		"进入游戏选择", func(): _goto("res://scenes/game_select.tscn"))
	_make_entry(Rect2(630, 190, 500, 400), "LEARN", "学习中心",
		"知识地图 · 错题库\n查看每个知识点的掌握程度，按时间与错误次数复习巩固。",
		"进入学习中心", func(): _goto("res://scenes/learn_center.tscn"))

	var foot := Label.new()
	foot.text = "自用学习游戏 · 游戏与学习分开，进度自动保存"
	foot.position = Vector2(70, 720)
	foot.add_theme_font_size_override("font_size", 14)
	foot.add_theme_color_override("font_color", Color("#6f8a78"))
	add_child(foot)

func _make_entry(rect: Rect2, tag: String, title_text: String, desc: String, btn_text: String, cb: Callable) -> void:
	var card := PanelContainer.new()
	card.position = rect.position
	card.size = rect.size
	card.add_theme_stylebox_override("panel", UIStyle.flat(UIStyle.COL_PANEL, 20, UIStyle.COL_BORDER, 1))
	add_child(card)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	card.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	margin.add_child(vb)
	var tag_lbl := Label.new()
	tag_lbl.text = tag
	tag_lbl.add_theme_font_size_override("font_size", 16)
	tag_lbl.add_theme_color_override("font_color", UIStyle.COL_ACCENT_DARK)
	vb.add_child(tag_lbl)
	var title_lbl := Label.new()
	title_lbl.text = title_text
	title_lbl.add_theme_font_size_override("font_size", 36)
	title_lbl.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	vb.add_child(title_lbl)
	var desc_lbl := Label.new()
	desc_lbl.text = desc
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_lbl.add_theme_font_size_override("font_size", 19)
	desc_lbl.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	vb.add_child(desc_lbl)
	var btn := Button.new()
	btn.text = btn_text
	btn.custom_minimum_size = Vector2(0, 56)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(btn, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 22, 12)
	UIStyle.add_button_sfx(btn, sfx)
	btn.pressed.connect(cb)
	vb.add_child(btn)

func _goto(path: String) -> void:
	get_tree().change_scene_to_file(path)
