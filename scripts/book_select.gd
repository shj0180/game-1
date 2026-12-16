extends Control
## 词书选择界面：选择单词书 + 分类单元 + 出题类型，然后进入战斗。

const UIStyle := preload("res://scripts/ui_style.gd")
const SfxScript := preload("res://scripts/sfx.gd")
const WordBank := preload("res://scripts/word_bank.gd")
const Selection := preload("res://scripts/selection.gd")
const MENU_BG := preload("res://data/sprites/background_menu.svg")

var sfx
var books: Array = []
var cur_book_index := 0
var cur_unit_id := "all"
var question_mode := "choice"
var mode_buttons: Array = []
var difficulty := "normal"
var difficulty_buttons: Array = []
var question_count := 0
var question_count_buttons: Array = []
const QUESTION_COUNT_OPTIONS := [20, 30, 40, 50, 0]
var book_cards: Array = []
var unit_chips: Array = []
var units_box: VBoxContainer
var summary_label: Label
var units_scroll: ScrollContainer
var _unit_panels: Dictionary = {}
var _unit_chips_by_book: Dictionary = {}

func _ready() -> void:
	theme = UIStyle.make_theme()
	sfx = SfxScript.new()
	add_child(sfx)
	books = WordBank.load_books()
	if books.is_empty():
		books = [{
			"id": "core", "order": 1, "title": "核心词", "subtitle": "",
			"desc": "未找到词书，使用内置词库", "count": 0,
			"units": [{"id": "u_all", "module": "", "title": "全部核心词", "cn": "", "words": []}],
		}]
	for i in books.size():
		if String(books[i].get("id", "")) == Selection.book_id:
			cur_book_index = i
	cur_unit_id = Selection.unit_id
	if not _unit_exists(cur_unit_id):
		cur_unit_id = "all"
	question_mode = String(Selection.question_mode)
	if question_mode not in ["choice", "spell"]:
		question_mode = "choice"
	difficulty = String(Selection.difficulty)
	if difficulty not in ["easy", "normal", "hard"]:
		difficulty = "normal"
	question_count = int(Selection.question_count)
	if question_count not in QUESTION_COUNT_OPTIONS:
		question_count = 0
	_build_ui()
	_refresh_all()
	_warm_units_cache.call_deferred()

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
	sub.text = "选择词书、单元、题量、出题类型与难度 · 开始战斗"
	sub.position = Vector2(700, 28)
	sub.size = Vector2(440, 30)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	add_child(sub)

	# 左侧词书列表（可滚动）
	var list_panel := PanelContainer.new()
	list_panel.position = Vector2(60, 66)
	list_panel.size = Vector2(420, 470)
	list_panel.add_theme_stylebox_override("panel", UIStyle.flat(UIStyle.COL_PANEL, 14, UIStyle.COL_BORDER, 1))
	add_child(list_panel)

	var list_margin := MarginContainer.new()
	list_margin.add_theme_constant_override("margin_left", 8)
	list_margin.add_theme_constant_override("margin_right", 8)
	list_margin.add_theme_constant_override("margin_top", 8)
	list_margin.add_theme_constant_override("margin_bottom", 8)
	list_panel.add_child(list_margin)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	list_margin.add_child(scroll)

	var book_list := GridContainer.new()
	book_list.columns = 2
	book_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_list.add_theme_constant_override("h_separation", 4)
	book_list.add_theme_constant_override("v_separation", 4)
	scroll.add_child(book_list)
	for i in books.size():
		var card := _make_book_card(books[i], i)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 52)
		book_list.add_child(card)
		book_cards.append(card)

	# 右侧单元分类面板
	var panel := PanelContainer.new()
	panel.position = Vector2(496, 66)
	panel.size = Vector2(644, 470)
	panel.add_theme_stylebox_override("panel", UIStyle.flat(UIStyle.COL_PANEL, 14, UIStyle.COL_BORDER, 1))
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	units_scroll = ScrollContainer.new()
	units_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	units_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	units_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	units_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(units_scroll)

	units_box = VBoxContainer.new()
	units_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	units_box.add_theme_constant_override("separation", 0)
	units_scroll.add_child(units_box)

	# 出题类型选择
	var mode_row := HBoxContainer.new()
	mode_row.position = Vector2(60, 548)
	mode_row.size = Vector2(1080, 42)
	mode_row.add_theme_constant_override("separation", 12)
	add_child(mode_row)

	var mode_title := Label.new()
	mode_title.text = "出题类型"
	mode_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mode_title.add_theme_font_size_override("font_size", 20)
	mode_title.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	mode_row.add_child(mode_title)

	for item in [["choice", "看英文选中文"], ["spell", "看中文拼写"]]:
		var btn := Button.new()
		btn.text = String(item[1])
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.custom_minimum_size = Vector2(0, 42)
		btn.pressed.connect(_on_mode_pressed.bind(String(item[0])))
		UIStyle.add_button_sfx(btn, sfx)
		mode_row.add_child(btn)
		mode_buttons.append({"id": String(item[0]), "node": btn})

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(18, 0)
	mode_row.add_child(gap)

	var diff_title := Label.new()
	diff_title.text = "难度"
	diff_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	diff_title.add_theme_font_size_override("font_size", 20)
	diff_title.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	mode_row.add_child(diff_title)

	for item in [["easy", "简单"], ["normal", "普通"], ["hard", "困难"]]:
		var dbtn := Button.new()
		dbtn.text = String(item[1])
		dbtn.focus_mode = Control.FOCUS_NONE
		dbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		dbtn.custom_minimum_size = Vector2(0, 42)
		dbtn.pressed.connect(_on_difficulty_pressed.bind(String(item[0])))
		UIStyle.add_button_sfx(dbtn, sfx)
		mode_row.add_child(dbtn)
		difficulty_buttons.append({"id": String(item[0]), "node": dbtn})

	var mode_hint := Label.new()
	mode_hint.text = "答对 +1 子弹 · 拼写时妖魔减速"
	mode_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mode_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mode_hint.add_theme_font_size_override("font_size", 14)
	mode_hint.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	mode_row.add_child(mode_hint)

	# 每局题量选择
	var count_row := HBoxContainer.new()
	count_row.position = Vector2(60, 594)
	count_row.size = Vector2(1080, 42)
	count_row.add_theme_constant_override("separation", 12)
	add_child(count_row)

	var count_title := Label.new()
	count_title.text = "每局题量"
	count_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	count_title.add_theme_font_size_override("font_size", 20)
	count_title.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	count_row.add_child(count_title)

	for value in QUESTION_COUNT_OPTIONS:
		var cbtn := Button.new()
		cbtn.text = "全部" if int(value) == 0 else str(int(value))
		cbtn.focus_mode = Control.FOCUS_NONE
		cbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cbtn.custom_minimum_size = Vector2(64, 42)
		cbtn.pressed.connect(_on_question_count_pressed.bind(int(value)))
		UIStyle.add_button_sfx(cbtn, sfx)
		count_row.add_child(cbtn)
		question_count_buttons.append({"id": int(value), "node": cbtn})

	var count_hint := Label.new()
	count_hint.text = "同一局题目不重复"
	count_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	count_hint.add_theme_font_size_override("font_size", 14)
	count_hint.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	count_row.add_child(count_hint)

	summary_label = Label.new()
	summary_label.position = Vector2(60, 636)
	summary_label.size = Vector2(1080, 26)
	summary_label.add_theme_font_size_override("font_size", 18)
	summary_label.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	add_child(summary_label)

	var back := Button.new()
	back.text = "返回选择"
	back.position = Vector2(60, 670)
	back.size = Vector2(180, 52)
	UIStyle.style_button(back, UIStyle.COL_PANEL_LIGHT, Color("#2b4c3c"), Color("#132019"), UIStyle.COL_TEXT, 22, 12)
	back.pressed.connect(_on_back_pressed)
	UIStyle.add_button_sfx(back, sfx)
	add_child(back)

	var start := Button.new()
	start.text = "开始战斗"
	start.position = Vector2(940, 670)
	start.size = Vector2(200, 52)
	UIStyle.style_button(start, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 24, 12)
	start.pressed.connect(_on_start_pressed)
	UIStyle.add_button_sfx(start, sfx)
	add_child(start)

func _make_book_card(book: Dictionary, idx: int) -> PanelContainer:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.gui_input.connect(_on_book_card_input.bind(idx))
	card.tooltip_text = "%s\n%s" % [String(book.get("title", "")), String(book.get("subtitle", ""))]
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 2)
	margin.add_theme_constant_override("margin_bottom", 2)
	card.add_child(margin)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 0)
	margin.add_child(vb)
	var t := Label.new()
	t.text = String(book.get("title", ""))
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.clip_text = true
	t.add_theme_font_size_override("font_size", 14)
	t.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	vb.add_child(t)
	var s := Label.new()
	var sub_text := String(book.get("subtitle", ""))
	sub_text = sub_text.replace("牛津英语 ", "").split(" · ")[0]
	s.text = "%s · %d 词" % [sub_text, int(book.get("count", 0))]
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.clip_text = true
	s.add_theme_font_size_override("font_size", 10)
	s.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	vb.add_child(s)
	return card

func _on_book_card_input(event: InputEvent, idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		sfx.play("click")
		if idx >= 0 and idx < book_cards.size():
			UIStyle.pulse(book_cards[idx], 1.02, 0.14)
		_select_book(idx)

func _select_book(idx: int) -> void:
	if idx < 0 or idx >= books.size():
		return
	if idx == cur_book_index:
		return
	cur_book_index = idx
	cur_unit_id = "all"
	_style_book_cards()
	if _unit_panels.has(cur_book_index):
		_refresh_selection()
		return
	# 该词书的单元面板还没建好：先把卡片高亮/摘要即时切过去并隐藏旧面板，
	# 下一帧再构建新面板，避免 iPad 上首次点击出现「按了没反应」的卡顿。
	_clamp_question_count()
	_style_question_count_buttons()
	_update_summary()
	for i in _unit_panels:
		var p: VBoxContainer = _unit_panels[i]
		p.visible = false
	await get_tree().process_frame
	if not is_inside_tree() or cur_book_index != idx:
		return
	_refresh_selection()

func _style_book_cards() -> void:
	for i in book_cards.size():
		var card: PanelContainer = book_cards[i]
		var selected := i == cur_book_index
		card.add_theme_stylebox_override("panel", UIStyle.flat(
			UIStyle.COL_PANEL_LIGHT if selected else UIStyle.COL_PANEL,
			10,
			UIStyle.COL_ACCENT if selected else UIStyle.COL_BORDER,
			2 if selected else 1
		))

func _count_words(book: Dictionary, unit_id: String) -> int:
	if unit_id == "all":
		return int(book.get("count", 0))
	for u in book.get("units", []):
		if String(u.get("id", "")) == unit_id:
			return int(u.get("words", []).size())
	return 0

func _rebuild_units() -> void:
	var panel := _get_units_panel(cur_book_index)
	for i in _unit_panels:
		var p: VBoxContainer = _unit_panels[i]
		p.visible = i == cur_book_index
	unit_chips = _unit_chips_by_book.get(cur_book_index, [])
	if units_scroll != null:
		units_scroll.scroll_vertical = 0
	_style_chips()

## 每本书的单元面板只建一次并缓存；切换词书时只切换可见性，不再每次重建按钮。
func _get_units_panel(idx: int) -> VBoxContainer:
	if _unit_panels.has(idx):
		return _unit_panels[idx]
	var book: Dictionary = books[idx]
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	box.visible = idx == cur_book_index
	units_box.add_child(box)
	var chips: Array = []
	var head := Label.new()
	head.text = "分类单元 · " + String(book.get("title", ""))
	head.add_theme_font_size_override("font_size", 18)
	head.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	box.add_child(head)

	var all_flow := HFlowContainer.new()
	all_flow.add_theme_constant_override("h_separation", 10)
	all_flow.add_theme_constant_override("v_separation", 8)
	box.add_child(all_flow)
	all_flow.add_child(_make_chip(chips, "all", "全部单元", int(book.get("count", 0))))

	var last_module := "__init__"
	var flow: HFlowContainer = null
	for u in book.get("units", []):
		var mod := String(u.get("module", ""))
		if mod != last_module:
			last_module = mod
			if mod != "":
				var ml := Label.new()
				ml.text = mod
				ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				ml.add_theme_font_size_override("font_size", 14)
				ml.add_theme_color_override("font_color", UIStyle.COL_ACCENT_DARK)
				box.add_child(ml)
			flow = HFlowContainer.new()
			flow.add_theme_constant_override("h_separation", 10)
			flow.add_theme_constant_override("v_separation", 8)
			box.add_child(flow)
		var uid := String(u.get("id", ""))
		var cn := String(u.get("cn", ""))
		var label := String(u.get("title", ""))
		if uid.begins_with("u") and uid.substr(1).is_valid_int():
			label = "Unit %s · %s" % [uid.substr(1), cn]
		elif cn != "":
			label += " · " + cn
		flow.add_child(_make_chip(chips, uid, label, int(u.get("words", []).size())))
	_unit_panels[idx] = box
	_unit_chips_by_book[idx] = chips
	return box

func _make_chip(chips: Array, id: String, label: String, count: int) -> Button:
	var btn := Button.new()
	btn.text = "%s (%d)" % [label, count]
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.custom_minimum_size = Vector2(0, 40)
	btn.pressed.connect(_on_unit_chip_pressed.bind(id))
	UIStyle.add_button_sfx(btn, sfx)
	chips.append({"id": id, "node": btn})
	return btn

## 页面显示后逐帧把其余词书的单元面板建好并缓存；每次只建一本，避免阻塞画面。
func _warm_units_cache() -> void:
	for i in books.size():
		if not is_inside_tree():
			return
		if not _unit_panels.has(i):
			_get_units_panel(i)
			await get_tree().process_frame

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
	_clamp_question_count()
	_style_chips()
	_style_question_count_buttons()
	_update_summary()

func _on_mode_pressed(mode: String) -> void:
	if mode == question_mode:
		return
	question_mode = mode
	_style_mode_buttons()
	_update_summary()

func _style_mode_buttons() -> void:
	for item in mode_buttons:
		var btn: Button = item["node"]
		var selected := String(item["id"]) == question_mode
		if selected:
			UIStyle.style_button(btn, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 16, 9)
		else:
			UIStyle.style_button(btn, UIStyle.COL_PANEL_LIGHT, Color("#2b4c3c"), Color("#132019"), UIStyle.COL_TEXT, 16, 9)

func _on_difficulty_pressed(value: String) -> void:
	if value == difficulty:
		return
	difficulty = value
	_style_difficulty_buttons()
	_update_summary()

func _style_difficulty_buttons() -> void:
	for item in difficulty_buttons:
		var btn: Button = item["node"]
		var selected := String(item["id"]) == difficulty
		if selected:
			UIStyle.style_button(btn, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 16, 9)
		else:
			UIStyle.style_button(btn, UIStyle.COL_PANEL_LIGHT, Color("#2b4c3c"), Color("#132019"), UIStyle.COL_TEXT, 16, 9)

func _available_word_count() -> int:
	return _count_words(books[cur_book_index], cur_unit_id)

func _clamp_question_count() -> void:
	var available := _available_word_count()
	if question_count > 0 and question_count > available:
		question_count = 0

func _on_question_count_pressed(value: int) -> void:
	if value == question_count:
		return
	if value > 0 and value > _available_word_count():
		return
	question_count = value
	_style_question_count_buttons()
	_update_summary()

func _style_question_count_buttons() -> void:
	var available := _available_word_count()
	for item in question_count_buttons:
		var btn: Button = item["node"]
		var value: int = item["id"]
		btn.disabled = value > 0 and value > available
		var selected := value == question_count
		if selected:
			UIStyle.style_button(btn, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 16, 9)
		else:
			UIStyle.style_button(btn, UIStyle.COL_PANEL_LIGHT, Color("#2b4c3c"), Color("#132019"), UIStyle.COL_TEXT, 16, 9)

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
	var word_count := _count_words(book, cur_unit_id)
	var mode_label := "看英文选中文" if question_mode == "choice" else "看中文拼写"
	var diff_labels := {"easy": "简单", "normal": "普通", "hard": "困难"}
	var count_label := "全部" if question_count == 0 else "%d 题" % question_count
	summary_label.text = "当前：%s / %s（%d 词） · 题量：%s · 出题：%s · 难度：%s" % [String(book.get("title", "")), unit_title, word_count, count_label, mode_label, String(diff_labels.get(difficulty, "普通"))]

## 选书/选单元后的轻量刷新：只更新与词书、单元相关的控件，不重复给模式与难度按钮重建样式。
func _refresh_selection() -> void:
	_clamp_question_count()
	_style_question_count_buttons()
	_rebuild_units()
	_update_summary()

func _refresh_all() -> void:
	_style_book_cards()
	_style_mode_buttons()
	_style_difficulty_buttons()
	_refresh_selection()

func _on_start_pressed() -> void:
	Selection.book_id = String(books[cur_book_index].get("id", "core"))
	Selection.unit_id = cur_unit_id
	Selection.question_mode = question_mode
	Selection.difficulty = difficulty
	Selection.question_count = question_count
	get_tree().change_scene_to_file("res://scenes/battle.tscn")

func _on_back_pressed() -> void:
	Selection.book_id = String(books[cur_book_index].get("id", "core"))
	Selection.unit_id = cur_unit_id
	Selection.question_mode = question_mode
	Selection.difficulty = difficulty
	Selection.question_count = question_count
	get_tree().change_scene_to_file("res://scenes/game_select.tscn")
