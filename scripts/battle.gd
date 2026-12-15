extends Control
## 异形来袭：答对题目囤积子弹，机枪手自动射击从上方走下来的妖魔鬼怪。
## 看英文选中文（答对 +1 子弹）/ 看中文拼写（答对 +2 子弹）。

const UIStyle := preload("res://scripts/ui_style.gd")
const SfxScript := preload("res://scripts/sfx.gd")
const WordBank := preload("res://scripts/word_bank.gd")
const Selection := preload("res://scripts/selection.gd")
const MonsterVisual := preload("res://scripts/monster_visual.gd")
const GunnerVisual := preload("res://scripts/gunner_visual.gd")
const HEART_ICON := preload("res://data/sprites/heart.svg")
const BULLET_ICON := preload("res://data/sprites/bullet.svg")
const SKULL_ICON := preload("res://data/sprites/skull.svg")
const BATTLE_BG := preload("res://data/sprites/background_battle.svg")

const MAX_HP := 100
const ZOMBIE_DAMAGE := 20
const BULLETS_CHOICE := 1
const BULLETS_SPELL := 2
const SPAWN_INTERVAL := 4.0
const FIRE_INTERVAL := 0.55
const REACH_Y := 548.0
const FIELD_RECT := Rect2(24, 78, 760, 658)
const PANEL_RECT := Rect2(804, 78, 372, 658)
const MONSTER_SIZE := Vector2(112, 112)
const GUNNER_PIVOT_Y := 0.55
const MONSTER_KINDS := [
	{"id": "alien", "weight": 3, "speed": [30.0, 42.0], "colors": [Color("#b7ff6a"), Color("#4a6b3a")]},
	{"id": "demon", "weight": 2, "speed": [22.0, 32.0], "colors": [Color("#ff8a5c"), Color("#8f1a26")]},
	{"id": "ghost", "weight": 2, "speed": [36.0, 48.0], "colors": [Color("#8ff4ff"), Color("#2a8fb0")]},
	{"id": "skeleton", "weight": 2, "speed": [28.0, 38.0], "colors": [Color("#efe7d2"), Color("#9c8a66")]},
]

var words: Array = []
var hp := MAX_HP
var bullets := 0
var kills := 0
var correct_count := 0
var question_index := 0
var game_time := 0.0
var game_over := false
var qtype := ""
var current_word: Dictionary = {}
var last_word := ""
var answered := false
var zombies: Array = []

var sfx
var field: Panel
var gunner
var hp_bar: ProgressBar
var hp_label: Label
var bullets_label: Label
var kills_label: Label
var q_type_label: Label
var q_index_label: Label
var q_prompt: Label
var q_area: VBoxContainer
var q_feedback: Label
var advance_timer: Timer
var spawn_timer := 1.2
var fire_timer := 0.0
var answer_edit: LineEdit
var submit_btn: Button
var choice_buttons: Array = []

func _ready() -> void:
	theme = UIStyle.make_theme()
	words = _load_selected_words()
	if words.is_empty():
		words = WordBank.load_all()
	if words.is_empty():
		words = [{"word": "abandon", "meaning": "放弃；抛弃"}]
	sfx = SfxScript.new()
	add_child(sfx)
	advance_timer = Timer.new()
	advance_timer.one_shot = true
	add_child(advance_timer)
	_build_ui()
	_update_hud()
	_new_question()

func _load_selected_words() -> Array:
	var books: Array = WordBank.load_books()
	for b in books:
		if String(b.get("id", "")) == Selection.book_id:
			return WordBank.book_words(b, Selection.unit_id)
	return []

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
	heart_icon.position = Vector2(26, 20)
	heart_icon.size = Vector2(30, 30)
	heart_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(heart_icon)

	hp_bar = ProgressBar.new()
	hp_bar.position = Vector2(66, 22)
	hp_bar.size = Vector2(290, 28)
	hp_bar.min_value = 0
	hp_bar.max_value = MAX_HP
	hp_bar.value = hp
	hp_bar.show_percentage = false
	hp_bar.add_theme_stylebox_override("background", UIStyle.flat(Color("#22342a"), 8))
	hp_bar.add_theme_stylebox_override("fill", UIStyle.flat(UIStyle.COL_ACCENT_DARK, 8))
	add_child(hp_bar)

	hp_label = Label.new()
	hp_label.position = Vector2(368, 22)
	hp_label.text = "%d / %d" % [hp, MAX_HP]
	hp_label.add_theme_font_size_override("font_size", 20)
	hp_label.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	add_child(hp_label)

	var bullet_icon := TextureRect.new()
	bullet_icon.texture = BULLET_ICON
	bullet_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bullet_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bullet_icon.position = Vector2(532, 15)
	bullet_icon.size = Vector2(28, 34)
	bullet_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bullet_icon)

	bullets_label = Label.new()
	bullets_label.position = Vector2(568, 17)
	bullets_label.add_theme_font_size_override("font_size", 26)
	bullets_label.add_theme_color_override("font_color", UIStyle.COL_GOLD)
	add_child(bullets_label)

	var skull_icon := TextureRect.new()
	skull_icon.texture = SKULL_ICON
	skull_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	skull_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	skull_icon.position = Vector2(736, 14)
	skull_icon.size = Vector2(30, 34)
	skull_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(skull_icon)

	kills_label = Label.new()
	kills_label.position = Vector2(774, 18)
	kills_label.add_theme_font_size_override("font_size", 22)
	kills_label.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	add_child(kills_label)

	var back_btn := Button.new()
	back_btn.text = "返回选择"
	back_btn.position = Vector2(1058, 16)
	back_btn.size = Vector2(118, 40)
	UIStyle.style_button(back_btn, UIStyle.COL_PANEL_LIGHT, Color("#2b4c3c"), Color("#132019"), UIStyle.COL_TEXT, 16, 8)
	back_btn.pressed.connect(_on_back_pressed)
	add_child(back_btn)

	# ---------- 战场 ----------
	field = Panel.new()
	field.position = FIELD_RECT.position
	field.size = FIELD_RECT.size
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

	var line := ColorRect.new()
	line.color = Color(0.7, 0.95, 0.65, 0.12)
	line.position = Vector2(0, REACH_Y)
	line.size = Vector2(FIELD_RECT.size.x, 2)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_child(line)

	gunner = GunnerVisual.new()
	gunner.size = Vector2(160, 160)
	gunner.position = Vector2((FIELD_RECT.size.x - 160.0) * 0.5, FIELD_RECT.size.y - 166.0)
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
	q_prompt.custom_minimum_size = Vector2(0, 110)
	q_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	q_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q_prompt.add_theme_font_size_override("font_size", 34)
	q_prompt.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	vb.add_child(q_prompt)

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
	hint.text = "答对得子弹：选择题 +1 · 拼写题 +2"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 14)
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
	hp_bar.add_theme_stylebox_override("fill", UIStyle.flat(fill_col, 8))
	bullets_label.text = "子弹 %d" % bullets
	kills_label.text = "击杀 %d" % kills

# ---------------- 题目 ----------------

func _new_question() -> void:
	if game_over:
		return
	answered = false
	question_index += 1
	var pick: Dictionary = words[randi() % words.size()]
	for _i in 10:
		if String(pick.get("word", "")) != last_word:
			break
		pick = words[randi() % words.size()]
	last_word = String(pick.get("word", ""))
	current_word = pick
	qtype = "choice" if randf() < 0.5 else "spell"
	_clear_q_area()
	q_feedback.text = ""
	q_index_label.text = "第 %d 题" % question_index
	choice_buttons.clear()
	answer_edit = null
	submit_btn = null
	if qtype == "choice":
		q_type_label.text = "看英文选中文"
		q_prompt.text = String(pick.get("word", ""))
		_build_choices(pick)
	else:
		q_type_label.text = "看中文拼写"
		q_prompt.text = String(pick.get("meaning", ""))
		_build_spell_input()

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
		btn.text = String(opt)
		btn.custom_minimum_size = Vector2(0, 58)
		UIStyle.style_button(btn, Color("#1f3a2d"), Color("#2c5541"), Color("#152820"), UIStyle.COL_TEXT, 22, 10)
		btn.pressed.connect(_on_choice_pressed.bind(String(opt), btn))
		q_area.add_child(btn)
		choice_buttons.append(btn)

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
	row.add_child(submit_btn)
	answer_edit.call_deferred("grab_focus")

func _mark_button(btn: Button, ok: bool) -> void:
	var col: Color = UIStyle.COL_ACCENT if ok else UIStyle.COL_DANGER
	var sb := UIStyle.flat(col.darkened(0.6), 10, col, 2)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("disabled", sb)
	btn.add_theme_color_override("font_disabled_color", UIStyle.COL_TEXT)

func _on_choice_pressed(meaning: String, btn: Button) -> void:
	if answered or game_over:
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
	if answered or game_over:
		return
	var norm := WordBank.normalize(text)
	if norm == "":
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

func _handle_correct() -> void:
	correct_count += 1
	var gain: int = BULLETS_CHOICE if qtype == "choice" else BULLETS_SPELL
	bullets += gain
	sfx.play("correct")
	q_feedback.text = "答对了！子弹 +%d" % gain
	q_feedback.add_theme_color_override("font_color", UIStyle.COL_ACCENT)
	_update_hud()
	_advance_after(0.45)

func _handle_wrong() -> void:
	sfx.play("wrong")
	q_feedback.text = "答错了，正确答案：%s（%s）" % [
		String(current_word.get("word", "")),
		String(current_word.get("meaning", "")),
	]
	q_feedback.add_theme_color_override("font_color", UIStyle.COL_DANGER)
	_advance_after(1.3)

func _advance_after(sec: float) -> void:
	var token := question_index
	advance_timer.start(sec)
	await advance_timer.timeout
	if game_over or token != question_index:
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
	m.position = Vector2(
		randf_range(26.0, FIELD_RECT.size.x - MONSTER_SIZE.x - 26.0),
		-MONSTER_SIZE.y - randf_range(0.0, 40.0)
	)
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
	})

func _target_zombie() -> Dictionary:
	var best: Dictionary = {}
	for z in zombies:
		if best.is_empty() or z["node"].position.y > best["node"].position.y:
			best = z
	return best

func _update_gunner_aim() -> void:
	var z := _target_zombie()
	if z.is_empty():
		return
	var node: Control = z["node"]
	var target_pos := node.position + node.size * 0.5
	var pivot: Vector2 = gunner.position + Vector2(gunner.size.x * 0.5, gunner.size.y * GUNNER_PIVOT_Y)
	gunner.aim_angle = (target_pos - pivot).angle()

func _process(delta: float) -> void:
	if game_over:
		return
	game_time += delta
	# 僵尸下移与到达判定
	for i in range(zombies.size() - 1, -1, -1):
		var z: Dictionary = zombies[i]
		var node: Control = z["node"]
		z["age"] = float(z.get("age", 0.0)) + delta
		var phase := float(z.get("phase", 0.0))
		node.position.y += float(z["speed"]) * delta
		node.rotation = sin(game_time * 2.4 + phase) * 0.04
		var grow := clampf(float(z["age"]) / 0.25, 0.0, 1.0)
		var breathe := sin(game_time * 3.2 + phase) * 0.018
		var sc := 0.72 + 0.28 * grow
		node.scale = Vector2(sc * (1.0 + breathe), sc * (1.0 - breathe))
		if String(z.get("kind", "")) == "ghost":
			node.modulate = Color(1, 1, 1, 0.86 + 0.14 * sin(game_time * 5.0 + phase))
		if node.position.y + node.size.y >= REACH_Y:
			zombies.remove_at(i)
			node.queue_free()
			_damage_gunner()
			if game_over:
				return
	# 刷僵尸
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = SPAWN_INTERVAL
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
	var tracer := ColorRect.new()
	tracer.color = Color("#ffe66d")
	tracer.size = Vector2(10, 10)
	tracer.position = pivot - tracer.size * 0.5
	tracer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_child(tracer)
	var tw := create_tween()
	tw.tween_property(tracer, "position", target_pos - tracer.size * 0.5, 0.08)
	tw.tween_callback(_on_tracer_done.bind(z, tracer))

func _on_tracer_done(z: Dictionary, tracer: ColorRect) -> void:
	if is_instance_valid(tracer):
		tracer.queue_free()
	if game_over:
		return
	if zombies.has(z):
		_kill_zombie(z)

func _kill_zombie(z: Dictionary) -> void:
	zombies.erase(z)
	kills += 1
	var node: Control = z["node"]
	var pos := node.position + node.size * 0.5
	if is_instance_valid(node):
		node.queue_free()
	_burst(pos, z.get("colors", []))
	sfx.play("kill", 0.12)
	_update_hud()

func _burst(pos: Vector2, colors: Array = []) -> void:
	var c1: Color = colors[0] if colors.size() > 0 else Color("#8fce6e")
	var c2: Color = colors[1] if colors.size() > 1 else Color("#5f8f4a")
	for i in 8:
		var p := ColorRect.new()
		p.color = c1 if i % 2 == 0 else c2
		p.size = Vector2(7, 7)
		p.position = pos - p.size * 0.5
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		field.add_child(p)
		var dir := Vector2.from_angle(randf() * TAU) * randf_range(20.0, 46.0)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(p, "position", p.position + dir, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "modulate:a", 0.0, 0.25)
		tw.chain().tween_callback(p.queue_free)

func _damage_gunner() -> void:
	hp = max(0, hp - ZOMBIE_DAMAGE)
	sfx.play("hurt", 0.05)
	_update_hud()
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
	btns.add_child(again)
	var back := Button.new()
	back.text = "返回选择"
	back.custom_minimum_size = Vector2(180, 52)
	UIStyle.style_button(back, UIStyle.COL_PANEL_LIGHT, Color("#2b4c3c"), Color("#132019"), UIStyle.COL_TEXT, 22, 10)
	back.pressed.connect(_on_back_pressed)
	btns.add_child(back)

func _on_restart_pressed() -> void:
	sfx.play("click")
	get_tree().reload_current_scene()

func _on_back_pressed() -> void:
	sfx.play("click")
	get_tree().change_scene_to_file("res://scenes/main.tscn")
