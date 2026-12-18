extends SceneTree
## 统一抽题器无头测试：godot --headless --path . -s res://tests/test_question_picker.gd

var failed := false

func expect(cond: bool, msg: String) -> void:
	if not cond:
		failed = true
		print("FAIL: ", msg)

func _init() -> void:
	_run.call_deferred()

func _make_items(n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append({"id": "q%d" % i})
	return out

func _key_of(it: Dictionary) -> String:
	return String(it.get("id", ""))

func _run() -> void:
	var Picker = load("res://scripts/question_picker.gd")

	# ---- 1) 权重：按状态分桶权重、桶内等概率；同局可重复但不连续出同一题 ----
	seed(12345)
	var items := _make_items(6)
	var states := {"q0": "mastered", "q1": "mastered", "q2": "unmastered", "q3": "unmastered", "q4": "unseen", "q5": "unseen"}
	var p = Picker.new()
	p.setup(items, Callable(self, "_key_of"), func(k): return String(states.get(k, "unseen")),
		{"mastered": 5.0, "unmastered": 25.0, "unseen": 30.0}, 3)
	expect(p.total_count() == 6, "setup dedupes and counts items")
	var counts := {}
	var prev := ""
	var same_adjacent := 0
	for i in 12000:
		var it: Dictionary = p.next()
		var k := String(it.get("id", ""))
		counts[k] = int(counts.get(k, 0)) + 1
		if k == prev:
			same_adjacent += 1
		prev = k
		p.record(k, true)
	expect(same_adjacent == 0, "no immediate repeat with >1 candidates, got %d" % same_adjacent)
	expect(counts.size() == 6, "all questions in pool can be drawn (repeats allowed)")
	var unseen_total: int = int(counts.get("q4", 0)) + int(counts.get("q5", 0))
	var unmastered_total: int = int(counts.get("q2", 0)) + int(counts.get("q3", 0))
	var mastered_total: int = int(counts.get("q0", 0)) + int(counts.get("q1", 0))
	expect(unseen_total > unmastered_total, "unseen bucket weight 30 > unmastered 25 (unseen=%d unmastered=%d)" % [unseen_total, unmastered_total])
	expect(unmastered_total > mastered_total, "unmastered bucket weight 25 > mastered 5 (unmastered=%d mastered=%d)" % [unmastered_total, mastered_total])
	expect(unseen_total > mastered_total * 3, "roughly 6x bucket weight ratio (unseen=%d mastered=%d)" % [unseen_total, mastered_total])
	expect(int(counts.get("q4", 0)) > int(counts.get("q0", 0)), "unseen individual > mastered individual")

	# ---- 2) 语法三态权重（绿/黄/空，状态名可配置）----
	seed(999)
	var gitems := _make_items(4)
	var gstates := {"q0": "green", "q1": "yellow", "q2": "empty", "q3": "empty"}
	var gp = Picker.new()
	gp.setup(gitems, Callable(self, "_key_of"), func(k): return String(gstates.get(k, "empty")),
		{"green": 5.0, "yellow": 25.0, "empty": 30.0}, 3)
	var gcounts := {}
	for i in 8000:
		var it2: Dictionary = gp.next()
		var k2 := String(it2.get("id", ""))
		gcounts[k2] = int(gcounts.get(k2, 0)) + 1
		gp.record(k2, true)
	var gempty: int = int(gcounts.get("q2", 0)) + int(gcounts.get("q3", 0))
	expect(gempty > int(gcounts.get("q1", 0)), "empty 30 > yellow 25 (empty=%d yellow=%d)" % [gempty, int(gcounts.get("q1", 0))])
	expect(int(gcounts.get("q1", 0)) > int(gcounts.get("q0", 0)) * 3, "yellow 25 > green 5 (yellow=%d green=%d)" % [int(gcounts.get("q1", 0)), int(gcounts.get("q0", 0))])

	# ---- 3) 答错隔 3 题重练：到期前不参与加权，到期优先出；答错重新顺延 ----
	seed(7)
	var ritems := _make_items(5)
	var rp = Picker.new()
	rp.setup(ritems, Callable(self, "_key_of"), func(_k): return "unseen", {"unseen": 1.0}, 3)
	var first: Dictionary = rp.next()
	var rkey := String(first.get("id", ""))
	rp.record(rkey, false)
	expect(rp.pending_count() == 1 and rp.is_pending(rkey), "wrong answer enters pending queue")
	for i in 3:
		var nq: Dictionary = rp.next()
		expect(String(nq.get("id", "")) != rkey, "pending question not repeated before due (%d)" % i)
		expect(not rp.last_was_retry(), "weighted pick is not marked as retry")
		rp.record(String(nq.get("id", "")), true)
	var due: Dictionary = rp.next()
	expect(String(due.get("id", "")) == rkey, "wrong question reappears after 3 intervening questions")
	expect(rp.last_was_retry(), "due question is marked as retry")
	# 重练答错 → 再顺延 3 题
	rp.record(rkey, false)
	for i in 3:
		var nq2: Dictionary = rp.next()
		expect(String(nq2.get("id", "")) != rkey, "re-wrong question not repeated before new due (%d)" % i)
		rp.record(String(nq2.get("id", "")), true)
	var due2: Dictionary = rp.next()
	expect(String(due2.get("id", "")) == rkey, "wrong retry reappears again after 3 questions")
	expect(rp.last_was_retry(), "second due is retry")
	rp.record(rkey, true)
	expect(rp.pending_count() == 0 and not rp.is_pending(rkey), "correct retry leaves pending queue")
	# 答对后回到普通加权池，不再标记重练
	var after: Dictionary = rp.next()
	expect(not rp.last_was_retry(), "after correct retry, next weighted pick is not retry")

	# ---- 4) 覆盖（全部）模式：所有题出现过且无待重练才算完成 ----
	var citems := [{"id": "a"}, {"id": "b"}]
	var cp = Picker.new()
	cp.setup(citems, Callable(self, "_key_of"), func(_k): return "unseen", {"unseen": 1.0}, 3)
	expect(not cp.coverage_complete(), "coverage not complete at start")
	var c1: Dictionary = cp.next()
	var c1k := String(c1.get("id", ""))
	expect(c1k == "a" or c1k == "b", "first pick is in pool")
	cp.record(c1k, true)
	var c2: Dictionary = cp.next()
	var c2k := String(c2.get("id", ""))
	expect(c2k != c1k, "no immediate repeat picks the other question")
	cp.record(c2k, false)
	expect(cp.coverage_count() == 2, "both questions appeared")
	expect(not cp.coverage_complete(), "last unseen answered wrong: pending retry blocks completion")
	for i in 3:
		var cq: Dictionary = cp.next()
		expect(String(cq.get("id", "")) == c1k, "only seen question fills gap while other pending (%d)" % i)
		cp.record(c1k, true)
	var cr: Dictionary = cp.next()
	expect(String(cr.get("id", "")) == c2k and cp.last_was_retry(), "wrong question retried after gap")
	cp.record(c2k, true)
	expect(cp.coverage_complete(), "coverage completes after retry answered correctly")
	expect(cp.coverage_count() == 2 and cp.total_count() == 2, "repeats don't inflate coverage count")
	cp.record(c1k, true)
	expect(cp.coverage_count() == 2, "recording again does not change coverage")

	# ---- 5) 只有 1 题 / 所有题都在待重练：不卡死，提前重练 ----
	var pitems := [{"id": "solo"}]
	var pp = Picker.new()
	pp.setup(pitems, Callable(self, "_key_of"), func(_k): return "unseen", {"unseen": 1.0}, 3)
	var s1: Dictionary = pp.next()
	expect(String(s1.get("id", "")) == "solo", "single item picked")
	pp.record("solo", false)
	var s2: Dictionary = pp.next()
	expect(String(s2.get("id", "")) == "solo", "single-item pool falls back to pending item")
	expect(pp.last_was_retry(), "fallback pending pick is marked as retry")
	pp.record("solo", true)
	expect(pp.pending_count() == 0 and pp.coverage_complete(), "single item completes after correct")

	# 两个词都答错挂起时：候选为空 → 提前取最早到期的
	var eitems := [{"id": "x"}, {"id": "y"}]
	var ep = Picker.new()
	ep.setup(eitems, Callable(self, "_key_of"), func(_k): return "unseen", {"unseen": 1.0}, 3)
	var e1: Dictionary = ep.next()
	var e2: Dictionary = ep.next()
	expect(String(e1.get("id", "")) != String(e2.get("id", "")), "two items alternate")
	ep.record(String(e1["id"]), false)  # due 1+1+3=5
	ep.record(String(e2["id"]), false)  # due 2+1+3=6
	var e3: Dictionary = ep.next()  # seq 3: all pending → fallback earliest (e1)
	expect(String(e3.get("id", "")) == String(e1["id"]) and ep.last_was_retry(), "all-pending fallback picks earliest due")

	# 未知 key 的 record 不影响状态
	var before_pending: int = pp.pending_count()
	pp.record("not_in_pool", false)
	expect(pp.pending_count() == before_pending, "unknown key ignored by record")

	print("QuestionPicker tests: ", "FAILED" if failed else "passed")
	quit(1 if failed else 0)
