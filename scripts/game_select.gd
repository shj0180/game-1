extends Control
## 选择界面：上半部分是左右滑动的游戏类型窗口；下方显示选中玩法的具体说明。

const UIStyle := preload("res://scripts/ui_style.gd")
const SfxScript := preload("res://scripts/sfx.gd")
const ALIEN_TEX := preload("res://data/sprites/alien.svg")
const DEMON_TEX := preload("res://data/sprites/demon.svg")
const GRAMMAR_TEX := preload("res://data/sprites/grammar/unit_swordsman_front.svg")
const MENU_BG := preload("res://data/sprites/background_menu.svg")

const WIN_RECT := Rect2(60, 72, 1080, 380)
const DETAIL_RECT := Rect2(60, 500, 1080, 236)
const CARD_W := 560.0
const CARD_H := 340.0
const CARD_Y := 20.0
const STEP := 620.0

const CARDS := [
	{
		"id": "zombie",
		"title": "异形来袭",
		"tag": "第一关 · 单词防线",
		"brief": "开局自选每局题量与出题类型 · 看英文选中文 / 看中文拼写 / 听单词选中文",
		"available": true,
	},
	{
		"id": "grammar",
		"title": "语法保卫",
		"tag": "第二关 · 人族守卫",
		"brief": "选语法范围 · 答对语法题派兵并冲锋推进",
		"available": true,
	},
	{
		"id": "coming",
		"title": "敬请期待",
		"tag": "更多玩法开发中",
		"brief": "新的单词挑战即将上线",
		"available": false,
	},
]

var sfx
var win: Control
var track: Control
var cards: Array = []
var detail_title: Label
var detail_brief: Label
var detail_extra: Label
var confirm_btn: Button
var dots: Array = []
var arrows: Array = []
var index := 0
var drag_active := false
var drag_start_x := 0.0
var drag_base_x := 0.0
var drag_moved := false
var snap_tween: Tween

func _ready() -> void:
	theme = UIStyle.make_theme()
	sfx = SfxScript.new()
	add_child(sfx)
	_build_ui()
	_select(0, false)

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
	dim.color = Color(0.02, 0.04, 0.07, 0.32)
	dim.position = Vector2.ZERO
	dim.size = Vector2(1200, 760)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var title := Label.new()
	title.text = "选择游戏类型"
	title.position = Vector2(60, 20)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	add_child(title)

	var subtitle := Label.new()
	subtitle.text = "左右滑动切换 · 点击确认进入"
	subtitle.position = Vector2(700, 30)
	subtitle.size = Vector2(440, 30)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	add_child(subtitle)

	# 滑动窗口的外框
	var frame := Panel.new()
	frame.position = WIN_RECT.position
	frame.size = WIN_RECT.size
	frame.add_theme_stylebox_override("panel", UIStyle.flat(Color("#0b1511"), 18, UIStyle.COL_BORDER, 1))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)

	# 可左右滑动的窗口
	win = Control.new()
	win.position = WIN_RECT.position
	win.size = WIN_RECT.size
	win.clip_contents = true
	win.mouse_filter = Control.MOUSE_FILTER_STOP
	win.gui_input.connect(_on_win_gui_input)
	add_child(win)

	track = Control.new()
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.size = Vector2(STEP * CARDS.size() + CARD_W, WIN_RECT.size.y)
	win.add_child(track)

	for i in CARDS.size():
		var card := _make_card(CARDS[i])
		card.position = Vector2(i * STEP, CARD_Y)
		card.size = Vector2(CARD_W, CARD_H)
		track.add_child(card)
		_ignore_mouse(card)
		cards.append(card)

	# 左右箭头
	var left := Button.new()
	left.text = "<"
	left.position = Vector2(WIN_RECT.position.x + 8, WIN_RECT.position.y + WIN_RECT.size.y + 4)
	left.size = Vector2(48, 40)
	UIStyle.style_button(left, Color(0.1, 0.17, 0.13, 0.75), Color(0.2, 0.33, 0.25, 0.9), Color(0.08, 0.13, 0.1, 0.9), UIStyle.COL_TEXT, 22, 8)
	left.pressed.connect(_step.bind(-1))
	UIStyle.add_button_sfx(left, sfx)
	add_child(left)
	arrows.append(left)

	var right := Button.new()
	right.text = ">"
	right.position = Vector2(WIN_RECT.position.x + WIN_RECT.size.x - 56, WIN_RECT.position.y + WIN_RECT.size.y + 4)
	right.size = Vector2(48, 40)
	UIStyle.style_button(right, Color(0.1, 0.17, 0.13, 0.75), Color(0.2, 0.33, 0.25, 0.9), Color(0.08, 0.13, 0.1, 0.9), UIStyle.COL_TEXT, 22, 8)
	right.pressed.connect(_step.bind(1))
	UIStyle.add_button_sfx(right, sfx)
	add_child(right)
	arrows.append(right)

	# 页码圆点
	var dot_box := HBoxContainer.new()
	dot_box.position = Vector2(0, WIN_RECT.position.y + WIN_RECT.size.y + 12)
	dot_box.size = Vector2(1200, 28)
	dot_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot_box.alignment = BoxContainer.ALIGNMENT_CENTER
	dot_box.add_theme_constant_override("separation", 10)
	add_child(dot_box)
	for i in CARDS.size():
		var dot := Button.new()
		dot.custom_minimum_size = Vector2(16, 16)
		dot.focus_mode = Control.FOCUS_NONE
		dot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		dot.pressed.connect(_select.bind(i, true))
		UIStyle.add_button_sfx(dot, sfx)
		dot_box.add_child(dot)
		dots.append(dot)

	# 玩法详情面板
	var detail := PanelContainer.new()
	detail.position = DETAIL_RECT.position
	detail.size = DETAIL_RECT.size
	detail.add_theme_stylebox_override("panel", UIStyle.flat(UIStyle.COL_PANEL, 16, UIStyle.COL_BORDER, 1))
	add_child(detail)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	detail.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	margin.add_child(vb)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	vb.add_child(head)
	detail_title = Label.new()
	detail_title.add_theme_font_size_override("font_size", 32)
	detail_title.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
	head.add_child(detail_title)
	detail_brief = Label.new()
	detail_brief.add_theme_font_size_override("font_size", 20)
	detail_brief.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	detail_brief.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(detail_brief)

	detail_extra = Label.new()
	detail_extra.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_extra.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_extra.add_theme_font_size_override("font_size", 20)
	detail_extra.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	vb.add_child(detail_extra)

	var foot := HBoxContainer.new()
	vb.add_child(foot)
	var home_btn := Button.new()
	home_btn.text = "返回首页"
	home_btn.custom_minimum_size = Vector2(160, 54)
	home_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(home_btn, Color("#1a2a22"), Color("#2c4a3a"), Color("#132019"), UIStyle.COL_TEXT, 20, 10)
	home_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main.tscn"))
	UIStyle.add_button_sfx(home_btn, sfx)
	foot.add_child(home_btn)
	confirm_btn = Button.new()
	confirm_btn.text = "确认进入正式游戏"
	confirm_btn.custom_minimum_size = Vector2(300, 54)
	confirm_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	UIStyle.style_button(confirm_btn, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 24, 12)
	confirm_btn.pressed.connect(_on_confirm_pressed)
	UIStyle.add_button_sfx(confirm_btn, sfx)
	foot.add_child(confirm_btn)

func _make_card(data: Dictionary) -> Control:
	var available: bool = data.get("available", false)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UIStyle.flat(
		UIStyle.COL_PANEL_LIGHT if available else Color("#142019"),
		18,
		UIStyle.COL_ACCENT if available else UIStyle.COL_BORDER,
		2 if available else 1
	))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	card.add_child(margin)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	margin.add_child(hb)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	hb.add_child(vb)

	var tag := Label.new()
	tag.text = String(data.get("tag", ""))
	tag.add_theme_font_size_override("font_size", 18)
	tag.add_theme_color_override("font_color", UIStyle.COL_ACCENT if available else UIStyle.COL_MUTED)
	vb.add_child(tag)

	var title := Label.new()
	title.text = String(data.get("title", ""))
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", UIStyle.COL_TEXT if available else UIStyle.COL_MUTED)
	vb.add_child(title)

	var brief := Label.new()
	brief.text = String(data.get("brief", ""))
	brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	brief.add_theme_font_size_override("font_size", 20)
	brief.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	vb.add_child(brief)

	var art_tex := TextureRect.new()
	art_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art_tex.custom_minimum_size = Vector2(190, 238)
	art_tex.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if String(data.get("id", "")) == "zombie":
		art_tex.texture = ALIEN_TEX
	elif String(data.get("id", "")) == "grammar":
		art_tex.texture = GRAMMAR_TEX
	else:
		art_tex.texture = DEMON_TEX
		art_tex.modulate = Color(1, 1, 1, 0.3)
	hb.add_child(art_tex)
	return card

func _ignore_mouse(node: Node) -> void:
	if node is Control:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in node.get_children():
		_ignore_mouse(c)

func _base_x(i: int) -> float:
	return (WIN_RECT.size.x - CARD_W) * 0.5 - i * STEP

func _detail_texts(card_data: Dictionary) -> Dictionary:
	if String(card_data.get("id", "")) == "zombie":
		return {
			"brief": "开局自选每局题量与出题类型 · 看英文选中文 / 看中文拼写 / 听单词选中文",
			"extra": "开局选择每局题量（20/30/40/50/全部）与出题类型：看英文选中文（4 选 1）、看中文拼写 或 听单词选中文（听发音选中文，答对均 +1 子弹）\n异形、恶魔、幽灵、骷髅从夜空降下，机枪手自动开火；答对题目囤积子弹消灭妖魔，答完本局题目即通关，100 点生命值归零则失败。",
		}
	if String(card_data.get("id", "")) == "grammar":
		return {
			"brief": "选语法范围 · 答对语法题派兵并冲锋推进",
			"extra": "选择语法范围（无难度档），种族暂开放人族，其他 3 个敬请期待。\n答对语法题派出对应兵种并触发全军冲锋，只有答对才能削减敌方大本营；不答题时部队只防守，答错敌方精英反扑并显示语法解析，守住城门 100 点生命。沿途关卡需把本关全部题目做到答对≥6次且正确率≥90%变绿通关。",
		}
	return {
		"brief": "更多玩法开发中",
		"extra": "该玩法尚未开放，敬请期待。",
	}

func _select(new_index: int, animate: bool = true) -> void:
	new_index = clampi(new_index, 0, CARDS.size() - 1)
	var changed := new_index != index
	index = new_index
	if animate:
		if snap_tween:
			snap_tween.kill()
		snap_tween = create_tween()
		snap_tween.tween_property(track, "position:x", _base_x(index), 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		track.position.x = _base_x(index)
	_update_ui()
	if changed and animate:
		UIStyle.pulse(cards[index], 1.015, 0.18)

func _update_ui() -> void:
	for i in cards.size():
		cards[i].modulate = Color.WHITE if i == index else Color(1, 1, 1, 0.72)
	for i in dots.size():
		var col: Color = UIStyle.COL_ACCENT if i == index else Color("#3a5a47")
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 0
		sb.content_margin_right = 0
		sb.content_margin_top = 0
		sb.content_margin_bottom = 0
		for state in ["normal", "hover", "pressed", "focus"]:
			dots[i].add_theme_stylebox_override(state, sb)
	arrows[0].modulate = Color(1, 1, 1, 1.0 if index > 0 else 0.3)
	arrows[1].modulate = Color(1, 1, 1, 1.0 if index < CARDS.size() - 1 else 0.3)
	var data: Dictionary = CARDS[index]
	var texts := _detail_texts(data)
	detail_title.text = String(data.get("title", ""))
	detail_brief.text = String(texts["brief"])
	detail_extra.text = String(texts["extra"])
	var available: bool = data.get("available", false)
	confirm_btn.disabled = not available
	confirm_btn.text = "确认进入正式游戏" if available else "敬请期待"

func _step(delta_index: int) -> void:
	var target := clampi(index + delta_index, 0, CARDS.size() - 1)
	if target != index:
		_select(target, true)

func _on_win_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			drag_active = true
			drag_start_x = event.position.x
			drag_base_x = track.position.x
			drag_moved = false
			if snap_tween:
				snap_tween.kill()
		else:
			if not drag_active:
				return
			drag_active = false
			var dx := track.position.x - drag_base_x
			if absf(dx) > 8.0:
				var next := index
				if dx < -STEP * 0.18:
					next += 1
				elif dx > STEP * 0.18:
					next -= 1
				if next != index:
					sfx.play("swipe")
				_select(next, true)
			else:
				# 没拖动 → 点击卡片直接选中
				var local_x := drag_start_x - track.position.x
				var clicked := clampi(int(floor(local_x / STEP)), 0, CARDS.size() - 1)
				if local_x - clicked * STEP <= CARD_W:
					sfx.play("click")
					_select(clicked, true)
	elif event is InputEventMouseMotion and drag_active:
		var dx2: float = event.position.x - drag_start_x
		if absf(dx2) > 8.0:
			drag_moved = true
		var min_x := _base_x(CARDS.size() - 1) - 60.0
		var max_x := _base_x(0) + 60.0
		track.position.x = clampf(drag_base_x + dx2, min_x, max_x)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_LEFT:
			var before := index
			_step(-1)
			if index != before:
				sfx.play("click")
		elif event.keycode == KEY_RIGHT:
			var before := index
			_step(1)
			if index != before:
				sfx.play("click")

func _on_confirm_pressed() -> void:
	var data: Dictionary = CARDS[index]
	if not data.get("available", false):
		return
	match String(data.get("id", "")):
		"zombie":
			get_tree().change_scene_to_file("res://scenes/book_select.tscn")
		"grammar":
			get_tree().change_scene_to_file("res://scenes/grammar_select.tscn")
