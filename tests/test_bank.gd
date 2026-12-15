extends SceneTree
## 词库/挖空逻辑无头测试：godot --headless --path . -s res://tests/test_bank.gd

var failed := false

func expect(cond: bool, msg: String) -> void:
	if not cond:
		failed = true
		print("FAIL: ", msg)

func _init() -> void:
	var WB = load("res://scripts/word_bank.gd")
	var words: Array = WB.load_all()
	expect(words.size() >= 30, "loaded >= 30 words, got %d" % words.size())
	var byw := {}
	for w in words:
		byw[String(w.get("word", ""))] = w

	var c = WB.cloze_blank(byw.get("qualify", {}))
	expect(String(c.get("answer", "")) == "qualified", "qualify cloze answer: %s" % str(c.get("answer", "")))
	expect(String(c.get("sentence", "")).contains("____"), "qualify cloze sentence has blank")

	var c2 = WB.cloze_blank(byw.get("shrink", {}))
	expect(String(c2.get("answer", "")) == "shrank", "shrink cloze answer: %s" % str(c2.get("answer", "")))

	var c3 = WB.cloze_blank(byw.get("abandon", {}))
	expect(String(c3.get("answer", "")) == "abandoned", "abandon cloze answer: %s" % str(c3.get("answer", "")))

	expect(WB.normalize("Qualified!") == "qualified", "normalize")
	expect(WB.accepts_for_word("abandon").has("abandon"), "accepts_for_word")

	print("Bank tests: ", "FAILED" if failed else "passed")
	quit(1 if failed else 0)
