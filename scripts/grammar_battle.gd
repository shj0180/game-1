extends Control
## 语法保卫：答对语法题派出对应人族兵种，抵挡从上方涌来的怪物。

const QuestionPickerScript := preload("res://scripts/question_picker.gd")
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
const LevelProgressBar := preload("res://scripts/level_progress_bar.gd")
const BG_TEX := preload("res://data/sprites/grammar/grammar_bg_iso.svg")
const ALLY_BASE_TEX := preload("res://data/sprites/grammar/base_ally_iso.svg")
const ENEMY_BASE_TEX := preload("res://data/sprites/grammar/base_enemy_iso.svg")

const FIELD_RECT := Rect2(192, 52, 816, 272)   # 可见战场（逻辑 1200×400 缩放 0.68）
const FIELD_LOGICAL := Vector2(1200, 400)
const FIELD_SCALE := 0.68
const GATE_Y := 300.0
const ALLY_SPAWN_Y := 300.0
const MONSTER_SPAWN_Y := 170.0
const MAX_GATE_HP := 100.0
const MAX_ENEMY_HP := 100.0
const SCALE_TOP := 0.46
const SCALE_BOTTOM := 0.68
const ALLY_FRONT_X := 148.0
const ENEMY_FRONT_X := 1052.0
const LANE_Y_MIN := 140.0
const LANE_Y_MAX := 352.0
const ALLY_BASE_CENTER := Vector2(70, 316)
const ENEMY_BASE_CENTER := Vector2(1130, 154)
const ROAD_PTS := [Vector2(0, 330.0), Vector2(50, 320.4), Vector2(100, 310.9), Vector2(150, 301.8), Vector2(200, 293.0), Vector2(250, 284.5), Vector2(300, 276.2), Vector2(350, 268.3), Vector2(400, 260.6), Vector2(450, 253.3), Vector2(500, 246.2), Vector2(550, 239.3), Vector2(600, 232.6), Vector2(650, 225.8), Vector2(700, 218.7), Vector2(750, 211.6), Vector2(800, 204.3), Vector2(850, 196.8), Vector2(900, 189.3), Vector2(950, 181.6), Vector2(1000, 174.0), Vector2(1050, 166.2), Vector2(1100, 158.4), Vector2(1150, 150.6), Vector2(1200, 142.7)]
## 关卡抽题权重（按题目当前状态分桶；只对仍有题目的桶按相对权重随机，自动归一化）
## 绿=答对≥6次且正确率≥90%，黄=做过但未达标（含绿掉黄），空=未做过
const LEVEL_PICK_WEIGHTS := {"green": 5.0, "yellow": 25.0, "empty": 30.0}
## 自由守卫抽题权重（按知识点掌握度映射）：未接触 30 / 初步了解或熟悉 25 / 精通 5
const FREE_GUARD_WEIGHTS := {"new": 30.0, "intro": 25.0, "familiar": 25.0, "mastered": 5.0}
const WRONG_RETRY_GAP := 3
## 目标答题节奏：简单 12 秒 / 普通 10 秒 / 困难 8 秒一题（选择题口径）
const ANSWER_TIME_BASE := 10.0
const ANSWER_TIME_FILL_FACTOR := 1.25
# 各语法范围答题耗时系数（从句/非谓语更费时，交际用语更快）
const SCOPE_TIME_FACTOR := {
	"lexical": 1.0, "tense": 1.06, "sentence": 0.95,
	"clause": 1.12, "special": 1.14,
}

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
var ally_base_hp_label: Label
var ally_base_hp_fill: Panel
var enemy_base_hp_label: Label
var enemy_base_hp_fill: Panel
var gameover_title_label: Label
var back_btn: Button

# 单位栏
var unit_buttons: Dictionary = {}
var unit_bar_title: Label

# 题目面板
var q_panel: Panel
var q_topic_label: Label
var q_meta_label: Label
var q_stem_label: Label
var level_progress_bar: Control
var answer_area: Control
var fill_input: LineEdit
var fill_submit: Button
var option_buttons: Array = []
var q_feedback_label: Label
var next_q_btn: Button
var q_learning_label: Label
var _answer_seq := 0

# 弹窗
var wrong_overlay: Control
var wrong_answer_label: Label
var wrong_explain_label: RichTextLabel
var wrong_continue_btn: Button
var gameover_overlay: Control
var gameover_stats_label: Label

# 状态
var enabled_scopes: Array = []
var selected_unit := "swordsman"
var used_question_ids: Array = []
var level_picker = null
var free_picker = null
var free_picker_unit := ""
var free_topic_by_id: Dictionary = {}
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
var enemy_hp := MAX_ENEMY_HP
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
var diff_count_scale := 1.0
var diff_gate_dmg := 1.0
var _tex_cache: Dictionary = {}
var _fog_layers: Array = []
var _fx_time := 0.0
# 关卡模式（从游戏路线 / 知识地图的章节页进入）：只考该知识点下的题目，全部题目做到答对≥6次且正确率≥90%变绿才通关
var level_mode := false
var level_scope := ""
var level_node_id := ""
var level_node: Dictionary = {}
var level_topic_filter: Array = []
var level_required := 0
var level_progress := 0
var level_already_cleared := false
var level_overlay: Control
var level_modal_bar: Control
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
			level_required = int(level_node.get("count", 0))
			var prog0 := RouteData.node_progress(level_scope, level_node_id)
			level_required = int(prog0.get("total", level_required))
			level_progress = int(prog0.get("green", 0))
			level_already_cleared = LearnData.level_cleared(RouteData.node_key(level_scope, level_node_id))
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
	# 语法保卫不再设难度档：统一使用原「普通」基准参数
	diff_hp = 0.97
	diff_atk = 0.97
	diff_speed = 1.0
	diff_wave_gap = 1.7
	diff_spawn_gap = 0.48
	diff_first_wave = 1.0
	diff_count_scale = 0.85
	diff_gate_dmg = 1.0


## 评估玩家读完并作答当前题型大约需要的时间（秒）。
func _answer_time_seconds() -> float:
	var unit: Dictionary = GrammarData.unit_by_id(selected_unit)
	var is_fill := String(unit.get("qtype", "choice")) == "fill"
	var base: float = ANSWER_TIME_BASE
	if is_fill:
		base *= ANSWER_TIME_FILL_FACTOR
	var scope_factor := 1.0
	var unit_scope := String(unit.get("scope", ""))
	if SCOPE_TIME_FACTOR.has(unit_scope):
		scope_factor = float(SCOPE_TIME_FACTOR[unit_scope])
	return base * scope_factor

# ============================================================ UI 构建
func _build_ui() -> void:
	var backdrop := Panel.new()
	backdrop.position = Vector2(0, 46)
	backdrop.size = Vector2(1200, 278)
	backdrop.add_theme_stylebox_override("panel", UIStyle.flat(Color("#0a1410"), 0, UIStyle.COL_BORDER, 0))
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	field_box = Control.new()
	field_box.position = FIELD_RECT.position
	field_box.size = FIELD_LOGICAL
	field_box.scale = Vector2(FIELD_SCALE, FIELD_SCALE)
	field_box.clip_contents = true
	field_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(field_box)

	var bg := TextureRect.new()
	bg.texture = BG_TEX
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = FIELD_LOGICAL
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field_box.add_child(bg)

	var base_size := Vector2(124, 96)
	var ally_base := TextureRect.new()
	ally_base.texture = ALLY_BASE_TEX
	ally_base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ally_base.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ally_base.position = ALLY_BASE_CENTER - Vector2(base_size.x * 0.5, base_size.y * 142.0 / 170.0)
	ally_base.size = base_size
	ally_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field_box.add_child(ally_base)

	var enemy_base := TextureRect.new()
	enemy_base.texture = ENEMY_BASE_TEX
	enemy_base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	enemy_base.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	enemy_base.position = ENEMY_BASE_CENTER - Vector2(base_size.x * 0.5, base_size.y * 142.0 / 170.0)
	enemy_base.size = base_size
	enemy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field_box.add_child(enemy_base)

	stage = Node2D.new()
	field_box.add_child(stage)
	_make_fog_layers()
	_make_base_hp_ui()

	_build_hud()
	_build_bottom()
	_build_wrong_modal()
	_build_gameover_modal()
	_build_level_modal()
	_build_notes_modal()

func _build_hud() -> void:
	var bar := Panel.new()
	bar.position = Vector2(0, 0)
	bar.size = Vector2(1200, 46)
	bar.add_theme_stylebox_override("panel", UIStyle.flat(Color("#0a1410"), 0, UIStyle.COL_BORDER, 0))
	add_child(bar)

	back_btn = Button.new()
	back_btn.text = "返回选择"
	back_btn.position = Vector2(10, 7)
	back_btn.size = Vector2(92, 32)
	back_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(back_btn, UIStyle.COL_PANEL_LIGHT, Color("#2b4c3c"), Color("#132019"), UIStyle.COL_TEXT, 13, 6)
	back_btn.pressed.connect(_on_back_pressed)
	UIStyle.add_button_sfx(back_btn, sfx)
	bar.add_child(back_btn)

	hud_title = Label.new()
	hud_title.text = "语法保卫"
	hud_title.position = Vector2(112, 8)
	hud_title.add_theme_font_size_override("font_size", 20)
	hud_title.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
	bar.add_child(hud_title)

	hud_info = Label.new()
	hud_info.position = Vector2(212, 12)
	hud_info.add_theme_font_size_override("font_size", 13)
	hud_info.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	bar.add_child(hud_info)

	wave_label = Label.new()
	wave_label.position = Vector2(330, 12)
	wave_label.add_theme_font_size_override("font_size", 14)
	wave_label.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	bar.add_child(wave_label)

	kills_label = Label.new()
	kills_label.position = Vector2(398, 12)
	kills_label.add_theme_font_size_override("font_size", 14)
	kills_label.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	bar.add_child(kills_label)

	correct_label = Label.new()
	correct_label.position = Vector2(470, 12)
	correct_label.add_theme_font_size_override("font_size", 14)
	correct_label.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	bar.add_child(correct_label)

	notes_btn = Button.new()
	notes_btn.text = "过关秘籍"
	notes_btn.position = Vector2(1028, 5)
	notes_btn.size = Vector2(160, 36)
	notes_btn.focus_mode = Control.FOCUS_NONE
	notes_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UIStyle.style_button(notes_btn, Color("#e7c46a"), Color("#f3d98a"), Color("#c7a550"), Color("#201a10"), 17, 9)
	UIStyle.add_button_sfx(notes_btn, sfx)
	notes_btn.pressed.connect(_on_notes_pressed)
	bar.add_child(notes_btn)

func _make_fog_layers() -> void:
	var specs := [
		{"y": 86, "h": 84, "alpha": 0.30, "speed": 0.22, "amp": 70.0, "phase": 0.0},
		{"y": 236, "h": 96, "alpha": 0.24, "speed": 0.16, "amp": 90.0, "phase": 1.7},
		{"y": 320, "h": 70, "alpha": 0.20, "speed": 0.28, "amp": 60.0, "phase": 3.1},
	]
	for sp in specs:
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		grad.colors = PackedColorArray([Color(0.75, 0.9, 0.82, 0.0), Color(0.75, 0.9, 0.82, 1.0), Color(0.75, 0.9, 0.82, 0.0)])
		var gtex := GradientTexture2D.new()
		gtex.gradient = grad
		gtex.width = 256
		gtex.height = 8
		gtex.fill_from = Vector2(0, 0)
		gtex.fill_to = Vector2(1, 0)
		var band := TextureRect.new()
		band.texture = gtex
		band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		band.stretch_mode = TextureRect.STRETCH_SCALE
		band.position = Vector2(-120, float(sp["y"]))
		band.size = Vector2(1440, float(sp["h"]))
		band.modulate = Color(1, 1, 1, float(sp["alpha"]))
		band.z_index = 3500
		band.mouse_filter = Control.MOUSE_FILTER_IGNORE
		field_box.add_child(band)
		_fog_layers.append({"node": band, "base": -120.0, "amp": float(sp["amp"]), "speed": float(sp["speed"]), "phase": float(sp["phase"])})

func _make_base_hp_ui() -> void:
	# 我方大本营血条（左上）
	var ally_bg := Panel.new()
	ally_bg.position = Vector2(536, 6)
	ally_bg.size = Vector2(196, 34)
	ally_bg.z_index = 3600
	ally_bg.add_theme_stylebox_override("panel", UIStyle.flat(Color(0.04, 0.07, 0.06, 0.75), 8, UIStyle.COL_BORDER, 1))
	ally_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ally_bg)

	ally_base_hp_label = Label.new()
	ally_base_hp_label.position = Vector2(544, 11)
	ally_base_hp_label.size = Vector2(108, 22)
	ally_base_hp_label.add_theme_font_size_override("font_size", 12)
	ally_base_hp_label.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	ally_base_hp_label.z_index = 3601
	ally_base_hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ally_base_hp_label)

	var ally_bar_bg := Panel.new()
	ally_bar_bg.position = Vector2(652, 18)
	ally_bar_bg.size = Vector2(70, 12)
	ally_bar_bg.z_index = 3601
	ally_bar_bg.add_theme_stylebox_override("panel", UIStyle.flat(Color("#1c2a22"), 7, UIStyle.COL_BORDER, 1))
	ally_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ally_bar_bg)

	ally_base_hp_fill = Panel.new()
	ally_base_hp_fill.position = Vector2(654, 20)
	ally_base_hp_fill.size = Vector2(66, 8)
	ally_base_hp_fill.z_index = 3602
	ally_base_hp_fill.add_theme_stylebox_override("panel", UIStyle.flat(UIStyle.COL_ACCENT, 5))
	ally_base_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ally_base_hp_fill)

	# 敌方大本营血条（右上）
	var enemy_bg := Panel.new()
	enemy_bg.position = Vector2(742, 6)
	enemy_bg.size = Vector2(196, 34)
	enemy_bg.z_index = 3600
	enemy_bg.add_theme_stylebox_override("panel", UIStyle.flat(Color(0.04, 0.07, 0.06, 0.75), 8, UIStyle.COL_BORDER, 1))
	enemy_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(enemy_bg)

	enemy_base_hp_label = Label.new()
	enemy_base_hp_label.position = Vector2(750, 11)
	enemy_base_hp_label.size = Vector2(108, 22)
	enemy_base_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	enemy_base_hp_label.add_theme_font_size_override("font_size", 12)
	enemy_base_hp_label.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	enemy_base_hp_label.z_index = 3601
	enemy_base_hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(enemy_base_hp_label)

	var enemy_bar_bg := Panel.new()
	enemy_bar_bg.position = Vector2(860, 18)
	enemy_bar_bg.size = Vector2(70, 12)
	enemy_bar_bg.z_index = 3601
	enemy_bar_bg.add_theme_stylebox_override("panel", UIStyle.flat(Color("#2a1717"), 7, UIStyle.COL_BORDER, 1))
	enemy_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(enemy_bar_bg)

	enemy_base_hp_fill = Panel.new()
	enemy_base_hp_fill.position = Vector2(862, 20)
	enemy_base_hp_fill.size = Vector2(66, 8)
	enemy_base_hp_fill.z_index = 3602
	enemy_base_hp_fill.add_theme_stylebox_override("panel", UIStyle.flat(Color("#ff6b5a"), 5))
	enemy_base_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(enemy_base_hp_fill)

func _build_bottom() -> void:
	var bg_strip := Panel.new()
	bg_strip.position = Vector2(0, 330)
	bg_strip.size = Vector2(1200, 430)
	bg_strip.add_theme_stylebox_override("panel", UIStyle.flat(Color("#0b1511"), 0, UIStyle.COL_BORDER, 0))
	bg_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_strip)
	var panel := Control.new()
	panel.position = Vector2.ZERO
	panel.size = Vector2(1200, 760)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)

	var tip := Label.new()
	tip.text = "答对一题\n派出 1 个\n兵种进攻\n答错 1 题\n敌方精英+1\n\n大本营血量\n先归零者败"
	tip.position = Vector2(14, 70)
	tip.size = Vector2(96, 190)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_size_override("font_size", 12)
	tip.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	panel.add_child(tip)

	var preview_btn := Button.new()
	preview_btn.text = "3D 预览"
	preview_btn.position = Vector2(14, 272)
	preview_btn.size = Vector2(96, 30)
	UIStyle.style_button(preview_btn, Color("#3f3a22"), Color("#5a5230"), Color("#2a2716"), Color("#f0d58a"), 13, 8)
	UIStyle.add_button_anim(preview_btn)
	UIStyle.add_button_sfx(preview_btn, sfx, "click")
	preview_btn.pressed.connect(_on_preview_3d_pressed)
	preview_btn.tooltip_text = "打开 3D 战场原型（45° 俯视 / 实时阴影 / 2.5D 立牌占位）"
	panel.add_child(preview_btn)

	unit_bar_title = Label.new()
	unit_bar_title.text = ("兵种锁定" if level_mode else "出兵兵种")
	unit_bar_title.position = Vector2(1054, 48)
	unit_bar_title.size = Vector2(130, 16)
	unit_bar_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unit_bar_title.add_theme_font_size_override("font_size", 11)
	unit_bar_title.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	panel.add_child(unit_bar_title)

	var idx := 0
	for u in GrammarData.UNITS:
		var uid := String(u["id"])
		var btn := Button.new()
		btn.position = Vector2(1054, 64 + idx * 52)
		btn.size = Vector2(130, 50)
		btn.custom_minimum_size = Vector2(130, 50)
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = ""
		UIStyle.style_button(btn, Color("#1a2a22"), Color("#2c4a3a"), Color("#122018"), UIStyle.COL_TEXT, 13, 8)
		btn.pressed.connect(_on_unit_pressed.bind(uid))
		UIStyle.add_button_sfx(btn, sfx)
		panel.add_child(btn)
		unit_buttons[uid] = btn

		var icon := TextureRect.new()
		icon.texture = _get_tex(String(u["back"]))
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(4, 5)
		icon.size = Vector2(32, 38)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(icon)

		var nm := Label.new()
		nm.text = String(u["name"])
		nm.position = Vector2(40, 4)
		nm.size = Vector2(86, 20)
		nm.add_theme_font_size_override("font_size", 13)
		nm.add_theme_color_override("font_color", UIStyle.COL_TEXT)
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(nm)

		var role := Label.new()
		role.text = "%s·%s" % [String(u["role"]), "选" if String(u["qtype"]) == "choice" else "填"]
		role.position = Vector2(40, 25)
		role.size = Vector2(86, 18)
		role.add_theme_font_size_override("font_size", 9)
		role.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
		role.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(role)

		btn.tooltip_text = String(u["hint"])
		idx += 1

	q_panel = Panel.new()
	q_panel.position = Vector2(16, 334)
	q_panel.size = Vector2(1168, 420)
	q_panel.add_theme_stylebox_override("panel", UIStyle.flat(UIStyle.COL_PANEL, 14, UIStyle.COL_BORDER, 1))
	panel.add_child(q_panel)

	q_topic_label = Label.new()
	q_topic_label.position = Vector2(22, 10)
	q_topic_label.size = Vector2(660, 26)
	q_topic_label.add_theme_font_size_override("font_size", 18)
	q_topic_label.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
	q_panel.add_child(q_topic_label)

	q_meta_label = Label.new()
	q_meta_label.position = Vector2(680, 12)
	q_meta_label.size = Vector2(464, 22)
	q_meta_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	q_meta_label.add_theme_font_size_override("font_size", 12)
	q_meta_label.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	q_panel.add_child(q_meta_label)

	level_progress_bar = LevelProgressBar.new()
	level_progress_bar.position = Vector2(22, 38)
	level_progress_bar.size = Vector2(1124, 8)
	level_progress_bar.visible = level_mode
	q_panel.add_child(level_progress_bar)

	q_stem_label = Label.new()
	q_stem_label.position = Vector2(22, 50)
	q_stem_label.size = Vector2(1124, 88)
	q_stem_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q_stem_label.add_theme_font_size_override("font_size", 24)
	q_stem_label.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	q_stem_label.clip_text = true
	q_panel.add_child(q_stem_label)

	answer_area = Control.new()
	answer_area.position = Vector2(22, 142)
	answer_area.size = Vector2(1124, 130)
	answer_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q_panel.add_child(answer_area)

	q_feedback_label = Label.new()
	q_feedback_label.position = Vector2(22, 278)
	q_feedback_label.size = Vector2(930, 62)
	q_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	q_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q_feedback_label.add_theme_font_size_override("font_size", 20)
	q_feedback_label.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
	q_feedback_label.clip_text = true
	q_feedback_label.modulate = Color(1, 1, 1, 0)
	q_panel.add_child(q_feedback_label)

	next_q_btn = Button.new()
	next_q_btn.position = Vector2(966, 282)
	next_q_btn.size = Vector2(150, 44)
	next_q_btn.text = "下一题（Enter）"
	next_q_btn.focus_mode = Control.FOCUS_NONE
	next_q_btn.visible = false
	UIStyle.style_button(next_q_btn, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 17, 8)
	next_q_btn.pressed.connect(_on_next_question_pressed)
	UIStyle.add_button_sfx(next_q_btn, sfx)
	q_panel.add_child(next_q_btn)

	var learn_box := Panel.new()
	learn_box.position = Vector2(12, 348)
	learn_box.size = Vector2(1144, 62)
	learn_box.add_theme_stylebox_override("panel", UIStyle.flat(Color("#0e1a15"), 10, UIStyle.COL_BORDER, 1))
	learn_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q_panel.add_child(learn_box)

	var learn_tag := Label.new()
	learn_tag.text = "学习提示"
	learn_tag.position = Vector2(14, 8)
	learn_tag.size = Vector2(72, 18)
	learn_tag.add_theme_font_size_override("font_size", 12)
	learn_tag.add_theme_color_override("font_color", UIStyle.COL_GOLD)
	learn_box.add_child(learn_tag)

	q_learning_label = Label.new()
	q_learning_label.position = Vector2(90, 4)
	q_learning_label.size = Vector2(1040, 52)
	q_learning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q_learning_label.clip_text = true
	q_learning_label.add_theme_font_size_override("font_size", 13)
	q_learning_label.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	q_learning_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	learn_box.add_child(q_learning_label)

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
	panel.position = Vector2(170, 110)
	panel.size = Vector2(860, 540)
	panel.add_theme_stylebox_override("panel", UIStyle.flat(UIStyle.COL_PANEL, 16, UIStyle.COL_GOLD, 2))
	wrong_overlay.add_child(panel)

	var title := Label.new()
	title.text = "答错了 · 先记住这个语法点"
	title.position = Vector2(30, 20)
	title.size = Vector2(800, 38)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", UIStyle.COL_DANGER)
	panel.add_child(title)

	wrong_answer_label = Label.new()
	wrong_answer_label.position = Vector2(30, 66)
	wrong_answer_label.size = Vector2(800, 46)
	wrong_answer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wrong_answer_label.add_theme_font_size_override("font_size", 28)
	wrong_answer_label.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
	panel.add_child(wrong_answer_label)

	var explain_box := Panel.new()
	explain_box.position = Vector2(36, 124)
	explain_box.size = Vector2(788, 330)
	explain_box.add_theme_stylebox_override("panel", UIStyle.flat(Color("#0e1a15"), 12, UIStyle.COL_GOLD, 1))
	panel.add_child(explain_box)

	wrong_explain_label = RichTextLabel.new()
	wrong_explain_label.position = Vector2(20, 14)
	wrong_explain_label.size = Vector2(748, 302)
	wrong_explain_label.bbcode_enabled = true
	wrong_explain_label.scroll_active = false
	wrong_explain_label.add_theme_font_size_override("normal_font_size", 21)
	wrong_explain_label.add_theme_font_size_override("bold_font_size", 21)
	wrong_explain_label.add_theme_color_override("default_color", UIStyle.COL_TEXT)
	explain_box.add_child(wrong_explain_label)

	wrong_continue_btn = Button.new()
	wrong_continue_btn.text = "记住了 · 继续"
	wrong_continue_btn.position = Vector2(340, 472)
	wrong_continue_btn.size = Vector2(180, 50)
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
	gameover_title_label = title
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
	panel.position = Vector2(270, 140)
	panel.size = Vector2(660, 460)
	panel.add_theme_stylebox_override("panel", UIStyle.flat(UIStyle.COL_PANEL, 16, UIStyle.COL_ACCENT, 2))
	level_overlay.add_child(panel)

	var title := Label.new()
	title.text = "关卡通过"
	title.position = Vector2(30, 22)
	title.size = Vector2(600, 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
	panel.add_child(title)

	var sub := Label.new()
	sub.text = "已点亮知识图鉴 · 该知识点的掌握度已更新"
	sub.position = Vector2(30, 70)
	sub.size = Vector2(600, 22)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	panel.add_child(sub)

	level_stats_label = Label.new()
	level_stats_label.position = Vector2(40, 102)
	level_stats_label.size = Vector2(580, 86)
	level_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	level_stats_label.add_theme_font_size_override("font_size", 16)
	level_stats_label.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	panel.add_child(level_stats_label)

	level_modal_bar = LevelProgressBar.new()
	level_modal_bar.position = Vector2(40, 196)
	level_modal_bar.size = Vector2(580, 18)
	panel.add_child(level_modal_bar)

	var legend := Label.new()
	legend.text = LevelProgressBar.LEGEND_TEXT
	legend.position = Vector2(40, 220)
	legend.size = Vector2(580, 22)
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legend.add_theme_font_size_override("font_size", 12)
	legend.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	panel.add_child(legend)

	var back := Button.new()
	back.text = "返回路线"
	back.position = Vector2(52, 380)
	back.size = Vector2(170, 52)
	back.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(back, Color("#1f3a2d"), Color("#2c5541"), Color("#152820"), UIStyle.COL_TEXT, 18, 10)
	back.pressed.connect(_on_level_back_pressed)
	UIStyle.add_button_sfx(back, sfx)
	panel.add_child(back)

	var again := Button.new()
	again.text = "再刷一次"
	again.position = Vector2(245, 380)
	again.size = Vector2(170, 52)
	again.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(again, Color("#1f3a2d"), Color("#2c5541"), Color("#152820"), UIStyle.COL_TEXT, 18, 10)
	again.pressed.connect(_on_level_again_pressed)
	UIStyle.add_button_sfx(again, sfx)
	panel.add_child(again)

	level_next_btn = Button.new()
	level_next_btn.text = "下一关"
	level_next_btn.position = Vector2(438, 380)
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

func _on_preview_3d_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/grammar_battle_3d.tscn")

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
	hud_info.text = "人族%s" % [" · 关卡" if level_mode else ""]
	wave_label.text = "第 %d 波" % wave
	kills_label.text = "击杀 %d" % kills
	correct_label.text = "答对 %d" % correct_count
	if ally_base_hp_fill != null:
		var ratio := clampf(gate_hp / MAX_GATE_HP, 0.0, 1.0)
		ally_base_hp_fill.size.x = maxf(0.0, 66.0 * ratio)
		var acol := UIStyle.COL_ACCENT if ratio > 0.5 else (UIStyle.COL_GOLD if ratio > 0.25 else UIStyle.COL_DANGER)
		ally_base_hp_fill.add_theme_stylebox_override("panel", UIStyle.flat(acol, 5))
		ally_base_hp_label.text = "我方 %d/%d" % [int(ceil(gate_hp)), int(MAX_GATE_HP)]
	if enemy_base_hp_fill != null:
		var eratio := clampf(enemy_hp / MAX_ENEMY_HP, 0.0, 1.0)
		enemy_base_hp_fill.size.x = maxf(0.0, 66.0 * eratio)
		var ecol := Color("#ff6b5a") if eratio > 0.3 else UIStyle.COL_DANGER
		enemy_base_hp_fill.add_theme_stylebox_override("panel", UIStyle.flat(ecol, 5))
		enemy_base_hp_label.text = "敌方 %d/%d" % [int(ceil(enemy_hp)), int(MAX_ENEMY_HP)]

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
	_answer_seq += 1
	q_answered = false
	if next_q_btn != null:
		next_q_btn.visible = false
	if q_feedback_label != null:
		q_feedback_label.modulate = Color(1, 1, 1, 0)
	var unit := GrammarData.unit_by_id(selected_unit)
	if unit.is_empty():
		return
	var q := {}
	if level_mode:
		_update_level_progress_ui()
		var summary := RouteData.node_progress(level_scope, level_node_id)
		# 本关第一次全部变绿时弹通关；已通关后再刷不再自动弹窗
		if bool(summary.get("cleared", false)) and not level_already_cleared:
			_on_level_cleared()
			return
		q = _pick_level_question()
		if q.is_empty():
			q_topic_label.text = "题库为空"
			q_meta_label.text = ""
			q_stem_label.text = "当前关卡没有可用题目，请返回选择其他关卡。"
			return
	else:
		q = _pick_free_question()
	current_q = q
	question_no += 1
	if q.is_empty():
		q_topic_label.text = "题库为空"
		q_meta_label.text = ""
		q_stem_label.text = "当前语法范围没有可用题目，请返回选择其他范围。"
		return
	if level_mode:
		q_topic_label.text = "关卡 · %s · 第 %d 题" % [String(level_node.get("title", "")), question_no]
		q_meta_label.text = "已掌握 %d/%d · 答对≥6次且正确率≥90%%变绿 · 派出%s" % [level_progress, level_required, String(unit["name"])]
	else:
		q_topic_label.text = "%s · 第 %d 题" % [GrammarData.scope_title(String(q.get("scope", ""))), question_no]
		q_meta_label.text = "%s · 派出%s" % ["选择题" if String(unit["qtype"]) == "choice" else "填空题", String(unit["name"])]
	q_stem_label.text = String(q.get("stem", ""))
	_refresh_notes(q)
	_update_learning_strip(q)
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
	grid.size = Vector2(1124, 130)
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	answer_area.add_child(grid)
	var opts: Array = q.get("options", [])
	for i in opts.size():
		var opt_text := String(opts[i])
		var long_opt := opt_text.length() > 18
		var btn := Button.new()
		btn.text = "%s. %s" % [String.chr(65 + i), opt_text]
		btn.custom_minimum_size = Vector2(554, 58 if not long_opt else 48)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UIStyle.style_button(btn, Color("#1f3a2d"), Color("#2c5541"), Color("#152820"), UIStyle.COL_TEXT, 20 if not long_opt else 17, 10)
		btn.pressed.connect(_on_option_pressed.bind(i))
		UIStyle.add_button_sfx(btn, sfx)
		grid.add_child(btn)
		option_buttons.append(btn)

func _build_fill_area() -> void:
	var hb := HBoxContainer.new()
	hb.position = Vector2(0, 26)
	hb.size = Vector2(1124, 72)
	hb.add_theme_constant_override("separation", 12)
	answer_area.add_child(hb)
	fill_input = LineEdit.new()
	fill_input.placeholder_text = "输入答案，回车提交"
	fill_input.custom_minimum_size = Vector2(0, 72)
	fill_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill_input.add_theme_font_size_override("font_size", 28)
	fill_input.add_theme_stylebox_override("normal", UIStyle.flat(Color("#0e1a15"), 10, UIStyle.COL_BORDER, 1))
	fill_input.add_theme_stylebox_override("focus", UIStyle.flat(Color("#0e1a15"), 10, UIStyle.COL_ACCENT, 2))
	fill_input.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	fill_input.add_theme_color_override("font_placeholder_color", UIStyle.COL_MUTED)
	fill_input.text_submitted.connect(_on_fill_submitted)
	hb.add_child(fill_input)
	fill_submit = Button.new()
	fill_submit.text = "提交"
	fill_submit.custom_minimum_size = Vector2(140, 72)
	fill_submit.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(fill_submit, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 22, 10)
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

func _show_feedback(text: String) -> void:
	if q_feedback_label == null:
		return
	q_feedback_label.text = text
	q_feedback_label.modulate = Color(1, 1, 1, 1)

func _update_learning_strip(q: Dictionary) -> void:
	if q_learning_label == null:
		return
	var title := String(notes_data.get("title", ""))
	if title == "":
		title = GrammarData.scope_title(String(q.get("scope", "")))
	var tip := String(notes_data.get("tip", ""))
	var mastery := {}
	if level_mode and not level_topic_filter.is_empty():
		mastery = LearnData.grammar_mastery_topics(level_topic_filter)
	else:
		mastery = LearnData.grammar_mastery(String(q.get("topic", "")))
	var head := "%s · 掌握：%s（%d%%）" % [title, String(mastery.get("level_label", "未接触")), int(mastery.get("score", 0))]
	if tip != "":
		tip = tip.replace("\n", " ")
		if tip.length() > 86:
			tip = tip.substr(0, 86) + "…"
		q_learning_label.text = "%s\n%s" % [head, tip]
	else:
		q_learning_label.text = head

func _handle_answer(ok: bool) -> void:
	LearnData.record_grammar(current_q, ok)
	var qid := String(current_q.get("id", ""))
	if level_mode:
		LearnData.record_level_answer(RouteData.node_key(level_scope, level_node_id), current_q, ok)
		if level_picker != null:
			level_picker.record(qid, ok)
	elif free_picker != null:
		free_picker.record(qid, ok)
	if ok:
		correct_count += 1
		_update_hud()
		sfx.play("correct", 0.04)
		_spawn_ally(selected_unit)
		_charge_on_correct()
		_show_feedback("✔ 正确！解析：%s" % String(current_q.get("explain", "")))
		UIStyle.pulse(q_panel, 1.012, 0.16)
		if level_mode:
			_update_level_progress_ui()
			if _update_level_meta_label(""):
				pass
			var summary := RouteData.node_progress(level_scope, level_node_id)
			if bool(summary.get("cleared", false)) and not level_already_cleared:
				_on_level_cleared()
				return
		if battle_over:
			return
		# 不再自动停顿：暂停战场等玩家看完解析后手动进入下一题
		paused = true
		if next_q_btn != null:
			next_q_btn.visible = true
	else:
		wrong_count += 1
		sfx.play("wrong", 0.04)
		_spawn_wrong_elite()
		_enemy_counterattack()
		if level_mode:
			_update_level_progress_ui()
			_update_level_meta_label("")
		_show_wrong_modal()

## 答对触发全军冲锋：只有这次冲锋能削减敌方大本营，避免剩余兵力自动推平。
func _charge_on_correct() -> void:
	var total := 0.0
	for a in allies:
		if a["dying"]:
			continue
		total += float(a["atk"]) * float(a["atk_mult"]) * 0.5
		_spawn_fx(a["pos"], "slash", Color("#ffe08a"), 0.18, Vector2.RIGHT)
	if total <= 0.0:
		return
	_damage_enemy_base(total)

## 答错触发敌方反扑：全体存活敌军立刻对本方单位或大本营发动一次攻击。
func _enemy_counterattack() -> void:
	for e in enemies.duplicate():
		if battle_over:
			break
		if e["dying"]:
			continue
		var ally := _nearest_ally(e["pos"])
		if not ally.is_empty():
			_enemy_attack(e, ally)
		else:
			_attack_gate(e)

func _on_next_question_pressed() -> void:
	if battle_over or explaining or not q_answered or next_q_btn == null or not next_q_btn.visible:
		return
	next_q_btn.visible = false
	paused = false
	_load_question()

## 关卡模式抽题：共用 QuestionPicker，按题目状态（绿/黄/空）分桶加权，
## 同局可重复但不连续同题，答错隔 3 题重练。
func _pick_level_question() -> Dictionary:
	if level_picker == null:
		var all_q := RouteData.node_questions(level_scope, level_node_id)
		level_picker = QuestionPickerScript.new()
		level_picker.setup(all_q, Callable(self, "_grammar_question_key"), Callable(self, "_level_question_state"), LEVEL_PICK_WEIGHTS, WRONG_RETRY_GAP)
	var q: Dictionary = level_picker.next()
	if not q.is_empty():
		used_question_ids.append(String(q.get("id", "")))
	return q

func _grammar_question_key(q: Dictionary) -> String:
	return String(q.get("id", ""))

func _level_question_state(qid: String) -> String:
	var st := LearnData.level_question_state(RouteData.node_key(level_scope, level_node_id), qid)
	return st if LEVEL_PICK_WEIGHTS.has(st) else "empty"

## 自由守卫抽题：按知识点掌握度加权（未接触 30 / 初步了解或熟悉 25 / 精通 5），
## 答错隔 3 题重练。
func _pick_free_question() -> Dictionary:
	if free_picker == null or free_picker_unit != selected_unit:
		_build_free_picker()
	if free_picker == null:
		return {}
	var q: Dictionary = free_picker.next()
	if not q.is_empty():
		used_question_ids.append(String(q.get("id", "")))
	return q

func _build_free_picker() -> void:
	free_picker = null
	free_topic_by_id.clear()
	free_picker_unit = selected_unit
	var unit := GrammarData.unit_by_id(selected_unit)
	if unit.is_empty():
		return
	var scopes: Array = GrammarData.scopes_for_unit(selected_unit, enabled_scopes)
	var qtype := String(unit.get("qtype", "choice"))
	# 与原先一致：优先普通难度；普通难度无题时再合并其它难度
	var items: Array = GrammarData.pool_for(scopes, qtype, "normal", [])
	if items.is_empty():
		for d in ["easy", "hard"]:
			items.append_array(GrammarData.pool_for(scopes, qtype, d, []))
	if items.is_empty():
		return
	for q in items:
		free_topic_by_id[String(q.get("id", ""))] = String(q.get("topic", ""))
	free_picker = QuestionPickerScript.new()
	free_picker.setup(items, Callable(self, "_grammar_question_key"), Callable(self, "_free_question_state"), FREE_GUARD_WEIGHTS, WRONG_RETRY_GAP)

func _free_question_state(qid: String) -> String:
	var mastery := LearnData.grammar_mastery(String(free_topic_by_id.get(qid, "")))
	var lv := String(mastery.get("level", "new"))
	return lv if FREE_GUARD_WEIGHTS.has(lv) else "new"

func _update_level_progress_ui() -> void:
	if not level_mode:
		return
	var prog := RouteData.node_progress(level_scope, level_node_id)
	level_required = int(prog.get("total", level_required))
	level_progress = int(prog.get("green", 0))
	if level_progress_bar != null:
		level_progress_bar.configure(prog.get("states", []))
	if level_modal_bar != null:
		level_modal_bar.configure(prog.get("states", []))

## 更新关卡题目的右上角状态文字，返回是否成功更新。
func _update_level_meta_label(extra: String = "") -> bool:
	if not level_mode or q_meta_label == null or current_q.is_empty():
		return false
	var unit := GrammarData.unit_by_id(selected_unit)
	q_meta_label.text = "已掌握 %d/%d · 答对≥6次且正确率≥90%%变绿 · 派出%s" % [level_progress, level_required, String(unit.get("name", ""))]
	return true

func _spawn_wrong_elite() -> void:
	var sx := ENEMY_FRONT_X + randf_range(8.0, 20.0)
	var cfg := {"id": "overlord", "x": sx, "y": _road_y(sx) + randf_range(-12.0, 12.0)}
	_spawn_enemy(cfg)
	_spawn_fx(Vector2(sx, float(cfg["y"])), "spawn", Color("#ff7b6b"), 0.55)
	_popup_text("敌方精英：深渊领主！", Vector2(sx - 90.0, float(cfg["y"]) - 52.0), Color("#ff8a72"))
	sfx.play("spawn", 0.08)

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
	var stem_bb := String(q.get("stem", "")).replace("\n", " ").replace("[", "[lb]")
	var explain_bb := String(q.get("explain", "")).replace("[", "[lb]")
	wrong_explain_label.text = "[color=#9fb3a8]题目：[/color]%s\n\n[color=#ffe08a][b][font_size=23]解析：[/font_size][/b][/color][color=#f5e6b8][b]%s[/b][/color]" % [stem_bb, explain_bb]
	wrong_overlay.visible = true

func _on_wrong_continue() -> void:
	wrong_overlay.visible = false
	explaining = false
	paused = false
	q_answered = false
	_load_question()

func _on_unit_pressed(uid: String) -> void:
	if battle_over or explaining or paused or level_mode:
		return
	if not GrammarData.unit_enabled(uid, enabled_scopes):
		return
	if selected_unit == uid:
		return
	selected_unit = uid
	_update_unit_buttons()
	_load_question()

# ============================================================ 单位生成与战斗
func _road_y(x: float) -> float:
	var cx := clampf(x, 0.0, 1200.0)
	var fi := cx / 50.0
	var i := int(fi)
	if i >= ROAD_PTS.size() - 1:
		return ROAD_PTS[ROAD_PTS.size() - 1].y
	return lerpf(ROAD_PTS[i].y, ROAD_PTS[i + 1].y, fi - float(i))

func _depth_scale(y: float) -> float:
	var t := clampf((y - LANE_Y_MIN) / (LANE_Y_MAX - LANE_Y_MIN), 0.0, 1.0)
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
		"pos": Vector2(ALLY_FRONT_X - randf_range(0.0, 16.0), _road_y(ALLY_FRONT_X) + randf_range(-16.0, 16.0)),
		"lane": randf_range(-16.0, 16.0),
		"atk_mult": 1.0, "debuff_t": 0.0, "dot_t": 0.0, "dot_dps": 0.0,
		"body": Vector2(54, 68), "flying": false, "node": null, "seed": randf() * TAU,
	}
	var ally_tex := String(u.get("tex", u.get("back", ""))).replace("_back", "_side")
	if not ResourceLoader.exists(ally_tex):
		ally_tex = String(u.get("tex", u.get("back", "")))
	e["node"] = _make_visual(ally_tex, e["body"], true, hp, false)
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
	var is_elite := mid == "overlord"
	var e := {
		"side": "enemy", "id": mid, "name": String(base.get("name", mid)),
		"role": String(base.get("role", "melee")), "role_key": String(base.get("role", "melee")),
		"hp": hp, "max_hp": hp, "atk": float(base.get("atk", 2.0)) * diff_atk,
		"range": float(base.get("range", 38.0)), "interval": float(base.get("interval", 1.1)),
		"speed": float(base.get("speed", 28.0)) * diff_speed, "shot": String(base.get("shot", "none")),
		"cooldown": randf_range(0.2, 0.9), "skill": base, "dying": false,
		"pos": Vector2(float(cfg.get("x", ENEMY_FRONT_X + 14.0)), float(cfg.get("y", _road_y(float(cfg.get("x", ENEMY_FRONT_X + 14.0))) + randf_range(-16.0, 16.0)))),
		"lane": randf_range(-16.0, 16.0),
		"atk_mult": 1.0, "debuff_t": 0.0, "dot_t": 0.0, "dot_dps": 0.0,
		"body": Vector2(84, 84) if is_elite else (Vector2(70, 70) if mid == "ogre" else Vector2(58, 58)),
		"flying": bool(base.get("fly", false)), "node": null, "seed": randf() * TAU,
	}
	e["node"] = _make_visual(String(base.get("tex", "")), e["body"], false, hp, e["flying"])
	e["node"].modulate = Color(1, 1, 1, 0)
	var target_mod := Color(1.0, 0.80, 0.68) if is_elite else Color.WHITE
	var tw := create_tween()
	tw.tween_property(e["node"], "modulate", target_mod, 0.25)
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
			spawn_timer = _answer_time_seconds() * diff_spawn_gap
			if spawn_queue.is_empty():
				wave_timer = maxf(8.0, _answer_time_seconds() * diff_wave_gap)
		return
	wave_timer -= delta
	if wave_timer <= 0.0:
		_start_wave()

func _start_wave() -> void:
	wave += 1
	_update_hud()
	var base_count := mini(6, 1 + int(float(wave) / 2.0))
	var count := clampi(int(round(float(base_count) * diff_count_scale)), 1, 7)
	if wave % 3 == 0:
		count = mini(7, count + 1)
	var kinds := ["grunt", "grunt", "troll", "ghoul", "ghoul", "gargoyle", "necromancer"]
	spawn_queue.clear()
	for i in count:
		var mid: String = kinds[randi() % kinds.size()]
		if wave % 3 == 0 and i == 0:
			mid = "ogre"
		elif wave >= 5 and randf() < 0.08:
			mid = "ogre"
		var sx := ENEMY_FRONT_X + randf_range(6.0, 22.0)
		spawn_queue.append({
			"id": mid,
			"x": sx,
			"y": _road_y(sx) + randf_range(-14.0, 14.0),
		})
	spawn_timer = 0.35

func _process(delta: float) -> void:
	_fx_time += delta
	for f in _fog_layers:
		var fn: TextureRect = f["node"]
		if is_instance_valid(fn):
			fn.position.x = float(f["base"]) + sin(_fx_time * float(f["speed"]) + float(f["phase"])) * float(f["amp"])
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
	var nx := clampf(float(e["pos"].x), ALLY_FRONT_X - 24.0, ENEMY_FRONT_X + 24.0)
	var ry := _road_y(nx)
	e["pos"] = Vector2(nx, clampf(float(e["pos"].y), ry - 26.0, ry + 26.0))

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
		if not hurt.is_empty():
			if e["pos"].distance_to(hurt["pos"]) > float(e["range"]) * 0.6:
				_move_toward(e, hurt["pos"], 0.8, delta)
		elif not enemy.is_empty():
			if e["pos"].distance_to(enemy["pos"]) > float(e["range"]) * 0.85:
				_move_toward(e, enemy["pos"], 0.85, delta)
		elif e["pos"].x < ENEMY_FRONT_X:
			_move_toward(e, Vector2(ENEMY_FRONT_X, _road_y(ENEMY_FRONT_X) + float(e.get("lane", 0.0))), 0.85, delta)
		# 不自动攻击敌方大本营：只有答对触发的冲锋才能削减敌方大本营
		return
	var enemy := _nearest_enemy(e["pos"])
	if enemy.is_empty():
		if e["pos"].x < ENEMY_FRONT_X:
			_move_toward(e, Vector2(ENEMY_FRONT_X, _road_y(ENEMY_FRONT_X) + float(e.get("lane", 0.0))), 1.0, delta)
		# 不自动攻击敌方大本营：只有答对触发的冲锋才能削减敌方大本营
		return
	var d: float = e["pos"].distance_to(enemy["pos"])
	if d > float(e["range"]):
		var bias := Vector2(sin(float(e["seed"]) * 2.1), cos(float(e["seed"]) * 1.7)) * 12.0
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
	if e["pos"].x > ALLY_FRONT_X:
		_move_toward(e, Vector2(ALLY_FRONT_X, _road_y(ALLY_FRONT_X) + float(e.get("lane", 0.0))), 1.0, delta)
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
					var ax := clampf(a.x - push.x, ALLY_FRONT_X - 24.0, ENEMY_FRONT_X + 24.0)
					var bx := clampf(b.x + push.x, ALLY_FRONT_X - 24.0, ENEMY_FRONT_X + 24.0)
					group[i]["pos"] = Vector2(ax, clampf(a.y - push.y, _road_y(ax) - 26.0, _road_y(ax) + 26.0))
					group[j]["pos"] = Vector2(bx, clampf(b.y + push.y, _road_y(bx) - 26.0, _road_y(bx) + 26.0))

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
	# 敌方单位攻击我方大本营
	var dmg := float(e["atk"]) * float(e["atk_mult"]) * 0.65 * diff_gate_dmg
	gate_hp = maxf(0.0, gate_hp - dmg)
	_update_hud()
	sfx.play("hurt", 0.1)
	_popup_text("-%d" % int(round(dmg)), Vector2(ALLY_FRONT_X - 16.0, clampf(e["pos"].y, LANE_Y_MIN, LANE_Y_MAX) - 30.0), UIStyle.COL_DANGER)
	if ally_base_hp_fill != null:
		UIStyle.flash_color(ally_base_hp_fill, Color(1.0, 0.5, 0.45, 1.0), 0.18)
	if gate_hp <= 0.0 and not battle_over:
		_game_over(false)

func _damage_enemy_base(dmg: float) -> void:
	# 仅在答对触发冲锋时调用：攻击敌方大本营
	enemy_hp = maxf(0.0, enemy_hp - dmg)
	_update_hud()
	sfx.play("hurt", 0.1)
	_popup_text("冲锋 -%d" % int(round(dmg)), Vector2(ENEMY_FRONT_X + 16.0, clampf(_road_y(ENEMY_FRONT_X), LANE_Y_MIN, LANE_Y_MAX) - 30.0), Color("#ffe08a"))
	if enemy_base_hp_fill != null:
		UIStyle.flash_color(enemy_base_hp_fill, Color(1.0, 0.6, 0.5, 1.0), 0.18)
	if enemy_hp <= 0.0 and not battle_over:
		if level_mode:
			# 关卡模式：击破敌方大本营不算通关，必须本关全部题目答对≥6次且正确率≥90%变绿。
			enemy_hp = MAX_ENEMY_HP
			_update_hud()
			_popup_text("全部题目变绿才能通关！", Vector2(ENEMY_FRONT_X - 120.0, 200.0), Color("#ffe08a"))
		else:
			_game_over(true)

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
	var bob := 0.0
	if not e["dying"]:
		bob = sin(_fx_time * 5.2 + float(e["seed"])) * 1.3
	node.position = p + Vector2(0, bob)
	node.scale = Vector2(-s if String(e["side"]) == "enemy" else s, s)
	node.z_index = int(p.y)
	node.hp = float(e["hp"])
	node.max_hp = float(e["max_hp"])

# ============================================================ 按钮
func _on_level_cleared() -> void:
	battle_over = true
	paused = true
	_update_level_progress_ui()
	if level_modal_bar != null:
		level_modal_bar.configure(RouteData.node_progress(level_scope, level_node_id).get("states", []))
	LearnData.record_level_clear(RouteData.node_key(level_scope, level_node_id))
	sfx.play("levelup", 0.0)
	if level_overlay != null:
		level_overlay.visible = true
	var msg := "知识点：%s\n本关 %d 道题全部达到答对≥6次且正确率≥90%%\n累计答对 %d 题 · 答错 %d 题 · 击杀 %d 只怪物" % [
		String(level_node.get("title", "")), level_required, correct_count, wrong_count, kills]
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

func _game_over(win: bool = false) -> void:
	battle_over = true
	paused = true
	sfx.play("levelup" if win else "gameover")
	if gameover_title_label != null:
		gameover_title_label.text = "战斗胜利" if win else "我方大本营失守"
		gameover_title_label.add_theme_color_override("font_color", UIStyle.COL_ACCENT if win else UIStyle.COL_DANGER)
	var line1 := "攻破敌方大本营！" if win else "撑到第 %d 波" % wave
	gameover_stats_label.text = "%s\n击杀 %d 只怪物 · 答对 %d 题 · 答错 %d 题" % [line1, kills, correct_count, wrong_count]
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
	elif next_q_btn != null and next_q_btn.visible:
		_on_next_question_pressed()
		get_viewport().set_input_as_handled()
