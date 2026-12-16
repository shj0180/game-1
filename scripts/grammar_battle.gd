extends Control
## 语法保卫：答对语法题派出对应人族兵种，抵挡从上方涌来的怪物。

const UIStyle := preload("res://scripts/ui_style.gd")
const SfxScript := preload("res://scripts/sfx.gd")
const GrammarData := preload("res://scripts/grammar_data.gd")
const GrammarNotes := preload("res://scripts/grammar_notes.gd")
const Selection := preload("res://scripts/selection.gd")
const FighterVisual := preload("res://scripts/fighter_visual.gd")
const ShotVisual := preload("res://scripts/shot_visual.gd")
const BloodVisual := preload("res://scripts/blood_visual.gd")
const LearnData := preload("res://scripts/learn_data.gd")
const RouteData := preload("res://scripts/route_data.gd")
const BG_TEX := preload("res://data/sprites/grammar/grammar_bg.svg")

const FIELD_RECT := Rect2(0, 50, 1200, 510)
const GATE_Y := 452.0
const ALLY_SPAWN_Y := 444.0
const MONSTER_SPAWN_Y := 72.0
const MAX_GATE_HP := 100.0
const SCALE_TOP := 0.72
const SCALE_BOTTOM := 1.04
const LEVEL_PASS_REQUIRED := 20
const ANSWER_TIME_CHOICE := 12.0
const ANSWER_TIME_FILL := 18.0
const QUESTION_TIME_DIFF := {"easy": 0.92, "normal": 1.0, "hard": 1.15}

var sfx
var field_box: Control
var stage: Node2D

# HUD
var hud_title: Label
var hud_info: Label
var wave_label: Label
var kills_label: Label
var correct_label: Label
var gate_hp_label: Label
var gate_bar_fill: Panel
var back_btn: Button

# 单位栏
var unit_buttons: Dictionary = {}
var unit_bar_title: Label

# 题目面板
var q_panel: Panel
var q_topic_label: Label
var q_meta_label: Label
var q_stem_label: Label
var answer_area: Control
var fill_input: LineEdit
var fill_submit: Button
var option_buttons: Array = []
var q_feedback_label: Label

# 弹窗
var wrong_overlay: Control
var wrong_answer_label: Label
var wrong_explain_label: Label
var wrong_continue_btn: Button
var gameover_overlay: Control
var gameover_stats_label: Label

# 状态
var difficulty := "normal"
var enabled_scopes: Array = []
var selected_unit := "swordsman"
var used_question_ids: Array = []
var question_ids_used: Array = []
var current_q: Dictionary = {}
var question_no := 0
var q_answered := false
var explaining := false
var paused := false
var battle_over := false

var allies: Array = []
var enemies: Array = []
var gate_hp := MAX_GATE_HP
var wave := 0
var kills := 0
var correct_count := 0
var wrong_count := 0
var wave_timer := 3.5
var spawn_timer := 0.0
var spawn_queue: Array = []

var diff_hp := 1.0
var diff_atk := 1.0
var diff_speed := 1.0
var diff_wave_gap := 1.0
var diff_spawn_gap := 1.0
var diff_first_wave := 0.85
var _tex_cache: Dictionary = {}
# 关卡模式（从游戏路线 / 知识地图的章节页进入）：只考该知识点下的题目，答对 required 题通关
var level_mode := false
var level_scope := ""
var level_node_id := ""
var level_node: Dictionary = {}
var level_topic_filter: Array = []
var level_required := LEVEL_PASS_REQUIRED
var level_progress := 0
var level_overlay: Control
var notes_btn: Button
var notes_overlay: Control
var notes_title: Label
var notes_body: Label
var notes_data: Dictionary = {}
var level_stats_label: Label
var level_next_btn: Button

func _ready() -> void:
	theme = UIStyle.make_theme()
	sfx = SfxScript.new()
	add_child(sfx)
	difficulty = String(Selection.grammar_difficulty)
	if not difficulty in ["easy", "normal", "hard"]:
		difficulty = "normal"
	if Selection.grammar_scopes is Array and not Selection.grammar_scopes.is_empty():
		enabled_scopes = Selection.grammar_scopes.duplicate()
	else:
		enabled_scopes = []
		for s in GrammarData.scopes():
			enabled_scopes.append(String(s["id"]))
	level_mode = String(Selection.grammar_route_scope) != "" and String(Selection.grammar_route_level) != ""
	if level_mode:
		level_scope = String(Selection.grammar_route_scope)
		level_node_id = String(Selection.grammar_route_level)
		level_node = RouteData.node_by_id(level_scope, level_node_id)
		if level_node.is_empty():
			level_mode = false
		else:
			level_topic_filter = Array(level_node.get("topics", []))
			level_required = maxi(1, mini(LEVEL_PASS_REQUIRED, int(level_node.get("count", LEVEL_PASS_REQUIRED))))
			enabled_scopes = [level_scope]
	_apply_difficulty_mods()
	_build_ui()
	var available: Array = GrammarData.units_for_scopes(enabled_scopes)
	if not available.is_empty():
		selected_unit = String(available[0]["id"])
	wave_timer = _answer_time_seconds() * diff_first_wave
	_update_unit_buttons()
	_update_hud()
	_load_question()

func _apply_difficulty_mods() -> void:
	match difficulty:
		"easy":
			diff_hp = 0.85
			diff_atk = 0.9
			diff_speed = 0.9
			diff_wave_gap = 1.5
			diff_spawn_gap = 1.6
			diff_first_wave = 1.2
		"hard":
			diff_hp = 1.2
			diff_atk = 1.15
			diff_speed = 1.08
			diff_wave_gap = 0.68
			diff_spawn_gap = 0.7
			diff_first_wave = 0.55
		_:
			diff_hp = 1.0
			diff_atk = 1.0
			diff_speed = 1.0
			diff_wave_gap = 1.0
			diff_spawn_gap = 1.05
			diff_first_wave = 0.85


## 评估玩家读完并作答当前题型大约需要的时间（秒）。
func _answer_time_seconds() -> float:
	var unit: Dictionary = GrammarData.unit_by_id(selected_unit)
	var is_fill := String(unit.get("qtype", "choice")) == "fill"
	var base := ANSWER_TIME_FILL if is_fill else ANSWER_TIME_CHOICE
	var mult: float = float(QUESTION_TIME_DIFF.get(difficulty, 1.0))
	return base * mult

# ============================================================ UI 构建
func _build_ui() -> void:
	field_box = Control.new()
	field_box.position = FIELD_RECT.position
	field_box.size = FIELD_RECT.size
	field_box.clip_contents = true
	field_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(field_box)

	var bg := TextureRect.new()
	bg.texture = BG_TEX
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = FIELD_RECT.size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field_box.add_child(bg)

	stage = Node2D.new()
	field_box.add_child(stage)

	_build_hud()
	_build_bottom()
	_build_wrong_modal()
	_build_gameover_modal()
	_build_level_modal()
	_build_notes_modal()

func _build_hud() -> void:
	var bar := Panel.new()
	bar.position = Vector2(0, 0)
	bar.size = Vector2(1200, 50)
	bar.add_theme_stylebox_override("panel", UIStyle.flat(Color("#0a1410"), 0, UIStyle.COL_BORDER, 0))
	add_child(bar)

	hud_title = Label.new()
	hud_title.text = "语法保卫"
	hud_title.position = Vector2(20, 9)
	hud_title.add_theme_font_size_override("font_size", 22)
	hud_title.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
	bar.add_child(hud_title)

	hud_info = Label.new()
	hud_info.position = Vector2(136, 14)
	hud_info.add_theme_font_size_override("font_size", 14)
	hud_info.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	bar.add_child(hud_info)

	wave_label = Label.new()
	wave_label.position = Vector2(300, 14)
	wave_label.add_theme_font_size_override("font_size", 15)
	wave_label.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	bar.add_child(wave_label)

	kills_label = Label.new()
	kills_label.position = Vector2(392, 14)
	kills_label.add_theme_font_size_override("font_size", 15)
	kills_label.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	bar.add_child(kills_label)

	correct_label = Label.new()
	correct_label.position = Vector2(486, 14)
	correct_label.add_theme_font_size_override("font_size", 15)
	correct_label.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	bar.add_child(correct_label)

	var gate_tag := Label.new()
	gate_tag.text = "城门"
	gate_tag.position = Vector2(604, 14)
	gate_tag.add_theme_font_size_override("font_size", 14)
	gate_tag.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	bar.add_child(gate_tag)

	var gate_bar_bg := Panel.new()
	gate_bar_bg.position = Vector2(646, 16)
	gate_bar_bg.size = Vector2(190, 16)
	gate_bar_bg.add_theme_stylebox_override("panel", UIStyle.flat(Color("#1c2a22"), 8, UIStyle.COL_BORDER, 1))
	bar.add_child(gate_bar_bg)

	gate_bar_fill = Panel.new()
	gate_bar_fill.position = Vector2(648, 18)
	gate_bar_fill.size = Vector2(186, 12)
	var fill_sb := UIStyle.flat(UIStyle.COL_ACCENT, 6)
	gate_bar_fill.add_theme_stylebox_override("panel", fill_sb)
	gate_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(gate_bar_fill)

	gate_hp_label = Label.new()
	gate_hp_label.position = Vector2(846, 13)
	gate_hp_label.add_theme_font_size_override("font_size", 14)
	gate_hp_label.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	bar.add_child(gate_hp_label)

	back_btn = Button.new()
	back_btn.text = "返回选择"
	back_btn.position = Vector2(14, 520)
	back_btn.size = Vector2(100, 30)
	back_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(back_btn, UIStyle.COL_PANEL_LIGHT, Color("#2b4c3c"), Color("#132019"), UIStyle.COL_TEXT, 13, 5)
	back_btn.pressed.connect(_on_back_pressed)
	UIStyle.add_button_sfx(back_btn, sfx)
	bar.add_child(back_btn)

func _build_bottom() -> void:
	var bg_strip := Panel.new()
	bg_strip.position = Vector2(0, 560)
	bg_strip.size = Vector2(1200, 200)
	bg_strip.add_theme_stylebox_override("panel", UIStyle.flat(Color("#0b1511"), 0, UIStyle.COL_BORDER, 0))
	bg_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_strip)
	var panel := Control.new()
	panel.position = Vector2.ZERO
	panel.size = Vector2(1200, 760)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)

	unit_bar_title = Label.new()
	unit_bar_title.text = ("关卡模式：兵种已锁定 · 在本知识点答对 %d 题通关" % level_required) if level_mode else "出兵兵种（点击切换 · 答对一题派出 1 个）"
	unit_bar_title.position = Vector2(16, 568)
	unit_bar_title.add_theme_font_size_override("font_size", 13)
	unit_bar_title.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	panel.add_child(unit_bar_title)

	var idx := 0
	for u in GrammarData.UNITS:
		var uid := String(u["id"])
		var btn := Button.new()
		btn.position = Vector2(16 + idx * 116, 590)
		btn.size = Vector2(110, 152)
		btn.custom_minimum_size = Vector2(110, 152)
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = ""
		UIStyle.style_button(btn, Color("#1a2a22"), Color("#2c4a3a"), Color("#122018"), UIStyle.COL_TEXT, 15, 12)
		btn.pressed.connect(_on_unit_pressed.bind(uid))
		UIStyle.add_button_sfx(btn, sfx)
		panel.add_child(btn)
		unit_buttons[uid] = btn

		var vb := VBoxContainer.new()
		vb.position = Vector2(5, 5)
		vb.size = Vector2(100, 142)
		vb.add_theme_constant_override("separation", 2)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(vb)

		var icon := TextureRect.new()
		icon.texture = _get_tex(String(u["back"]))
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(0, 60)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(icon)

		var nm := Label.new()
		nm.text = String(u["name"])
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.add_theme_font_size_override("font_size", 16)
		nm.add_theme_color_override("font_color", UIStyle.COL_TEXT)
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(nm)

		var role := Label.new()
		role.text = "%s · %s" % [String(u["role"]), "选择" if String(u["qtype"]) == "choice" else "填空"]
		role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		role.add_theme_font_size_override("font_size", 11)
		role.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
		role.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(role)

		var hint := Label.new()
		hint.text = String(u["hint"])
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.add_theme_font_size_override("font_size", 10)
		hint.add_theme_color_override("font_color", UIStyle.COL_MUTED)
		hint.custom_minimum_size = Vector2(0, 28)
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(hint)
		idx += 1

	q_panel = Panel.new()
	q_panel.position = Vector2(602, 530)
	q_panel.size = Vector2(582, 220)
	q_panel.add_theme_stylebox_override("panel", UIStyle.flat(UIStyle.COL_PANEL, 14, UIStyle.COL_BORDER, 1))
	panel.add_child(q_panel)

	q_topic_label = Label.new()
	q_topic_label.position = Vector2(16, 8)
	q_topic_label.add_theme_font_size_override("font_size", 14)
	q_topic_label.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
	q_panel.add_child(q_topic_label)

	q_meta_label = Label.new()
	q_meta_label.position = Vector2(300, 9)
	q_meta_label.size = Vector2(156, 20)
	q_meta_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	q_meta_label.add_theme_font_size_override("font_size", 12)
	q_meta_label.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	q_panel.add_child(q_meta_label)
	notes_btn = Button.new()
	notes_btn.text = "过关秘籍"
	notes_btn.position = Vector2(464, 5)
	notes_btn.size = Vector2(106, 28)
	notes_btn.focus_mode = Control.FOCUS_NONE
	notes_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UIStyle.style_button(notes_btn, Color("#243a30"), Color("#335345"), Color("#18271f"), UIStyle.COL_ACCENT, 13, 8)
	UIStyle.add_button_sfx(notes_btn, sfx)
	notes_btn.pressed.connect(_on_notes_pressed)
	q_panel.add_child(notes_btn)

	q_stem_label = Label.new()
	q_stem_label.position = Vector2(16, 32)
	q_stem_label.size = Vector2(550, 54)
	q_stem_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q_stem_label.add_theme_font_size_override("font_size", 17)
	q_stem_label.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	q_stem_label.clip_text = true
	q_panel.add_child(q_stem_label)

	answer_area = Control.new()
	answer_area.position = Vector2(16, 90)
	answer_area.size = Vector2(550, 118)
	answer_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q_panel.add_child(answer_area)

	q_feedback_label = Label.new()
	q_feedback_label.position = Vector2(16, 8)
	q_feedback_label.size = Vector2(550, 22)
	q_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	q_feedback_label.add_theme_font_size_override("font_size", 14)
	q_feedback_label.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
	q_feedback_label.modulate = Color(1, 1, 1, 0)
	q_panel.add_child(q_feedback_label)

func _build_wrong_modal() -> void:
	wrong_overlay = Control.new()
	wrong_overlay.size = Vector2(1200, 760)
	wrong_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	wrong_overlay.z_index = 4000
	wrong_overlay.visible = false
	add_child(wrong_overlay)

	var dim := ColorRect.new()
	dim.color = Color("#0b1612")
	dim.size = Vector2(1200, 760)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	wrong_overlay.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(260, 180)
	panel.size = Vector2(680, 400)
	panel.add_theme_stylebox_override("panel", UIStyle.flat(UIStyle.COL_PANEL, 16, UIStyle.COL_GOLD, 2))
	wrong_overlay.add_child(panel)

	var title := Label.new()
	title.text = "答错了 · 先记住这个语法点"
	title.position = Vector2(30, 22)
	title.size = Vector2(620, 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", UIStyle.COL_DANGER)
	panel.add_child(title)

	wrong_answer_label = Label.new()
	wrong_answer_label.position = Vector2(30, 66)
	wrong_answer_label.size = Vector2(620, 40)
	wrong_answer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wrong_answer_label.add_theme_font_size_override("font_size", 24)
	wrong_answer_label.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
	panel.add_child(wrong_answer_label)

	wrong_explain_label = Label.new()
	wrong_explain_label.position = Vector2(40, 112)
	wrong_explain_label.size = Vector2(600, 200)
	wrong_explain_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wrong_explain_label.add_theme_font_size_override("font_size", 16)
	wrong_explain_label.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	panel.add_child(wrong_explain_label)

	wrong_continue_btn = Button.new()
	wrong_continue_btn.text = "记住了 · 继续"
	wrong_continue_btn.position = Vector2(250, 330)
	wrong_continue_btn.size = Vector2(180, 46)
	wrong_continue_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(wrong_continue_btn, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 20, 10)
	wrong_continue_btn.pressed.connect(_on_wrong_continue)
	UIStyle.add_button_sfx(wrong_continue_btn, sfx)
	panel.add_child(wrong_continue_btn)

func _build_gameover_modal() -> void:
	gameover_overlay = Control.new()
	gameover_overlay.size = Vector2(1200, 760)
	gameover_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	gameover_overlay.z_index = 4000
	gameover_overlay.visible = false
	add_child(gameover_overlay)

	var dim := ColorRect.new()
	dim.color = Color("#0b1612")
	dim.size = Vector2(1200, 760)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	gameover_overlay.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(300, 210)
	panel.size = Vector2(600, 330)
	panel.add_theme_stylebox_override("panel", UIStyle.flat(UIStyle.COL_PANEL, 16, UIStyle.COL_DANGER, 2))
	gameover_overlay.add_child(panel)

	var title := Label.new()
	title.text = "防线失守"
	title.position = Vector2(30, 26)
	title.size = Vector2(540, 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", UIStyle.COL_DANGER)
	panel.add_child(title)

	gameover_stats_label = Label.new()
	gameover_stats_label.position = Vector2(30, 92)
	gameover_stats_label.size = Vector2(540, 90)
	gameover_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gameover_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gameover_stats_label.add_theme_font_size_override("font_size", 19)
	gameover_stats_label.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	panel.add_child(gameover_stats_label)

	var again := Button.new()
	again.text = "再来一局"
	again.position = Vector2(80, 236)
	again.size = Vector2(200, 52)
	again.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(again, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 22, 10)
	again.pressed.connect(_on_again_pressed)
	UIStyle.add_button_sfx(again, sfx)
	panel.add_child(again)

	var back := Button.new()
	back.text = "返回选择"
	back.position = Vector2(320, 236)
	back.size = Vector2(200, 52)
	back.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(back, Color("#1f3a2d"), Color("#2c5541"), Color("#152820"), UIStyle.COL_TEXT, 22, 10)
	back.pressed.connect(_on_back_pressed)
	UIStyle.add_button_sfx(back, sfx)
	panel.add_child(back)

func _build_level_modal() -> void:
	level_overlay = Control.new()
	level_overlay.size = Vector2(1200, 760)
	level_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	level_overlay.z_index = 4000
	level_overlay.visible = false
	add_child(level_overlay)

	var dim := ColorRect.new()
	dim.color = Color("#0b1612")
	dim.size = Vector2(1200, 760)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	level_overlay.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(270, 180)
	panel.size = Vector2(660, 390)
	panel.add_theme_stylebox_override("panel", UIStyle.flat(UIStyle.COL_PANEL, 16, UIStyle.COL_ACCENT, 2))
	level_overlay.add_child(panel)

	var title := Label.new()
	title.text = "关卡通过"
	title.position = Vector2(30, 26)
	title.size = Vector2(600, 48)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
	panel.add_child(title)

	var sub := Label.new()
	sub.text = "已点亮知识图鉴 · 该知识点的掌握度已更新"
	sub.position = Vector2(30, 80)
	sub.size = Vector2(600, 24)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	panel.add_child(sub)

	level_stats_label = Label.new()
	level_stats_label.position = Vector2(40, 122)
	level_stats_label.size = Vector2(580, 120)
	level_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	level_stats_label.add_theme_font_size_override("font_size", 18)
	level_stats_label.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	panel.add_child(level_stats_label)

	var back := Button.new()
	back.text = "返回路线"
	back.position = Vector2(52, 296)
	back.size = Vector2(170, 52)
	back.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(back, Color("#1f3a2d"), Color("#2c5541"), Color("#152820"), UIStyle.COL_TEXT, 18, 10)
	back.pressed.connect(_on_level_back_pressed)
	UIStyle.add_button_sfx(back, sfx)
	panel.add_child(back)

	var again := Button.new()
	again.text = "再刷一次"
	again.position = Vector2(245, 296)
	again.size = Vector2(170, 52)
	again.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(again, Color("#1f3a2d"), Color("#2c5541"), Color("#152820"), UIStyle.COL_TEXT, 18, 10)
	again.pressed.connect(_on_level_again_pressed)
	UIStyle.add_button_sfx(again, sfx)
	panel.add_child(again)

	level_next_btn = Button.new()
	level_next_btn.text = "下一关"
	level_next_btn.position = Vector2(438, 296)
	level_next_btn.size = Vector2(170, 52)
	level_next_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(level_next_btn, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 18, 10)
	level_next_btn.pressed.connect(_on_level_next_pressed)
	UIStyle.add_button_sfx(level_next_btn, sfx)
	panel.add_child(level_next_btn)

func _build_notes_modal() -> void:
	notes_overlay = Control.new()
	notes_overlay.size = Vector2(1200, 760)
	notes_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	notes_overlay.z_index = 4000
	notes_overlay.visible = false
	add_child(notes_overlay)
	var dim := ColorRect.new()
	dim.color = Color("#0b1612")
	dim.size = Vector2(1200, 760)
	notes_overlay.add_child(dim)
	var panel := Panel.new()
	panel.position = Vector2(150, 80)
	panel.size = Vector2(900, 600)
	panel.add_theme_stylebox_override("panel", UIStyle.flat(UIStyle.COL_PANEL, 16, UIStyle.COL_ACCENT, 2))
	notes_overlay.add_child(panel)
	notes_title = Label.new()
	notes_title.position = Vector2(36, 22)
	notes_title.size = Vector2(760, 36)
	notes_title.add_theme_font_size_override("font_size", 26)
	notes_title.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
	panel.add_child(notes_title)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(36, 72)
	scroll.size = Vector2(828, 416)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	notes_body = Label.new()
	notes_body.custom_minimum_size = Vector2(800, 0)
	notes_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notes_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notes_body.add_theme_font_size_override("font_size", 16)
	notes_body.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	notes_body.add_theme_constant_override("line_spacing", 6)
	scroll.add_child(notes_body)
	var close_btn := Button.new()
	close_btn.text = "记住了 · 继续"
	close_btn.position = Vector2(360, 512)
	close_btn.size = Vector2(180, 52)
	close_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(close_btn, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 18, 10)
	UIStyle.add_button_sfx(close_btn, sfx)
	close_btn.pressed.connect(_on_notes_close_pressed)
	panel.add_child(close_btn)

func _refresh_notes(q: Dictionary) -> void:
	if level_mode and not level_node.is_empty():
		notes_data = GrammarNotes.note_for_node(level_scope, level_node_id)
	elif not q.is_empty():
		notes_data = GrammarNotes.note_for_topic(String(q.get("scope", "")), String(q.get("topic", "")))
	else:
		notes_data = {}

func _on_notes_pressed() -> void:
	if notes_overlay.visible or notes_data.is_empty():
		return
	sfx.play("click")
	var tips := String(notes_data.get("tip", ""))
	if tips == "":
		tips = "请结合下面的例题和解析，总结该知识点的语法规则。"
	var text := "【考点】\n%s\n\n【核心规则】\n%s\n\n【例题】\n" % ["、".join(PackedStringArray(Array(notes_data.get("topics", [])))), tips]
	var i := 1
	for ex in Array(notes_data.get("examples", [])):
		text += "%d. %s\n答案：%s\n解析：%s\n\n" % [i, String(ex.get("stem", "")), String(ex.get("answer", "")), String(ex.get("explain", ""))]
		i += 1
	notes_title.text = "过关秘籍 · %s" % String(notes_data.get("title", ""))
	notes_body.text = text
	notes_overlay.visible = true
	paused = true

func _on_notes_close_pressed() -> void:
	sfx.play("click")
	notes_overlay.visible = false
	if not battle_over and not explaining:
		paused = false

func _get_tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[path]

func _update_hud() -> void:
	hud_info.text = "人族 · %s%s" % [String(GrammarData.DIFFICULTY_LABELS.get(difficulty, difficulty)), " · 关卡" if level_mode else ""]
	wave_label.text = "第 %d 波" % wave
	kills_label.text = "击杀 %d" % kills
	correct_label.text = "答对 %d" % correct_count
	gate_hp_label.text = "%d / %d" % [int(ceil(gate_hp)), int(MAX_GATE_HP)]
	var ratio := clampf(gate_hp / MAX_GATE_HP, 0.0, 1.0)
	gate_bar_fill.size.x = maxf(0.0, 186.0 * ratio)
	var col := UIStyle.COL_ACCENT if ratio > 0.5 else (UIStyle.COL_GOLD if ratio > 0.25 else UIStyle.COL_DANGER)
	gate_bar_fill.add_theme_stylebox_override("panel", UIStyle.flat(col, 6))

func _update_unit_buttons() -> void:
	for u in GrammarData.UNITS:
		var uid := String(u["id"])
		var btn: Button = unit_buttons.get(uid)
		if btn == null:
			continue
		var scope_ok: bool = GrammarData.unit_enabled(uid, enabled_scopes)
		var scope_enabled: bool = scope_ok and not level_mode
		btn.disabled = not scope_enabled
		btn.tooltip_text = String(u["hint"]) if scope_ok else "未在入口选择该语法范围"
		if level_mode and scope_ok:
			btn.tooltip_text = "关卡模式已锁定兵种"
		var selected := uid == selected_unit and scope_ok
		var bg := Color("#24463a") if selected else Color("#1a2a22")
		var hover := Color("#2f5a48") if selected else Color("#2c4a3a")
		var pressed := Color("#173026")
		var border := UIStyle.COL_ACCENT if selected else (UIStyle.COL_BORDER if scope_enabled else Color("#1e2a24"))
		var border_w := 2 if selected else 1
		for state in ["normal", "hover", "pressed", "focus"]:
			btn.add_theme_stylebox_override(state, UIStyle.flat(bg if state == "normal" else (hover if state == "hover" else pressed), 12, border, border_w))
		if not scope_enabled:
			btn.add_theme_stylebox_override("disabled", UIStyle.flat(Color("#121c17"), 12, Color("#1e2a24"), 1))
		btn.modulate = Color(1, 1, 1, 1.0 if (scope_enabled or (level_mode and scope_ok)) else 0.45)

# ============================================================ 题目逻辑
func _load_question() -> void:
	if battle_over:
		return
	q_answered = false
	var unit := GrammarData.unit_by_id(selected_unit)
	if unit.is_empty():
		return
	var unit_scopes: Array = GrammarData.scopes_for_unit(selected_unit, enabled_scopes)
	var topic_filter: Array = level_topic_filter if level_mode else []
	var q := LearnData.take_due_grammar(unit_scopes, String(unit["qtype"]), used_question_ids, topic_filter)
	var is_review := not q.is_empty()
	if is_review:
		used_question_ids.append(String(q.get("id", "")))
	else:
		q = GrammarData.pick_question(unit_scopes, String(unit["qtype"]), difficulty, used_question_ids, topic_filter)
	current_q = q
	question_no += 1
	if q.is_empty():
		q_topic_label.text = "题库为空"
		q_meta_label.text = ""
		q_stem_label.text = "当前语法范围没有可用题目，请返回选择其他范围。"
		return
	if level_mode:
		q_topic_label.text = "关卡 · %s · 第 %d 题" % [String(level_node.get("title", "")), question_no]
		q_meta_label.text = "已答对 %d/%d · %s派出%s" % [level_progress, level_required, ("错题复习 · " if is_review else ""), String(unit["name"])]
	else:
		q_topic_label.text = "%s · 第 %d 题" % [GrammarData.scope_title(String(q.get("scope", ""))), question_no]
		q_meta_label.text = "%s · %s派出%s" % ["选择题" if String(unit["qtype"]) == "choice" else "填空题", ("错题复习 · " if is_review else ""), String(unit["name"])]
	q_stem_label.text = String(q.get("stem", ""))
	_refresh_notes(q)
	for c in answer_area.get_children():
		c.queue_free()
	option_buttons.clear()
	fill_input = null
	fill_submit = null
	if String(q.get("type", "")) == "choice":
		_build_choice_area(q)
	else:
		_build_fill_area()

func _build_choice_area(q: Dictionary) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2.ZERO
	grid.size = Vector2(550, 88)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	answer_area.add_child(grid)
	var opts: Array = q.get("options", [])
	for i in opts.size():
		var btn := Button.new()
		btn.text = "%s. %s" % [String.chr(65 + i), String(opts[i])]
		btn.custom_minimum_size = Vector2(270, 39)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UIStyle.style_button(btn, Color("#1f3a2d"), Color("#2c5541"), Color("#152820"), UIStyle.COL_TEXT, 14, 8)
		btn.pressed.connect(_on_option_pressed.bind(i))
		UIStyle.add_button_sfx(btn, sfx)
		grid.add_child(btn)
		option_buttons.append(btn)

func _build_fill_area() -> void:
	var hb := HBoxContainer.new()
	hb.position = Vector2(0, 12)
	hb.size = Vector2(550, 46)
	hb.add_theme_constant_override("separation", 10)
	answer_area.add_child(hb)
	fill_input = LineEdit.new()
	fill_input.placeholder_text = "输入答案，回车提交"
	fill_input.custom_minimum_size = Vector2(0, 44)
	fill_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill_input.add_theme_font_size_override("font_size", 18)
	fill_input.add_theme_stylebox_override("normal", UIStyle.flat(Color("#0e1a15"), 10, UIStyle.COL_BORDER, 1))
	fill_input.add_theme_stylebox_override("focus", UIStyle.flat(Color("#0e1a15"), 10, UIStyle.COL_ACCENT, 2))
	fill_input.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	fill_input.add_theme_color_override("font_placeholder_color", UIStyle.COL_MUTED)
	fill_input.text_submitted.connect(_on_fill_submitted)
	hb.add_child(fill_input)
	fill_submit = Button.new()
	fill_submit.text = "提交"
	fill_submit.custom_minimum_size = Vector2(96, 44)
	fill_submit.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(fill_submit, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 18, 9)
	fill_submit.pressed.connect(_on_fill_submit_pressed)
	UIStyle.add_button_sfx(fill_submit, sfx)
	hb.add_child(fill_submit)
	fill_input.grab_focus.call_deferred()

func _on_option_pressed(idx: int) -> void:
	if q_answered or explaining or battle_over:
		return
	q_answered = true
	for b in option_buttons:
		b.disabled = true
	var ok := idx == int(current_q.get("answer", -1))
	_handle_answer(ok)

func _on_fill_submitted(text: String) -> void:
	_submit_fill(text)

func _on_fill_submit_pressed() -> void:
	var text := fill_input.text if fill_input != null else ""
	_submit_fill(text)

func _submit_fill(text: String) -> void:
	if q_answered or explaining or battle_over:
		return
	q_answered = true
	if fill_input != null:
		fill_input.editable = false
	if fill_submit != null:
		fill_submit.disabled = true
	var ok := GrammarData.is_answer_correct(current_q, text)
	_handle_answer(ok)

func _handle_answer(ok: bool) -> void:
	LearnData.record_grammar(current_q, ok)
	if ok:
		correct_count += 1
		_update_hud()
		sfx.play("correct", 0.04)
		_spawn_ally(selected_unit)
		UIStyle.pulse(q_panel, 1.012, 0.16)
		if level_mode:
			level_progress += 1
			if level_progress >= level_required:
				_on_level_cleared()
				return
		_after_correct()
	else:
		wrong_count += 1
		sfx.play("wrong", 0.04)
		_show_wrong_modal()

func _after_correct() -> void:
	await get_tree().create_timer(0.22).timeout
	if battle_over or explaining:
		return
	_load_question()

func _show_wrong_modal() -> void:
	explaining = true
	paused = true
	var q := current_q
	var ans_text := ""
	if String(q.get("type", "")) == "choice":
		var ans := int(q.get("answer", 0))
		var opts: Array = q.get("options", [])
		if ans >= 0 and ans < opts.size():
			ans_text = "%s. %s" % [String.chr(65 + ans), String(opts[ans])]
	else:
		ans_text = String(q.get("answer", ""))
	wrong_answer_label.text = "正确答案：%s" % ans_text
	wrong_explain_label.text = "题目：%s\n\n解析：%s" % [String(q.get("stem", "")).replace("\n", " "), String(q.get("explain", ""))]
	wrong_overlay.visible = true

func _on_wrong_continue() -> void:
	wrong_overlay.visible = false
	explaining = false
	paused = false
	q_answered = false
	_load_question()

func _on_unit_pressed(uid: String) -> void:
	if battle_over or explaining or level_mode:
		return
	if not GrammarData.unit_enabled(uid, enabled_scopes):
		return
	if selected_unit == uid:
		return
	selected_unit = uid
	_update_unit_buttons()
	_load_question()

# ============================================================ 单位生成与战斗
func _depth_scale(y: float) -> float:
	var t := clampf((y - 70.0) / (GATE_Y - 70.0), 0.0, 1.0)
	return lerpf(SCALE_TOP, SCALE_BOTTOM, t)

func _make_visual(tex_path: String, body_size: Vector2, is_ally: bool, hp: float, flying: bool) -> Node2D:
	var v := FighterVisual.new()
	v.texture = _get_tex(tex_path)
	v.body_size = body_size
	v.is_ally = is_ally
	v.hp = hp
	v.max_hp = hp
	v.flying = flying
	stage.add_child(v)
	return v

func _make_ally(unit_id: String) -> Dictionary:
	var u := GrammarData.unit_by_id(unit_id)
	var hp := float(u.get("hp", 20.0))
	var e := {
		"side": "ally", "id": unit_id, "name": String(u.get("name", unit_id)),
		"role": String(u.get("role", "近战")), "role_key": String(u.get("role_key", "melee")),
		"hp": hp, "max_hp": hp, "atk": float(u.get("atk", 0.0)), "range": float(u.get("range", 42.0)),
		"interval": float(u.get("interval", 1.0)), "speed": float(u.get("speed", 44.0)),
		"shot": "", "cooldown": randf_range(0.15, 0.6), "skill": u, "dying": false,
		"pos": Vector2(randf_range(340.0, 860.0), ALLY_SPAWN_Y + randf_range(-8.0, 4.0)),
		"atk_mult": 1.0, "debuff_t": 0.0, "dot_t": 0.0, "dot_dps": 0.0,
		"body": Vector2(54, 68), "flying": false, "node": null, "seed": randf() * TAU,
	}
	e["node"] = _make_visual(String(u.get("tex", u.get("back", ""))), e["body"], true, hp, false)
	return e

func _make_enemy(cfg: Dictionary) -> Dictionary:
	var mid := String(cfg.get("id", "grunt"))
	var base := {}
	for m in GrammarData.MONSTERS:
		if String(m["id"]) == mid:
			base = m
			break
	if base.is_empty():
		base = GrammarData.MONSTERS[0]
	var hp := float(base.get("hp", 8.0)) * diff_hp * (1.0 + 0.06 * float(max(0, wave - 1)))
	var e := {
		"side": "enemy", "id": mid, "name": String(base.get("name", mid)),
		"role": String(base.get("role", "melee")), "role_key": String(base.get("role", "melee")),
		"hp": hp, "max_hp": hp, "atk": float(base.get("atk", 2.0)) * diff_atk,
		"range": float(base.get("range", 38.0)), "interval": float(base.get("interval", 1.1)),
		"speed": float(base.get("speed", 28.0)) * diff_speed, "shot": String(base.get("shot", "none")),
		"cooldown": randf_range(0.2, 0.9), "skill": base, "dying": false,
		"pos": Vector2(float(cfg.get("x", 600.0)), float(cfg.get("y", MONSTER_SPAWN_Y))),
		"atk_mult": 1.0, "debuff_t": 0.0, "dot_t": 0.0, "dot_dps": 0.0,
		"body": Vector2(70, 70) if mid == "ogre" else Vector2(58, 58),
		"flying": bool(base.get("fly", false)), "node": null, "seed": randf() * TAU,
	}
	e["node"] = _make_visual(String(base.get("tex", "")), e["body"], false, hp, e["flying"])
	e["node"].modulate = Color(1, 1, 1, 0)
	var tw := create_tween()
	tw.tween_property(e["node"], "modulate", Color.WHITE, 0.25)
	return e

func _spawn_ally(unit_id: String) -> void:
	var e := _make_ally(unit_id)
	allies.append(e)
	_spawn_fx(e.pos, "spawn", Color("#9be564"), 0.42)
	sfx.play("spawn", 0.1)
	_popup_text("+1 %s" % String(e["name"]), e.pos + Vector2(0, -46), Color("#9be564"))
	_update_entity_visual(e)

func _spawn_enemy(cfg: Dictionary) -> void:
	var e := _make_enemy(cfg)
	enemies.append(e)
	_update_entity_visual(e)

func _update_waves(delta: float) -> void:
	if not spawn_queue.is_empty():
		spawn_timer -= delta
		if spawn_timer <= 0.0:
			var cfg: Dictionary = spawn_queue.pop_front()
			_spawn_enemy(cfg)
			spawn_timer = diff_spawn_gap
			if spawn_queue.is_empty():
				wave_timer = maxf(6.0, _answer_time_seconds() * diff_wave_gap)
		return
	wave_timer -= delta
	if wave_timer <= 0.0:
		_start_wave()

func _start_wave() -> void:
	wave += 1
	_update_hud()
	var count := 2 + int(float(wave) * 0.5)
	if wave % 3 == 0:
		count += 1
	var kinds := ["grunt", "grunt", "troll", "ghoul", "ghoul", "gargoyle", "necromancer"]
	spawn_queue.clear()
	for i in count:
		var mid: String = kinds[randi() % kinds.size()]
		if wave % 3 == 0 and i == 0:
			mid = "ogre"
		elif wave >= 5 and randf() < 0.08:
			mid = "ogre"
		var x := 70.0 + 1060.0 * (float(i) + randf_range(0.15, 0.85)) / float(count)
		spawn_queue.append({
			"id": mid,
			"x": clampf(x + randf_range(-30.0, 30.0), 50.0, 1150.0),
			"y": randf_range(58.0, 108.0),
		})
	spawn_timer = 0.25

func _process(delta: float) -> void:
	if battle_over:
		return
	if paused or explaining:
		_update_all_visuals()
		return
	_update_status(delta)
	_update_waves(delta)
	_update_entities(delta)
	_resolve_overlap()
	_update_all_visuals()
	_cleanup_dead()

func _update_status(delta: float) -> void:
	for e in allies + enemies:
		if e["dying"]:
			continue
		if e["debuff_t"] > 0.0:
			e["debuff_t"] = float(e["debuff_t"]) - delta
			if e["debuff_t"] <= 0.0:
				e["debuff_t"] = 0.0
				e["atk_mult"] = 1.0
		if e["dot_t"] > 0.0:
			e["dot_t"] = float(e["dot_t"]) - delta
			e["hp"] = float(e["hp"]) - float(e["dot_dps"]) * delta
			if e["hp"] <= 0.0:
				_kill_entity(e)

func _update_entities(delta: float) -> void:
	for e in allies:
		if not e["dying"]:
			_update_ally(e, delta)
	for e in enemies:
		if not e["dying"]:
			_update_enemy(e, delta)

func _nearest_enemy(from: Vector2) -> Dictionary:
	var best := {}
	var best_d := 1e9
	for o in enemies:
		if o["dying"]:
			continue
		var d := from.distance_to(o["pos"])
		if d < best_d:
			best_d = d
			best = o
	return best

func _nearest_ally(from: Vector2) -> Dictionary:
	var best := {}
	var best_d := 1e9
	for o in allies:
		if o["dying"]:
			continue
		var d := from.distance_to(o["pos"])
		if d < best_d:
			best_d = d
			best = o
	return best

func _lowest_hp_ally(center: Dictionary) -> Dictionary:
	var best := {}
	var best_ratio := 1.01
	for o in allies:
		if o["dying"] or o["hp"] >= o["max_hp"]:
			continue
		if center["pos"].distance_to(o["pos"]) > float(center["range"]):
			continue
		var ratio := float(o["hp"]) / float(o["max_hp"])
		if ratio < best_ratio:
			best_ratio = ratio
			best = o
	return best

func _move_toward(e: Dictionary, target_pos: Vector2, speed_mult: float, delta: float) -> void:
	var dir: Vector2 = target_pos - e["pos"]
	var dist: float = dir.length()
	if dist < 0.01:
		return
	var step := float(e["speed"]) * speed_mult * delta
	e["pos"] = e["pos"] + dir / dist * minf(step, dist)
	e["pos"] = Vector2(clampf(e["pos"].x, 36.0, 1164.0), clampf(e["pos"].y, 56.0, GATE_Y))

func _update_ally(e: Dictionary, delta: float) -> void:
	e["cooldown"] = maxf(0.0, float(e["cooldown"]) - delta)
	if String(e["role_key"]) == "healer":
		var hurt := _lowest_hp_ally(e)
		var enemy := _nearest_enemy(e["pos"])
		if not hurt.is_empty() and float(e["cooldown"]) <= 0.0:
			_heal_ally(e, hurt)
			e["cooldown"] = float(e["interval"])
		elif not enemy.is_empty() and float(e["cooldown"]) <= 0.0 and e["pos"].distance_to(enemy["pos"]) <= float(e["range"]) * 0.85:
			_ally_attack(e, enemy)
			e["cooldown"] = float(e["interval"])
		if not enemy.is_empty():
			var d: float = e["pos"].distance_to(enemy["pos"])
			if d > float(e["range"]) * 0.85:
				_move_toward(e, enemy["pos"], 0.85, delta)
			elif not hurt.is_empty():
				_move_toward(e, hurt["pos"], 0.8, delta)
		elif e["pos"].y > 190.0:
			e["pos"] = e["pos"] + Vector2(0, -float(e["speed"]) * 0.55 * delta)
		return
	var enemy := _nearest_enemy(e["pos"])
	if enemy.is_empty():
		if e["pos"].y > 170.0:
			e["pos"] = e["pos"] + Vector2(0, -float(e["speed"]) * 0.6 * delta)
		return
	var d: float = e["pos"].distance_to(enemy["pos"])
	if d > float(e["range"]):
		var bias := Vector2(sin(float(e["seed"]) * 2.1), cos(float(e["seed"]) * 1.7)) * 14.0
		_move_toward(e, enemy["pos"] + bias, 1.0, delta)
	elif float(e["cooldown"]) <= 0.0:
		_ally_attack(e, enemy)
		e["cooldown"] = float(e["interval"])

func _update_enemy(e: Dictionary, delta: float) -> void:
	e["cooldown"] = maxf(0.0, float(e["cooldown"]) - delta)
	var ally := _nearest_ally(e["pos"])
	if not ally.is_empty():
		var d: float = e["pos"].distance_to(ally["pos"])
		if d > float(e["range"]):
			var bias := Vector2(sin(float(e["seed"]) * 1.9), cos(float(e["seed"]) * 1.3)) * 12.0
			_move_toward(e, ally["pos"] + bias, 1.0, delta)
		elif float(e["cooldown"]) <= 0.0:
			_enemy_attack(e, ally)
			e["cooldown"] = float(e["interval"])
		return
	if e["pos"].y < GATE_Y:
		e["pos"] = e["pos"] + Vector2(0, float(e["speed"]) * delta)
	elif float(e["cooldown"]) <= 0.0:
		_attack_gate(e)
		e["cooldown"] = float(e["interval"]) * 1.25

func _resolve_overlap() -> void:
	for group in [allies, enemies]:
		var n: int = group.size()
		for i in n:
			if group[i]["dying"]:
				continue
			for j in range(i + 1, n):
				if group[j]["dying"]:
					continue
				var a: Vector2 = group[i]["pos"]
				var b: Vector2 = group[j]["pos"]
				var diff: Vector2 = b - a
				var d: float = diff.length()
				var min_d := 34.0
				if d < min_d and d > 0.01:
					var push: Vector2 = diff / d * (min_d - d) * 0.5
					group[i]["pos"] = Vector2(clampf(a.x - push.x, 36.0, 1164.0), clampf(a.y - push.y, 56.0, GATE_Y))
					group[j]["pos"] = Vector2(clampf(b.x + push.x, 36.0, 1164.0), clampf(b.y + push.y, 56.0, GATE_Y))

func _ally_attack(e: Dictionary, target: Dictionary) -> void:
	var dmg := float(e["atk"]) * float(e["atk_mult"])
	match String(e["role_key"]):
		"ranged":
			_shoot(e["pos"], target, "arrow", Color("#e6d9b0"), _on_hit.bind(e, target, dmg))
		"debuff":
			_shoot(e["pos"], target, "orb_purple", Color("#b48cff"), _on_hit.bind(e, target, dmg, "debuff"))
		"curse":
			_shoot(e["pos"], target, "curse", Color("#6dffb0"), _on_hit.bind(e, target, dmg, "curse"))
		"healer":
			_shoot(e["pos"], target, "holy", Color("#ffe08a"), _on_hit.bind(e, target, dmg))
		_:
			_spawn_fx(e["pos"].lerp(target["pos"], 0.5), "slash", Color("#f4e7a8"), 0.18, target["pos"] - e["pos"])
			sfx.play("hurt", 0.2)
			_hit_target(target, dmg)

func _enemy_attack(e: Dictionary, target: Dictionary) -> void:
	var dmg := float(e["atk"]) * float(e["atk_mult"])
	match String(e["shot"]):
		"spear":
			_shoot(e["pos"], target, "spear", Color("#d9c9a0"), _on_hit.bind(e, target, dmg))
		"orb":
			_shoot(e["pos"], target, "orb_green", Color("#8affc8"), _on_hit.bind(e, target, dmg))
		_:
			_spawn_fx(e["pos"].lerp(target["pos"], 0.5), "slash", Color("#ffb0a0"), 0.18, target["pos"] - e["pos"])
			_hit_target(target, dmg)

func _on_hit(_shooter: Dictionary, target: Dictionary, dmg: float, effect: String = "") -> void:
	if target["dying"]:
		return
	_hit_target(target, dmg)
	if effect != "" and not target["dying"]:
		if effect == "debuff":
			_apply_debuff(target)
		elif effect == "curse":
			_apply_curse(target)

func _hit_target(target: Dictionary, dmg: float) -> void:
	if target["dying"]:
		return
	target["hp"] = float(target["hp"]) - dmg
	_flash_entity(target, Color(1.55, 1.45, 1.65))
	_spawn_fx(target["pos"], "hit", Color("#c9a2ff"), 0.22)
	if float(target["hp"]) <= 0.0:
		_kill_entity(target)

func _apply_debuff(target: Dictionary) -> void:
	target["debuff_t"] = 4.0
	target["atk_mult"] = minf(float(target["atk_mult"]), 0.55)
	_popup_text("削弱", target["pos"] + Vector2(0, -44), Color("#c9a2ff"))

func _apply_curse(target: Dictionary) -> void:
	target["dot_t"] = 4.0
	target["dot_dps"] = 1.5
	_popup_text("诅咒", target["pos"] + Vector2(0, -44), Color("#6dffb0"))

func _heal_ally(e: Dictionary, target: Dictionary) -> void:
	var amt := float(e["skill"].get("heal", 6.0))
	target["hp"] = minf(float(target["max_hp"]), float(target["hp"]) + amt)
	if target["node"] != null and is_instance_valid(target["node"]):
		target["node"].hp = float(target["hp"])
	_popup_text("+%d" % int(amt), target["pos"] + Vector2(0, -44), Color("#9be564"))
	_spawn_fx(target["pos"] + Vector2(0, -12), "heal", Color("#9be564"), 0.4)
	sfx.play("select", 0.1)

func _shoot(from: Vector2, target: Dictionary, style: String, tint: Color, on_hit: Callable) -> void:
	var node := ShotVisual.new()
	node.style = style
	node.tint = tint
	node.direction = target["pos"] - from
	node.position = from
	stage.add_child(node)
	var to: Vector2 = target["pos"]
	var dur := clampf(from.distance_to(to) / 520.0, 0.1, 0.85)
	var tw := create_tween()
	tw.tween_method(func(p: Vector2) -> void:
		if is_instance_valid(node):
			node.position = p
	, from, to, dur)
	tw.tween_callback(func() -> void:
		if is_instance_valid(node):
			node.queue_free()
		on_hit.call()
	)

func _spawn_fx(pos: Vector2, style: String, tint: Color, dur: float, dir: Vector2 = Vector2.RIGHT) -> void:
	var node := ShotVisual.new()
	node.style = style
	node.tint = tint
	node.direction = dir
	node.position = pos
	node.z_index = 2600
	stage.add_child(node)
	var tw := create_tween()
	tw.tween_interval(dur)
	tw.tween_callback(node.queue_free)

func _flash_entity(e: Dictionary, col: Color) -> void:
	var node: Node2D = e["node"]
	if node == null or not is_instance_valid(node):
		return
	node.modulate = col
	var tw := create_tween()
	tw.tween_property(node, "modulate", Color.WHITE, 0.14)

func _popup_text(text: String, pos: Vector2, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.size = Vector2(150, 24)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = pos + Vector2(-75, -12)
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.z_index = 3800
	stage.add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y - 26.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate", Color(1, 1, 1, 0), 0.35).set_delay(0.35)
	tw.tween_callback(l.queue_free)

func _attack_gate(e: Dictionary) -> void:
	var dmg := float(e["atk"]) * float(e["atk_mult"]) * 0.65
	gate_hp = maxf(0.0, gate_hp - dmg)
	_update_hud()
	sfx.play("hurt", 0.1)
	_popup_text("-%d" % int(round(dmg)), Vector2(e["pos"].x, GATE_Y - 34.0), UIStyle.COL_DANGER)
	UIStyle.flash_color(gate_bar_fill, Color(1.0, 0.5, 0.45, 1.0), 0.18)
	if gate_hp <= 0.0 and not battle_over:
		_game_over()

func _kill_entity(e: Dictionary) -> void:
	if e["dying"]:
		return
	e["dying"] = true
	var node: Node2D = e["node"]
	# 不规则紫色血泊，垫在单位下层
	if node != null and is_instance_valid(node):
		var pool = BloodVisual.new()
		pool.size = Vector2(70, 26)
		pool.position = e["pos"] + Vector2(0, 8)
		pool.z_index = int(e["pos"].y) - 40
		pool.scale = Vector2(0.35, 0.5)
		stage.add_child(pool)
		if pool.has_method("setup"):
			pool.setup(randi())
		var ptw := create_tween()
		ptw.tween_property(pool, "scale", Vector2(1.0, 1.0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		ptw.tween_interval(1.0)
		ptw.tween_property(pool, "modulate", Color(1, 1, 1, 0), 0.28)
		ptw.tween_callback(pool.queue_free)
		var rot := (PI * 0.5) * (1.0 if randf() < 0.5 else -1.0)
		var tw := create_tween()
		tw.tween_property(node, "rotation", rot, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(node, "modulate", Color(0.86, 0.82, 1.0, 0.95), 0.25)
		tw.tween_interval(0.55)
		tw.tween_property(node, "modulate:a", 0.0, 0.22)
		tw.tween_callback(node.queue_free)
	if String(e["side"]) == "enemy":
		kills += 1
		_update_hud()
		sfx.play("kill", 0.12)
	else:
		sfx.play("hurt", 0.12)

func _cleanup_dead() -> void:
	var new_allies: Array = []
	for e in allies:
		if not e["dying"]:
			new_allies.append(e)
	allies = new_allies
	var new_enemies: Array = []
	for e in enemies:
		if not e["dying"]:
			new_enemies.append(e)
	enemies = new_enemies

func _update_all_visuals() -> void:
	for e in allies + enemies:
		if e["dying"]:
			continue
		_update_entity_visual(e)

func _update_entity_visual(e: Dictionary) -> void:
	var node: Node2D = e["node"]
	if node == null or not is_instance_valid(node):
		return
	var p: Vector2 = e["pos"]
	var s := _depth_scale(p.y)
	node.position = p
	node.scale = Vector2(s, s)
	node.z_index = int(p.y)
	node.hp = float(e["hp"])
	node.max_hp = float(e["max_hp"])

# ============================================================ 按钮
func _on_level_cleared() -> void:
	battle_over = true
	paused = true
	LearnData.record_level_clear(RouteData.node_key(level_scope, level_node_id))
	sfx.play("levelup", 0.0)
	if level_overlay != null:
		level_overlay.visible = true
	var msg := "知识点：%s\n答对 %d 题（通关需 %d） · 答错 %d 题 · 击杀 %d 只怪物" % [
		String(level_node.get("title", "")), correct_count, level_required, wrong_count, kills]
	level_stats_label.text = msg
	var nodes := RouteData.nodes_for_scope(level_scope)
	var idx := -1
	for i in nodes.size():
		if String(nodes[i]["id"]) == level_node_id:
			idx = i
			break
	if idx >= 0 and idx + 1 < nodes.size():
		level_next_btn.disabled = false
		level_next_btn.text = "下一关"
		level_next_btn.set_meta("next_node", String(nodes[idx + 1]["id"]))
	else:
		level_next_btn.disabled = true
		level_next_btn.text = "本章已通关"

func _on_level_back_pressed() -> void:
	Selection.grammar_route_level = ""
	get_tree().change_scene_to_file("res://scenes/route_scope.tscn")

func _on_level_again_pressed() -> void:
	get_tree().reload_current_scene()

func _on_level_next_pressed() -> void:
	if level_next_btn == null or level_next_btn.disabled or not level_next_btn.has_meta("next_node"):
		return
	Selection.grammar_route_level = String(level_next_btn.get_meta("next_node"))
	get_tree().reload_current_scene()

func _on_back_pressed() -> void:
	if level_mode:
		Selection.grammar_route_level = ""
		get_tree().change_scene_to_file("res://scenes/route_scope.tscn")
		return
	get_tree().change_scene_to_file("res://scenes/grammar_select.tscn")

func _on_again_pressed() -> void:
	get_tree().reload_current_scene()

func _game_over() -> void:
	battle_over = true
	paused = true
	sfx.play("gameover")
	gameover_stats_label.text = "撑到第 %d 波\n击杀 %d 只怪物 · 答对 %d 题 · 答错 %d 题" % [wave, kills, correct_count, wrong_count]
	gameover_overlay.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key := event as InputEventKey
	if key.keycode != KEY_ENTER and key.keycode != KEY_KP_ENTER:
		return
	if wrong_overlay != null and wrong_overlay.visible:
		_on_wrong_continue()
		get_viewport().set_input_as_handled()
	elif notes_overlay != null and notes_overlay.visible:
		_on_notes_close_pressed()
		get_viewport().set_input_as_handled()
	elif level_overlay != null and level_overlay.visible:
		if level_next_btn != null and not level_next_btn.disabled:
			_on_level_next_pressed()
		else:
			_on_level_back_pressed()
		get_viewport().set_input_as_handled()
	elif gameover_overlay != null and gameover_overlay.visible:
		_on_again_pressed()
		get_viewport().set_input_as_handled()
