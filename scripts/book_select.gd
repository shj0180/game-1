extends Control
## 词书选择界面：选择单词书 + 分类单元，然后进入战斗。

const UIStyle := preload("res://scripts/ui_style.gd")
const SfxScript := preload("res://scripts/sfx.gd")
const WordBank := preload("res://scripts/word_bank.gd")
const Selection := preload("res://scripts/selection.gd")
const MENU_BG := preload("res://data/sprites/background_menu.svg")

var sfx
var books: Array = []
var cur_book_index := 0
var cur_unit_id := "all"
var book_cards: Array = []
var unit_chips: Array = []
var units_box: VBoxContainer
var summary_label: Label

func _ready() -> void:
	theme = UIStyle.make_theme()
	sfx = SfxScript.new()
	add_child(sfx)
	books = WordBank.load_books()
	if books.is_empty():
		books = [{
			"id": "core", "order": 1, "title": "核心示例词", "subtitle": "",
			"desc": "未找到词书，使用内置词库", "count": 0,
			"units": [{"id": "u_all", "module": "", "title": "全部示例词", "cn": "", "words": []}],
		}]
	for i in books.size():
		if String(books[i].get("id", "")) == Selection.book_id:
			cur_book_index = i
	cur_unit_id = Selection.unit_id
	if not _unit_exists(cur_unit_id):
		cur_unit_id = "all"
	_build_ui()
	_refresh_all()

func _unit_exists(unit_id: String) -> bool:
	if unit_id == "all":
		return true
	for u in books[cur_book_index].get("units", []):
		if String(u.get("id", "")) == unit_id:
			return true
	return false

func _build_ui() -> void:
	var bg := TextureRect.new()
	bg.texture = MENU_BG
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.position = Vector2.ZERO
	bg.size = Vector2(1200, 760)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.07, 0.45)
	dim.position = Vector2.ZERO
	dim.size = Vector2(1200, 760)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var title := Label.new()
	title.text = "选择词书"
	title.position = Vector2(60, 18)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	add_child(title)

	var sub := Label.new()
	sub.text = "选择单词书与分类单元 · 开始战斗"
	sub.position = Vector2(700, 28)
	sub.size = Vector2(440, 30)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	add_child(sub)

	# 词书卡片
	var row := HBoxContainer.new()
	row.position = Vector2(60, 66)
	row.size = Vector2(1080, 112)
	row.add_theme_constant_override("separation", 16)
	add_child(row)
	for i in books.size():
		var card := _make_book_card(books[i], i)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 112)
		row.add_child(card)
		book_cards.append(card)

	# 单元分类面板
	var panel := PanelContainer.new()
	panel.position = Vector2(60, 204)
	panel.size = Vector2(1080, 424)
	panel.add_theme_stylebox_override("panel", UIStyle.flat(UIStyle.COL_PANEL, 16, UIStyle.COL_BORDER, 1))
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	units_box = VBoxContainer.new()
	units_box.add_theme_constant_override("separation", 6)
	margin.add_child(units_box)

	summary_label = Label.new()
	summary_label.position = Vector2(60, 638)
	summary_label.size = Vector2(1080, 32)
	summary_label.add_theme_font_size_override("font_size", 18)
	summary_label.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	add_child(summary_label)

	var back := Button.new()
	back.text = "返回选择"
	back.position = Vector2(60, 680)
	back.size = Vector2(180, 56)
	UIStyle.style_button(back, UIStyle.COL_PANEL_LIGHT, Color("#2b4c3c"), Color("#132019"), UIStyle.COL_TEXT, 22, 12)
	back.pressed.connect(_on_back_pressed)
	add_child(back)

	var start := Button.new()
	start.text = "开始战斗"
	start.position = Vector2(940, 680)
	start.size = Vector2(200, 56)
	UIStyle.style_button(start, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 24, 12)
	start.pressed.connect(_on_start_pressed)
	add_child(start)

func _make_book_card(book: Dictionary, idx: int) -> PanelContainer:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.gui_input.connect(_on_book_card_input.bind(idx))
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	card.add_child(margin)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 4)
	margin.add_child(vb)
	var t := Label.new()
	t.text = String(book.get("title", ""))
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	vb.add_child(t)
	var s := Label.new()
	s.text = String(book.get("subtitle", ""))
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_theme_font_size_override("font_size", 15)
	s.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	vb.add_child(s)
	var d := Label.new()
	d.text = String(book.get("desc", ""))
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.add_theme_font_size_override("font_size", 15)
	d.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	vb.add_child(d)
	return card

func _on_book_card_input(event: InputEvent, idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_select_book(idx)

func _select_book(idx: int) -> void:
	if idx == cur_book_index:
		return
	cur_book_index = clampi(idx, 0, books.size() - 1)
	cur_unit_id = "all"
	sfx.play("click")
	_refresh_all()

func _style_book_cards() -> void:
	for i in book_cards.size():
		var card: PanelContainer = book_cards[i]
		var selected := i == cur_book_index
		card.add_theme_stylebox_override("panel", UIStyle.flat(
			UIStyle.COL_PANEL_LIGHT if selected else UIStyle.COL_PANEL,
			16,
			UIStyle.COL_ACCENT if selected else UIStyle.COL_BORDER,
			2 if selected else 1
		))

func _rebuild_units() -> void:
	for c in units_box.get_children():
		units_box.remove_child(c)
		c.queue_free()
	unit_chips.clear()
	var book: Dictionary = books[cur_book_index]
	var head := Label.new()
	head.text = "分类单元 · " + String(book.get("title", ""))
	head.add_theme_font_size_override("font_size", 20)
	head.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	units_box.add_child(head)

	var all_flow := HFlowContainer.new()
	all_flow.add_theme_constant_override("h_separation", 10)
	all_flow.add_theme_constant_override("v_separation", 8)
	units_box.add_child(all_flow)
	all_flow.add_child(_make_chip("all", "全部单元", int(book.get("count", 0))))

	var last_module := "__init__"
	var flow: HFlowContainer = null
	for u in book.get("units", []):
		var mod := String(u.get("module", ""))
		if mod != last_module:
			last_module = mod
			if mod != "":
				var ml := Label.new()
				ml.text = mod
				ml.add_theme_font_size_override("font_size", 15)
				ml.add_theme_color_override("font_color", UIStyle.COL_ACCENT_DARK)
				units_box.add_child(ml)
			flow = HFlowContainer.new()
			flow.add_theme_constant_override("h_separation", 10)
			flow.add_theme_constant_override("v_separation", 8)
			units_box.add_child(flow)
		var uid := String(u.get("id", ""))
		var cn := String(u.get("cn", ""))
		var label := String(u.get("title", ""))
		if uid.begins_with("u") and uid.substr(1).is_valid_int():
			label = "Unit %s · %s" % [uid.substr(1), cn]
		elif cn != "":
			label += " · " + cn
		flow.add_child(_make_chip(uid, label, int(u.get("words", []).size())))
	_style_chips()

func _make_chip(id: String, label: String, count: int) -> Button:
	var btn := Button.new()
	btn.text = "%s (%d)" % [label, count]
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.custom_minimum_size = Vector2(0, 42)
	btn.pressed.connect(_on_unit_chip_pressed.bind(id))
	unit_chips.append({"id": id, "node": btn})
	return btn

func _style_chips() -> void:
	for item in unit_chips:
		var btn: Button = item["node"]
		var selected := String(item["id"]) == cur_unit_id
		if selected:
			UIStyle.style_button(btn, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 16, 9)
		else:
			UIStyle.style_button(btn, UIStyle.COL_PANEL_LIGHT, Color("#2b4c3c"), Color("#132019"), UIStyle.COL_TEXT, 16, 9)

func _on_unit_chip_pressed(id: String) -> void:
	if id == cur_unit_id:
		return
	cur_unit_id = id
	sfx.play("click")
	_style_chips()
	_update_summary()

func _update_summary() -> void:
	var book: Dictionary = books[cur_book_index]
	var unit_title := "全部单元"
	if cur_unit_id != "all":
		for u in book.get("units", []):
			if String(u.get("id", "")) == cur_unit_id:
				unit_title = String(u.get("title", ""))
				var cn := String(u.get("cn", ""))
				if cn != "":
					unit_title += " · " + cn
				break
	var words: Array = WordBank.book_words(book, cur_unit_id)
	summary_label.text = "当前：%s / %s（%d 词）" % [String(book.get("title", "")), unit_title, words.size()]

func _refresh_all() -> void:
	_style_book_cards()
	_rebuild_units()
	_update_summary()

func _on_start_pressed() -> void:
	Selection.book_id = String(books[cur_book_index].get("id", "core"))
	Selection.unit_id = cur_unit_id
	sfx.play("click")
	get_tree().change_scene_to_file("res://scenes/battle.tscn")

func _on_back_pressed() -> void:
	Selection.book_id = String(books[cur_book_index].get("id", "core"))
	Selection.unit_id = cur_unit_id
	sfx.play("click")
	get_tree().change_scene_to_file("res://scenes/main.tscn")
