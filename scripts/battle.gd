extends Control
## 异形来袭：答对题目囤积子弹，机枪手自动射击沿弯曲道路走来的妖魔鬼怪。
## 开局选择出题类型：看英文选中文 / 看中文拼写 / 听单词选中文（听发音选中文，答对均 +1 子弹；拼写作答时妖魔减速）。
## 开局可选择难度（简单/普通/困难）与每局题量（20/30/40/50/全部）；同一局按权重抽题、允许重复但不会连续出同一题；
## 答错隔 3 题重练直到答对；题量模式答满指定题数通关，「全部」模式覆盖所有单词且无待重练后通关。
## 难度在开局选定后全程固定，不会中途提升；答错时弹出记忆窗口并暂停游戏。

const QuestionPickerScript := preload("res://scripts/question_picker.gd")
const UIStyle := preload("res://scripts/ui_style.gd")
const LearnData := preload("res://scripts/learn_data.gd")
const SfxScript := preload("res://scripts/sfx.gd")
const WordBank := preload("res://scripts/word_bank.gd")
const Selection := preload("res://scripts/selection.gd")
const MonsterVisual := preload("res://scripts/monster_visual.gd")
const GunnerVisual := preload("res://scripts/gunner_visual.gd")
const BulletVisual := preload("res://scripts/bullet_visual.gd")
const PathData := preload("res://scripts/path_data.gd")
const PathVisual := preload("res://scripts/path_visual.gd")
const BLOOD_VISUAL := preload("res://scripts/blood_visual.gd")
const StoneReward := preload("res://scripts/stone_reward.gd")
const AudioHelper := preload("res://scripts/audio_helper.gd")
const SPEAKER_ICON := preload("res://data/sprites/speaker.svg")
const IPA_FONT := preload("res://assets/fonts/DejaVuSans.ttf")
const HEART_ICON := preload("res://data/sprites/heart.svg")
const BULLET_ICON := preload("res://data/sprites/bullet.svg")
const SKULL_ICON := preload("res://data/sprites/skull.svg")
const BATTLE_BG := preload("res://data/sprites/background_battle.svg")

const MAX_HP := 100
const ZOMBIE_DAMAGE := 20
const BULLETS_CHOICE := 1
const BULLETS_SPELL := 1
const QUESTION_MODES := ["choice", "spell", "listening"]
## 需要键盘拼写的题型（答题期间妖魔减速）
const TYPING_MODES := ["spell"]
const SPAWN_INTERVAL := 3.6
const FIRE_INTERVAL := 0.55
const NEAR_ATTACK_DIST := 90.0
const SPELL_SLOW_FACTOR := 0.5
const BULLET_TRAVEL_TIME := 0.34
const WRONG_RETRY_GAP := 3
## 单词抽题权重：已掌握 / 未掌握 / 未接触（按当前玩法各自的掌握状态）
const WORD_PICK_WEIGHTS := {"mastered": 5.0, "unmastered": 25.0, "unseen": 30.0}
const DIFFICULTY_PRESETS := {
	"easy": {"label": "简单", "speed": 0.85, "spawn": 4.2},
	"normal": {"label": "普通", "speed": 1.0, "spawn": 3.6},
	"hard": {"label": "困难", "speed": 1.12, "spawn": 3.25},
}
const FIELD_RECT := Rect2(24, 78, 760, 658)
const FIELD_SCALE := 0.88
const PANEL_RECT := Rect2(804, 78, 372, 658)
const MONSTER_SIZE := Vector2(64, 64)
const GUNNER_SIZE := Vector2(96, 96)
const GUNNER_PIVOT_Y := 0.55
const MONSTER_KINDS := [
	{"id": "alien", "weight": 3, "speed": [56.0, 78.0], "colors": [Color("#b7ff6a"), Color("#4a6b3a")]},
	{"id": "demon", "weight": 2, "speed": [42.0, 60.0], "colors": [Color("#ff8a5c"), Color("#8f1a26")]},
	{"id": "ghost", "weight": 2, "speed": [68.0, 90.0], "colors": [Color("#8ff4ff"), Color("#2a8fb0")]},
	{"id": "skeleton", "weight": 2, "speed": [52.0, 72.0], "colors": [Color("#efe7d2"), Color("#9c8a66")]},
]

var words: Array = []
var hp := MAX_HP
var bullets := 0
var kills := 0
var stone_reward = null
var correct_count := 0
var question_index := 0
var game_time := 0.0
var game_over := false
var qtype := ""
var current_word: Dictionary = {}
var last_word := ""
var picker = null
var used_word_keys: Array = []
var current_is_retry := false
var round_finished := false
var answered := false
var zombies: Array = []
var path_length := 0.0
var difficulty_preset: Dictionary = {}
var modal_open := false
var modal_root: Control = null
var field_base_pos := Vector2.ZERO

var sfx
var word_player: AudioStreamPlayer
var field: Panel
var gunner
var hp_bar: ProgressBar
var hp_label: Label
var bullets_label: Label
var kills_label: Label
var difficulty_label: Label
var q_type_label: Label
var q_index_label: Label
var q_prompt: Label
var q_phonetic: Label
var q_area: VBoxContainer
var q_feedback: Label
var modal_speaker_btn: Button = null
var q_play_btn: Button = null
var advance_timer: Timer
var spawn_timer := 1.2
var fire_timer := 0.0
var answer_edit: LineEdit
var submit_btn: Button
var choice_buttons: Array = []

func _ready() -> void:
	theme = UIStyle.make_theme()
	path_length = PathData.total_length()
	words = _load_selected_words()
	if words.is_empty():
		words = WordBank.load_all()
	if words.is_empty():
		words = [{"word": "abandon", "meaning": "放弃；抛弃"}]
	_build_picker()
	var difficulty_key := String(Selection.difficulty)
	if not DIFFICULTY_PRESETS.has(difficulty_key):
		difficulty_key = "normal"
	difficulty_preset = DIFFICULTY_PRESETS[difficulty_key]
	word_player = AudioStreamPlayer.new()
	add_child(word_player)
	sfx = SfxScript.new()
	add_child(sfx)
	advance_timer = Timer.new()
	advance_timer.one_shot = true
	add_child(advance_timer)
	stone_reward = StoneReward.new()
	add_child(stone_reward)
	_build_ui()
	_update_hud()
	_new_question()

func _load_selected_words() -> Array:
	var books: Array = WordBank.load_books()
	for b in books:
		if String(b.get("id", "")) == Selection.book_id:
			return WordBank.book_words(b, Selection.unit_id)
	return []

func _build_picker() -> void:
	qtype = String(Selection.question_mode)
	if not qtype in QUESTION_MODES:
		qtype = "choice"
	var unique: Array = []
	var seen := {}
	for w in words:
		if not (w is Dictionary):
			continue
		var key := _word_key(w)
		if key == "" or seen.has(key):
			continue
		# 听单词选中文必须能播放发音；既无音频文件又无系统 TTS 的词不进入该题池
		if qtype == "listening" and not AudioHelper.has_audio_support(key, w):
			continue
		seen[key] = true
		unique.append(w)
	# 候选池始终是整个所选范围，不再按题量截断；题量只决定本局答多少题
	picker = QuestionPickerScript.new()
	picker.setup(unique, Callable(self, "_word_key"), Callable(self, "_word_state"), WORD_PICK_WEIGHTS, WRONG_RETRY_GAP)

func _word_state(key: String) -> String:
	return LearnData.word_state(String(Selection.book_id), key, qtype)

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = UIStyle.COL_BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# ---------- 顶部 HUD ----------
	var heart_icon := TextureRect.new()
	heart_icon.texture = HEART_ICON
	heart_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	heart_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	heart_icon.position = Vector2(26, 24)
	heart_icon.size = Vector2(24, 24)
	heart_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(heart_icon)

	hp_bar = ProgressBar.new()
	hp_bar.position = Vector2(56, 26)
	hp_bar.size = Vector2(200, 18)
	hp_bar.min_value = 0
	hp_bar.max_value = MAX_HP
	hp_bar.value = hp
	hp_bar.show_percentage = false
	hp_bar.add_theme_stylebox_override("background", UIStyle.flat(Color("#22342a"), 6))
	hp_bar.add_theme_stylebox_override("fill", UIStyle.flat(UIStyle.COL_ACCENT_DARK, 6))
	add_child(hp_bar)

	hp_label = Label.new()
	hp_label.position = Vector2(262, 24)
	hp_label.text = "%d / %d" % [hp, MAX_HP]
	hp_label.add_theme_font_size_override("font_size", 17)
	hp_label.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	add_child(hp_label)

	difficulty_label = Label.new()
	difficulty_label.position = Vector2(350, 25)
	difficulty_label.add_theme_font_size_override("font_size", 15)
	difficulty_label.add_theme_color_override("font_color", UIStyle.COL_GOLD)
	add_child(difficulty_label)

	var bullet_icon := TextureRect.new()
	bullet_icon.texture = BULLET_ICON
	bullet_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bullet_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bullet_icon.position = Vector2(474, 18)
	bullet_icon.size = Vector2(22, 28)
	bullet_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bullet_icon)

	bullets_label = Label.new()
	bullets_label.position = Vector2(500, 19)
	bullets_label.add_theme_font_size_override("font_size", 22)
	bullets_label.add_theme_color_override("font_color", UIStyle.COL_GOLD)
	add_child(bullets_label)

	var skull_icon := TextureRect.new()
	skull_icon.texture = SKULL_ICON
	skull_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	skull_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	skull_icon.position = Vector2(630, 19)
	skull_icon.size = Vector2(24, 28)
	skull_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(skull_icon)

	kills_label = Label.new()
	kills_label.position = Vector2(658, 21)
	kills_label.add_theme_font_size_override("font_size", 19)
	kills_label.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	add_child(kills_label)

	var back_btn := Button.new()
	back_btn.text = "返回选择"
	back_btn.position = Vector2(28, 700)
	back_btn.size = Vector2(100, 34)
	UIStyle.style_button(back_btn, UIStyle.COL_PANEL_LIGHT, Color("#2b4c3c"), Color("#132019"), UIStyle.COL_TEXT, 14, 6)
	back_btn.pressed.connect(_on_back_pressed)
	UIStyle.add_button_sfx(back_btn, sfx)
	add_child(back_btn)

	# ---------- 战场 ----------
	field = Panel.new()
	field_base_pos = FIELD_RECT.position + FIELD_RECT.size * (1.0 - FIELD_SCALE) * 0.5
	field.position = field_base_pos
	field.size = FIELD_RECT.size
	field.scale = Vector2(FIELD_SCALE, FIELD_SCALE)
	field.clip_contents = true
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_theme_stylebox_override("panel", UIStyle.flat(Color("#0a1018"), 16, Color("#33465c"), 1))
	add_child(field)

	var field_bg := TextureRect.new()
	field_bg.texture = BATTLE_BG
	field_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	field_bg.stretch_mode = TextureRect.STRETCH_SCALE
	field_bg.position = Vector2.ZERO
	field_bg.size = FIELD_RECT.size
	field_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_child(field_bg)

	var road := PathVisual.new()
	road.position = Vector2.ZERO
	road.size = FIELD_RECT.size
	field.add_child(road)

	gunner = GunnerVisual.new()
	gunner.size = GUNNER_SIZE
	gunner.position = Vector2((FIELD_RECT.size.x - GUNNER_SIZE.x) * 0.5, FIELD_RECT.size.y - GUNNER_SIZE.y - 8.0)
	field.add_child(gunner)

	# ---------- 右侧题目面板 ----------
	var right := PanelContainer.new()
	right.position = PANEL_RECT.position
	right.size = PANEL_RECT.size
	right.add_theme_stylebox_override("panel", UIStyle.flat(UIStyle.COL_PANEL, 16, UIStyle.COL_BORDER, 1))
	add_child(right)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 16)
	right.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)

	var head := HBoxContainer.new()
	vb.add_child(head)
	q_type_label = Label.new()
	q_type_label.add_theme_font_size_override("font_size", 22)
	q_type_label.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
	q_type_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(q_type_label)
	q_index_label = Label.new()
	q_index_label.add_theme_font_size_override("font_size", 16)
	q_index_label.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	head.add_child(q_index_label)

	q_prompt = Label.new()
	q_prompt.custom_minimum_size = Vector2(0, 84)
	q_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	q_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q_prompt.add_theme_font_size_override("font_size", 34)
	q_prompt.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	vb.add_child(q_prompt)

	q_phonetic = Label.new()
	q_phonetic.custom_minimum_size = Vector2(0, 28)
	q_phonetic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q_phonetic.add_theme_font_size_override("font_size", 22)
	q_phonetic.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	q_phonetic.add_theme_font_override("font", IPA_FONT)
	vb.add_child(q_phonetic)

	q_area = VBoxContainer.new()
	q_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	q_area.add_theme_constant_override("separation", 10)
	vb.add_child(q_area)

	q_feedback = Label.new()
	q_feedback.custom_minimum_size = Vector2(0, 34)
	q_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q_feedback.add_theme_font_size_override("font_size", 18)
	vb.add_child(q_feedback)

	var hint := Label.new()
	hint.text = "答对 +1 子弹 · 拼写时妖魔减速 · 答错暂停记忆"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	vb.add_child(hint)

func _update_hud() -> void:
	hp_bar.value = hp
	hp_label.text = "%d / %d" % [hp, MAX_HP]
	var fill_col: Color = UIStyle.COL_ACCENT_DARK
	if hp <= 20:
		fill_col = UIStyle.COL_DANGER
	elif hp <= 50:
		fill_col = UIStyle.COL_GOLD
	hp_bar.add_theme_stylebox_override("fill", UIStyle.flat(fill_col, 6))
	bullets_label.text = "子弹 %d" % bullets
	kills_label.text = "击杀 %d" % kills
	difficulty_label.text = String(difficulty_preset.get("label", "普通"))

# ---------------- 题目 ----------------

func _should_finish_round() -> bool:
	if game_over or round_finished:
		return false
	var limit := int(Selection.question_count)
	if limit > 0:
		return question_index >= limit
	return picker != null and picker.coverage_complete()

func _new_question() -> void:
	if game_over or round_finished:
		return
	if _should_finish_round():
		_round_complete()
		return
	answered = false
	qtype = String(Selection.question_mode)
	if not qtype in QUESTION_MODES:
		qtype = "choice"
	var pick: Dictionary = picker.next() if picker != null else {}
	if pick.is_empty():
		_round_complete()
		return
	question_index += 1
	current_is_retry = picker.last_was_retry()
	last_word = String(pick.get("word", ""))
	current_word = pick
	var used_key := _word_key(pick)
	if not used_word_keys.has(used_key):
		used_word_keys.append(used_key)
	_clear_q_area()
	q_feedback.text = ""
	var limit := int(Selection.question_count)
	if current_is_retry:
		q_index_label.text = "错题复习"
	elif limit > 0:
		q_index_label.text = "第 %d / %d 题" % [question_index, limit]
	else:
		q_index_label.text = "第 %d 题 · 已覆盖 %d/%d" % [question_index, picker.coverage_count(), picker.total_count()]
	choice_buttons.clear()
	answer_edit = null
	submit_btn = null
	q_play_btn = null
	if qtype == "choice":
		q_type_label.text = "看英文选中文"
		q_prompt.text = String(pick.get("word", ""))
		q_phonetic.text = String(pick.get("phonetic", ""))
		_build_choices(pick)
	elif qtype == "spell":
		q_type_label.text = "看中文拼写"
		q_prompt.text = String(pick.get("meaning", ""))
		q_phonetic.text = ""
		_build_spell_input()
	else:
		# 听单词选中文：不显示英文单词与音标，只播放发音，从 4 个中文意思中选
		q_type_label.text = "听单词选中文"
		q_prompt.text = "听发音，选中文"
		q_phonetic.text = ""
		_build_listening_input(pick)
		_play_word.call_deferred()

func _clear_q_area() -> void:
	for c in q_area.get_children():
		q_area.remove_child(c)
		c.queue_free()

func _build_choices(pick: Dictionary) -> void:
	var meaning := String(pick.get("meaning", ""))
	var pool: Array = []
	var seen := {meaning: true}
	for w in words:
		var m := String(w.get("meaning", ""))
		if m != "" and not seen.has(m):
			seen[m] = true
			pool.append(m)
	pool.shuffle()
	var options: Array = [meaning]
	for i in min(3, pool.size()):
		options.append(pool[i])
	options.shuffle()
	for opt in options:
		var btn := Button.new()
		var opt_text := String(opt)
		var long_opt := opt_text.length() > 16
		btn.text = opt_text
		btn.custom_minimum_size = Vector2(0, 58 if not long_opt else 46)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIStyle.style_button(btn, Color("#1f3a2d"), Color("#2c5541"), Color("#152820"), UIStyle.COL_TEXT, 22 if not long_opt else 18, 10 if not long_opt else 7)
		btn.pressed.connect(_on_choice_pressed.bind(String(opt), btn))
		UIStyle.add_button_sfx(btn, sfx)
		q_area.add_child(btn)
		choice_buttons.append(btn)

## 听单词选中文：大号「再听一遍」按钮 + 4 个中文意思选项（进题时自动播一遍发音）。
func _build_listening_input(pick: Dictionary) -> void:
	q_play_btn = Button.new()
	q_play_btn.text = " 再听一遍"
	q_play_btn.icon = SPEAKER_ICON
	q_play_btn.expand_icon = true
	q_play_btn.add_theme_constant_override("icon_max_width", 32)
	q_play_btn.focus_mode = Control.FOCUS_NONE
	q_play_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	q_play_btn.custom_minimum_size = Vector2(0, 74)
	q_play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle.style_button(q_play_btn, UIStyle.COL_PANEL_LIGHT, Color("#2b4c3c"), Color("#132019"), UIStyle.COL_TEXT, 24, 12)
	q_play_btn.pressed.connect(_on_play_word_pressed)
	UIStyle.add_button_sfx(q_play_btn, sfx)
	q_area.add_child(q_play_btn)
	_build_choices(pick)

func _build_spell_input() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	q_area.add_child(row)
	answer_edit = LineEdit.new()
	answer_edit.placeholder_text = "输入英文单词"
	answer_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	answer_edit.custom_minimum_size = Vector2(0, 58)
	answer_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	answer_edit.add_theme_font_size_override("font_size", 28)
	answer_edit.add_theme_stylebox_override("normal", UIStyle.flat(Color("#0f1c17"), 10, UIStyle.COL_BORDER, 1))
	answer_edit.add_theme_stylebox_override("focus", UIStyle.flat(Color("#12241d"), 10, UIStyle.COL_ACCENT, 2))
	answer_edit.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	answer_edit.add_theme_color_override("placeholder_color", UIStyle.COL_MUTED)
	answer_edit.text_submitted.connect(_on_spell_submitted)
	row.add_child(answer_edit)
	submit_btn = Button.new()
	submit_btn.text = "提交"
	submit_btn.custom_minimum_size = Vector2(96, 58)
	UIStyle.style_button(submit_btn, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 22, 10)
	submit_btn.pressed.connect(_on_submit_pressed)
	UIStyle.add_button_sfx(submit_btn, sfx)
	row.add_child(submit_btn)
	answer_edit.call_deferred("grab_focus")

func _mark_button(btn: Button, ok: bool) -> void:
	UIStyle.pulse(btn, 1.05, 0.16)
	var col: Color = UIStyle.COL_ACCENT if ok else UIStyle.COL_DANGER
	var sb := UIStyle.flat(col.darkened(0.6), 10, col, 2)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("disabled", sb)
	btn.add_theme_color_override("font_disabled_color", UIStyle.COL_TEXT)

func _on_choice_pressed(meaning: String, btn: Button) -> void:
	if answered or game_over or modal_open or round_finished:
		return
	answered = true
	for b in choice_buttons:
		b.disabled = true
	var correct_meaning := String(current_word.get("meaning", ""))
	if meaning == correct_meaning:
		_mark_button(btn, true)
		_handle_correct()
	else:
		_mark_button(btn, false)
		for b in choice_buttons:
			if b.text == correct_meaning:
				_mark_button(b, true)
		_handle_wrong()

func _on_submit_pressed() -> void:
	if answer_edit:
		_on_spell_submitted(answer_edit.text)

func _on_spell_submitted(text: String) -> void:
	if answered or game_over or modal_open or round_finished:
		return
	var norm := WordBank.normalize(text)
	if norm == "":
		UIStyle.pulse(q_feedback, 1.08, 0.15)
		q_feedback.text = "请输入单词"
		q_feedback.add_theme_color_override("font_color", UIStyle.COL_MUTED)
		return
	answered = true
	if answer_edit:
		answer_edit.editable = false
	if submit_btn:
		submit_btn.disabled = true
	if norm == WordBank.normalize(String(current_word.get("word", ""))):
		_handle_correct()
	else:
		_handle_wrong()

func _play_word() -> void:
	if current_word.is_empty():
		return
	AudioHelper.play(word_player, String(current_word.get("word", "")), current_word)

func _on_play_word_pressed() -> void:
	_play_word()

func _used_word_keys() -> Array:
	return used_word_keys

func _handle_correct() -> void:
	LearnData.record_word(current_word, String(Selection.book_id), String(current_word.get("unit", Selection.unit_id)), true, qtype)
	if picker != null:
		picker.record(_word_key(current_word), true)
	correct_count += 1
	var gain: int = BULLETS_CHOICE if qtype == "choice" else BULLETS_SPELL
	bullets += gain
	sfx.play("correct")
	q_phonetic.text = String(current_word.get("phonetic", ""))
	_play_word()
	if qtype in TYPING_MODES:
		q_feedback.text = "答对了！%s · 子弹 +%d" % [String(current_word.get("word", "")), gain]
	elif qtype == "listening":
		q_prompt.text = String(current_word.get("word", ""))
		q_feedback.text = "答对了！子弹 +%d" % gain
	else:
		q_feedback.text = "答对了！子弹 +%d" % gain
	q_feedback.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
	_update_hud()
	UIStyle.pulse(bullets_label, 1.22, 0.18)
	_spawn_hud_pop(bullets_label.position + Vector2(26, 30), "+%d 子弹" % gain)
	_advance_after(0.45)

func _word_key(data: Dictionary) -> String:
	return String(data.get("word", "")).strip_edges().to_lower()

func _handle_wrong() -> void:
	LearnData.record_word(current_word, String(Selection.book_id), String(current_word.get("unit", Selection.unit_id)), false, qtype)
	if picker != null:
		picker.record(_word_key(current_word), false)
	sfx.play("wrong")
	q_phonetic.text = String(current_word.get("phonetic", ""))
	q_feedback.text = "答错了，正确答案：%s（%s）" % [
		String(current_word.get("word", "")),
		String(current_word.get("meaning", "")),
	]
	q_feedback.add_theme_color_override("font_color", UIStyle.COL_DANGER)
	_open_wrong_modal()

func _open_wrong_modal() -> void:
	if modal_open or game_over:
		return
	modal_open = true
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.62)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	modal_root = overlay
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	panel.add_theme_stylebox_override("panel", UIStyle.flat(Color("#16261f"), 18, UIStyle.COL_GOLD, 2))
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 26)
	panel.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	margin.add_child(vb)
	var title := Label.new()
	title.text = "答错了 · 先记住它"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", UIStyle.COL_DANGER)
	vb.add_child(title)
	var word_row := HBoxContainer.new()
	word_row.alignment = BoxContainer.ALIGNMENT_CENTER
	word_row.add_theme_constant_override("separation", 8)
	vb.add_child(word_row)
	var word_lbl := Label.new()
	word_lbl.text = String(current_word.get("word", ""))
	word_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	word_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	word_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	word_lbl.add_theme_font_size_override("font_size", 46)
	word_lbl.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	word_row.add_child(word_lbl)
	modal_speaker_btn = Button.new()
	modal_speaker_btn.text = " 听发音"
	modal_speaker_btn.icon = SPEAKER_ICON
	modal_speaker_btn.expand_icon = true
	modal_speaker_btn.add_theme_constant_override("icon_max_width", 26)
	modal_speaker_btn.focus_mode = Control.FOCUS_NONE
	modal_speaker_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	modal_speaker_btn.custom_minimum_size = Vector2(124, 50)
	modal_speaker_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UIStyle.style_button(modal_speaker_btn, UIStyle.COL_PANEL_LIGHT, Color("#2b4c3c"), Color("#132019"), UIStyle.COL_TEXT, 16, 10)
	modal_speaker_btn.pressed.connect(_on_play_word_pressed)
	UIStyle.add_button_sfx(modal_speaker_btn, sfx)
	word_row.add_child(modal_speaker_btn)
	var phon_lbl := Label.new()
	phon_lbl.text = String(current_word.get("phonetic", ""))
	phon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	phon_lbl.add_theme_font_size_override("font_size", 22)
	phon_lbl.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	phon_lbl.add_theme_font_override("font", IPA_FONT)
	vb.add_child(phon_lbl)
	var meaning_lbl := Label.new()
	meaning_lbl.text = String(current_word.get("meaning", ""))
	meaning_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meaning_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meaning_lbl.add_theme_font_size_override("font_size", 26)
	meaning_lbl.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
	vb.add_child(meaning_lbl)
	var tip := Label.new()
	tip.text = "游戏已暂停，记好后点下方按钮继续"
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.add_theme_font_size_override("font_size", 16)
	tip.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	vb.add_child(tip)
	var ok := Button.new()
	ok.text = "已记住 · 继续"
	ok.custom_minimum_size = Vector2(240, 56)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UIStyle.style_button(ok, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 22, 10)
	ok.pressed.connect(_on_wrong_confirm)
	UIStyle.add_button_sfx(ok, sfx)
	vb.add_child(ok)
	overlay.modulate = Color(1, 1, 1, 0)
	panel.modulate = Color(1, 1, 1, 0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(overlay, "modulate", Color.WHITE, 0.14)
	tw.tween_property(panel, "modulate", Color.WHITE, 0.18)
	await get_tree().process_frame
	if is_instance_valid(panel):
		UIStyle.pulse(panel, 1.04, 0.2)

func _on_wrong_confirm() -> void:
	_play_word()
	if modal_root and is_instance_valid(modal_root):
		modal_root.queue_free()
	modal_root = null
	modal_speaker_btn = null
	modal_open = false
	_advance_after(0.15)

func _advance_after(sec: float) -> void:
	if game_over or round_finished:
		return
	var token := question_index
	advance_timer.start(sec)
	await advance_timer.timeout
	if game_over or round_finished or modal_open or token != question_index:
		return
	_new_question()

# ---------------- 僵尸与射击 ----------------

func _pick_monster_kind() -> Dictionary:
	var total := 0
	for k in MONSTER_KINDS:
		total += int(k["weight"])
	var roll := randi() % total
	for k in MONSTER_KINDS:
		roll -= int(k["weight"])
		if roll < 0:
			return k
	return MONSTER_KINDS[0]

func _spawn_zombie() -> void:
	var kind := _pick_monster_kind()
	var m := MonsterVisual.new()
	m.kind = String(kind["id"])
	m.size = MONSTER_SIZE
	m.pivot_offset = MONSTER_SIZE * 0.5
	m.position = PathData.sample(0.0) - MONSTER_SIZE * 0.5
	field.add_child(m)
	var spd: Array = kind["speed"]
	var cols: Array = kind["colors"]
	zombies.append({
		"node": m,
		"kind": String(kind["id"]),
		"speed": randf_range(float(spd[0]), float(spd[1])),
		"phase": randf_range(0.0, TAU),
		"age": 0.0,
		"colors": cols,
		"dist": 0.0,
		"facing": 1.0,
		"lean": 0.0,
	})
	sfx.play("spawn", 0.15)

func _target_zombie() -> Dictionary:
	var best: Dictionary = {}
	for z in zombies:
		if best.is_empty() or float(z.get("dist", 0.0)) > float(best.get("dist", 0.0)):
			best = z
	return best

func _difficulty_speed_mult() -> float:
	return float(difficulty_preset.get("speed", 1.0))

func _spawn_interval() -> float:
	return float(difficulty_preset.get("spawn", SPAWN_INTERVAL))

func _update_gunner_aim() -> void:
	var z := _target_zombie()
	if z.is_empty():
		return
	var node: Control = z["node"]
	var target_pos := node.position + node.size * 0.5
	var pivot: Vector2 = gunner.position + Vector2(gunner.size.x * 0.5, gunner.size.y * GUNNER_PIVOT_Y)
	gunner.aim_angle = (target_pos - pivot).angle()

func _process(delta: float) -> void:
	if game_over or modal_open or round_finished:
		return
	game_time += delta
	# 妖魔沿道路前进与到达判定
	for i in range(zombies.size() - 1, -1, -1):
		var z: Dictionary = zombies[i]
		var node: Control = z["node"]
		z["age"] = float(z.get("age", 0.0)) + delta
		var phase := float(z.get("phase", 0.0))
		var speed := float(z["speed"]) * _monster_speed_factor() * _difficulty_speed_mult()
		z["dist"] = float(z.get("dist", 0.0)) + speed * delta
		var dist := float(z["dist"])
		if dist >= path_length:
			zombies.remove_at(i)
			node.queue_free()
			_damage_gunner()
			if game_over:
				return
			continue
		var pos_now := PathData.sample(dist)
		var pos_ahead := PathData.sample(minf(dist + 6.0, path_length))
		var dir := pos_ahead - pos_now
		if dir.length() < 0.01:
			dir = Vector2.DOWN
		node.position = pos_now - node.size * 0.5
		var grow := clampf(float(z["age"]) / 0.25, 0.0, 1.0)
		var sc := 0.72 + 0.28 * grow
		var facing := float(z.get("facing", 1.0))
		if dir.x < -0.35:
			facing = -1.0
		elif dir.x > 0.35:
			facing = 1.0
		var target_lean := 0.0
		if String(z.get("kind", "")) != "ghost" and absf(dir.x) > absf(dir.y) * 1.5:
			target_lean = signf(dir.x) * 0.16
		var lean := lerpf(float(z.get("lean", 0.0)), target_lean, clampf(delta * 8.0, 0.0, 1.0))
		z["facing"] = facing
		z["lean"] = lean
		node.scale = Vector2(sc * facing, sc)
		node.rotation = lean
		var near_end: bool = path_length - dist <= NEAR_ATTACK_DIST
		var hop_now := 0.0
		if not near_end and String(z.get("kind", "")) != "ghost" and absf(dir.x) > absf(dir.y) * 1.5:
			var hop_phase := fmod(dist, 56.0) / 56.0
			hop_now = sin(hop_phase * PI) * 9.0
		node.hop = hop_now
		node.set_anim("attack" if near_end else "walk")
		node.anim_speed = clampf(speed / 36.0, 0.7, 1.6)
		if String(z.get("kind", "")) == "ghost":
			node.modulate = Color(1, 1, 1, 0.86 + 0.14 * sin(game_time * 5.0 + phase))
	# 刷妖魔
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = _spawn_interval()
		_spawn_zombie()
	# 瞄准 + 自动射击
	_update_gunner_aim()
	fire_timer -= delta
	if fire_timer <= 0.0 and bullets > 0 and not zombies.is_empty():
		fire_timer = FIRE_INTERVAL
		_fire()
	elif fire_timer < 0.0:
		fire_timer = 0.0
	gunner.flash = max(0.0, gunner.flash - delta * 5.0)
	gunner.queue_redraw()

func _fire() -> void:
	var z := _target_zombie()
	if z.is_empty():
		return
	var node: Control = z["node"]
	var target_pos := node.position + node.size * 0.5
	var pivot: Vector2 = gunner.position + Vector2(gunner.size.x * 0.5, gunner.size.y * GUNNER_PIVOT_Y)
	gunner.aim_angle = (target_pos - pivot).angle()
	gunner.flash = 1.0
	bullets -= 1
	_update_hud()
	sfx.play("shot", 0.08)
	var dir := Vector2.from_angle(gunner.aim_angle)
	_spawn_muzzle_sparks(pivot + dir * 42.0, dir)
	var bullet := BulletVisual.new()
	bullet.size = Vector2(26, 26)
	bullet.position = pivot - bullet.size * 0.5
	field.add_child(bullet)
	var tw := create_tween()
	tw.tween_property(bullet, "position", target_pos - bullet.size * 0.5, BULLET_TRAVEL_TIME).set_trans(Tween.TRANS_LINEAR)
	tw.tween_callback(_on_bullet_hit.bind(z, bullet, target_pos))

func _monster_speed_factor() -> float:
	return SPELL_SLOW_FACTOR if qtype in TYPING_MODES and not answered else 1.0

func _on_bullet_hit(z: Dictionary, bullet: Control, hit_pos: Vector2) -> void:
	if is_instance_valid(bullet):
		bullet.queue_free()
	if game_over or modal_open:
		return
	_spawn_hit_fx(hit_pos)
	if zombies.has(z) and is_instance_valid(z["node"]):
		_kill_zombie(z)

func _spawn_muzzle_sparks(pos: Vector2, dir: Vector2) -> void:
	for i in 4:
		var p := ColorRect.new()
		p.color = Color(1.0, 0.85, 0.4, 0.9)
		p.size = Vector2(6, 6)
		p.position = pos
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		field.add_child(p)
		var d := dir.rotated(randf_range(-0.5, 0.5)) * randf_range(36.0, 70.0)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(p, "position", p.position + d, 0.2)
		tw.tween_property(p, "modulate:a", 0.0, 0.2)
		tw.chain().tween_callback(p.queue_free)

func _blood_circle(center: Vector2, radius: float, color: Color) -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = Vector2(radius * 2.0, radius * 2.0)
	p.position = center - p.size * 0.5
	p.pivot_offset = p.size * 0.5
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(ceil(radius)))
	p.add_theme_stylebox_override("panel", sb)
	field.add_child(p)
	return p

func _spawn_hit_fx(pos: Vector2) -> void:
	# 命中喷血：带方向的血滴（拉长成血线）+ 短寿命血雾，替代原来的黄色小方块
	for i in 12:
		var ang := randf_range(-PI, 0.0)
		var r := randf_range(1.6, 5.2)
		var col: Color = [Color("#8f5bff"), Color("#6a3dd4"), Color("#4630a0")][randi() % 3]
		var p := _blood_circle(pos + Vector2(randf_range(-4, 4), randf_range(-4, 4)), r, col)
		p.rotation = ang
		p.scale = Vector2(randf_range(1.2, 2.2), randf_range(0.7, 1.0))
		var d := Vector2.from_angle(ang) * randf_range(30.0, 78.0)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(p, "position", p.position + d + Vector2(0, 42), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(p, "scale", p.scale * 0.55, 0.5)
		tw.tween_property(p, "modulate:a", 0.0, 0.25).set_delay(0.25)
		tw.chain().tween_callback(p.queue_free)
	for i in 3:
		var mist := _blood_circle(pos, randf_range(7.0, 12.0), Color(0.42, 0.25, 0.8, 0.35))
		var tm := create_tween()
		tm.set_parallel(true)
		tm.tween_property(mist, "position", mist.position + Vector2(randf_range(-14, 14), randf_range(4, 18)), 0.22)
		tm.tween_property(mist, "scale", Vector2(1.7, 1.7), 0.22)
		tm.tween_property(mist, "modulate:a", 0.0, 0.22)
		tm.chain().tween_callback(mist.queue_free)

func _spawn_score_pop(pos: Vector2, txt: String) -> void:
	var lbl := Label.new()
	lbl.text = txt
	lbl.add_theme_font_size_override("font_size", 24)
	lbl.add_theme_color_override("font_color", UIStyle.COL_GOLD)
	lbl.position = pos - Vector2(20, 40)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_child(lbl)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 46.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.55).set_delay(0.15)
	tw.chain().tween_callback(lbl.queue_free)

func _spawn_reward_pop(pos: Vector2) -> void:
	if stone_reward == null or not bool(stone_reward.get("enabled")):
		return
	var lbl := Label.new()
	lbl.text = "灵石 +5"
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", Color("#8ff4ff"))
	lbl.position = pos - Vector2(16, -8)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_child(lbl)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 36.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.7).set_delay(0.3)
	tw.chain().tween_callback(lbl.queue_free)

func _shake_field() -> void:
	var base := field_base_pos
	var tw := create_tween()
	tw.tween_property(field, "position", base + Vector2(3, -2), 0.03)
	tw.tween_property(field, "position", base + Vector2(-3, 2), 0.04)
	tw.tween_property(field, "position", base, 0.05)

func _kill_zombie(z: Dictionary) -> void:
	zombies.erase(z)
	kills += 1
	if stone_reward != null:
		stone_reward.reward_kill()
	var node: Control = z["node"]
	var pos := node.position + node.size * 0.5
	var ground := pos + Vector2(0, node.size.y * 0.32)
	if is_instance_valid(node):
		node.set_process(false)
		# 不规则血泊画在怪物下面，避免半透明椭圆盖住身体
		var pool := BLOOD_VISUAL.new()
		pool.size = Vector2(96, 34)
		pool.position = ground - pool.size * 0.5
		pool.pivot_offset = pool.size * 0.5
		pool.setup(randi())
		field.add_child(pool)
		field.move_child(pool, node.get_index())
		var base_rot := node.rotation
		var fall_rot := base_rot + (1.42 if randf() < 0.5 else -1.42)
		var facing := 1.0 if node.scale.x >= 0.0 else -1.0
		var base_scale := Vector2(absf(node.scale.x), absf(node.scale.y))
		# 血泊迅速摊开
		pool.scale = Vector2(0.35, 0.5)
		var tp := create_tween()
		tp.tween_property(pool, "scale", Vector2(1.06, 1.0), 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		# 受击白闪 → 倒地、下坠、压扁
		node.modulate = Color(1.5, 1.45, 1.65)
		var tw := create_tween()
		tw.tween_property(node, "modulate", Color(0.86, 0.82, 1.0), 0.1)
		tw.tween_callback(_fall_monster.bind(node, base_rot, fall_rot, base_scale, facing))
		# 倒地停留约 1 秒后闪烁消失，血泊同步淡出
		var tw2 := create_tween()
		tw2.tween_interval(1.15)
		for i in 4:
			tw2.tween_property(node, "modulate:a", 0.15, 0.07)
			tw2.tween_property(node, "modulate:a", 1.0, 0.07)
		tw2.tween_property(node, "modulate:a", 0.0, 0.12)
		tw2.tween_callback(node.queue_free)
		var tp2 := create_tween()
		tp2.tween_interval(1.62)
		tp2.tween_property(pool, "modulate:a", 0.0, 0.2)
		tp2.tween_callback(pool.queue_free)
		_spawn_dust(ground)
	_spawn_score_pop(pos, "+1")
	_spawn_reward_pop(pos)
	_shake_field()
	sfx.play("kill", 0.12)
	_update_hud()

func _fall_monster(node: Control, base_rot: float, fall_rot: float, base_scale: Vector2, facing: float) -> void:
	if not is_instance_valid(node):
		return
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(node, "rotation", fall_rot, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "position:y", node.position.y + 12.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(node, "scale", Vector2(base_scale.x * facing * 1.04, base_scale.y * 0.86), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _spawn_dust(pos: Vector2) -> void:
	for i in 5:
		var c := _blood_circle(pos + Vector2(randf_range(-22, 22), randf_range(-4, 4)), randf_range(4.0, 8.0), Color(0.55, 0.52, 0.45, 0.35))
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(c, "position", c.position + Vector2(randf_range(-14, 14), randf_range(-8, 2)), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "scale", Vector2(1.6, 1.6), 0.32)
		tw.tween_property(c, "modulate:a", 0.0, 0.32)
		tw.chain().tween_callback(c.queue_free)

func _damage_gunner() -> void:
	hp = max(0, hp - ZOMBIE_DAMAGE)
	sfx.play("hurt", 0.05)
	_update_hud()
	UIStyle.flash_color(hp_bar, Color(1.0, 0.45, 0.45), 0.32)
	UIStyle.pulse(hp_label, 1.16, 0.18)
	gunner.modulate = Color(1.0, 0.45, 0.45)
	var tw := create_tween()
	tw.tween_property(gunner, "modulate", Color.WHITE, 0.3)
	if hp <= 0:
		_game_over()

func _game_over() -> void:
	if game_over:
		return
	game_over = true
	sfx.play("gameover")
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.68)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 300)
	panel.add_theme_stylebox_override("panel", UIStyle.flat(Color("#16261f"), 18, UIStyle.COL_DANGER, 2))
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 26)
	panel.add_child(margin)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	margin.add_child(vb)
	var title := Label.new()
	title.text = "防线失守"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", UIStyle.COL_DANGER)
	vb.add_child(title)
	var stats := Label.new()
	stats.text = "消灭 %d 只妖魔 · 答对 %d 题\n存活 %d 秒" % [kills, correct_count, int(game_time)]
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_theme_font_size_override("font_size", 22)
	stats.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	vb.add_child(stats)
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 16)
	vb.add_child(btns)
	var again := Button.new()
	again.text = "再来一局"
	again.custom_minimum_size = Vector2(180, 52)
	UIStyle.style_button(again, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 22, 10)
	again.pressed.connect(_on_restart_pressed)
	UIStyle.add_button_sfx(again, sfx)
	btns.add_child(again)
	var back := Button.new()
	back.text = "返回选择"
	back.custom_minimum_size = Vector2(180, 52)
	UIStyle.style_button(back, UIStyle.COL_PANEL_LIGHT, Color("#2b4c3c"), Color("#132019"), UIStyle.COL_TEXT, 22, 10)
	back.pressed.connect(_on_back_pressed)
	UIStyle.add_button_sfx(back, sfx)
	btns.add_child(back)
	overlay.modulate = Color(1, 1, 1, 0)
	panel.modulate = Color(1, 1, 1, 0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(overlay, "modulate", Color.WHITE, 0.18)
	tw.tween_property(panel, "modulate", Color.WHITE, 0.22)
	await get_tree().process_frame
	if is_instance_valid(panel):
		UIStyle.pulse(panel, 1.05, 0.22)

func _round_complete() -> void:
	if game_over or round_finished:
		return
	round_finished = true
	sfx.play("levelup")
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.68)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 300)
	panel.add_theme_stylebox_override("panel", UIStyle.flat(Color("#16261f"), 18, UIStyle.COL_ACCENT, 2))
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 26)
	panel.add_child(margin)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	margin.add_child(vb)
	var title := Label.new()
	title.text = "本局完成"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
	vb.add_child(title)
	var stats := Label.new()
	stats.text = "共 %d 题 · 答对 %d 次\n消灭 %d 只妖魔 · 用时 %d 秒" % [
		question_index, correct_count, kills, int(game_time)
	]
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_theme_font_size_override("font_size", 22)
	stats.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	vb.add_child(stats)
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 16)
	vb.add_child(btns)
	var again := Button.new()
	again.text = "再来一局"
	again.custom_minimum_size = Vector2(180, 52)
	UIStyle.style_button(again, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 22, 10)
	again.pressed.connect(_on_restart_pressed)
	UIStyle.add_button_sfx(again, sfx)
	btns.add_child(again)
	var back := Button.new()
	back.text = "返回选择"
	back.custom_minimum_size = Vector2(180, 52)
	UIStyle.style_button(back, UIStyle.COL_PANEL_LIGHT, Color("#2b4c3c"), Color("#132019"), UIStyle.COL_TEXT, 22, 10)
	back.pressed.connect(_on_back_pressed)
	UIStyle.add_button_sfx(back, sfx)
	btns.add_child(back)
	overlay.modulate = Color(1, 1, 1, 0)
	panel.modulate = Color(1, 1, 1, 0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(overlay, "modulate", Color.WHITE, 0.18)
	tw.tween_property(panel, "modulate", Color.WHITE, 0.22)
	await get_tree().process_frame
	if is_instance_valid(panel):
		UIStyle.pulse(panel, 1.05, 0.22)

func _on_restart_pressed() -> void:
	get_tree().reload_current_scene()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/game_select.tscn")


func _spawn_hud_pop(base_pos: Vector2, txt: String) -> void:
	var lbl := Label.new()
	lbl.text = txt
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", UIStyle.COL_GOLD)
	lbl.position = base_pos
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lbl)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 26.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.5).set_delay(0.15)
	tw.chain().tween_callback(lbl.queue_free)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key := event as InputEventKey
	if key.keycode != KEY_ENTER and key.keycode != KEY_KP_ENTER:
		return
	if modal_open:
		_on_wrong_confirm()
		get_viewport().set_input_as_handled()
	elif game_over or round_finished:
		_on_restart_pressed()
		get_viewport().set_input_as_handled()
