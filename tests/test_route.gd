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
	expect(not RouteData.node_unlocked(sc, 1), "第 2 关初始未解锁")
	expect(not LearnData.level_cleared(RouteData.node_key(sc, "nouns")), "未通关时 level_cleared=false")
	LearnData.record_level_clear(RouteData.node_key(sc, "nouns"))
	expect(LearnData.level_cleared(RouteData.node_key(sc, "nouns")), "通关记录生效")
	expect(RouteData.node_unlocked(sc, 1), "通关上一关后解锁下一关")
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
	Selection.grammar_difficulty = "normal"
	Selection.grammar_scopes = [sc]
	var b = load("res://scenes/grammar_battle.tscn").instantiate()
	root.add_child(b)
	await process_frame
	await process_frame
	expect(b.level_mode, "关卡模式启用")
	expect(b.level_required == 12, "关卡需答对 12 题")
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
	for i in b.level_required:
		b.level_progress = i
		b._handle_answer(true)
		await process_frame
	expect(b.battle_over, "答对 required 题后关卡结束")
	expect(b.level_overlay.visible, "显示关卡通过弹窗")
	expect(LearnData.level_cleared(RouteData.node_key(sc, level_node_id)), "关卡通关写入")
	expect(b.level_next_btn.disabled, "本章最后一关没有下一关按钮")
	b.queue_free()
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
