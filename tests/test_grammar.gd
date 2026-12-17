extends SceneTree
## 语法保卫：题库数据、答案判定、答题派兵、错题暂停的冒烟测试。
var failures := 0

func expect(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		push_error("FAIL: " + msg)

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var LD = load("res://scripts/learn_data.gd")
	LD.set_store_path("user://test_learn_grammar.json")
	LD.reset_for_tests()
	var GD = load("res://scripts/grammar_data.gd")
	expect(GD.UNITS.size() == 5, "5 个兵种")
	var cleric_def := {}
	for u in GD.UNITS:
		if String(u["id"]) == "cleric":
			cleric_def = u
	expect(float(cleric_def.get("atk", 0.0)) > 0.0, "牧师也有攻击力可自保")
	expect(GD.MONSTERS.size() >= 4, "怪物种类")
	expect(GD.RACES.size() == 4, "4 个种族入口")
	expect(GD.scopes().size() == 13, "13 个语法范围")
	expect(GD.qtype_for_scope("communication") == "fill", "交际用语为填空题")
	expect(GD.units_for_scopes(["communication"]).size() == 1, "只选交际用语时仅牧师可用")
	expect(GD.unit_enabled("cleric", ["noun_article"]) == false, "未选句子类范围时牧师禁用")
	var total := 0
	for s in GD.scopes():
		var sid := String(s["id"])
		var qtype_expected: String = GD.qtype_for_scope(sid)
		for d in ["easy", "normal", "hard"]:
			var pool: Array = GD.pool_for(sid, qtype_expected, d)
			expect(pool.size() >= 15, "%s/%s %s 题库充足（实际 %d）" % [sid, d, qtype_expected, pool.size()])
			total += pool.size()
	expect(total >= 3000, "题库总覆盖 >= 3000，实际 %d" % total)
	var uniq: Array = []
	var used_probe: Array = []
	for i in 40:
		var probe: Dictionary = GD.pick_question("noun_article", "choice", "easy", used_probe)
		if not uniq.has(String(probe.get("id", ""))):
			uniq.append(String(probe.get("id", "")))
	expect(uniq.size() >= 30, "连续抽 40 题基本不重复（实际 %d 种）" % uniq.size())
	var used: Array = []
	var q: Dictionary = GD.pick_question("noun_article", "choice", "easy", used)
	expect(not q.is_empty(), "抽题不为空")
	expect(q.get("type") == "choice", "词法为选择题")
	expect(int(q.get("answer", -1)) >= 0 and int(q.get("answer", -1)) < q.get("options", []).size(), "选择题答案索引合法")
	expect(not used.is_empty(), "抽题后记录已用")
	expect(GD.normalize_answer("  Apple! ") == "apple", "答案归一化")
	var used_cmp: Array = []
	var seen_cmp := {}
	for i in 15:
		var cq: Dictionary = GD.pick_question("special_structure", "fill", "easy", used_cmp, ["比较结构"])
		expect(not cq.is_empty(), "比较结构能抽到题")
		expect(not seen_cmp.has(String(cq.get("id", ""))), "同一知识点未用完前不重复抽题")
		seen_cmp[String(cq.get("id", ""))] = true
	var fq: Dictionary = {}
	for qq in GD.pool_for("sentence_kind", "fill", "normal"):
		fq = qq
		break
	expect(not fq.is_empty(), "存在填空例题")
	expect(GD.is_answer_correct(fq, String(fq["answer"]).to_lower()), "填空答案忽略大小写")

	var Selection = load("res://scripts/selection.gd")
	Selection.grammar_race = "human"
	Selection.grammar_difficulty = "normal"
	Selection.grammar_scopes = []
	var scene = load("res://scenes/grammar_battle.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	expect(scene.selected_unit == "swordsman", "默认选择步兵")
	var old_wave_timer: float = scene.wave_timer
	expect(old_wave_timer >= 3.0, "开场首波等待 >= 3.0s")
	# 难度影响出怪节奏：简单更慢、困难更快
	var old_diff := String(scene.difficulty)
	scene.difficulty = "easy"
	scene._apply_difficulty_mods()
	var easy_gap: float = scene.diff_wave_gap
	var easy_spawn: float = scene.diff_spawn_gap
	scene.difficulty = "hard"
	scene._apply_difficulty_mods()
	expect(easy_gap > scene.diff_wave_gap, "简单波间隔比困难长")
	expect(easy_spawn > scene.diff_spawn_gap, "简单出怪间隔比困难长")
	scene.difficulty = old_diff
	scene._apply_difficulty_mods()
	scene.wave = 0
	scene.spawn_queue.clear()
	scene._start_wave()
	expect(scene.spawn_queue.size() == 1, "首波只有 1 只怪物（实际 %d）" % scene.spawn_queue.size())
	scene.spawn_queue.clear()
	scene.wave_timer = 999.0
	expect(String(scene.current_q.get("type", "")) == "choice", "默认步兵出选择题")
	var answered_topic := String(scene.current_q.get("topic", ""))
	scene.wave_timer = 999.0
	scene.spawn_queue.clear()
	scene._on_option_pressed(int(scene.current_q.get("answer", -1)))
	await create_timer(0.5).timeout
	expect(scene.correct_count == 1, "答对计数 +1")
	expect(scene.allies.size() == 1, "答对派出 1 个小兵")
	expect(String(scene.allies[0]["id"]) == "swordsman", "派出步兵")
	expect(int(LD.grammar_mastery(answered_topic).get("attempts", 0)) >= 1, "答对计入知识点统计")
	expect(int(LD.grammar_mastery(answered_topic).get("correct", 0)) >= 1, "答对计入知识点正确数")
	scene.wave_timer = 999.0
	scene.spawn_queue.clear()
	scene._on_unit_pressed("cleric")
	await process_frame
	expect(scene.selected_unit == "cleric", "可切换至牧师")
	expect(String(scene.current_q.get("type", "")) == "fill", "牧师出填空题")
	scene._submit_fill(String(scene.current_q.get("answer", "")))
	await create_timer(1.9).timeout
	expect(scene.allies.size() == 2, "填空答对派出第 2 个兵")
	expect(String(scene.allies[1]["id"]) == "cleric", "派出牧师")
	scene.wave_timer = 999.0
	scene.spawn_queue.clear()
	var enemies_before: int = scene.enemies.size()
	var wrong_idx := (int(scene.current_q.get("answer", 0)) + 1) % 4
	if String(scene.current_q.get("type", "")) == "choice":
		scene._on_option_pressed(wrong_idx)
	else:
		scene._submit_fill("___wrong_answer___")
	await process_frame
	expect(scene.explaining, "答错进入讲解暂停")
	expect(scene.wrong_overlay.visible, "答错弹窗显示")
	expect(scene.wrong_count == 1, "答错计数 +1")
	expect(scene.enemies.size() == enemies_before + 1, "答错敌方多出 1 个高级兵种")
	var elite_enemy: Dictionary = scene.enemies[scene.enemies.size() - 1]
	expect(String(elite_enemy.get("id", "")) == "overlord", "高级兵种是深渊领主")
	expect(float(elite_enemy.get("max_hp", 0.0)) > 48.0, "高级兵种血量高于常规食人魔")
	expect(LD.wrong_count("grammar") >= 1, "答错题目进入错题库")
	var wrong_recs: Array = LD.wrong_records("grammar")
	expect(not wrong_recs.is_empty() and not String(wrong_recs[0].get("topic", "")) == "", "错题记录带知识点")
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	scene._unhandled_input(enter)
	await process_frame
	expect(not scene.explaining, "继续后恢复答题")
	expect(scene.enemy_hp == 100.0, "敌方大本营初始血量 100")
	scene.enemy_hp = 1.0
	scene._attack_enemy_base({"atk": 10.0, "atk_mult": 1.0, "pos": Vector2(985.0, 250.0)})
	await process_frame
	expect(scene.battle_over, "敌方大本营血量归零后游戏结束")
	expect(scene.gameover_overlay.visible, "胜利结算弹窗显示")
	expect(scene.gameover_title_label.text == "战斗胜利", "胜利标题正确")
	scene.queue_free()
	await process_frame
	if failures == 0:
		print("Grammar tests: passed")
	else:
		print("Grammar tests: FAILED %d" % failures)
	quit(0 if failures == 0 else 1)
