extends SceneTree
## 游戏路线 / 知识地图统一数据：5 区域 → 13 章节 → 48 知识点关卡；解锁与关卡通关。
var failed := false

func expect(cond: bool, msg: String) -> void:
	if not cond:
		failed = true
		print("FAIL: ", msg)

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var Selection = load("res://scripts/selection.gd")
	var LearnData = load("res://scripts/learn_data.gd")
	var GrammarData = load("res://scripts/grammar_data.gd")
	var RouteData = load("res://scripts/route_data.gd")
	LearnData.set_store_path("user://test_route.json")
	LearnData.reset_for_tests()

	expect(RouteData.regions().size() == 5, "5 大区域")
	expect(GrammarData.scopes().size() == 13, "13 个语法章节")
	# 每个区域、每个章节都有独立精细地图资源
	expect(ResourceLoader.exists("res://data/sprites/route/world_map_user.jpg"), "世界总地图存在")
	for r in RouteData.regions():
		var rid0 := String(r["id"])
		expect(ResourceLoader.exists(String(r.get("bg", ""))), "区域地图存在 %s" % rid0)
	for sc0 in GrammarData.scopes():
		var sid0 := String(sc0.get("id", ""))
		expect(ResourceLoader.exists(RouteData.chapter_bg(sid0)), "章节地图存在 %s" % sid0)
	var seen_topics: Dictionary = {}
	var sum_nodes := 0
	for r in RouteData.regions():
		var rid := String(r["id"])
		var scopes: Array = RouteData.scopes_in_region(rid)
		expect(not scopes.is_empty(), "区域 %s 有章节" % rid)
		var region_nodes := 0
		for sid in scopes:
			var nodes: Array = RouteData.nodes_for_scope(String(sid))
			expect(not nodes.is_empty(), "章节 %s 有知识点" % String(sid))
			for n in nodes:
				sum_nodes += 1
				region_nodes += 1
				var topics: Array = n.get("topics", [])
				expect(not topics.is_empty(), "知识点 %s 有主题" % String(n["id"]))
				expect(int(n.get("count", 0)) > 0, "知识点 %s 有题目" % String(n["id"]))
				for tp in topics:
					seen_topics[String(tp)] = true
				# 该知识点的题目池应该等于 count
				var pool: Array = GrammarData.pool_for(String(sid), GrammarData.qtype_for_scope(String(sid)), "normal", topics)
				var all_n := 0
				for d in ["easy", "normal", "hard"]:
					all_n += GrammarData.pool_for(String(sid), GrammarData.qtype_for_scope(String(sid)), String(d), topics).size()
				expect(all_n == int(n["count"]), "知识点 %s count 与题库一致 (%d vs %d)" % [String(n["id"]), all_n, int(n["count"])])
				expect(all_n > 0, "知识点 %s 默认难度有题" % String(n["id"]))
		expect(RouteData.region_node_count(rid) == region_nodes, "区域 %s 节点计数一致" % rid)
	expect(sum_nodes == 48, "所有区域节点总数 48")
	# 所有原始 topic 都被覆盖（可能有个别遗留主题归入 other 节点）
	var missing := 0
	for q in GrammarData.questions():
		if not seen_topics.has(String(q.get("topic", ""))):
			missing += 1
	expect(missing == 0, "全部原始主题已映射到知识点（缺 %d 题）" % missing)

	# 掌握度与解锁
	var sc := "noun_article"
	var nodes: Array = RouteData.nodes_for_scope(sc)
	expect(nodes.size() == 2, "名词与冠词 2 个知识点")
	expect(RouteData.node_unlocked(sc, 0), "第 1 关默认解锁")
	expect(RouteData.node_unlocked(sc, 1), "第 2 关也可自由选择")
	expect(not LearnData.level_cleared(RouteData.node_key(sc, "nouns")), "未通关时 level_cleared=false")
	LearnData.record_level_clear(RouteData.node_key(sc, "nouns"))
	expect(LearnData.level_cleared(RouteData.node_key(sc, "nouns")), "通关记录生效")
	expect(RouteData.scope_cleared_count(sc) == 1, "章节已通关计数")
	expect(RouteData.region_cleared_count("infantry") == 1, "区域已通关计数")

	# 按知识点抽题
	var q: Dictionary = GrammarData.pick_question(sc, "choice", "normal", [], ["冠词"])
	expect(not q.is_empty(), "按知识点可抽到题")
	expect(String(q.get("topic", "")) == "冠词", "抽到的题目主题属于该知识点: " + String(q.get("topic", "")))

	# 关卡模式战斗
	var level_node_id := "articles"
	Selection.grammar_route_origin = "game"
	Selection.grammar_route_region = "infantry"
	Selection.grammar_route_scope = sc
	Selection.grammar_route_level = level_node_id
	Selection.grammar_scopes = [sc]
	var b = load("res://scenes/grammar_battle.tscn").instantiate()
	root.add_child(b)
	await process_frame
	await process_frame
	expect(b.level_mode, "关卡模式启用")
	var all_q: Array = RouteData.node_questions(sc, level_node_id)
	var level_key: String = RouteData.node_key(sc, level_node_id)
	expect(b.level_required == all_q.size(), "关卡题数=本关全部题目数")
	expect(b.level_required > 0, "关卡有题目")
	expect(b.level_progress == 0, "初始已掌握 0 题")
	expect(b.level_progress_bar.visible, "关卡显示进度条")
	expect(b.level_progress_bar.states.size() == all_q.size(), "进度条每道题一格")
	var init_all_empty := true
	for st0 in b.level_progress_bar.states:
		if String(st0) != "empty":
			init_all_empty = false
	expect(init_all_empty, "初始进度条全部为空")
	expect(b.notes_btn != null, "做题界面有过关秘籍按钮")
	b._on_notes_pressed()
	expect(b.notes_overlay.visible and b.paused, "点击过关秘籍弹出并暂停")
	expect(b.notes_body.text.find("考点") >= 0 and b.notes_body.text.find("例题") >= 0, "过关秘籍含考点与例题")
	b._on_notes_close_pressed()
	expect(not b.notes_overlay.visible and not b.paused, "关闭过关秘籍恢复")
	expect(b.enabled_scopes == [sc], "关卡只启用本章语法范围")
	expect(b.unit_buttons[b.selected_unit].disabled, "关卡模式锁定兵种按钮")
	expect(not b.current_q.is_empty(), "关卡有题目")
	expect(Array(b.level_node["topics"]).has(String(b.current_q.get("topic", ""))), "关卡题目属于该知识点")
	# 击破敌方大本营不算通关（只由答对触发的冲锋造成伤害）
	b.enemy_hp = 1.0
	b.allies.append(b._make_ally("swordsman"))
	b._charge_on_correct()
	expect(not b.battle_over, "击破敌方基地不算通关")
	expect(b.enemy_hp == b.MAX_ENEMY_HP, "击破基地后回满血量继续做题")
	expect(not b.level_overlay.visible, "击破基地不弹通关")
	# 单题状态：不达标（含答错）统一为黄；做对≥6 且正确率≥90% 才绿；曾经变绿后掉到 90% 以下会掉回黄
	var q0_id := String(all_q[0].get("id", ""))
	var q1_id := String(all_q[1].get("id", ""))
	var q2_id := String(all_q[2].get("id", ""))
	LearnData.record_level_answer(level_key, all_q[0], false)
	LearnData.record_level_answer(level_key, all_q[0], false)
	LearnData.record_level_answer(level_key, all_q[1], false)
	LearnData.record_level_answer(level_key, all_q[1], true)
	LearnData.record_level_answer(level_key, all_q[2], true)
	b._update_level_progress_ui()
	expect(LearnData.level_question_state(level_key, q0_id) == "yellow", "答错为黄色（红色已并入黄色）")
	expect(LearnData.level_question_state(level_key, q1_id) == "yellow", "做对 1 次/共 2 次为黄色")
	expect(LearnData.level_question_state(level_key, q2_id) == "yellow", "做对 1 次不足 6 次为黄色")
	expect(b.level_progress_bar.states[0] == "yellow", "进度条没有红色格，答错显示黄色")
	expect(b.level_progress_bar.states[2] == "yellow", "进度条有黄色格")
	expect(b.level_progress == 0, "未达标不计入已掌握")
	for i in 4:
		LearnData.record_level_answer(level_key, all_q[2], true)
		expect(LearnData.level_question_state(level_key, q2_id) == "yellow", "做对 %d 次未满 6 次仍为黄" % (i + 2))
	LearnData.record_level_answer(level_key, all_q[2], true)
	expect(LearnData.level_question_state(level_key, q2_id) == "green", "6/6 变绿")
	b._update_level_progress_ui()
	expect(b.level_progress_bar.states[2] == "green", "进度条绿色格")
	# 绿题再答错：6/7 = 85.7% < 90% → 掉回黄
	LearnData.record_level_answer(level_key, all_q[2], false)
	expect(LearnData.level_question_state(level_key, q2_id) == "yellow", "绿题答错后正确率不足 90% 掉黄")
	# 再用 3 次答对回到 9/10 = 90% 且答对≥6 → 重新变绿
	for i in 3:
		LearnData.record_level_answer(level_key, all_q[2], true)
	expect(LearnData.level_question_state(level_key, q2_id) == "green", "9/10 = 90% 且答对≥6 恢复绿")
	# 边界：16/18 ≈ 88.9% 仍黄；18/20 = 90% 变绿
	for i in 16:
		LearnData.record_level_answer(level_key, all_q[0], true)
	expect(LearnData.level_question_state(level_key, q0_id) == "yellow", "16/18 ≈ 88.9% 仍黄")
	for i in 2:
		LearnData.record_level_answer(level_key, all_q[0], true)
	expect(LearnData.level_question_state(level_key, q0_id) == "green", "18/20 = 90% 且答对≥6 变绿")
	b._update_level_progress_ui()
	expect(b.level_progress == 2, "两道绿题计入已掌握")
	# 抽题概率：绿题也会出现，但低于黄/空（权重 5:25:30）；黄题概率高于绿题，空题最多
	var counts := {"green": 0, "yellow": 0, "empty": 0}
	seed(42)
	for i in 8000:
		var pq: Dictionary = b._pick_level_question()
		var pid := String(pq.get("id", ""))
		if pid == q0_id or pid == q2_id:
			counts["green"] += 1
		elif pid == q1_id:
			counts["yellow"] += 1
		else:
			counts["empty"] += 1
	expect(counts["green"] > 0, "绿题也会被抽到")
	expect(counts["yellow"] > 0 and counts["empty"] > 0, "黄/空状态桶都可能被抽到")
	expect(counts["empty"] > 2500, "空题占比最高（empty=%d）" % counts["empty"])
	expect(counts["yellow"] > counts["green"], "黄题概率高于绿题 (green=%d yellow=%d)" % [counts["green"], counts["yellow"]])
	expect(counts["yellow"] > counts["green"] * 3, "黄题概率明显高于绿题 (green=%d yellow=%d)" % [counts["green"], counts["yellow"]])
	# 除最后一题外全部变绿，只差最后一题
	var last_q: Dictionary = all_q[all_q.size() - 1]
	var last_id := String(last_q.get("id", ""))
	for i in all_q.size() - 1:
		var guard_green := 0
		var qid_i := String(all_q[i].get("id", ""))
		while LearnData.level_question_state(level_key, qid_i) != "green" and guard_green < 100:
			guard_green += 1
			LearnData.record_level_answer(level_key, all_q[i], true)
		expect(LearnData.level_question_state(level_key, qid_i) == "green", "前置题目补到绿色: " + qid_i)
	# 随机抽到最后一题就答对，累积到 6 次变绿才通关
	var guard := 0
	while not b.battle_over and guard < 8000:
		guard += 1
		if String(b.current_q.get("id", "")) == last_id:
			b._handle_answer(true)
			if b.battle_over:
				break
		b._load_question()
	expect(b.battle_over, "全部题目变绿才通关")
	expect(b.level_overlay.visible, "显示关卡通过弹窗")
	var end_all_green := true
	for st1 in b.level_progress_bar.states:
		if String(st1) != "green":
			end_all_green = false
	expect(end_all_green, "通关时进度条全部绿色")
	expect(RouteData.node_progress(sc, level_node_id).cleared, "本关进度全部变绿")
	expect(LearnData.level_cleared(level_key), "关卡通关写入")
	expect(b.level_next_btn.disabled, "本章最后一关没有下一关按钮")
	b.queue_free()
	await process_frame
	# 已通关关卡「再刷一次」：不自动弹通关，仍会抽到绿题
	var b_replay = load("res://scenes/grammar_battle.tscn").instantiate()
	root.add_child(b_replay)
	await process_frame
	await process_frame
	expect(not b_replay.battle_over, "已通关关卡再刷不自动结束")
	expect(not b_replay.level_overlay.visible, "已通关关卡再刷不弹通关弹窗")
	expect(not b_replay.current_q.is_empty(), "再刷仍能抽到题目")
	expect(LearnData.level_question_state(level_key, String(b_replay.current_q.get("id", ""))) == "green", "再刷时仍会出现绿题")
	b_replay.queue_free()
	await process_frame
	# 区域地图点击章节关卡应进入章节地图（回归测试信号参数匹配）
	var rr = load("res://scenes/route_region.tscn").instantiate()
	Selection.grammar_route_origin = "game"
	Selection.grammar_route_region = "infantry"
	Selection.grammar_route_scope = ""
	Selection.grammar_route_level = ""
	root.add_child(rr)
	current_scene = rr
	await process_frame
	await process_frame
	expect(rr._pins.size() == 5, "步兵平原有 5 个章节关卡节点")
	var RS = load("res://scripts/route_scope.gd")
	for sid0 in ["noun_article","pronoun_numeral","adj_adv","prep_conj","verb_modal","tense","passive","sentence_kind","communication","object_clause","relative_adverbial_clause","nonfinite","special_structure"]:
		expect(RS.NODE_POS.has(sid0) and RS.NODE_POS[sid0].size() == RouteData.nodes_for_scope(sid0).size(), "章节节点位置与知识点数量一一对应 %s" % sid0)
	rr._pins[0].clicked.emit(0)
	await process_frame
	await process_frame
	expect(Selection.grammar_route_scope == "noun_article", "点击章节关卡进入章节地图")
	if failed:
		print("Route tests: FAILED")
	else:
		print("Route tests: passed")
	quit()
