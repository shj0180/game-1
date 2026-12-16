extends Control
## 错题库：自动收集做错的语法题与单词，显示知识点、错误次数与下次复习时间。

const UIStyle := preload("res://scripts/ui_style.gd")
const SfxScript := preload("res://scripts/sfx.gd")
const GrammarData := preload("res://scripts/grammar_data.gd")
const LearnData := preload("res://scripts/learn_data.gd")
const MENU_BG := preload("res://data/sprites/background_menu.svg")
const DIFF_LABELS := {"easy": "简单", "normal": "普通", "hard": "困难"}

var sfx
var filter_kind := "all"
var filter_buttons: Dictionary = {}
var list_vb: VBoxContainer
var count_label: Label

func _ready() -> void:
	theme = UIStyle.make_theme()
	sfx = SfxScript.new()
	add_child(sfx)
	_build_ui()
	_refresh()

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
	title.text = "错题库"
	title.position = Vector2(60, 18)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	add_child(title)
	var subtitle := Label.new()
	subtitle.text = "做错的题自动收录，按「错误次数 + 时间」安排下次复习：错得越多间隔越长；连续答对 3 次后移出。"
	subtitle.position = Vector2(62, 60)
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	add_child(subtitle)

	var back := Button.new()
	back.text = "返回学习中心"
	back.position = Vector2(40, 700)
	back.size = Vector2(150, 42)
	back.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(back, UIStyle.COL_PANEL_LIGHT, Color("#2c4a3a"), Color("#132019"), UIStyle.COL_TEXT, 15, 9)
	UIStyle.add_button_sfx(back, sfx)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/learn_center.tscn"))
	add_child(back)

	var fbox := HBoxContainer.new()
	fbox.position = Vector2(60, 98)
	fbox.size = Vector2(1080, 40)
	fbox.add_theme_constant_override("separation", 10)
	add_child(fbox)
	for item in [["all", "全部"], ["grammar", "语法题"], ["word", "单词"]]:
		var b := Button.new()
		b.text = String(item[1])
		b.custom_minimum_size = Vector2(92, 38)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_on_filter.bind(String(item[0])))
		UIStyle.add_button_sfx(b, sfx)
		fbox.add_child(b)
		filter_buttons[String(item[0])] = b

	count_label = Label.new()
	count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count_label.add_theme_font_size_override("font_size", 14)
	count_label.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
	fbox.add_child(count_label)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(60, 148)
	scroll.size = Vector2(1080, 534)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	list_vb = VBoxContainer.new()
	list_vb.custom_minimum_size = Vector2(1050, 0)
	list_vb.add_theme_constant_override("separation", 10)
	scroll.add_child(list_vb)

func _on_filter(kind: String) -> void:
	filter_kind = kind
	_refresh()

func _refresh() -> void:
	for c in list_vb.get_children():
		c.queue_free()
	var recs: Array = LearnData.wrong_records(filter_kind)
	var due_n := 0
	for rec in recs:
		if int(rec.get("due_in", 0)) <= 0:
			due_n += 1
	count_label.text = "共 %d 条错题 · 已到期 %d 条" % [recs.size(), due_n]
	for k in filter_buttons.keys():
		var b: Button = filter_buttons[k]
		var selected := String(k) == filter_kind
		if selected:
			UIStyle.style_button(b, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 15, 9)
		else:
			UIStyle.style_button(b, UIStyle.COL_PANEL_LIGHT, Color("#2c4a3a"), Color("#132019"), UIStyle.COL_TEXT, 15, 9)
	if recs.is_empty():
		var empty := Label.new()
		empty.text = "暂无错题。去「开始游戏」里答题吧，答错会自动收进这里。"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_font_size_override("font_size", 17)
		empty.add_theme_color_override("font_color", UIStyle.COL_MUTED)
		list_vb.add_child(empty)
		return
	for rec in recs:
		list_vb.add_child(_make_row(rec))

func _make_row(rec: Dictionary) -> Control:
	var kind := String(rec.get("kind", ""))
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UIStyle.flat(Color("#16261f"), 12, UIStyle.COL_BORDER, 1))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	card.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	margin.add_child(vb)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	vb.add_child(head)
	var badge := Label.new()
	badge.text = "语法" if kind == "grammar" else "单词"
	badge.add_theme_font_size_override("font_size", 13)
	badge.add_theme_color_override("font_color", UIStyle.COL_ACCENT if kind == "grammar" else UIStyle.COL_GOLD)
	head.add_child(badge)
	var title := Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	if kind == "grammar":
		title.text = "%s · %s · %s" % [GrammarData.scope_title(String(rec.get("scope", ""))), String(rec.get("topic", "")), String(DIFF_LABELS.get(String(rec.get("difficulty", "normal")), "普通"))]
	else:
		title.text = String(rec.get("word", ""))
	head.add_child(title)
	var stat := Label.new()
	stat.text = "错 %d 次 · 连续答对 %d 次" % [int(rec.get("wrong_count", 1)), int(rec.get("correct_streak", 0))]
	stat.add_theme_font_size_override("font_size", 13)
	stat.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	head.add_child(stat)

	var stem := Label.new()
	stem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stem.add_theme_font_size_override("font_size", 15)
	stem.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	if kind == "grammar":
		stem.text = String(rec.get("stem", ""))
	else:
		var ph := String(rec.get("phonetic", ""))
		stem.text = "%s ［%s］" % [String(rec.get("meaning", "")), ph] if ph != "" else String(rec.get("meaning", ""))
	vb.add_child(stem)

	var info := Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size", 13)
	info.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	var parts: Array = []
	var due_in := int(rec.get("due_in", 0))
	if due_in <= 0:
		parts.append("已到期（该范围/词书答题时会优先出现）")
	elif due_in < 3600:
		parts.append("%d 分钟后复习" % int(ceil(due_in / 60.0)))
	elif due_in < 86400:
		parts.append("%.1f 小时后复习" % (due_in / 3600.0))
	else:
		parts.append("%.1f 天后复习" % (due_in / 86400.0))
	if kind == "grammar":
		var ans_text := ""
		if String(rec.get("type", "")) == "choice":
			var ans := int(rec.get("answer", 0))
			var opts: Array = rec.get("options", [])
			if ans >= 0 and ans < opts.size():
				ans_text = "%s. %s" % [String.chr(65 + ans), String(opts[ans])]
		else:
			ans_text = String(rec.get("answer", ""))
		parts.append("答案：%s" % ans_text)
		var explain := String(rec.get("explain", ""))
		if explain != "":
			parts.append("解析：%s" % explain.replace("\n", " "))
	info.text = " · ".join(parts)
	vb.add_child(info)
	return card
