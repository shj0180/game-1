extends SceneTree
## 学习数据：错题库、复习调度、掌握度等级、持久化测试。
var failed := false

func expect(cond: bool, msg: String) -> void:
	if not cond:
		failed = true
		print("FAIL: ", msg)

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var LD = load("res://scripts/learn_data.gd")
	var path := "user://test_learn_data.json"
	LD.set_store_path(path)
	LD.reset_for_tests()
	var t0 := 1000000.0
	LD.set_now_override(t0)

	var q := {
		"id": "g_test_1", "scope": "noun_article", "topic": "冠词", "difficulty": "easy",
		"type": "choice", "stem": "This is ___ apple.", "options": ["a", "an", "the", "/"],
		"answer": 1, "explain": "apple 以元音音素开头用 an。",
	}
	LD.record_grammar(q, false)
	var recs: Array = LD.wrong_records("grammar")
	expect(recs.size() == 1, "wrong grammar recorded")
	expect(String(recs[0].get("topic", "")) == "冠词", "wrong record carries topic")
	expect(int(recs[0].get("wrong_count", 0)) == 1, "wrong count 1")
	expect(int(recs[0].get("due_in", 0)) > 0, "not due immediately")
	var m: Dictionary = LD.grammar_mastery("冠词")
	expect(int(m.get("attempts", 0)) == 1, "mastery attempts 1")
	expect(String(m.get("level", "")) == "intro", "first attempt is intro level, got " + String(m.get("level", "")))
	expect(int(m.get("wrong_count", 0)) == 1, "mastery sees wrong count")
	# 未到期取不到
	expect(LD.take_due_grammar("noun_article", "choice", []).is_empty(), "not due yet")
	# 11 分钟后到期
	LD.set_now_override(t0 + 11 * 60)
	var due: Dictionary = LD.take_due_grammar("noun_article", "choice", [])
	expect(String(due.get("id", "")) == "g_test_1", "due wrong grammar returned")
	expect(bool(due.get("review", false)), "marked as review")
	expect(LD.take_due_grammar("noun_article", "choice", ["g_test_1"]).is_empty(), "used id filtered")
	# 答对一次 → 仍保留但下次延后
	LD.record_grammar(q, true)
	recs = LD.wrong_records("grammar")
	expect(recs.size() == 1, "still in wrong bank after 1 correct")
	expect(int(recs[0].get("correct_streak", 0)) == 1, "correct_streak 1")
	expect(int(recs[0].get("due_in", 0)) >= 20 * 60, "interval lengthened after correct")
	# 再错一次 → wrong_count 2
	LD.record_grammar(q, false)
	recs = LD.wrong_records("grammar")
	expect(int(recs[0].get("wrong_count", 0)) == 2, "wrong count 2 after wrong again")
	expect(int(recs[0].get("correct_streak", 0)) == 0, "streak reset on wrong")
	# 连续答对 3 次 → 移出错题库
	LD.record_grammar(q, true)
	LD.record_grammar(q, true)
	LD.record_grammar(q, true)
	expect(LD.wrong_records("grammar").size() == 0, "removed after 3 correct in a row")
	# 提高门槛后：需要 30 加权分（20 道普通题全对）才能精通
	var q2 := q.duplicate(true)
	q2["id"] = "g_mastery"
	q2["difficulty"] = "normal"
	LD.reset_for_tests()
	LD.set_now_override(t0)
	for i in 12:
		LD.record_grammar(q2, true)
	m = LD.grammar_mastery("冠词")
	expect(String(m.get("level", "")) == "familiar", "familiar after 12 normal correct, got " + String(m.get("level", "")))
	for i in 8:
		LD.record_grammar(q2, true)
	m = LD.grammar_mastery("冠词")
	expect(int(m.get("attempts", 0)) >= 20, "mastery attempts >= 20")
	expect(String(m.get("level", "")) == "mastered", "mastered after 20 normal correct, got " + String(m.get("level", "")) + " score " + str(m.get("score", 0)))
	expect(String(m.get("level_label", "")) == "精通", "level label 精通")

	# 单词错题
	var w := {"word": "apple", "meaning": "苹果", "phonetic": "ˈæpəl"}
	LD.record_word(w, "core", "a_d", false)
	expect(LD.wrong_count("word") == 1, "wrong word recorded")
	var wr: Dictionary = LD.wrong_records("word")[0]
	expect(String(wr.get("word", "")) == "apple", "word snapshot kept")
	expect(String(wr.get("book_id", "")) == "core", "word book kept")
	expect(LD.take_due_word("core", "a_d", []).is_empty(), "word not due yet")
	LD.set_now_override(t0 + 30 * 60)
	var due_w: Dictionary = LD.take_due_word("core", "all", [])
	expect(String(due_w.get("word", "")) == "apple", "due word returned")
	expect(LD.take_due_word("core", "all", ["apple"]).is_empty(), "used word filtered")
	LD.record_word(w, "core", "a_d", true)
	LD.record_word(w, "core", "a_d", true)
	LD.record_word(w, "core", "a_d", true)
	expect(LD.wrong_count("word") == 0, "word removed after 3 correct")

	# 单词掌握进度：按玩法（看英文选中文 / 看中文拼写）分别统计三态
	LD.reset_for_tests()
	LD.set_now_override(t0)
	var pw := {"word": "Apple", "meaning": "苹果", "unit": "a_d"}
	var pb := {"word": "banana", "meaning": "香蕉", "unit": "a_d"}
	expect(LD.word_state("core", "apple", "choice") == "unseen", "fresh word unseen in choice")
	expect(LD.word_state("core", "apple", "spell") == "unseen", "fresh word unseen in spell")
	LD.record_word(pw, "core", "a_d", true, "choice")
	expect(LD.word_state("core", "apple", "choice") == "unmastered", "1 correct = unmastered")
	expect(LD.word_state("core", "apple", "spell") == "unseen", "choice progress does not affect spell")
	var pc: Dictionary = LD.word_progress_counts("core", [pw, pb], "choice")
	expect(int(pc.get("mastered", -1)) == 0 and int(pc.get("unmastered", -1)) == 1 and int(pc.get("unseen", -1)) == 1, "counts choice 0/1/1, got " + str(pc))
	LD.record_word(pw, "core", "a_d", true, "choice")
	LD.record_word(pw, "core", "a_d", true, "choice")
	expect(LD.word_state("core", "apple", "choice") == "mastered", "3 in a row = mastered")
	LD.record_word(pw, "core", "a_d", true, "choice")
	LD.record_word(pw, "core", "a_d", false, "choice")
	expect(LD.word_state("core", "apple", "choice") == "unmastered", "wrong resets streak below mastered")
	LD.record_word(pw, "core", "a_d", false, "spell")
	expect(LD.word_state("core", "apple", "spell") == "unmastered", "spell tracked separately")
	pc = LD.word_progress_counts("core", [pw, pb], "spell")
	expect(int(pc.get("mastered", -1)) == 0 and int(pc.get("unmastered", -1)) == 1 and int(pc.get("unseen", -1)) == 1, "counts spell 0/1/1")
	LD.record_word(pw, "core", "a_d", true, "spell")
	LD.record_word(pw, "core", "a_d", true, "spell")
	LD.record_word(pw, "core", "a_d", true, "spell")
	LD.record_word(pw, "core", "a_d", true, "spell")
	expect(LD.word_state("core", "apple", "spell") == "mastered", "spell mastered independently")
	# 听单词选中文：第三种玩法，进度与选择/拼写各自独立
	expect(LD.word_state("core", "apple", "listening") == "unseen", "fresh word unseen in listening")
	LD.record_word(pw, "core", "a_d", true, "listening")
	expect(LD.word_state("core", "apple", "listening") == "unmastered", "1 listening correct = unmastered")
	expect(LD.word_state("core", "apple", "choice") == "unmastered", "listening progress does not affect choice")
	LD.record_word(pw, "core", "a_d", true, "listening")
	LD.record_word(pw, "core", "a_d", true, "listening")
	expect(LD.word_state("core", "apple", "listening") == "mastered", "3 listening correct = mastered")
	pc = LD.word_progress_counts("core", [pw, pb], "listening")
	expect(int(pc.get("mastered", -1)) == 1 and int(pc.get("unmastered", -1)) == 0 and int(pc.get("unseen", -1)) == 1, "counts listening 1/0/1")

	# 持久化：重新按路径读取，数据仍在
	LD.record_word(w, "core", "a_d", false)
	LD.set_store_path(path)
	expect(LD.wrong_count("word") == 1, "persisted wrong word reloaded")
	expect(FileAccess.file_exists(path), "store file exists")

	# 旧版 5 范围 scope 的旧记录在加载时迁移到新 13 范围
	LD.reset_for_tests()
	LD.record_grammar({"id": "g_legacy", "scope": "lexical", "topic": "冠词", "difficulty": "easy", "type": "choice", "stem": "legacy", "options": ["a", "an", "the", "/"], "answer": 1, "explain": "legacy"}, false)
	LD.set_store_path(path)
	var grecs: Array = LD.wrong_records("grammar")
	expect(grecs.size() == 1 and String(grecs[0].get("scope", "")) == "noun_article", "legacy scope migrated on load")
	# v2 → v3 迁移：旧 {streak, wrong} 转为 {attempts, correct}，尽量保留原有绿题
	var old_path := "user://test_learn_data_migrate.json"
	var old_file := FileAccess.open(old_path, FileAccess.WRITE)
	old_file.store_string(JSON.stringify({
		"version": 2,
		"wrong": {},
		"stats": {"grammar": {}, "words": {}},
		"levels": {"k": true},
		"level_progress": {"k": {
			"q1": {"streak": 6, "wrong": false},
			"q2": {"streak": 2, "wrong": false},
			"q3": {"streak": 0, "wrong": true},
		}},
		"word_progress": {},
	}))
	old_file.close()
	LD.set_store_path(old_path)
	expect(LD.level_question_state("k", "q1") == "green", "v2 streak≥6 保留为绿色")
	expect(LD.level_question_state("k", "q2") == "yellow", "v2 streak<6 迁移为黄色")
	expect(LD.level_question_state("k", "q3") == "yellow", "v2 做错题迁移为黄色（红并入黄）")
	expect(int(LD.level_question_stats("k", "q1").get("attempts", 0)) == 6 and int(LD.level_question_stats("k", "q1").get("correct", 0)) == 6, "v2 streak6 迁移为 6/6")
	expect(int(LD.level_question_stats("k", "q3").get("attempts", 0)) == 1 and int(LD.level_question_stats("k", "q3").get("correct", 0)) == 0, "v2 做错记录迁移为 0/1")
	expect(LD.level_cleared("k"), "迁移不清除旧通关记录")
	LD.set_store_path(path)

	# 支持按范围数组取到期题
	LD.set_now_override(float(LD.now()) + 86400.0)
	var due_arr: Dictionary = LD.take_due_grammar(["noun_article", "pronoun_numeral"], "choice", [])
	expect(String(due_arr.get("id", "")) == "g_legacy", "take_due_grammar accepts scope array")

	if failed:
		print("Learn data tests: FAILED")
	else:
		print("Learn data tests: passed")
	quit()
