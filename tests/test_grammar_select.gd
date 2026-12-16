extends SceneTree
## 语法保卫入口两页流程：游戏设置 → 游戏路线（总地图）；难度保存与自由守卫。
var failed := false

func expect(cond: bool, msg: String) -> void:
	if not cond:
		failed = true
		print("FAIL: ", msg)

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var Selection = load("res://scripts/selection.gd")
	var RouteData = load("res://scripts/route_data.gd")
	Selection.grammar_difficulty = "normal"
	Selection.grammar_scopes = []
	Selection.grammar_route_scope = ""
	Selection.grammar_route_level = ""
	Selection.grammar_select_page = 0
	var s = load("res://scenes/grammar_select.tscn").instantiate()
	root.add_child(s)
	await process_frame
	await process_frame
	expect(s.page == 0, "默认在第 1 页游戏设置")
	expect(s.page_game.visible and not s.page_route.visible, "第 1 页可见")
	expect(s.title_label.text.find("游戏设置") >= 0, "第 1 页标题")

	s._on_diff_pressed("hard")
	expect(s.difficulty == "hard", "难度切换")
	expect(s.diff_desc_label.text.find("题目较难") >= 0, "难度描述更新")
	expect(Selection.grammar_difficulty == "hard", "难度立即保存")

	s._on_next_pressed()
	await process_frame
	expect(s.page == 1, "下一步到第 2 页")
	expect(s.page_route.visible and not s.page_game.visible, "第 2 页可见")
	expect(s.title_label.text.find("游戏路线") >= 0, "第 2 页标题")
	expect(s.map_view != null, "路线页包含世界地图组件")
	expect(RouteData.regions().size() == 5, "世界地图 5 大区域")
	expect(RouteData.scopes_in_region("infantry").size() == 5, "步兵平原 5 章节")

	s._on_prev_pressed()
	await process_frame
	expect(s.page == 0, "上一步回第 1 页")
	expect(Selection.grammar_scopes.is_empty(), "默认全部范围（空 = 全部）")
	s._on_next_pressed()
	await process_frame
	expect(Selection.grammar_select_page == 1, "路线页状态已保存")
	s._on_free_guard_pressed()
	expect(Selection.grammar_scopes.is_empty(), "自由守卫不限制范围")
	expect(Selection.grammar_route_scope == "", "自由守卫清空路线章节")
	expect(Selection.grammar_route_level == "", "自由守卫清空关卡")
	s.queue_free()
	await process_frame
	if failed:
		print("Grammar select tests: FAILED")
	else:
		print("Grammar select tests: passed")
	quit()
