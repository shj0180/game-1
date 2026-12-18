extends SceneTree
## 词书选择界面：每本词书 / 每个分类单元的三态掌握进度条，按玩法独立统计。
## godot --headless --path . -s res://tests/test_book_select.gd

var failed := false

func expect(cond: bool, msg: String) -> void:
	if not cond:
		failed = true
		print("FAIL: ", msg)

func _init() -> void:
	_run.call_deferred()

func _find_chip(scene, book_idx: int, unit_id: String) -> Dictionary:
	for item in scene._unit_chips_by_book.get(book_idx, []):
		if String(item.get("id", "")) == unit_id:
			return item
	return {}

func _run() -> void:
	var LD = load("res://scripts/learn_data.gd")
	var WB = load("res://scripts/word_bank.gd")
	var Selection = load("res://scripts/selection.gd")
	LD.set_store_path("user://test_book_select.json")
	LD.reset_for_tests()
	Selection.book_id = "core"
	Selection.unit_id = "a_d"
	Selection.question_mode = "choice"
	Selection.difficulty = "normal"
	Selection.question_count = 0

	var scene = load("res://scenes/book_select.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	expect(scene._book_progress.size() == scene.books.size(), "every book card has a progress bar")
	var core_idx := -1
	for i in scene.books.size():
		if String(scene.books[i].get("id", "")) == "core":
			core_idx = i
	expect(core_idx >= 0, "core book found")
	if core_idx < 0:
		scene.queue_free()
		quit(1)
		return
	var counts: Dictionary = scene._progress_counts_for(core_idx, "a_d")
	expect(int(counts.get("total", 0)) == 450, "a_d total words = 450, got %s" % str(counts.get("total", 0)))
	expect(int(counts.get("unseen", 0)) == 450, "fresh words all unseen")
	var chip: Dictionary = _find_chip(scene, core_idx, "a_d")
	expect(not chip.is_empty(), "unit chip for a_d exists")
	if not chip.is_empty():
		expect(String(chip["ratio"].text).contains("未接触 100%"), "chip ratio label shows 100% unseen, got " + String(chip["ratio"].text))
		expect(int(chip["bar"].counts.get("unseen", 0)) == 450, "chip bar configured with 450 unseen")
	var book_counts: Dictionary = scene._book_progress[core_idx]["bar"].counts
	expect(int(book_counts.get("unseen", 0)) == 1896, "core book bar counts all 1896 words")

	# 看英文选中文：连续答对 3 次 → 该玩法下掌握 1 个词
	var words: Array = WB.book_words(scene.books[core_idx], "a_d")
	var w: Dictionary = words[0]
	for k in 3:
		LD.record_word(w, "core", "a_d", true, "choice")
	scene._refresh_progress()
	counts = scene._progress_counts_for(core_idx, "a_d")
	expect(int(counts.get("mastered", 0)) == 1, "choice mastered 1 word")
	if not chip.is_empty():
		expect(int(chip["bar"].counts.get("mastered", 0)) == 1, "chip bar refreshed in choice mode")
		expect(String(chip["ratio"].text).contains("已掌握 0%"), "1/450 rounds to 0%, text=" + String(chip["ratio"].text))

	# 切到看中文拼写：进度条独立，仍全部未接触
	scene._on_mode_pressed("spell")
	await process_frame
	counts = scene._progress_counts_for(core_idx, "a_d")
	expect(int(counts.get("mastered", 0)) == 0 and int(counts.get("unseen", 0)) == 450, "spell mode independent from choice")
	if not chip.is_empty():
		expect(int(chip["bar"].counts.get("mastered", 0)) == 0, "chip bar switched to spell mode")
		expect(String(chip["ratio"].text).contains("未接触 100%"), "chip ratio switched to spell mode")
	expect(String(scene.legend_title.text).contains("看中文拼写"), "legend title follows current mode")

	# 拼写模式掌握后刷新 → 拼写进度 1，切回选择模式仍是选择进度 1
	for k in 3:
		LD.record_word(w, "core", "a_d", true, "spell")
	scene._refresh_progress()
	counts = scene._progress_counts_for(core_idx, "a_d")
	expect(int(counts.get("mastered", 0)) == 1, "spell mastered after 3 correct")
	scene._on_mode_pressed("choice")
	await process_frame
	counts = scene._progress_counts_for(core_idx, "a_d")
	expect(int(counts.get("mastered", 0)) == 1, "choice mastery preserved after switching back")
	if not chip.is_empty():
		expect(int(chip["bar"].counts.get("mastered", 0)) == 1, "chip bar shows choice mastery after switching back")

	# 听单词选中文：第三种出题类型，按钮存在、进度独立
	var has_listening_btn := false
	for item in scene.mode_buttons:
		if String(item["id"]) == "listening" and String((item["node"] as Button).text) == "听单词选中文":
			has_listening_btn = true
	expect(has_listening_btn, "listening mode button exists")
	scene._on_mode_pressed("listening")
	await process_frame
	expect(scene.question_mode == "listening", "listening mode selected")
	expect(String(scene.legend_title.text).contains("听单词选中文"), "legend title follows listening mode")
	expect(String(scene.summary_label.text).contains("听单词选中文"), "summary follows listening mode")
	counts = scene._progress_counts_for(core_idx, "a_d")
	expect(int(counts.get("mastered", 0)) == 0 and int(counts.get("unseen", 0)) == 450, "listening mode independent from choice/spell")
	for k in 3:
		LD.record_word(w, "core", "a_d", true, "listening")
	scene._refresh_progress()
	counts = scene._progress_counts_for(core_idx, "a_d")
	expect(int(counts.get("mastered", 0)) == 1, "listening mastered after 3 correct")
	scene._on_mode_pressed("choice")
	await process_frame
	counts = scene._progress_counts_for(core_idx, "a_d")
	expect(int(counts.get("mastered", 0)) == 1, "choice mastery preserved after listening test")

	scene.queue_free()
	await process_frame
	print("Book select tests: ", "FAILED" if failed else "passed")
	quit(1 if failed else 0)
