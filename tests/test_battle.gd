extends SceneTree
## 僵尸来袭逻辑无头测试：godot --headless --path . -s res://tests/test_battle.gd

var failed := false

func expect(cond: bool, msg: String) -> void:
	if not cond:
		failed = true
		print("FAIL: ", msg)

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var LD = load("res://scripts/learn_data.gd")
	LD.set_store_path("user://test_learn_battle.json")
	LD.reset_for_tests()
	var scene = load("res://scenes/battle.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	expect(scene.question_index >= 1, "first question generated")
	expect(scene.words.size() >= 30, "word bank loaded")
	expect(scene.hp == 100, "initial hp 100")
	expect(scene.bullets == 0, "initial bullets 0")
	expect(scene.field.scale.x < 1.0, "battlefield scaled down")
	expect(scene.hp_bar.size.x <= 200.0, "hp bar smaller")
	expect(ResourceLoader.exists("res://data/sfx/spawn.wav"), "spawn sfx exists")
	expect(ResourceLoader.exists("res://data/sfx/levelup.wav"), "levelup sfx exists")

	# 选择题答对
	scene.answered = false
	scene.qtype = "choice"
	scene.current_word = {"word": "abandon", "meaning": "放弃；抛弃"}
	scene.choice_buttons.clear()
	var test_btn := Button.new()
	test_btn.text = "放弃；抛弃"
	root.add_child(test_btn)
	scene.choice_buttons.append(test_btn)
	var before_bullets: int = scene.bullets
	var before_correct: int = scene.correct_count
	scene._on_choice_pressed("放弃；抛弃", test_btn)
	expect(scene.correct_count == before_correct + 1, "choice correct count")
	expect(scene.bullets == before_bullets + 1, "choice gives 1 bullet")
	expect(int(LD.word_mode_stats("core", "abandon", "choice").get("attempts", 0)) >= 1, "choice answer recorded in choice mode")
	expect(int(LD.word_mode_stats("core", "abandon", "spell").get("attempts", 0)) == 0, "choice answer not recorded in spell mode")
	await create_timer(0.6).timeout

	# 拼写题答对（大小写不敏感，+1 子弹）
	scene.answered = false
	scene.qtype = "spell"
	scene.current_word = {"word": "abandon", "meaning": "放弃；抛弃", "phonetic": "əˈbændən"}
	before_bullets = scene.bullets
	before_correct = scene.correct_count
	scene._on_spell_submitted("Abandon")
	expect(scene.correct_count == before_correct + 1, "spell correct count")
	expect(scene.bullets == before_bullets + 1, "spell gives 1 bullet")
	expect(scene.q_phonetic.text == "əˈbændən", "phonetic shown after correct answer")
	expect(int(LD.word_mode_stats("core", "abandon", "spell").get("attempts", 0)) >= 1, "spell answer recorded in spell mode")
	await create_timer(0.6).timeout

	# 听单词选中文：听发音选中文，同样 +1 子弹并按独立玩法记录
	scene.answered = false
	scene.qtype = "listening"
	scene.current_word = {"word": "abandon", "meaning": "放弃；抛弃", "phonetic": "əˈbændən"}
	scene._build_choices(scene.current_word)
	var listening_btn: Button = null
	for b in scene.choice_buttons:
		if b.text == "放弃；抛弃":
			listening_btn = b
	expect(listening_btn != null, "listening builds 4 Chinese choices")
	before_bullets = scene.bullets
	before_correct = scene.correct_count
	scene._on_choice_pressed("放弃；抛弃", listening_btn)
	expect(scene.correct_count == before_correct + 1, "listening correct count")
	expect(scene.bullets == before_bullets + 1, "listening gives 1 bullet")
	expect(scene.q_prompt.text == "abandon", "listening reveals word after correct answer")
	expect(scene.q_phonetic.text == "əˈbændən", "listening phonetic shown after correct answer")
	expect(int(LD.word_mode_stats("core", "abandon", "listening").get("attempts", 0)) >= 1, "listening answer recorded in listening mode")
	expect(int(LD.word_mode_stats("core", "abandon", "spell").get("attempts", 0)) >= 1, "listening recorded separately from spell")
	await create_timer(0.6).timeout

	# 听单词选中文答题时妖魔不减速（只有拼写题减速）
	scene.qtype = "listening"
	scene.answered = false
	expect(scene._monster_speed_factor() == 1.0, "listening question does not slow monsters")
	scene.answered = true
	expect(scene._monster_speed_factor() == 1.0, "listening answered keeps normal speed")

	# 拼写题答题时妖魔减速
	scene.qtype = "spell"
	scene.answered = false
	expect(scene._monster_speed_factor() == 0.5, "spell question slows monsters")
	scene.answered = true
	expect(scene._monster_speed_factor() == 1.0, "answered spell restores speed")

	# 拼写答错 → 弹出记忆窗并暂停游戏
	scene.answered = false
	scene.current_word = {"word": "abandon", "meaning": "放弃；抛弃", "phonetic": "əˈbændən"}
	before_correct = scene.correct_count
	scene._on_spell_submitted("zzzz")
	expect(scene.correct_count == before_correct, "wrong spell no count")
	expect(scene.answered, "wrong spell locks question")
	expect(scene.modal_open, "wrong answer opens memory modal")
	expect(scene.modal_speaker_btn != null, "wrong modal has speaker button")
	expect(LD.wrong_count("word") >= 1, "wrong word enters persistent wrong book")
	expect(scene.q_phonetic.text == "əˈbændən", "phonetic shown after wrong answer")
	var paused_time: float = scene.game_time
	await create_timer(0.25).timeout
	expect(is_equal_approx(scene.game_time, paused_time), "game paused while modal open")
	scene._on_wrong_confirm()
	await create_timer(0.4).timeout
	expect(not scene.modal_open, "modal closes on confirm")
	expect(scene.modal_speaker_btn == null, "speaker button cleared on close")

	# 路径与难度系统
	var PathData = load("res://scripts/path_data.gd")
	expect(PathData.POINTS.size() >= 8, "winding path defined")
	expect(scene.path_length > 800.0, "path length computed")
	expect(is_equal_approx(PathData.total_length(), scene.path_length), "battle path length matches")
	expect(PathData.sample(0.0) == PathData.POINTS[0], "path sample start")
	expect(PathData.sample(PathData.total_length()) == PathData.POINTS[PathData.POINTS.size() - 1], "path sample end")
	scene.game_time = 0.0
	var mult1: float = scene._difficulty_speed_mult()
	var interval1: float = scene._spawn_interval()
	scene.game_time = 40.0
	await process_frame
	await process_frame
	expect(is_equal_approx(scene._difficulty_speed_mult(), mult1), "difficulty speed stays fixed over time")
	expect(is_equal_approx(scene._spawn_interval(), interval1), "spawn interval stays fixed over time")
	expect(scene.difficulty_label.text == "普通", "difficulty label shows no level, got %s" % scene.difficulty_label.text)
	scene.game_time = 0.0

	# 僵尸生成 + 自动开火 + 击杀
	scene.answered = true
	scene.spawn_timer = 999.0
	scene.fire_timer = 999.0
	scene.zombies.clear()
	scene.bullets = 1
	scene.kills = 0
	scene._spawn_zombie()
	expect(scene.zombies.size() == 1, "zombie spawned")
	var m = scene.zombies[0]["node"]
	expect(m.position.distance_to(scene.PathData.sample(0.0) - scene.MONSTER_SIZE * 0.5) < 1.0, "zombie positioned at path start")
	expect(float(scene.zombies[0].get("dist", -1.0)) == 0.0, "zombie has path dist 0")
	expect(m.has_method("set_anim"), "monster supports frame animation")
	m.set_anim("attack")
	expect(m.anim == "attack", "monster anim switches to attack")
	m.set_anim("walk")
	expect(m.anim == "walk", "monster anim switches back to walk")
	expect(ResourceLoader.exists("res://data/sprites/frames/alien_walk_0.svg"), "walk frame exists")
	expect(ResourceLoader.exists("res://data/sprites/frames/alien_attack_1.svg"), "attack frame exists")
	# 向左走时镜像 + 身体朝行进方向微倾（固定为非幽灵，避免随机到幽灵无倾斜）
	scene.zombies[0]["kind"] = "alien"
	scene.zombies[0]["dist"] = 1000.0
	await create_timer(0.12).timeout
	expect(m.scale.x < 0.0, "moving left mirrors monster")
	expect(m.rotation < 0.0, "moving left leans monster")
	scene.zombies[0]["dist"] = 0.0
	m.scale = Vector2.ONE
	m.rotation = 0.0
	await process_frame
	scene._fire()
	expect(scene.bullets == 0, "fire consumes 1 bullet")
	await create_timer(0.6).timeout
	expect(scene.kills == 1, "bullet kills one zombie")
	expect(is_instance_valid(m), "killed monster stays for death animation")
	await create_timer(0.4).timeout
	expect(is_instance_valid(m) and absf(m.rotation) > 0.6, "killed monster falls over")
	await create_timer(1.4).timeout
	expect(not is_instance_valid(m), "killed monster disappears after blink")

	# 僵尸到达机枪手（走完路径）→ 掉血
	scene.zombies.clear()
	scene.hp = 100
	scene._spawn_zombie()
	var z0: Dictionary = scene.zombies[0]
	expect(is_equal_approx(float(z0.get("dist", -1.0)), 0.0), "zombie starts at path start")
	z0["dist"] = scene.path_length - 0.05
	await create_timer(0.1).timeout
	expect(scene.hp == 80, "zombie reaching gunner deals 20 damage, hp=%s" % str(scene.hp))
	expect(scene.zombies.is_empty(), "reaching zombie removed")

	# 生命归零 → 游戏结束
	scene.hp = 20
	scene._spawn_zombie()
	scene.zombies[0]["dist"] = scene.path_length - 0.05
	await create_timer(0.1).timeout
	expect(scene.hp == 0, "hp reaches 0")
	expect(scene.game_over, "game over on hp 0")

	# 开局难度选择：困难应该更快、刷新更密，且过程中不升级
	var Selection = load("res://scripts/selection.gd")
	Selection.question_mode = "spell"
	Selection.difficulty = "hard"
	var scene2 = load("res://scenes/battle.tscn").instantiate()
	root.add_child(scene2)
	await process_frame
	await process_frame
	expect(scene2.qtype == "spell", "battle uses selected question mode, got %s" % str(scene2.qtype))
	expect(String(scene2.difficulty_preset.get("label", "")) == "困难", "hard preset loaded")
	expect(scene2._difficulty_speed_mult() > 1.0, "hard speed mult > 1")
	expect(scene2._spawn_interval() < 3.6, "hard spawn interval shorter")
	expect(scene2.difficulty_label.text == "困难", "hard label shows no level")
	var hard_mult: float = scene2._difficulty_speed_mult()
	scene2.game_time = 60.0
	await process_frame
	await process_frame
	expect(is_equal_approx(scene2._difficulty_speed_mult(), hard_mult), "hard difficulty does not level up over time")
	scene2.queue_free()
	Selection.question_mode = "choice"
	Selection.difficulty = "normal"

	# 听单词选中文模式：题目区不显示单词与释义，提供「再听一遍」与 4 个中文选项，进题自动播发音
	Selection.question_mode = "listening"
	var scene_d = load("res://scenes/battle.tscn").instantiate()
	root.add_child(scene_d)
	await process_frame
	await process_frame
	expect(scene_d.qtype == "listening", "battle uses listening mode, got %s" % str(scene_d.qtype))
	expect(scene_d.q_type_label.text == "听单词选中文", "listening label shown, got %s" % scene_d.q_type_label.text)
	expect(scene_d.q_prompt.text == "听发音，选中文", "listening prompt hides the word, got %s" % scene_d.q_prompt.text)
	var dict_word := String(scene_d.current_word.get("word", ""))
	var dict_meaning := String(scene_d.current_word.get("meaning", ""))
	expect(dict_word != "" and not scene_d.q_prompt.text.contains(dict_word), "listening prompt does not reveal English word")
	expect(dict_meaning == "" or not scene_d.q_prompt.text.contains(dict_meaning), "listening prompt does not reveal meaning")
	expect(scene_d.q_phonetic.text == "", "listening hides phonetic before answering")
	expect(scene_d.answer_edit == null, "listening has no spelling input")
	expect(scene_d.q_play_btn != null and String(scene_d.q_play_btn.text).contains("再听一遍"), "listening has replay button")
	expect(scene_d.choice_buttons.size() == 4, "listening has 4 Chinese choices, got %d" % scene_d.choice_buttons.size())
	var dict_choice_btn: Button = null
	for b in scene_d.choice_buttons:
		if b.text == dict_meaning:
			dict_choice_btn = b
	expect(dict_choice_btn != null, "listening choices include the correct meaning")
	expect(scene_d.word_player.stream != null, "listening auto-plays word audio on question start")
	expect(scene_d._monster_speed_factor() == 1.0, "listening mode does not slow monsters while answering")
	scene_d.answered = false
	scene_d._on_choice_pressed(dict_meaning, dict_choice_btn)
	expect(scene_d.correct_count >= 1, "listening accepts correct Chinese choice")
	expect(int(LD.word_mode_stats("core", dict_word.to_lower(), "listening").get("attempts", 0)) >= 1, "listening scene records listening mode")
	scene_d.queue_free()
	Selection.question_mode = "choice"

	# 音标字体回退（IPA 字形）
	var UIStyle = load("res://scripts/ui_style.gd")
	var th: Theme = UIStyle.make_theme()
	var df = th.default_font
	expect(df != null, "theme default font exists")
	if df != null:
		expect(df.fallbacks.size() >= 1, "IPA fallback font configured")

	# 答错题隔 3 道后重现（统一抽题器：到期前不参与加权，到期优先重练）
	var scene3 = load("res://scenes/battle.tscn").instantiate()
	root.add_child(scene3)
	await process_frame
	await process_frame
	scene3.qtype = "spell"
	scene3.answered = false
	var target_word: Dictionary = scene3.current_word.duplicate(true)
	var target_key := String(target_word.get("word", "")).strip_edges().to_lower()
	scene3._on_spell_submitted("zzzz")
	expect(scene3.picker.pending_count() == 1, "wrong word scheduled for retry")
	scene3._on_wrong_confirm()
	await create_timer(0.35).timeout
	expect(scene3._word_key(scene3.current_word) != target_key, "wrong word not repeated immediately")
	for k in 2:
		scene3.advance_timer.stop()
		scene3._new_question()
		await process_frame
		expect(scene3._word_key(scene3.current_word) != target_key, "wrong word skipped while pending %d" % (k + 2))
	scene3.advance_timer.stop()
	scene3._new_question()
	await process_frame
	expect(scene3._word_key(scene3.current_word) == target_key, "wrong word reappears after 3 other questions, got %s" % str(scene3.current_word.get("word", "")))
	expect(scene3.current_is_retry and scene3.q_index_label.text == "错题复习", "due retry is labeled as review")
	scene3.queue_free()

	# 每局候选池不按题量截断；答满题量通关
	Selection.question_count = 20
	var scene4 = load("res://scenes/battle.tscn").instantiate()
	root.add_child(scene4)
	await process_frame
	await process_frame
	expect(scene4.picker.total_count() > 20, "candidate pool not truncated by question count, got %d" % scene4.picker.total_count())
	expect(scene4.q_index_label.text == "第 1 / 20 题", "progress label shows 1/20, got %s" % scene4.q_index_label.text)
	scene4.advance_timer.stop()
	scene4.question_index = 19
	scene4._new_question()
	expect(scene4.question_index == 20, "20th question generated")
	scene4.advance_timer.stop()
	scene4._new_question()
	expect(scene4.round_finished, "round completes after reaching the target question count")
	scene4.queue_free()

	# 全部模式：覆盖全部词且无待重练后通关（同局允许重复）
	Selection.question_count = 0
	var scene5 = load("res://scenes/battle.tscn").instantiate()
	root.add_child(scene5)
	await process_frame
	await process_frame
	var cover_words := [{"word": "apple", "meaning": "苹果"}, {"word": "banana", "meaning": "香蕉"}]
	scene5.picker.setup(cover_words, Callable(scene5, "_word_key"), Callable(scene5, "_word_state"), {"unseen": 1.0}, 3)
	scene5.question_index = 0
	scene5.advance_timer.stop()
	scene5._new_question()
	expect(scene5.q_index_label.text == "第 1 题 · 已覆盖 1/2", "coverage label shows covered count, got %s" % scene5.q_index_label.text)
	var cover_first: String = scene5._word_key(scene5.current_word)
	scene5.picker.record(cover_first, true)
	scene5.advance_timer.stop()
	scene5._new_question()
	expect(scene5._word_key(scene5.current_word) != cover_first, "no immediate repeat in coverage mode")
	var cover_second: String = scene5._word_key(scene5.current_word)
	scene5.picker.record(cover_second, true)
	scene5.advance_timer.stop()
	scene5._new_question()
	expect(scene5.round_finished, "all mode completes after covering every word")
	scene5.queue_free()
	Selection.question_count = 0

	print("Battle tests: ", "FAILED" if failed else "passed")
	quit(1 if failed else 0)
